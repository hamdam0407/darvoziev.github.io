#!/usr/bin/env python3
"""Оригинальные звуки и окружение: python3 tools/audio/sfx.py"""
import sys, os, numpy as np, soundfile as sf
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from synth import *
B = os.path.dirname(os.path.abspath(__file__)) + '/../../game/audio/'
T = lambda d: np.arange(int(SR * d)) / SR
N = lambda d: R.normal(size=int(SR * d))
def wet(x, t=1.2, w=.35, lp=4000): h = ir(t, lp)[0]; y = np.concatenate([x, np.zeros(int(SR * t))]); return y + w * fftconvolve(y, h)[:len(y)]
def save(p, x, pk=.8, q=.6): os.makedirs(os.path.dirname(B + p), exist_ok=True); x = x / (abs(x).max() + 1e-9) * pk; sf.write(B + p + '.ogg', x.astype(np.float32), SR, format='OGG', subtype='VORBIS', compression_level=q)
def sw(f0, f1, d, k=1.): t = T(d); return np.sin(2 * np.pi * np.cumsum(f0 + (f1 - f0) * (t / d) ** k) / SR)
def swept(x, f0, f1, bw=.5):
    n = len(x); y = np.zeros(n); W = 1024; w = np.hanning(W)
    for i in range(0, n - W, W // 2): f = f0 + (f1 - f0) * i / n; y[i:i + W] += filt(x[i:i + W], [f * (1 - bw / 2), min(f * (1 + bw / 2), SR * .45)], 'band') * w
    return y
def sfx():
    s = lambda n, x, pk=.8: save('sfx/' + n, x, pk)
    s('ui', bell(84, .08, .6)[:int(SR * .25)] * np.exp(-T(.25) * 14), .5); s('pickup', np.concatenate([bell(79, .05)[:2600], wet(bell(86, .4), .8)]), .6); s('level', wet(sum(np.pad(bell(p, 1.2), (int(i * SR * .11), 0))[:SR * 3] if len(np.pad(bell(p, 1.2), (int(i * SR * .11), 0))) >= SR * 3 else np.pad(bell(p, 1.2), (int(i * SR * .11), SR * 3 - len(bell(p, 1.2)) - int(i * SR * .11))) for i, p in enumerate((69, 74, 77, 81, 86))), 2.), .7)
    def arpg(ps, st, d=1.): n = int(SR * (st * len(ps) + d + 2)); y = np.zeros(n); [y.__setitem__(slice(int(i * st * SR), int(i * st * SR) + len(piano(p, d, .7))), y[int(i * st * SR):int(i * st * SR) + len(piano(p, d, .7))] + piano(p, d, .7)[:n - int(i * st * SR)]) for i, p in enumerate(ps)]; return wet(y, 1.8)
    s('quest', arpg((62, 69, 74), .13), .55); s('quest_done', arpg((62, 66, 69, 74, 78), .1), .6); s('heal', wet(np.concatenate([filt(N(.35), [300, 900], 'band') * np.sin(np.pi * T(.35) / .35) * .5, bell(81, .5)]), 1.)); s('cello', wet(np.concatenate([cello(p, d, .9)[:int(SR * d)] for p, d in ((52, .8), (57, .5), (60, 1.2), (59, .5), (57, 1.6))]), 1.6), .7); s('clock', wet(np.concatenate([np.concatenate([filt(N(.012), 1800, 'high') * .8, np.zeros(int(SR * .42)), filt(N(.012), 1200, 'high') * .6, np.zeros(int(SR * .42))]) for _ in range(3)] + [bell(57, 1.5, .9)]), 1.4))
    t = T(1.1); cr = np.sign(np.sin(2 * np.pi * np.cumsum(38 + 26 * np.sin(t * 5)) / SR)) * filt(N(1.1), 1800) * np.sin(np.pi * t / 1.1) ** 2 * .35; s('door', wet(np.concatenate([filt(N(.05), 2500) * np.exp(-T(.05) * 60), cr, drum(80, .8, .35, .8)]), .6, .25)); s('stone', wet(filt(N(1.2) * (1 + .8 * np.sign(np.sin(T(1.2) * 95))), [70, 900], 'band') * np.sin(np.pi * T(1.2) / 1.2) ** .6 + np.pad(drum(45, 1., .5), (int(SR * .7), 0)), 1.))
    x = N(5.); t = T(5.); s('thunder', wet(filt(x, 160) * (np.exp(-t * .9) * (1 + .9 * np.sin(t * 7) * np.sin(t * 2.3))) * 3 + filt(x, [200, 1400], 'band') * np.exp(-t * 5.) * .8, 2.5, .5, 900), .9); s('wind_gust', swept(N(3.), 260, 620, .7) * np.sin(np.pi * T(3.) / 3.) ** 2, .7)
    for i in (1, 2, 3):
        d = .26 + .03 * i; s(f'swing_{i}', swept(N(d), 700 + 200 * i, 2600 + 300 * i, .9) * np.sin(np.pi * T(d) / d) ** 1.5, .55); t = T(.35); s(f'hit_{i}', wet(drum(95 - 8 * i, 1., .35, 1.2) + filt(N(.35), [1200, 5200], 'band') * np.exp(-t * 45) * .7 + sum(np.sin(2 * np.pi * f * t) for f in (2300 + 170 * i, 3710, 5120)) * np.exp(-t * 18) * .07, .4, .2), .85)
        t = T(.32); f = np.cumsum(np.interp(t, [0, .06, .32], [330 + 25 * i, 420, 240])) / SR; v = sum(np.sin(2 * np.pi * h * f) / h * (1 if h * 330 < 1400 else .5) for h in range(1, 12)); v = filt(v, [550, 1000], 'band') + .6 * filt(v, [1500, 2600], 'band') + .1 * filt(N(.32), [1500, 5000], 'band'); s(f'hurt_{i}', v * np.sin(np.pi * np.minimum(1, t / .32)) ** .7, .5)
    s('dodge', swept(N(.4), 400, 1500, .9) * np.sin(np.pi * T(.4) / .4) ** 2, .5)
    t = T(1.4); s('light', wet(sum(np.sin(2 * np.pi * f * t * (1 + .02 * t)) * np.exp(-t * 2.2) / (i + 1) for i, f in enumerate((587, 880, 1174, 1760, 2349))) * np.minimum(1, t / .05) + swept(N(1.4), 800, 6000, .6) * np.exp(-t * 3) * .5 + np.pad(drum(48, 1.2, .8, .1), (0, len(t) - int(SR * .8))), 2.2, .6, 7000), .85)
    for i in (1, 2):
        t = T(1.1); f = np.cumsum(78 + 12 * i + 16 * np.sin(np.pi * t / 1.1) + 9 * filt(N(1.1), 24) / .03 * .03) / SR; g = np.tanh(sum(np.sin(2 * np.pi * h * f + h) / h ** .7 for h in range(1, 22)) * .6) * (1 + .7 * np.sin(2 * np.pi * (27 + 4 * i) * t)); g = filt(g, [90, 700], 'band') + .3 * filt(g, [1000, 1900], 'band') + .15 * filt(N(1.1), [600, 2500], 'band'); s(f'growl_{i}', wet(g * np.sin(np.pi * t / 1.1) ** .8, .6, .2), .75)
        t = T(1.7); y = sum(np.sin(2 * np.pi * np.cumsum(f0 * (1 + .25 * np.sin(np.pi * t / 1.7) + .02 * np.sin(2 * np.pi * 7 * t))) / SR) * a for f0, a in ((190 + 30 * i, .5), (287 + 40 * i, .4), (443, .25), (910, .1))); y = y + swept(N(1.7), 900, 350, .5) * 2.2; s(f'wraith_{i}', wet(y * np.sin(np.pi * t / 1.7) ** 1.5, 2., .8, 3000), .7)
    t = T(1.3); s('die', wet(sw(420, 60, 1.3, .6) * np.exp(-t * 1.8) * .5 + swept(N(1.3), 2200, 200, .8) * np.exp(-t * 1.6) * 1.6, 1.6, .6), .7); t = T(.7); s('orb', wet(sw(260, 760, .7) * np.sin(np.pi * t / .7) * .6 + sw(390, 1140, .7) * np.sin(np.pi * t / .7) * .3 + swept(N(.7), 500, 2500, .4) * .7, .8), .6)
    y = np.zeros(int(SR * 1.6)); t = T(1.6); s('fire', filt(N(1.6), 700) * np.sin(np.pi * t / 1.6) * 2 + swept(N(1.6), 300, 1500, .8) * np.sin(np.pi * t / 1.6) ** 2, .7)
    for i in range(1, 5):
        d = .22; t = T(d); lo = drum(88 + 7 * i, .7, d, .4); g = lambda f0, f1, k, a, tt=0: np.pad(filt(N(d), [f0, f1], 'band') * np.exp(-t * k) * a, (int(tt * SR), 0))[:len(t)]
        s(f'step_stone_{i}', lo * .5 + g(900, 4200, 65, .8) + g(1500, 5500, 80, .4, .05), .5); s(f'step_wood_{i}', drum(140 + 12 * i, 1., d, .5) + g(300, 1500, 45, .5), .55); s(f'step_grass_{i}', lo * .3 + g(1500, 6500, 26, .5, .01) + g(500, 1600, 40, .4), .4)
        cr = np.zeros(len(t)); [cr.__setitem__(slice(k, k + 60), cr[k:k + 60] + R.normal(size=60) * R.uniform(.3, 1)) for k in R.integers(0, len(t) - 80, 22)]; s(f'step_leaves_{i}', lo * .35 + filt(cr, 1800, 'high') * np.exp(-t * 14) + g(1200, 6000, 22, .35), .45); s(f'step_snow_{i}', lo * .3 + filt(N(d) * (1 + np.sign(np.sin(t * 2200 * (1 - t)))), [400, 3600], 'band') * np.sin(np.pi * t / d) * .7, .45)
def loop(x, f=1.5): k = int(f * SR); y = x[k:].copy(); w = np.linspace(0, 1, k); y[-k:] = y[-k:] * np.sqrt(1 - w) + x[:k] * np.sqrt(w); return y
def amb():
    D = 21.5; t = T(D); s = lambda n, x, pk: save('ambience/' + n, loop(x), pk, .7); slow = lambda f, a: 1 + a * filt(N(D), f, n=1) / (filt(N(D), f, n=1).std() + 1e-9) * .5
    drops = np.zeros(len(t)); 
    for k in R.integers(0, len(t) - 400, 2600): f = R.uniform(1400, 5200); q = np.arange(260) / SR; drops[k:k + 260] += np.sin(2 * np.pi * f * q) * np.exp(-q * 700) * R.uniform(.05, .5) ** 2
    rain = filt(N(D), [700, 9000], 'band') * .11 + filt(N(D), [150, 700], 'band') * .08 + drops * .9; s('rain', rain * np.clip(slow(.4, .25), .5, 1.6), .6); s('rain_in', filt(rain, 900) + filt(drops, 2200) * .4, .5)
    wnd = sum(filt(N(D), [f, f * 1.7], 'band') * np.clip(slow(.25, 1.3), 0, 3) for f in (170, 330, 610)); s('wind', wnd, .6); s('room', filt(N(D), 180) + sum(np.sin(2 * np.pi * 50 * h * t) * .004 / h for h in (1, 2, 3)), .35); cav = filt(N(D), 220) * np.clip(slow(.2, .7), .2, 2)
    for k in range(9): i = int(R.uniform(.5, D - 3) * SR); q = T(.12); d0 = np.sin(2 * np.pi * np.cumsum(R.uniform(900, 1700) * (1 + 2.5 * q)) / SR) * np.exp(-q * 45) * .16; w = wet(d0, 2., 1.2, 5000); cav[i:i + len(w)] += w[:len(cav) - i]
    s('cave', cav, .55); fr = filt(N(D), 420) * .5 * np.clip(slow(3., .5), .3, 2)
    for k in R.integers(0, len(t) - 900, 190): q = np.arange(R.integers(60, 500)); fr[k:k + len(q)] += R.normal(size=len(q)) * np.exp(-q / R.uniform(12, 70)) * R.uniform(.1, 1.) ** 2 * 1.1
    s('fire', filt(fr, 7000), .6); base = wnd * .35
    fo = base.copy()
    for k in range(13):
        i = int(R.uniform(.3, D - 2) * SR); f = R.uniform(2300, 4300); c = []; [c.extend([sw(f * R.uniform(.85, 1.1), f * R.uniform(.9, 1.25), dd) * np.sin(np.pi * T(dd) / dd), np.zeros(int(SR * R.uniform(.03, .09)))]) for dd in R.uniform(.05, .16, R.integers(2, 6))]; w = wet(np.concatenate(c) * R.uniform(.03, .12), 1.3, .7); fo[i:i + len(w)] += w[:len(fo) - i]
    s('forest', fo, .6); fn = base * 1.1; cri = np.sin(2 * np.pi * 4150 * t) * np.clip(np.sin(2 * np.pi * 21 * t), 0, 1) * (np.sin(2 * np.pi * .62 * t) > .1) * .012; fn += filt(cri, 3000, 'high')
    for i0 in (3.2, 14.1):
        for off, dd in ((0, .35), (.55, .18), (.8, .7)): i = int((i0 + off) * SR); w = wet((sw(390, 360, dd) + .25 * sw(780, 720, dd)) * np.sin(np.pi * T(dd) / dd) ** .8 * .10, 2., .8, 2500); fn[i:i + len(w)] += w[:len(fn) - i]
    s('forest_night', fn, .6)
if __name__ == '__main__': sfx(); amb(); print('звуков', len(os.listdir(B + 'sfx')), 'окружения', len(os.listdir(B + 'ambience')))
