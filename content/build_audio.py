#!/usr/bin/env python3
"""Озвучивает контент голосами Piper и складывает OGG/Opus в assets/audio.

Имя файла = sha1("голос|текст")[:16].ogg — так же его вычисляет Speaker.kt.
Запуск: python build_audio.py --voices DIR   (в DIR лежат en_US-ljspeech-high.onnx и en_US-libritts_r-medium.onnx + .json)
"""
import argparse, hashlib, io, json, os, re, subprocess, wave
from concurrent.futures import ProcessPoolExecutor
from pathlib import Path

ASSETS = Path(__file__).resolve().parent.parent / "android/app/src/main/assets"
# F1 — диктор приложения; остальные — участники диалогов (номера дикторов LibriTTS-R)
SPEAKERS = {"F1": ("ljspeech", None), "F2": ("libritts", 0), "M1": ("libritts", 51), "M2": ("libritts", 31)}
_v = {}

def name(voice, text): return hashlib.sha1(f"{voice}|{text}".encode()).hexdigest()[:16] + ".ogg"

def clips(line):
    """Длинные реплики озвучиваются ещё и по предложениям, для заданий на слух. То же правило — в Lessons.kt."""
    return re.split(r"(?<=[.!?])\s+(?=[A-Z])", line) if len(line.split(" ")) > 20 else []

def init(d):
    # один процесс на ядро: иначе потоки onnxruntime мешают друг другу
    from multiprocessing import current_process
    cpus = sorted(os.sched_getaffinity(0)); os.sched_setaffinity(0, {cpus[current_process()._identity[0] % len(cpus)]})
    import onnxruntime as ort
    from piper_tts import PiperVoice
    for k, f in (("ljspeech", "en_US-ljspeech-high.onnx"), ("libritts", "en_US-libritts_r-medium.onnx")):
        _v[k] = PiperVoice.load(str(Path(d) / f))

def one(job):
    from piper_tts import SynthesisConfig
    voice, text = job; out = ASSETS / "audio" / name(voice, text)
    if out.exists(): return 0
    model, sid = SPEAKERS[voice]; buf = io.BytesIO()
    say = text if text[-1] in ".!?" else text + "."
    with wave.open(buf, "wb") as w: _v[model].synthesize_wav(say.replace("—", ", "), w, syn_config=SynthesisConfig(speaker_id=sid, length_scale=1.05))
    tmp = out.with_suffix(".tmp")
    subprocess.run(["ffmpeg", "-v", "error", "-y", "-i", "-", "-af", "loudnorm=I=-18:TP=-2", "-ar", "24000", "-ac", "1", "-c:a", "libopus", "-b:a", "20k", "-application", "voip", "-f", "ogg", str(tmp)], input=buf.getvalue(), check=True)
    tmp.rename(out); return 1

def jobs():
    load = lambda f: json.loads((ASSETS / "content" / f"{f}.json").read_text("utf-8")); j = []
    for w in load("words"): j += [("F1", w["id"]), ("F1", w["example"])] if w["source"] == "course" else [("F1", w["id"])]
    for t in load("grammar"): j += [("F1", e["en"]) for e in t["examples"]]
    for t in load("reading"): j += [("F1", p) for p in t["paragraphs"]]
    for t in load("listening"): j += [(l["speaker"], x) for l in t["lines"] for x in [l["text"], *clips(l["text"])]]
    s = load("speaking")
    for sc in s["scenarios"]:
        for t in sc["turns"]: j += [("F1", t["ai"]), ("F1", t["samples"][0])]
    j += [("F1", d["en"]) for d in s["drills"]] + [("F1", q["en"]) for q in s["questions"]]
    return list(dict.fromkeys(j))

if __name__ == "__main__":
    a = argparse.ArgumentParser(); a.add_argument("--voices", required=True); a.add_argument("--workers", type=int, default=3); a.add_argument("--prune", action="store_true"); a = a.parse_args()
    (ASSETS / "audio").mkdir(exist_ok=True); js = jobs(); print("фраз:", len(js))
    with ProcessPoolExecutor(a.workers, initializer=init, initargs=(a.voices,)) as ex:
        print("создано:", sum(ex.map(one, js, chunksize=8)))
    if a.prune:
        keep = {name(*x) for x in js}
        for f in (ASSETS / "audio").glob("*.ogg"):
            if f.name not in keep: f.unlink()
