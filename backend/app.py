"""Домашний сервер AI English Master.

Соединяет телефон с бесплатными локальными моделями:
  /api/chat, /api/tags — прокси к Ollama (тот же протокол, что у самой Ollama);
  /stt — распознавание речи Whisper (faster-whisper);
  /tts — синтез речи Piper;
  /health — что из этого доступно.

Все данные остаются в вашей сети. Платных API нет.
"""
from __future__ import annotations

import hmac
import importlib
import io
import os
import threading
import wave
from contextlib import asynccontextmanager
from pathlib import Path
from typing import Literal

import httpx
from fastapi import Depends, FastAPI, File, Header, HTTPException, UploadFile
from fastapi.concurrency import run_in_threadpool
from fastapi.responses import Response, StreamingResponse
from pydantic import BaseModel, Field

OLLAMA = os.getenv("OLLAMA_URL", "http://127.0.0.1:11434").rstrip("/")
MODEL = os.getenv("AEM_MODEL", "")          # пусто — модель выбирает приложение
TOKEN = os.getenv("AEM_TOKEN", "")          # пусто — без пароля (только для домашней сети)
WHISPER = os.getenv("AEM_WHISPER", "base.en")
VOICE = Path(os.getenv("AEM_PIPER_VOICE", str(Path(__file__).parent / "voices" / "en_US-ljspeech-high.onnx")))
MAX_AUDIO = 8 * 1024 * 1024                 # около 4 минут WAV 16 кГц


@asynccontextmanager
async def lifespan(app: FastAPI):
    app.state.http = httpx.AsyncClient(base_url=OLLAMA, timeout=httpx.Timeout(300, connect=5))
    yield
    await app.state.http.aclose()


app = FastAPI(title="AI English Master Server", version="1.0", lifespan=lifespan)


def auth(authorization: str = Header(default="")) -> None:
    if TOKEN and not hmac.compare_digest(authorization.encode(), f"Bearer {TOKEN}".encode()):
        raise HTTPException(401, "Неверный пароль сервера")


class Message(BaseModel):
    role: Literal["system", "user", "assistant"]
    content: str = Field(max_length=20_000)


class ChatRequest(BaseModel):
    model: str = ""
    messages: list[Message] = Field(min_length=1, max_length=60)
    stream: bool = True
    format: Literal["json"] | None = None
    options: dict = {}


class TtsRequest(BaseModel):
    text: str = Field(min_length=1, max_length=2000)
    speed: float = Field(default=1.0, ge=0.5, le=2.0)


async def tags() -> list[str]:
    try:
        r = await app.state.http.get("/api/tags", timeout=5)
        r.raise_for_status()
        return [m["name"] for m in r.json().get("models", [])]
    except (httpx.HTTPError, ValueError, KeyError):
        return []


# ---------- речь: модели загружаются при первом обращении ----------
_lock = threading.Lock()
_whisper = None
_piper = None


def _has(module: str) -> bool:
    from importlib.util import find_spec
    return find_spec(module) is not None


def whisper():
    global _whisper
    with _lock:
        if _whisper is None:
            from faster_whisper import WhisperModel
            _whisper = WhisperModel(WHISPER, device="cpu", compute_type="int8")
        return _whisper


def _piper_module(check: bool = False):
    """В piper-tts 1.x модуль называется piper, в новых версиях — piper_tts."""
    name = next((n for n in ("piper_tts", "piper") if _has(n)), None)
    if check:
        return name is not None
    return importlib.import_module(name)


def piper():
    global _piper
    with _lock:
        if _piper is None:
            _piper = _piper_module().PiperVoice.load(str(VOICE))
        return _piper


def decode_wav(data: bytes):
    """WAV → моно 16 кГц float32. Без PyAV: его новые версии несовместимы с faster-whisper."""
    import numpy as np
    with wave.open(io.BytesIO(data)) as w:
        rate, channels = w.getframerate(), w.getnchannels()
        if w.getsampwidth() != 2:
            raise ValueError("нужен 16-битный WAV")
        pcm = np.frombuffer(w.readframes(w.getnframes()), dtype="<i2").astype("float32") / 32768
    pcm = pcm.reshape(-1, channels).mean(axis=1)
    if rate != 16000 and len(pcm):
        n = int(len(pcm) * 16000 / rate)
        pcm = np.interp(np.linspace(0, len(pcm) - 1, n), np.arange(len(pcm)), pcm).astype("float32")
    return pcm


def transcribe(audio) -> dict:
    segments, _ = whisper().transcribe(audio, language="en", word_timestamps=True, beam_size=5, condition_on_previous_text=False)
    words, text = [], []
    for s in segments:
        text.append(s.text.strip())
        words += [{"word": w.word.strip(), "start": w.start, "end": w.end, "conf": w.probability} for w in s.words or []]
    return {"text": " ".join(text), "words": words, "seconds": len(audio) / 16000}


def synthesize(text: str, speed: float) -> bytes:
    buf = io.BytesIO()
    with wave.open(buf, "wb") as w:
        piper().synthesize_wav(text, w, syn_config=_piper_module().SynthesisConfig(length_scale=1 / speed))
    return buf.getvalue()


# ---------- маршруты ----------
@app.get("/health", dependencies=[Depends(auth)])
async def health():
    models = await tags()
    return {"app": "ai-english-master", "models": models, "default_model": MODEL or (models[0] if models else ""), "llm": bool(models),
            "stt": _has("faster_whisper"), "tts": _piper_module(check=True) and VOICE.exists()}


@app.get("/api/tags", dependencies=[Depends(auth)])
async def api_tags():
    return {"models": [{"name": n} for n in await tags()]}


@app.post("/api/chat", dependencies=[Depends(auth)])
async def chat(req: ChatRequest):
    model = req.model or MODEL or next(iter(await tags()), "")
    if not model:
        raise HTTPException(503, "Ollama не запущена или в ней нет моделей. Выполните: ollama pull qwen2.5:3b")
    body = req.model_dump(exclude_none=True) | {"model": model}
    client: httpx.AsyncClient = app.state.http
    try:
        r = await client.send(client.build_request("POST", "/api/chat", json=body), stream=True)
    except httpx.HTTPError:
        raise HTTPException(503, "Ollama не отвечает. Проверьте, что она запущена.")
    if r.status_code != 200:
        detail = (await r.aread()).decode("utf-8", "replace")[:300]
        await r.aclose()
        raise HTTPException(502, f"Ошибка Ollama: {detail}")

    async def body_iter():
        try:
            async for chunk in r.aiter_bytes():
                yield chunk
        finally:
            await r.aclose()

    return StreamingResponse(body_iter(), media_type="application/x-ndjson")


@app.post("/stt", dependencies=[Depends(auth)])
async def stt(file: UploadFile = File(...)):
    if not _has("faster_whisper"):
        raise HTTPException(503, "Whisper не установлен: pip install faster-whisper")
    data = await file.read(MAX_AUDIO + 1)
    if len(data) > MAX_AUDIO:
        raise HTTPException(413, "Слишком длинная запись")
    if data[:4] != b"RIFF":
        raise HTTPException(415, "Нужен файл WAV")
    try:
        audio = decode_wav(data)
    except (ValueError, EOFError, wave.Error) as e:
        raise HTTPException(415, f"Не удалось прочитать WAV: {e}")
    return await run_in_threadpool(transcribe, audio)


@app.post("/tts", dependencies=[Depends(auth)])
async def tts(req: TtsRequest):
    if not (_piper_module(check=True) and VOICE.exists()):
        raise HTTPException(503, "Piper или голос не установлены. См. docs/AI_SETUP.md")
    return Response(await run_in_threadpool(synthesize, req.text, req.speed), media_type="audio/wav")


if __name__ == "__main__":
    import uvicorn
    uvicorn.run(app, host=os.getenv("AEM_HOST", "0.0.0.0"), port=int(os.getenv("AEM_PORT", "8000")))
