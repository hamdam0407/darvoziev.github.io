"""Инструменты: рояль, струнные, виолончель, хор, щипковые, колокольчики, барабаны, реверберация."""
import numpy as np
from scipy.signal import butter, sosfilt, fftconvolve
SR = 32000; R = np.random.default_rng(11); _c = {}
def hz(m): return 440 * 2 ** ((m - 69) / 12)
def filt(x, f, kind='low', n=2): return sosfilt(butter(n, f, kind, fs=SR, output='sos'), x)
def env(n, a, r, s=1.): t = np.arange(n) / SR; e = np.minimum(1, t / max(a, 1e-4)); q = int(r * SR); q = min(q, n); e[n - q:] *= np.linspace(1, 0, q) ** 1.5; return e * s
def piano(m, d, v=.7):
    k = ('p', m, round(d, 2), round(v, 1))
    if k in _c: return _c[k]
    n = int(SR * (d + 1.6)); t = np.arange(n) / SR; f = hz(m); B = 4e-4 * 2 ** ((m - 60) / 14); x = np.zeros(n)
    for h in range(1, 19):
        fh = f * h * np.sqrt(1 + B * h * h)
        if fh > SR * .45: break
        a = h ** -1.15 * np.exp(-h * (1.15 - v) * .42) * abs(np.sin(np.pi * h / 8.1)); dec = .32 + .19 * h ** .85 * (f / 262) ** .55
        for dt in (-.35, .4): x += a * np.sin(2 * np.pi * (fh + dt * .5) * t + R.random() * 6) * np.exp(-t * dec * (1 + .25 * dt)) * .5
    x += filt(R.normal(size=n), 900) * np.exp(-t * 70) * .16 * v; r = np.ones(n); i = int(d * SR); r[i:] = np.exp(-(t[i:] - d) * 5.); x *= r * np.minimum(1, t / .0025) * v; _c[k] = x * .55; return _c[k]
def strings(m, d, v=.5, bright=1., nv=5, att=.35, rel=.7):
    n = int(SR * (d + rel)); t = np.arange(n) / SR; f = hz(m); x = np.zeros(n)
    for i in range(nv):
        vib = 1 + .0032 * np.sin(2 * np.pi * (5 + R.uniform(-.5, .5)) * t + R.random() * 6) * np.minimum(1, t / .7); ph = np.cumsum(f * 2 ** (R.normal(0, 4.5) / 1200) * vib) / SR + R.random()
        for h in range(1, min(14, int(SR * .42 / f)) + 1): x += np.sin(2 * np.pi * h * ph) / h ** (1.25 / bright)
    x = filt(x, min(SR * .45, 1300 * bright + f * 2.2)); return x * env(n, att, rel) * v * .075
def cello(m, d, v=.6): x = strings(m, d, v * 2.1, 1.05, 2, .12, .3); return x + .35 * filt(x, [220, 520], 'band') + .15 * filt(x, [1100, 1900], 'band')
def flute(m, d, v=.4): n = int(SR * (d + .25)); t = np.arange(n) / SR; f = hz(m); ph = 2 * np.pi * np.cumsum(f * (1 + .005 * np.sin(2 * np.pi * 4.8 * t) * np.minimum(1, t / .5))) / SR; b = filt(R.normal(size=n), [f * .95, min(f * 2.2, SR * .45)], 'band') * .12; return (np.sin(ph) + .22 * np.sin(2 * ph) + .07 * np.sin(3 * ph) + b) * env(n, .09, .25) * v * .26
def choir(m, d, v=.5):
    x = strings(m, d, 2.2 * v, 1.2, 5, .8, 1.2); y = np.zeros_like(x)
    for f, b, g in ((650, 120, 1.), (1080, 160, .6), (2650, 260, .22)): y += g * filt(x, [f - b, f + b], 'band')
    return y * 1.5
def pluck(m, d, v=.6, damp=.994, tone=.5):
    n = int(SR * (d + .8)); N = max(2, int(SR / hz(m))); buf = filt(R.uniform(-1, 1, N * 3), 2500 + 5000 * tone)[N * 2:]; out = np.zeros(n); out[:N] = buf
    from scipy.signal import lfilter
    e = np.zeros(n); e[:N] = buf; a = np.zeros(N + 2); a[0] = 1; a[N] = -damp * .5; a[N + 1] = -damp * .5; y = lfilter([1], a, e); y *= env(n, .001, .6); return y * v * .5
def bell(m, d, v=.5, br=1.): n = int(SR * (d + 2)); t = np.arange(n) / SR; f = hz(m); return sum(a * np.sin(2 * np.pi * f * r * t) * np.exp(-t * q) for r, a, q in ((1, 1, 1.5), (2.01, .35 * br, 2.6), (3.98, .28 * br, 4), (6.7, .12 * br, 7))) * np.minimum(1, t / .002) * v * .3
def drum(f0=62, v=.8, l=.7, nz=.25): n = int(SR * l); t = np.arange(n) / SR; ph = np.cumsum(f0 * (1 + 1.7 * np.exp(-t * 32))) / SR; return (np.sin(2 * np.pi * ph) * np.exp(-t * 6.5) + nz * filt(R.normal(size=n), 700) * np.exp(-t * 26)) * v
def tick(v=.3, f=5200): n = int(SR * .09); t = np.arange(n) / SR; return filt(R.normal(size=n), f, 'high') * np.exp(-t * 60) * v
_ir = {}
def ir(t=2.2, lp=4200, pre=.018):
    k = (t, lp)
    if k not in _ir: n = int(SR * t); e = np.exp(-np.linspace(0, 6.9, n)); _ir[k] = [np.concatenate([np.zeros(int(pre * SR * q)), filt(np.random.default_rng(s).normal(size=n) * e, lp)]) / np.sqrt((e ** 2).sum()) for s, q in ((1, 1), (2, 1.3))]
    return _ir[k]
class Mix:
    """Дорожка из тактов; хвост заворачивается в начало — получается бесшовная петля."""
    def __init__(s, sec): s.n = int(sec * SR); s.d = np.zeros((2, s.n + SR * 8)); s.w = np.zeros((2, s.n + SR * 8))
    def add(s, x, t, pan=0., wet=.35):
        i = int(t * SR); j = min(len(x), s.d.shape[1] - i)
        if j <= 0: return
        for c, g in ((0, np.cos((pan + 1) * np.pi / 4)), (1, np.sin((pan + 1) * np.pi / 4))): s.d[c, i:i + j] += x[:j] * g * 1.2; s.w[c, i:i + j] += x[:j] * g * wet * 1.2
    def out(s, rt=2.4, lp=4200, rms=.09, loop=True):
        h = ir(rt, lp); L = s.d.shape[1]; y = np.stack([s.d[c] + fftconvolve(s.w[c], h[c])[:L] for c in (0, 1)])
        if loop: k = L - s.n; z = y[:, :s.n].copy(); z[:, :k] += y[:, s.n:][:, :min(k, s.n)]; y = z
        y -= y.mean(1, keepdims=True); y *= rms / np.sqrt((y ** 2).mean()); return np.tanh(y * 1.15).T * .9
