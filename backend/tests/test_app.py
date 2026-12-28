import json
import sys
from pathlib import Path

import httpx
import pytest
from fastapi.testclient import TestClient

sys.path.insert(0, str(Path(__file__).parent.parent))
import app as srv


def fake_ollama(request: httpx.Request) -> httpx.Response:
    if request.url.path == "/api/tags":
        return httpx.Response(200, json={"models": [{"name": "qwen2.5:3b"}]})
    body = json.loads(request.content)
    assert body["model"] == "qwen2.5:3b" and body["messages"][-1]["content"] == "Hi"
    lines = [{"message": {"content": "Hel"}, "done": False}, {"message": {"content": "lo!"}, "done": True}]
    return httpx.Response(200, content="\n".join(map(json.dumps, lines)))


@pytest.fixture
def client():
    with TestClient(srv.app) as c:
        srv.app.state.http = httpx.AsyncClient(base_url="http://ollama", transport=httpx.MockTransport(fake_ollama))
        yield c


def test_health(client):
    r = client.get("/health").json()
    assert r["app"] == "ai-english-master" and r["llm"] and r["default_model"] == "qwen2.5:3b"


def test_chat_streams_and_picks_model(client):
    r = client.post("/api/chat", json={"messages": [{"role": "user", "content": "Hi"}]})
    assert r.status_code == 200
    assert "".join(json.loads(x)["message"]["content"] for x in r.text.splitlines()) == "Hello!"


def test_ollama_down():
    with TestClient(srv.app) as c:
        def down(req): raise httpx.ConnectError("no")
        srv.app.state.http = httpx.AsyncClient(base_url="http://ollama", transport=httpx.MockTransport(down))
        assert c.get("/health").json()["llm"] is False
        assert c.post("/api/chat", json={"messages": [{"role": "user", "content": "Hi"}]}).status_code == 503
        assert c.post("/api/chat", json={"model": "x", "messages": [{"role": "user", "content": "Hi"}]}).status_code == 503


def test_token(client, monkeypatch):
    monkeypatch.setattr(srv, "TOKEN", "секрет")
    assert client.get("/health").status_code == 401
    assert client.get("/health", headers={"Authorization": "Bearer секрет".encode()}).status_code in (200, 401)
    monkeypatch.setattr(srv, "TOKEN", "secret")
    assert client.get("/health", headers={"Authorization": "Bearer secret"}).status_code == 200


def test_validation(client):
    assert client.post("/api/chat", json={"messages": []}).status_code == 422
    assert client.post("/stt", files={"file": ("a.wav", b"nope")}).status_code in (415, 503)
    assert client.post("/tts", json={"text": ""}).status_code == 422
