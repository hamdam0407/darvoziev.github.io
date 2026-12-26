"""Процедурные бесшовные текстуры: python3 tools/textures/make.py"""
import numpy as np, os
from PIL import Image, ImageDraw, ImageFilter
from scipy.ndimage import gaussian_filter, map_coordinates
O = os.path.join(os.path.dirname(__file__), '../../game/art/textures/'); R = np.random.default_rng(11); N = 512
def hx(h): return np.array([int(h[i:i + 2], 16) for i in (1, 3, 5)]) / 255.
def fft(beta=1.8, n=N, ax=1., ay=1., seed=None):
    r = np.random.default_rng(seed) if seed is not None else R; f = np.fft.fftfreq(n) * n; X, Y = np.meshgrid(f * ax, f * ay); k = np.hypot(X, Y); k[0, 0] = 1
    a = np.real(np.fft.ifft2(np.fft.fft2(r.normal(size=(n, n))) * k ** -beta)); a -= a.mean(); a /= a.std(); return np.clip(a / 5 + .5, 0, 1)
def ss(x, a, b): t = np.clip((x - a) / (b - a), 0, 1); return t * t * (3 - 2 * t)
def mix(a, b, t): return a * (1 - t[..., None]) + b * t[..., None]
def save(name, rgb, h=None, k=3., alpha=None, size=None, nsize=None):
    rgb = np.clip(rgb, 0, 1); a = rgb if alpha is None else np.dstack([rgb, np.clip(alpha, 0, 1)]); im = Image.fromarray((a * 255).astype('u1')); im = im.resize((size, size), Image.LANCZOS) if size else im; im.save(O + name + '.png')
    if h is not None:
        gx = (np.roll(h, -1, 1) - np.roll(h, 1, 1)) * k; gy = (np.roll(h, -1, 0) - np.roll(h, 1, 0)) * k; n = np.dstack([-gx, gy, np.ones_like(h) * .25]); n /= np.linalg.norm(n, axis=2, keepdims=True); im = Image.fromarray(((n * .5 + .5) * 255).astype('u1')); im = im.resize((nsize, nsize), Image.LANCZOS) if nsize else im; im.save(O + name + '_n.png')
Y, X = np.mgrid[0:N, 0:N] / N
def cells(nx, ny, off=.5, jit=0., seed=1):
    """кладка: расстояние до шва и случайное значение камня"""
    r = np.random.default_rng(seed); y = Y * ny; row = np.floor(y).astype(int); x = X * nx + (row % 2) * off; col = np.floor(x).astype(int) % nx; fx, fy = x % 1, y % 1; d = np.minimum(np.minimum(fx, 1 - fx) / nx, np.minimum(fy, 1 - fy) / ny); return d, r.random((ny, nx))[row, col], fx, fy
def voro(n, seed=2):
    r = np.random.default_rng(seed); p = r.random((n, 2)); from scipy.spatial import cKDTree; pp = np.vstack([p + [i, j] for i in (-1, 0, 1) for j in (-1, 0, 1)]); d, i = cKDTree(pp).query(np.stack([X.ravel(), Y.ravel()], 1), k=2); return (d[:, 1] - d[:, 0]).reshape(N, N), r.random(n)[i[:, 0] % n].reshape(N, N)

# --- персонажи ---
def hair():
    W = 1024; al = np.zeros((W, W)); lu = np.zeros((W, W)); z = np.zeros((W, W)) - 1; r = np.random.default_rng(4)
    for c in range(4):
        n = (170, 130, 150, 90)[c]
        for i in range(n):
            x0 = r.normal(.5, .19); x0 = np.clip(x0, .06, .94); l = r.uniform(.62, 1) if abs(x0 - .5) < .3 else r.uniform(.45, .9); t = np.linspace(0, l, int(W * l)); s = (.5 - x0) * .5; x = x0 + s * t ** 2 * r.uniform(.2, 1) + .02 * np.sin(t * r.uniform(3, 9) + r.random() * 6); px = ((c + np.clip(x, .02, .98)) / 4 * W); wd = r.uniform(1.2, 3.4) * (1 - (t / l) ** 4) + .3; g = r.uniform(.55, 1.); dz = r.random()
            for o in range(-3, 4):
                xi = np.clip(np.round(px + o).astype(int), 0, W - 1); yi = np.arange(len(t)); a = np.clip(wd / 2 + .5 - np.abs(px + o - np.round(px + o) - o + (np.round(px + o) - px)), 0, 1); a = np.clip(wd / 2 + .5 - np.abs(xi - px), 0, 1); m = (a > .1) & (dz > z[yi, xi]); al[yi[m], xi[m]] = np.maximum(al[yi[m], xi[m]], a[m]); lu[yi[m], xi[m]] = g * (1 - .25 * np.abs(xi - px)[m] / 2); z[yi[m], xi[m]] = dz
    v = np.linspace(0, 1, W)[:, None]; lu = np.where(al > 0, lu, .7); lu = lu * (.55 + .45 * ss(v, 0, .25)); im = np.repeat(lu[..., None], 3, 2); Image.fromarray((np.dstack([im, al]) * 255).astype('u1')).resize((512, 512), Image.LANCZOS).save(O + 'hair.png')
def lashes():
    im = Image.new('L', (512, 128), 0); d = ImageDraw.Draw(im); r = np.random.default_rng(3)
    for i in range(70): x = i / 70 * 512 + r.uniform(-3, 3); l = r.uniform(60, 118); d.line([(x, 127), (x + 6, 127 - l * .5), (x + 16 * np.sign(x - 200), 127 - l)], fill=255, width=3)
    d.rectangle([0, 112, 512, 128], fill=255); a = np.array(im.filter(ImageFilter.GaussianBlur(.8))) / 255.; Image.fromarray((np.dstack([np.zeros((128, 512, 3)) + .03, a]) * 255).astype('u1')).save(O + 'lashes.png')
def eye(name, col, ring=.35, glow=False):
    n = 256; y, x = (np.mgrid[0:n, 0:n] + .5) / n * 2 - 1; q = np.hypot(x, y); an = np.arctan2(y, x); ang = q * 1.6; c = hx(col); iris = .50; pup = .20 if not glow else .15; r = np.random.default_rng(2); fib = np.zeros_like(q)
    for k in range(3): f = np.interp((an + np.pi) / (2 * np.pi) * 90 * (k + 1), np.arange(90 * (k + 1) + 1), np.r_[r.random(90 * (k + 1)), .5]); fib += f / 3
    t = np.clip((ang - pup) / (iris - pup), 0, 1); ir = c * (.55 + .75 * fib[..., None]) * (1.25 - .55 * t[..., None] ** 2); ir = ir + hx('#c9a24a') * .28 * np.exp(-(t / .28) ** 2)[..., None]; ir *= (1 - .75 * ss(t, .82, 1))[..., None]; sc = np.array([.86, .82, .79]) - .22 * ss(ang, .7, 1.6)[..., None] * np.array([.6, .95, .95]) ; v = fft(1.2, n, seed=5); sc = sc - (ss(np.abs(v - .5), .012, 0) * ss(ang, .7, 1.2) * .13)[..., None] * np.array([.1, 1, 1])
    im = mix(ir, sc, ss(ang, iris - .03, iris + .03)); im = mix(np.zeros(3) + .012, im, ss(ang, pup - .025, pup + .02)); save(name, im)
hair(); lashes()
for k, c in dict(green='#6f8f55', brown='#6b4526', blue='#6f8fa8', gold='#e0a02c', amber='#c87a22', grey='#8d979c', red='#c8261c', hazel='#8a6a3a').items(): eye('eye_' + k, c, glow=k in ('gold', 'red'))
# ткани (нейтрально-серые, цвет задаёт материал)
g = fft(1.2)
def cloth(name, h, lo=.6, hi=1., k=2., extra=0): v = lo + (hi - lo) * h + (fft(1.6) - .5) * .18 + extra; save(name, np.repeat(np.clip(v, 0, 1)[..., None], 3, 2), h, k, size=256, nsize=256)
u, v = X * 16, Y * 22; kn = np.abs(np.sin(np.pi * (v + .45 * np.abs((u % 1) * 2 - 1)))) * (.35 + .65 * np.sin(np.pi * (u % 1)) ** .6); cloth('knit', gaussian_filter(kn, 1.2, mode='wrap'), .5, 1., 1.6)
tw = .5 + .5 * np.sin(2 * np.pi * (X * 64 + Y * 64)); cloth('denim', tw * .7 + .3 * fft(.6), .55, 1., .5)
cloth('wool', fft(.9), .55, 1., 1.1); cloth('leather', gaussian_filter(1 - ss(voro(900)[0], 0, .02), 1, mode='wrap') * -.6 + .8 + .2 * g, .7, 1., .9); cloth('silk', fft(2.2, ax=.25), .75, 1., .35)
pl = np.zeros((N, N, 3)) + hx('#7a231e'); a, b = (np.floor(X * 8) % 2 == 0), (np.floor(Y * 8) % 2 == 0); pl = mix(pl, np.zeros(3) + .06, (a * .5 + b * .5)); ln = ((X * 4 % 1) < .04) | ((Y * 4 % 1) < .04); pl[ln] = pl[ln] * .5 + np.array([.75, .62, .3]) * .5; save('plaid', pl * (.75 + .25 * tw[..., None]) * (.85 + .3 * fft(1.)[..., None]), tw * .6 + .4 * fft(.8), .8, size=256, nsize=256)
# --- окружение ---
f1, f2, f3 = fft(2.), fft(1.4), fft(.9)
def env(name, c, h, k=3., **kw): save(name, c, h, k, **kw)
as_ = mix(hx('#2b2d30'), hx('#4a4c4e'), f3); cr = ss(voro(14)[0], .012, .0) * ss(f1, .5, .6); env('asphalt', as_ * (.8 + .4 * f1[..., None]) * (1 - .6 * cr[..., None]), f3 * .5 - cr * .8, 2.)
d, rn, fx, fy = cells(8, 10, .5, seed=3); e = ss(d + (f2 - .5) * .008, .002, .014); st = mix(hx('#55585b'), hx('#7a7872'), rn) * (.75 + .5 * f2[..., None]); env('cobble', mix(hx('#24261f'), st, e), e * 1.2 + f2 * .3, 3.)
d, rn, fx, fy = cells(6, 14, .5, seed=5); e = ss(d + (f2 - .5) * .004, .001, .006); env('brick', mix(hx('#7d7870') * .8, mix(hx('#5e2c22'), hx('#87483a'), rn) * (.7 + .6 * f2[..., None]), e), e + f2 * .3, 2.4)
env('plaster', mix(hx('#b9b2a2'), hx('#d6cfbf'), f1) * (.9 + .2 * f2[..., None]) * (1 - .25 * ss(f1, .62, .75)[..., None]), f2, 1.2)
def planks(nx, c0, c1, seed, along='y', gap=.004):
    r = np.random.default_rng(seed); U, L = (X, Y) if along == 'y' else (Y, X); i = np.floor(U * nx).astype(int); fu = U * nx % 1; rv = r.random(nx)[i]; ofs = r.random(nx)[i]; gr = fft(1.5, ax=1., ay=.12) if along == 'x' else fft(1.5, ax=.12, ay=1.); gr = map_coordinates(gr, [(Y * N + (ofs * N if along == 'y' else 0)) % N, (X * N + (ofs * N if along == 'x' else 0)) % N], order=1, mode='wrap'); d = np.minimum(fu, 1 - fu) / nx; e = ss(d, .0, gap); rings = .5 + .5 * np.sin(gr * 60); return mix(hx(c0), hx(c1), np.clip(rv * .6 + gr * .7 - .15, 0, 1)) * (.82 + .18 * rings[..., None]) * (.25 + .75 * e[..., None]), e + .25 * rings * gr
c, h = planks(8, '#4a3626', '#7a5c40', 1); env('planks', c, h, 2.); c, h = planks(6, '#39424a', '#66727a', 2, 'x', .008); env('siding', c, h, 2.6); c, h = planks(10, '#3a2214', '#6e4528', 3); env('parquet', c, h, 1.2)
c, h = planks(5, '#241a14', '#46342a', 6); env('logs', c * (.6 + .5 * np.sin(np.pi * (X * 5 % 1))[..., None]), np.sin(np.pi * (X * 5 % 1)) * 1.4 + h * .3, 3.)
d, rn, fx, fy = cells(9, 9, .5, seed=8); env('roof', mix(hx('#23262b'), hx('#3e4249'), rn) * (.7 + .5 * f2[..., None]) * (.45 + .55 * ss(fy, 0, .25))[..., None] * (.6 + .4 * ss(np.minimum(fx, 1 - fx), 0, .05))[..., None], fy * .9 + ss(np.minimum(fx, 1 - fx), 0, .05) * .3 + f2 * .2, 2.4)
gr = mix(hx('#2b3a1f'), hx('#5b6a35'), f3) * (.65 + .7 * f1[..., None]); env('grass', mix(gr, hx('#4b3d28'), ss(f2, .58, .74) * .7), f3 + f2 * .4, 2.4)
im = Image.new('RGB', (N, N)); base = mix(hx('#2a2016'), hx('#4c3a26'), f2) * (.7 + .5 * f3[..., None]); im = Image.fromarray((np.clip(base, 0, 1) * 255).astype('u1')); dr = ImageDraw.Draw(im); hh = Image.new('L', (N, N), 90); dh = ImageDraw.Draw(hh); r = np.random.default_rng(6)
for i in range(2600):
    x, y, a, l = r.random() * N, r.random() * N, r.random() * 6.28, r.uniform(6, 20); cc = [(96, 66, 36), (70, 46, 26), (120, 88, 48), (52, 62, 30)][r.integers(4)]; cc = tuple(int(q * r.uniform(.6, 1.1)) for q in cc)
    for ox in (-N, 0, N):
        for oy in (-N, 0, N):
            if -20 < x + ox < N + 20 and -20 < y + oy < N + 20: p = [(x + ox, y + oy), (x + ox + np.cos(a) * l, y + oy + np.sin(a) * l)]; dr.line(p, fill=cc, width=1 + (i % 3 == 0)); dh.line(p, fill=int(r.uniform(120, 250)), width=1 + (i % 3 == 0))
env('forest', np.array(im) / 255., np.array(hh) / 255., 1.6)
ds, rs = voro(40, 9); env('dirt', mix(hx('#3b2f22'), hx('#5d4b36'), f2) * (.75 + .5 * f3[..., None]), f2 + .4 * f3, 2.)
rk = np.abs(fft(1.7) - .5) * 2; rk2 = np.abs(fft(1.9) - .5) * 2; env('rock', mix(hx('#3f4346'), hx('#75746e'), 1 - rk) * (.7 + .5 * f2[..., None]) * (.6 + .4 * ss(rk2, 0, .08))[..., None], (1 - rk) * .8 + ss(rk2, 0, .1) * .6 + f3 * .2, 4.)
env('snow', mix(hx('#c4d0de'), hx('#eef3f8'), f1) * (.95 + .08 * f3[..., None]), f1 + .15 * f3, 1.5)
bk = fft(1.3, ax=.2, ay=1.); bk = np.abs(bk - .5) * 2; env('bark', mix(hx('#1f1812'), hx('#5b4a3a'), ss(bk, .02, .4)) * (.75 + .5 * f2[..., None]), ss(bk, 0, .35), 4., size=256, nsize=256)
bb = mix(hx('#c9c4b8'), hx('#e8e4da'), f2); sp = ss(fft(1.6, ax=1.6, ay=.3), .66, .72); env('birch', mix(bb, hx('#1d1a18'), sp), 1 - sp, 1., size=256, nsize=256)
dm = (np.abs((X * 6 + Y * 6) % 1 - .5) + np.abs((X * 6 - Y * 6) % 1 - .5)); wp = mix(hx('#3d2b33'), hx('#57404a'), ss(dm, .45, .5)); fl = ss(np.hypot((X * 6 % 1) - .5, (Y * 6 % 1) - .5), .16, .12); env('wallpaper', mix(wp, hx('#8a7460'), fl * .8) * (.9 + .2 * f2[..., None]), fl * .3 + f3 * .1, .8)
wp = mix(hx('#7f8f86'), hx('#93a297'), (np.floor(X * 12) % 2)); env('wallpaper2', wp * (.9 + .2 * f1[..., None]), f3 * .1, .6)
rg = np.hypot((X * 2 % 1) - .5, (Y * 2 % 1) - .5); cp = mix(hx('#4a0f16'), hx('#701e22'), ss(np.sin(rg * 40), -.2, .2)); cp = mix(cp, hx('#a88748'), ss(np.abs(rg - .36), .02, .012)); env('carpet', cp * (.75 + .4 * f3[..., None]), f3, 1.6)
d, rn, fx, fy = cells(4, 4, 0, seed=4); mb = mix(hx('#17191d'), hx('#d8d5cc') * .8, ((np.floor(X * 4) + np.floor(Y * 4)) % 2)); ve = ss(np.abs(fft(1.9) - .5), .012, .0); env('marble', (mb + ve[..., None] * .12) * (.85 + .2 * f1[..., None]), ss(d, 0, .003), .6)
d, rn, fx, fy = cells(8, 8, 0, seed=4); env('tile', mix(hx('#9ea59f'), hx('#c3c9c0'), rn) * (.85 + .2 * f1[..., None]) * (.5 + .5 * ss(d, 0, .004))[..., None], ss(d, 0, .005), 1.)
ds, rs = voro(26, 12); e = ss(ds, .004, .03); env('stonewall', mix(hx('#1c1e1c'), mix(hx('#4b4e50'), hx('#6d6c66'), rs) * (.65 + .7 * f2[..., None]), e), e * 1.4 + f2 * .4, 3.5)
env('metal', np.repeat((.75 + .25 * fft(1.2, ax=.1))[..., None], 3, 2), fft(1.2, ax=.1), .3, size=256, nsize=256)
bks = np.zeros((N, N, 3)); r = np.random.default_rng(8); hb = np.zeros((N, N))
for row in range(4):
    x = 0; y0 = row * 128
    while x < N: w = int(r.integers(9, 26)); h = int(r.integers(82, 116)); c = np.array([hx(q) for q in ('#5a1f1c', '#20352c', '#26304a', '#6b4d2a', '#3b2a20', '#8a7a58', '#40233c')][r.integers(7)]) * r.uniform(.6, 1.2); xs = slice(x, min(N, x + w)); prof = np.sin(np.linspace(.35, 2.8, w))[:min(N, x + w) - x]; bks[y0 + 124 - h:y0 + 124, xs] = c * prof[None, :, None]; bks[y0 + 124 - h + 10:y0 + 124 - h + 13, xs] = hx('#b59a55') * prof[None, :, None]; hb[y0 + 124 - h:y0 + 124, xs] = prof; x += w
    bks[y0 + 124:y0 + 128] = hx('#3a2718'); hb[y0 + 124:y0 + 128] = 1.4
save('books', bks, hb, 1.5)
# растительность с прозрачностью
def fir():
    S = 1024; im = Image.new('RGBA', (S, S), (30, 44, 28, 0)); d = ImageDraw.Draw(im); r = np.random.default_rng(5)
    def needles(x0, y0, x1, y1, l0):
        L = np.hypot(x1 - x0, y1 - y0); a = np.arctan2(y1 - y0, x1 - x0); d.line([(x0, y0), (x1, y1)], fill=(58, 42, 28, 255), width=5)
        for t in np.linspace(.02, 1, int(L / 3.2)):
            for s in (-1, 1): aa = a + s * r.uniform(.5, 1.0); l = l0 * (1.05 - .55 * t) * r.uniform(.7, 1.1); px, py = x0 + (x1 - x0) * t, y0 + (y1 - y0) * t; g = r.uniform(.55, 1.25); d.line([(px, py), (px + np.cos(aa) * l, py + np.sin(aa) * l)], fill=(int(38 * g), int(62 * g), int(38 * g), 255), width=4)
    for s in (-1, 1):
        for t in np.linspace(.08, .9, 13): L = 430 * (1 - t) ** .75 + 60; needles(512, 1000 - 950 * t, 512 + s * L, 1000 - 950 * t - L * .55, 36)
    needles(512, 1010, 512, 20, 40); im = im.resize((512, 512), Image.LANCZOS); a = np.array(im).astype(float); a[..., :3] = np.where(a[..., 3:] > 20, a[..., :3], [34, 52, 32]); Image.fromarray(a.astype('u1')).save(O + 'fir.png')
def leaves(name, cols, n=520, sz=(20, 40), fern=False):
    S = 1024; im = Image.new('RGBA', (S, S), tuple(cols[0]) + (0,)); d = ImageDraw.Draw(im); r = np.random.default_rng(9)
    if fern:
        for a in np.linspace(-1.25, 1.25, 9):
            L = 900 * np.cos(a * .55); pts = [(512 + np.sin(a) * L * t * .62, 1010 - np.cos(a * (.5 + t * .6)) * L * t) for t in np.linspace(0, 1, 40)]; d.line(pts, fill=(50, 58, 30, 255), width=5)
            for i in range(3, 39):
                (x, y), (x2, y2) = pts[i - 1], pts[i]; an = np.arctan2(y2 - y, x2 - x); l = 95 * np.sin(np.pi * (i / 40) ** .6) + 8
                for s in (-1, 1): aa = an + s * 1.15; c = cols[r.integers(len(cols))]; tip = (x + np.cos(aa) * l, y + np.sin(aa) * l); n_ = (-np.sin(aa) * 9, np.cos(aa) * 9); m = (x + np.cos(aa) * l * .4, y + np.sin(aa) * l * .4); d.polygon([(x, y), (m[0] + n_[0], m[1] + n_[1]), tip, (m[0] - n_[0], m[1] - n_[1])], fill=tuple(int(q * r.uniform(.7, 1.15)) for q in c) + (255,))
    else:
        for i in range(26): a = r.uniform(-2.8, -.35); L = r.uniform(250, 520); d.line([(512, 900), (512 + np.cos(a) * L, 900 + np.sin(a) * L)], fill=(52, 40, 30, 255), width=5)
        for i in range(n):
            a, q = r.random() * 6.28, r.random() ** .5 * 430; x, y = 512 + np.cos(a) * q, 500 + np.sin(a) * q; aa = r.random() * 6.28; l = r.uniform(*sz); c = cols[r.integers(len(cols))]; t = (x + np.cos(aa) * l, y + np.sin(aa) * l); b = (x - np.cos(aa) * l, y - np.sin(aa) * l); n_ = (-np.sin(aa) * l * .5, np.cos(aa) * l * .5); d.polygon([b, (x + n_[0], y + n_[1]), t, (x - n_[0], y - n_[1])], fill=tuple(int(np.clip(q2 * r.uniform(.6, 1.2), 0, 255)) for q2 in c) + (255,))
    im = im.resize((512, 512), Image.LANCZOS); a = np.array(im).astype(float); a[..., :3] = np.where(a[..., 3:] > 20, a[..., :3], cols[0]); Image.fromarray(a.astype('u1')).save(O + name + '.png')
def tuft():
    S = 512; im = Image.new('RGBA', (S, S), (60, 72, 38, 0)); d = ImageDraw.Draw(im); r = np.random.default_rng(10)
    for i in range(90): x = r.uniform(60, 450); h = r.uniform(180, 480) * (1 - abs(x - 256) / 420); b = r.uniform(-90, 90); g = r.uniform(.55, 1.2); c = [(74, 88, 44), (92, 92, 52), (60, 78, 40)][r.integers(3)]; m = (x + b * .35, 512 - h * .55); d.polygon([(x - 5, 512), (m[0] - 4, m[1]), (x + b, 512 - h), (m[0] + 4, m[1]), (x + 5, 512)], fill=tuple(int(q * g) for q in c) + (255,))
    im = im.resize((256, 256), Image.LANCZOS); a = np.array(im).astype(float); a[..., :3] = np.where(a[..., 3:] > 20, a[..., :3], (66, 80, 42)); Image.fromarray(a.astype('u1')).save(O + 'tuft.png')
fir(); leaves('leaves', [(86, 78, 36), (110, 82, 34), (62, 72, 34), (128, 74, 30)]); leaves('ivy', [(38, 56, 30), (48, 66, 36), (30, 44, 26)], 900, (18, 30)); leaves('fern', [(56, 78, 36), (68, 86, 42), (48, 66, 32)], fern=True); tuft()
# эффекты
n = 128; y, x = (np.mgrid[0:n, 0:n] + .5) / n * 2 - 1; q = np.hypot(x, y); o1 = np.ones((n, n, 3))
save('glow', o1, alpha=np.clip(1 - q, 0, 1) ** 2.2); sk = fft(1.8, 256, seed=3); y2, x2 = (np.mgrid[0:256, 0:256] + .5) / 128 - 1; save('smoke', np.ones((256, 256, 3)), alpha=ss(1 - np.hypot(x2, y2), 0, .75) * ss(sk, .35, .75)); save('drop', o1, alpha=np.exp(-(x / .12) ** 2) * ss(1 - np.abs(y), 0, .6)); save('flake', o1, alpha=ss(1 - q, .1, .7))
save('noise', np.dstack([fft(1.8), fft(1.3), fft(.9)])); save('water', np.zeros((N, N, 3)) + .5, fft(1.6) * .7 + fft(1.1) * .3, 2.2, size=4); os.remove(O + 'water.png')
print(len(os.listdir(O)), 'текстур')
