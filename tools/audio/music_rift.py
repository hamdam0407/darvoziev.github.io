#!/usr/bin/env python3
"""Музыка «Хранителей Разлома»: python3 tools/audio/music_rift.py [имя ...]"""
from music import *
import music
T = music.T = {}
def track(f): T[f.__name__] = f; return f
def tt(d): return np.arange(int(SR * d)) / SR
def fq(p): return 440 * 2 ** ((p - 69) / 12)
def saw(p, d, v=.5, cut=1800, det=.006, rel=.12, att=.01):
    t = tt(d + rel); f = fq(p); y = sum(2 * ((f * (1 + k * det) * t + R.random()) % 1) - 1 for k in (-1, 0, 1)) / 3; e = np.minimum(1, t / att) * np.where(t < d, 1, np.exp(-(t - d) * 4.5 / rel)); return filt(y, min(cut, SR * .45)) * e * v * .5
def sub(p, d, v=.6): t = tt(d); return np.tanh(1.6 * np.sin(2 * np.pi * fq(p) * t)) * np.minimum(1, t / .008) * np.minimum(1, (d - t) / .04) * v * .5
def kick(v=1.): t = tt(.34); return np.sin(2 * np.pi * np.cumsum(46 + 130 * np.exp(-t * 34)) / SR) * np.exp(-t * 9) * v * .9
def snare(v=.6): t = tt(.24); return (filt(R.normal(size=len(t)), [900, 7000], 'band') * np.exp(-t * 19) * 1.1 + np.sin(2 * np.pi * 190 * t) * np.exp(-t * 26) * .5) * v * .6
def hat(v=.3, k=60): t = tt(.12); return filt(R.normal(size=len(t)), 7000, 'high') * np.exp(-t * k) * v * .5
def beat(m, bars, b, t0=0, v=1., pat=(0, 1.5, 2.5), hats=8, sn=(1, 3)):
    for i in range(bars):
        t = t0 + i * 4 * b; [m.add(kick(.85 * v), t + k * b, 0, .06) for k in pat]; [m.add(snare(.6 * v), t + k * b, .05, .3) for k in sn]
        for j in range(hats): m.add(hat(.28 * v * (1 if j % 2 else .6)), t + j * 4 * b / hats, .3 if j % 2 else -.2, .1)
NT = "D5:2 A5:1 G5:1 F5:3 E5:1 D5:1 F5:1 A5:2 G5:4 F5:2 G5:1 A5:1 C6:3 A5:1 Bb5:2 A5:1 G5:1 A5:4"   # тема Разлома
@track
def r_hub():
    b = 60 / 74; m = Mix(64 * b); P = ['Dm9', 'BbM7', 'FM7', 'C', 'Dm9', 'Gm7', 'BbM7', 'A7'] * 2
    for i, c in enumerate(P):
        t = i * 4 * b; pad(m, c, t, 4 * b, .3); r, q = ch(c, 2); m.add(sub(r, 3.6 * b, .3), t, 0, .1)
        for j in range(16): m.add(bell(r + 24 + (0, q[2], 12, q[1] + 12, q[2] + 12, 12, q[2], 12)[j % 8], .5, .13), t + j * b / 4, np.sin(j * .8) * .6, .7)
        if i >= 8: [m.add(kick(.45), t + k * b, 0, .1) for k in (0, 2)]; [m.add(hat(.18), t + (k + .5) * b, .3, .2) for k in range(4)]
    play(m, NT, piano, b, 0, .5, .15, .6); play(m, NT, lambda p, d, v: strings(p, d, v), b, 32 * b, .5, .25, .6); play(m, NT, flute, b, 32 * b, .3, -.25, .6, 0); return m.out(3.2, 5000)
@track
def r_city():
    b = 60 / 104; m = Mix(64 * b); P = ['Dm', 'Dm', 'Bb', 'C', 'Dm', 'F', 'Gm', 'A'] * 2
    for i, c in enumerate(P):
        r, q = ch(c, 2); t = i * 4 * b
        for j in range(16): m.add(saw(r + (0, 12, 0, q[2], 0, 12, q[1], 12)[j % 8], b * .2, .34, 700 + 900 * (1 + np.sin(i * .8 + j * .3))), t + j * b / 4, 0, .12)
        [m.add(saw(r + 12 + x, 3.8 * b, .15, 1500, .01, .6, .5), t, p, .5) for x, p in zip(q, (-.6, .6, 0))]
    beat(m, 16, b, 0, .8); play(m, NT, lambda p, d, v: saw(p, d, v, 3200, .008, .25, .02), b, 32 * b, .42, .2, .55); play(m, "A5:.5 .:3.5 G5:.5 .:3.5 F5:.5 .:3.5 E5:.5 .:3.5", bell, b, 0, .3, -.4, .9); return m.out(2.4, 7000)
@track
def r_king():
    b = 60 / 88; m = Mix(64 * b); P = ['Dm', 'C', 'Bb', 'A', 'Dm', 'Gm', 'Bb', 'A'] * 2
    for i, c in enumerate(P):
        t = i * 4 * b; pad(m, c, t, 4 * b, .4); r, q = ch(c, 3); [m.add(drum(f, a, .8, .3), t + k * b, p, .4) for k, f, a, p in ((0, 52, .8, 0), (1.5, 70, .35, .3), (2, 58, .6, -.2), (3, 78, .35, .3), (3.5, 78, .3, -.3))]
        for j in range(8): m.add(strings(r + (0, q[2], 0, q[1])[j % 4], .3, .55, 1.3, 3, .02, .1), t + j * b / 2, -.3, .3)
        if i >= 8: [m.add(choir(r + 12 + x, 4 * b, .4), t, p, .7) for x, p in zip(q, (-.4, 0, .4))]
    play(m, NT, cello, b, 0, .7, .2, .5, -12); play(m, NT, lambda p, d, v: strings(p, d, v, 1.5, 6, .06, .25), b, 32 * b, .85, .2, .5); return m.out(2.8, 4500)
@track
def r_wood():
    b = 60 / 80; m = Mix(64 * b); P = ['Dm9', 'FM7', 'C', 'Gm7', 'BbM7', 'FM7', 'Gm7', 'C'] * 2
    for i, c in enumerate(P):
        t = i * 4 * b; r, q = ch(c, 3); pad(m, c, t, 4 * b, .22)
        for j in range(8): m.add(pluck(r + (0, q[1], q[2], 12, q[1] + 12, 12, q[2], q[1])[j], 1., .32, .993), t + j * b / 2 + R.uniform(0, .01), -.25 + .07 * j, .45)
        if i >= 4: [m.add(drum(f, a, .6, .2), t + k * b, p, .4) for k, f, a, p in ((0, 70, .4, 0), (1.5, 105, .2, .3), (2.5, 105, .22, -.3))]
    play(m, NT, flute, b, 0, .5, .25, .6); play(m, NT, bell, b, 32 * b, .3, .3, .8, 12); play(m, "F4:4 A4:4 G4:4 Bb4:4 D5:4 C5:4 Bb4:4 G4:4", cello, b, 32 * b, .45, -.2, .5); return m.out(3., 5500)
def fight(b, bars, P, cut, v=1., vox=False):
    m = Mix(bars * 4 * b)
    for i in range(bars):
        c = P[i % len(P)]; r, q = ch(c, 2); t = i * 4 * b
        for j in range(16):
            if j % 4 != 3 or i % 4 == 3: m.add(saw(r + (0, 0, 12, 0, 0, 0, q[1] + 12, 0)[j % 8], b * .18, .42 * v, cut), t + j * b / 4, 0, .08)
            m.add(strings(r + 24 + (0, q[1], q[2], q[1])[j % 4], .14, .5 * v, 1.3, 3, .012, .08), t + j * b / 4, -.35, .25)
        [m.add(saw(r + 12 + x, 3.7 * b, .16, 2200, .01, .4, .06), t, p, .4) for x, p in zip(q, (-.7, .7, 0))]
        [m.add(drum(f, a, .6, .4), t + k * b, p, .3) for k, f, a, p in ((0, 52, .7, 0), (2.75, 82, .35, .4), (3.25, 82, .35, -.4), (3.5, 96, .45, .2))]
        if vox: [m.add(choir(r + 24 + x, 3.9 * b, .7), t, p, .6) for x, p in zip(q, (-.4, 0, .4))]
    beat(m, bars, b, 0, 1., (0, .75, 2, 2.5) if vox else (0, 1.5, 2, 3.5)); return m
@track
def battle_r(): b = 60 / 138; m = fight(b, 16, ['Dm', 'Dm', 'Bb', 'C', 'Dm', 'F', 'Gm', 'A'], 1300); play(m, NT, lambda p, d, v: strings(p, d, v, 1.6, 6, .04, .2), b, 32 * b, 1., .2, .45); return m.out(2., 7500, .1)
@track
def boss_r():
    b = 60 / 146; m = fight(b, 20, ['Dm', 'Eb', 'Dm', 'C', 'Bb', 'Gm', 'Eb', 'A', 'Dm', 'A'], 1700, 1.1, True); play(m, "D5:3 Eb5:1 A5:4 G5:3 F5:1 E5:4 D5:2 F5:2 Bb5:3 A5:1 G5:4 C#5:4", lambda p, d, v: saw(p, d, v, 3500, .01, .2, .02) + strings(p, d, v, 1.7, 6, .04, .2), b, 40 * b, .8, .15, .45); return m.out(2., 7500, .11)
@track
def r_final():
    b = 60 / 126; m = fight(b, 24, ['Dm', 'Bb', 'F', 'C', 'Dm', 'Gm', 'Bb', 'A', 'Dm', 'Bb', 'Eb', 'A'], 1500, 1., True); play(m, NT, lambda p, d, v: strings(p, d, v, 1.6, 6, .05, .25), b, 16 * b, .95, .2, .5); play(m, NT, lambda p, d, v: saw(p, d, v, 3800, .009, .25, .02), b, 64 * b, .42, -.2, .5); play(m, TH, lambda p, d, v: strings(p, d, v, 1.7, 6, .05, .25), b, 64 * b, .9, .3, .5); return m.out(2.6, 7000, .11)
if __name__ == '__main__':
    for k in sys.argv[1:] or T: y = T[k](); sf.write(OUT + k + '.ogg', y.astype(np.float32), SR, format='OGG', subtype='VORBIS', compression_level=.76); print(k, round(len(y) / SR, 1), 'с', 'пик', round(float(abs(y).max()), 2), 'громк', round(float(np.sqrt((y ** 2).mean())), 3))
