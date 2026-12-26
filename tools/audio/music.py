#!/usr/bin/env python3
"""Оригинальная музыка игры: python3 tools/audio/music.py [имя ...]"""
import sys, os, numpy as np, soundfile as sf
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from synth import *
OUT = os.path.dirname(os.path.abspath(__file__)) + '/../../game/audio/music/'; T = {}
def track(f): T[f.__name__] = f; return f
N = dict(C=0, D=2, E=4, F=5, G=7, A=9, B=11)
def n(s): a = {'#': 1, 'b': -1}; return N[s[0]] + (a.get(s[1], 0) if len(s) > 1 else 0) + 12 * (int(s[-1]) + 1)
def mel(s): # "A4:2 D5:1 .:1"
    t = 0; o = []
    for q in s.split():
        p, d = q.split(':'); d = float(d)
        if p != '.': o.append((t, n(p), d))
        t += d
    return o, t
CH = {'m': (0, 3, 7), '': (0, 4, 7), 'm7': (0, 3, 7, 10), '7': (0, 4, 7, 10), 'd': (0, 3, 6), 'M7': (0, 4, 7, 11), 's': (0, 5, 7), 'm9': (0, 3, 7, 14)}
def ch(c, o=3):
    r = c[0] + (c[1] if len(c) > 1 and c[1] in '#b' else ''); return n(r + str(o)), CH[c[len(r):]]
def play(m, line, f, b, t0=0, v=.6, pan=0, wet=.35, tr=0, leg=.95, hum=.012):
    for t, p, d in mel(line)[0]: m.add(f(p + tr, d * b * leg, v * R.uniform(.88, 1.05)), t0 + t * b + R.uniform(0, hum), pan, wet)
# --- главная тема (ре минор)
TH = "A4:3 D5:1 E5:2 F5:2 E5:3 C5:1 G4:4 F4:2 G4:1 A4:1 B4b:3 D5:1 C5#:4 A4:4".replace('B4b', 'Bb4').replace('C5#', 'C#5')
TH2 = "D5:3 F5:1 A5:3 G5:1 F5:2 E5:1 F5:1 C5:4 Bb4:2 D5:2 G5:3 F5:1 E5:4 C#5:4"
P1 = ['Dm', 'C', 'Bb', 'A']; P2 = ['Dm', 'F', 'Gm', 'A']
def arp(m, c, t, b, v=.4, pat=(0, 7, 12, 15, 19, 15, 12, 7), o=2, f=piano, step=.5, wet=.4, pan=-.15):
    r, q = ch(c, o); s = [r, r + q[2], r + 12, r + 12 + q[1], r + 12 + q[2], r + 24, r + 12 + q[1], r + 12]
    for i in range(8): m.add(f(s[i], b * step * 2.2, v * (1.1 if i == 0 else R.uniform(.75, .95))), t + i * b * step + R.uniform(0, .014), pan, wet)
def pad(m, c, t, d, v=.42, o=3, f=strings, wet=.5):
    r, q = ch(c, o); [m.add(f(r + x, d, v), t, p, wet) for x, p in zip(q, (-.5, .1, .5, 0))]; m.add(f(r - 12, d, v * 1.1), t, 0, wet * .6)
@track
def menu():
    b = 60 / 66; m = Mix(32 * 2 * b + 0)
    for k, P in enumerate((P1 + P1, P2 + P2)):
        for i, c in enumerate(P[:8]):
            t = (k * 8 + i) * 4 * b; arp(m, c, t, b, .36)
            if k or i >= 4: pad(m, c, t, 4 * b, .34)
    play(m, TH, piano, b, 0, .62, .15, .5); play(m, TH, cello, b, 16 * b, .5, .25, .5, -12); play(m, TH2, piano, b, 32 * b, .7, .15, .5, 0); play(m, TH2, strings, b, 32 * b, .38, .3, .6); play(m, TH, choir, b, 48 * b, .5, -.2, .7); play(m, TH, piano, b, 48 * b, .5, .15, .5, 12); return m.out(3.)
@track
def town():
    b = 60 / 58; m = Mix(56 * b); P = ['Dm9', 'BbM7', 'FM7', 'C', 'Dm9', 'Gm7', 'BbM7', 'A7', 'Dm9', 'C', 'BbM7', 'FM7', 'Gm7', 'A7']
    for i, c in enumerate(P): t = i * 4 * b; pad(m, c, t, 4 * b, .26); r, q = ch(c, 2); m.add(piano(r, 3 * b, .4), t, -.1, .5); [m.add(piano(r + 12 + x, 2 * b, .28), t + (1 + j * .5) * b, .1, .5) for j, x in enumerate(q)]
    play(m, "A4:1 .:3 F5:1 E5:1 C5:2 .:4 A4:.5 C5:.5 D5:3 .:4 D5:1 Bb4:1 A4:2 .:4 G4:1 E5:3 .:4 A5:1 G5:1 E5:2 .:4 F5:.5 E5:.5 C5:3 .:4 D5:2 C#5:2", piano, b, 0, .5, .3, .6); return m.out(3.4, 3600)
@track
def home():
    b = 60 / 76; m = Mix(48 * b); P = ['F', 'C', 'Dm', 'Bb', 'F', 'C', 'Bb', 'C', 'Dm', 'Am', 'Bb', 'F']
    for i, c in enumerate(P): arp(m, c, i * 4 * b, b, .3); pad(m, c, i * 4 * b, 4 * b, .16)
    play(m, "C5:1 F5:1 A5:2 G5:1.5 F5:.5 E5:2 D5:1 F5:1 A5:1 F5:1 G5:4 C5:1 F5:1 A5:2 G5:1.5 A5:.5 C6:2 Bb5:1 A5:1 G5:1 F5:1 G5:4 A5:2 D6:2 C6:3 A5:1 Bb5:1 A5:1 G5:1 F5:1 F5:4", bell, b, 0, .42, .25, .6); return m.out(2.2)
@track
def school():
    b = 60 / 84; m = Mix(48 * b); P = ['Am', 'F', 'Dm', 'E', 'Am', 'G', 'F', 'E', 'Am', 'Dm', 'F', 'E']
    for i, c in enumerate(P):
        t = i * 4 * b; r, q = ch(c, 3); [m.add(pluck(r + x, .5, .4, .985), t + j * b, p, .4) for j, (x, p) in enumerate(((0, -.3), (q[1], .1), (q[2], .3), (q[1], .1)))]; pad(m, c, t, 4 * b, .14)
    play(m, "E5:1.5 D5:.5 C5:1 A4:1 C5:2 .:2 D5:1.5 C5:.5 A4:1 F4:1 G#4:3 .:1 E5:1.5 D5:.5 C5:1 E5:1 D5:2 B4:2 C5:1 A4:1 F4:1 A4:1 G#4:4 A4:1 C5:1 E5:2 F5:1.5 E5:.5 D5:2 C5:1 A4:1 C5:1 D5:1 B4:4", flute, b, 0, .5, .2, .55); return m.out(2.)
WZ = "E5:2 A5:1 G#5:2 A5:1 C6:2 B5:1 A5:3 F5:2 A5:1 E5:2 A5:1 D5:2 F5:1 E5:3 C5:2 E5:1 A5:2 C6:1 B5:2 A5:1 G5:3 F5:2 D5:1 E5:2 C5:1 B4:2 G#4:1 A4:3"
WP = ['Am', 'E', 'Am', 'Am', 'Dm', 'Am', 'Bd', 'E', 'Am', 'F', 'G', 'C', 'Dm', 'Am', 'E', 'Am']
def waltz_base(m, b, f, v, reps=1):
    for i in range(16 * reps):
        r, q = ch(WP[i % 16], 2); t = i * 3 * b; m.add(f(r, 2.6 * b, v), t, -.2, .4)
        for j in (1, 2): [m.add(f(r + 12 + x, .8 * b, v * .55), t + j * b, .1, .4) for x in q]
@track
def ilmar():
    b = 60 / 92; m = Mix(48 * b * 1); waltz_base(m, b, piano, .36); play(m, WZ, cello, b, 0, .62, .15, .5, -12); play(m, WZ, bell, b, 24 * b, .07, .4, .8, 12); return m.out(2.8)
@track
def waltz():
    b = 60 / 138; m = Mix(96 * b); waltz_base(m, b, lambda p, d, v: strings(p, d, v * 2., 1., 4, .03, .2), .4, 2); waltz_base(m, b, piano, .3, 2); play(m, WZ, lambda p, d, v: strings(p, d, v, 1.5, 6, .06, .25), b, 0, .95, .2, .5); play(m, WZ, piano, b, 48 * b, .6, -.1, .4, 12); play(m, WZ, cello, b, 48 * b, .7, .3, .5, -12); play(m, WZ, lambda p, d, v: strings(p, d, v, 1.5, 6, .06, .25), b, 48 * b, .8, .2, .5); return m.out(2.8)
@track
def forest():
    m = Mix(64); [m.add(strings(p, 15.5, .5, .55, 5, 3, 3), t, a, .8) for t in (0, 16, 32, 48) for p, a in (((38, -.4), (45, .3), (53, 0)) if t % 32 == 0 else ((36, -.4), (43, .4), (51, 0)))]
    for t, s in ((3, "A5:1 G5:.5 A5:2.5"), (12, "D5:1 F5:1 E5:3"), (21, "C6:.7 A5:3"), (33, "D5:1.5 C5:.5 A4:3"), (44, "G5:1 A5:1 C6:1 A5:3"), (55, "E5:1 D5:4")): play(m, s, flute, .8, t, .42, R.uniform(-.5, .5), .9)
    [m.add(bell(R.choice([74, 77, 81, 86]), 2, .16), t, R.uniform(-.7, .7), .9) for t in np.arange(2, 62, 5.3)]; return m.out(4., 3000)
@track
def camp():
    b = 60 / 88; m = Mix(64 * b); P = ['Em', 'D', 'Em', 'Em', 'G', 'A', 'Em', 'Em'] * 2
    for i, c in enumerate(P):
        t = i * 4 * b; r, q = ch(c, 3); [m.add(pluck(r + x, 1.2, .5 if j == 0 else .34, .995, .6), t + j * .5 * b + R.uniform(0, .012), -.25, .3) for j, x in enumerate((-12, q[2] - 12, 0, q[1], q[2], q[1], 0, q[2] - 12))]
        [m.add(drum(74, v, .5, .3), t + q2 * b, 0, .3) for q2, v in ((0, .5), (1.5, .25), (2, .38), (3.5, .22))]
        if i >= 8: pad(m, c, t, 4 * b, .2)
    L = "B4:1.5 E5:.5 F#5:1 G5:1 F#5:1.5 D5:.5 A4:2 B4:1 E5:1 G5:1 F#5:1 E5:4 G5:1.5 A5:.5 B5:2 A5:1.5 F#5:.5 C#5:2 E5:1 D5:1 B4:1 D5:1 E5:4"; play(m, L, flute, b, 0, .5, .3, .5); play(m, L, cello, b, 32 * b, .6, .3, .4, -12); play(m, L, flute, b, 32 * b, .4, .1, .5); return m.out(1.7)
@track
def manor():
    b = 60 / 70; m = Mix(48 * b); P = ['Cm', 'G', 'Ab', 'Eb', 'Fm', 'Cm', 'Dd', 'G', 'Cm', 'Bb', 'Ab', 'G']
    hp = lambda p, d, v: pluck(p, d, v, .991, 1.) + .4 * pluck(p + 12, d, v, .985, 1.)
    for i, c in enumerate(P):
        t = i * 4 * b; r, q = ch(c, 3); [m.add(hp(r + x, .6, .3), t + j * .5 * b, .25, .5) for j, x in enumerate((0, q[1], q[2], 12, q[2] + 12 if j else 12, 12, q[2], q[1]))] if False else None
        for j, x in enumerate((0, q[1], q[2], 12, q[1] + 12, 12, q[2], q[1])): m.add(hp(r + x, .6, .28), t + j * .5 * b, .25, .5)
        pad(m, c, t, 4 * b, .3); m.add(choir(r + 12, 4 * b, .3), t, 0, .8)
    play(m, "G5:2 Eb5:1 D5:1 D5:3 G4:1 C5:2 Eb5:1 Ab5:1 G5:4 F5:2 Ab5:1 C6:1 Eb5:3 D5:1 F5:1 Ab5:1 D5:1 C5:1 B4:4 Eb5:2 G5:2 F5:2 D5:2 Eb5:1 D5:1 C5:2 B4:4", strings, b, 0, .8, -.2, .6); return m.out(4.)
@track
def tension():
    m = Mix(40); [m.add(strings(p, 9.6, .55, .7, 5, 2, 2), t, a, .7) for t, Q in ((0, (38, 39, 45)), (10, (36, 42, 43)), (20, (38, 44, 45)), (30, (37, 38, 44))) for p, a in zip(Q, (-.4, .4, 0))]
    [m.add(drum(48, .6 if i % 2 == 0 else .35, .8, .1), i // 2 * 1.25 + (i % 2) * .28, 0, .4) for i in range(64)]; [m.add(strings(p, 4, .3, 1.7, 3, 2.5, 1), t, a, .9) for t, p, a in ((4, 86, .5), (13, 87, -.5), (24, 81, .4), (33, 92, -.3))]; return m.out(3.)
def war(m, b, bars, P, v=1., ph=False):
    for i in range(bars):
        c = P[i % len(P)]; r, q = ch(c, 3); t = i * 4 * b
        for j in range(16): m.add(strings(r + (0, 0, q[1], 0, 0, q[2], 0, q[1])[j % 8] - 12 * (j % 4 == 0), .16, (.95 if j % 4 == 0 else .6) * v, 1.35, 3, .012, .09), t + j * b / 4, -.3, .25)
        [m.add(drum(f, a, .7, .4), t + k * b, p, .35) for k, f, a, p in ((0, 55, .95, 0), (.75, 80, .4, .3), (1.5, 62, .7, -.2), (2, 55, .8, 0), (2.75, 80, .4, .3), (3, 95, .5, .4), (3.5, 95, .55, -.4))]; [m.add(tick(.12), t + k * b / 2, .4, .2) for k in range(8)]; m.add(strings(r - 12, 4 * b, .9 * v, 1.2, 4, .05, .2), t, .2, .3)
@track
def battle(): b = 60 / 132; m = Mix(64 * b); war(m, b, 16, ['Dm', 'Dm', 'Bb', 'A', 'Dm', 'F', 'Gm', 'A']); play(m, TH, lambda p, d, v: strings(p, d, v, 1.6, 6, .04, .2), b, 32 * b, 1.0, .25, .45, 0); play(m, "D5:.5 .:3.5 F5:.5 .:3.5 D5:.5 .:3.5 C#5:.5 E5:.5 .:3", lambda p, d, v: strings(p, d, v, 1.7, 5, .01, .1), b, 0, 1., .3, .4); return m.out(1.8, 5000, .11)
@track
def boss():
    b = 60 / 120; m = Mix(64 * b); P = ['Dm', 'Eb', 'Dm', 'A', 'Bb', 'Gm', 'Eb', 'A']; war(m, b, 16, P, 1.1)
    for i in range(16): r, q = ch(P[i % 8], 4); [m.add(choir(r + x, 4 * b, .85), i * 4 * b, p, .7) for x, p in zip(q, (-.4, 0, .4))]
    play(m, "D5:3 Eb5:1 G5:4 F5:3 E5:1 C#5:4 D5:2 F5:2 Bb5:4 G5:3 Eb5:1 E5:4", lambda p, d, v: strings(p, d, v, 1.7, 6, .05, .2), b, 32 * b, 1.2, .2, .5, 0); return m.out(2.6, 4600, .11)
@track
def sanctum():
    m = Mix(60); [m.add(choir(p, 14.5, .6), t, a, .9) for t, Q in ((0, (50, 57, 62)), (15, (48, 55, 63)), (30, (46, 53, 62)), (45, (45, 57, 61))) for p, a in zip(Q, (-.5, .1, .5))]
    for k, t in enumerate(np.arange(1, 58, 2.4)): m.add(bell([86, 81, 89, 84, 93, 88, 81, 86][k % 8], 3, .3, 1.4), t, np.sin(k * 1.9) * .7, 1.)
    play(m, "A5:4 .:2 D6:2 .:6 F5:4 E5:4", lambda p, d, v: bell(p, d, v), .75, 30, .4, 0, 1.); m.add(strings(26, 58, .8, .6, 4, 4, 3), 0, 0, .3); return m.out(5., 5200)
@track
def ending():
    b = 60 / 64; m = Mix(64 * b); P = ['D', 'A', 'G', 'A', 'D', 'F#m', 'G', 'A', 'Bm', 'G', 'D', 'A', 'G', 'Gm', 'D', 'D']; A = "A4:3 D5:1 E5:2 F#5:2 E5:3 C#5:1 A4:4 G4:2 A4:1 B4:1 B4:3 D5:1 C#5:4 A4:4"; B = "D5:3 F#5:1 B5:3 A5:1 G5:2 F#5:1 G5:1 A5:4 B5:2 A5:2 F#5:4 E5:4 .:4"
    for i, c in enumerate(P): t = i * 4 * b; arp(m, c, t, b, .36); pad(m, c, t, 4 * b, .22 + .02 * i)
    play(m, A, piano, b, 0, .62, .15, .5); play(m, "D5:3 F#5:1 B5:3 A5:1 G5:2 D5:2 A5:4 G5:2 B5:2 Bb5:2 G5:2 F#5:4 D5:4", strings, b, 32 * b, .85, .2, .6); play(m, "D5:3 F#5:1 B5:3 A5:1 G5:2 D5:2 A5:4 G5:2 B5:2 Bb5:2 G5:2 F#5:4 D5:4", piano, b, 32 * b, .6, 0, .5); return m.out(3.4)
if __name__ == '__main__':
    os.makedirs(OUT, exist_ok=True)
    for k in sys.argv[1:] or T: y = T[k](); sf.write(OUT + k + '.ogg', y.astype(np.float32), SR, format='OGG', subtype='VORBIS', compression_level=.62); print(k, round(len(y) / SR, 1), 'с', 'пик', round(float(abs(y).max()), 2))
