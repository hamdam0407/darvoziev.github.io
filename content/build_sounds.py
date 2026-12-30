#!/usr/bin/env python3
"""Синтезирует короткие звуки ответов (без чужих записей) в res/raw."""
import subprocess
from pathlib import Path
import numpy as np
R = 44100; OUT = Path(__file__).resolve().parent.parent / "android/app/src/main/res/raw"
def tone(f, d, a=.35):
    t = np.arange(int(R * d)) / R; env = np.minimum(t / .008, 1) * np.exp(-t * 6 / d)
    return a * env * (np.sin(2 * np.pi * f * t) + .3 * np.sin(4 * np.pi * f * t) + .1 * np.sin(6 * np.pi * f * t))
def mix(notes):
    out = np.zeros(int(R * max(s + d for _, s, d in notes)) + 1)
    for f, s, d in notes: x = tone(f, d); i = int(R * s); out[i:i + len(x)] += x
    return out / max(1, np.abs(out).max() / .8)
for name, n in {"ok": [(784, 0, .25), (1175, .09, .45)], "bad": [(311, 0, .25), (233, .13, .45)], "done": [(523, 0, .3), (659, .13, .3), (784, .26, .3), (1047, .39, .9), (1319, .39, .9)]}.items():
    pcm = (mix(n) * 32767).astype("<i2").tobytes()
    subprocess.run(["ffmpeg", "-v", "error", "-y", "-f", "s16le", "-ar", str(R), "-ac", "1", "-i", "-", "-c:a", "libvorbis", "-q:a", "3", str(OUT / f"{name}.ogg")], input=pcm, check=True)
