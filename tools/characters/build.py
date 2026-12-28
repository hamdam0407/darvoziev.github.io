"""Сборка персонажей: python3 tools/characters/build.py [имя ...]
Результат: game/art/characters/<имя>.glb и текстуры кожи."""
import sys, os; sys.path.insert(0, os.path.dirname(__file__))
import numpy as np, mh, glb
from scipy.spatial import cKDTree
from scipy.ndimage import gaussian_filter, distance_transform_edt, zoom
from PIL import Image
from cast import CAST
OUT = os.path.join(os.path.dirname(__file__), '../../game/art/characters'); os.makedirs(OUT, exist_ok=True)
CACHE = os.environ.get('CHAR_CACHE', '/tmp/charcache'); os.makedirs(CACHE, exist_ok=True)
VB, VT, G = mh.base(); ORDER, PAR, _, WT = mh.rig(); B = {b: i for i, b in enumerate(ORDER)}
Q, T = G['body']; DOM = WT[Q].mean(1).argmax(1)
LIPS = set(mh.uvmask('lips_solid')); SCALP = set(mh.uvmask('scalp_solid')); LIDS = set(mh.uvmask('eyelids_solid'))
NAMES = ORDER + ['eye_l', 'eye_r']; PARENTS = PAR + [B['head'], B['head']]
RES = 1024
def sm(x, a, b): t = np.clip((x - a) / (b - a), 0, 1); return t * t * (3 - 2 * t)
def is_b(i, *p): return ORDER[i].startswith(p)

# ---------- раскладка кожи: лицо получает большую часть текстуры ----------
def remap(uv, c):
    x, y = uv[:, 0], uv[:, 1]
    if c[0] > .64 and c[1] > .15: # голова
        return np.stack([np.interp(x, [.64, .80, .87, .96, .995], [.004, .12, .42, .72, .776]), np.interp(y, [.145, .36, .4, .57, .61, .82], [.004, .22, .30, .68, .76, .996])], 1), 0
    if c[0] > .75 and c[1] < .15: return np.stack([np.interp(x, [.755, .925], [.79, .995]), np.interp(y, [.01, .14], [.005, .12])], 1), 1 # рот
    if c[1] < .2 and c[0] > .36:
        x = np.where(x > .5605, 1.1235 - x, x) if c[0] > .5605 else x
        return np.stack([np.interp(x, [.36, .5605], [.79, .995]), np.interp(y, [.01, .2], [.13, .40])], 1), 2 # кисти
    if c[0] < .155 and .5 < c[1] < .65: return np.stack([np.interp(x, [.01, .155], [.79, .995]), np.interp(y, [.545, .635], [.41, .52])], 1), 3 # уши
    return np.stack([np.interp(x, [0, .19, .57, .76], [.785, .80, .985, .999]), np.interp(y, [0, .70, .98], [.53, .535, .995])], 1), 4
UVN = np.zeros((len(Q), 4, 2)); ISL = np.zeros(len(Q), int)
for i in range(len(Q)): UVN[i], ISL[i] = remap(VT[T[i]], VT[T[i]].mean(0))
vis = np.array([is_b(d, 'head', 'neck', 'hand', 'index', 'middle', 'ring', 'pinky', 'thumb') for d in DOM])
SKINF = np.zeros(len(Q), bool) # какие грани тела вообще сохраняем
yy = VB[Q].mean(1)
SKINF = vis | ((yy[:, 1] > 3.6) & (np.abs(yy[:, 0]) < 1.4)) | np.array([is_b(d, 'lowerarm') for d in DOM])

def raster():
    f = f'{CACHE}/raster{RES}.npz'
    if os.path.exists(f): d = np.load(f); return d['t'], d['b']
    tid = -np.ones((RES, RES), int); ba = np.zeros((RES, RES, 3))
    for fi in np.nonzero(SKINF)[0]:
        if ISL[fi] == 4 and not (yy[fi, 1] > 3.6): continue
        for k, tr in enumerate(((0, 1, 2), (0, 2, 3))):
            p = UVN[fi][list(tr)] * [RES, -RES] + [0, RES]
            a, b = np.floor(p.min(0)).astype(int) - 1, np.ceil(p.max(0)).astype(int) + 1
            a = np.maximum(a, 0); b = np.minimum(b, RES)
            X, Y = np.meshgrid(np.arange(a[0], b[0]) + .5, np.arange(a[1], b[1]) + .5)
            e1, e2 = p[1] - p[0], p[2] - p[0]; D = e1[0] * e2[1] - e1[1] * e2[0]
            if abs(D) < 1e-9 or X.size == 0: continue
            u = ((X - p[0, 0]) * e2[1] - (Y - p[0, 1]) * e2[0]) / D; v = (e1[0] * (Y - p[0, 1]) - e1[1] * (X - p[0, 0])) / D
            m = (u >= -.02) & (v >= -.02) & (u + v <= 1.02)
            yi, xi = Y[m].astype(int), X[m].astype(int); tid[yi, xi] = fi * 2 + k
            ba[yi, xi] = np.stack([1 - u - v, u, v], -1)[m]
    np.savez(f, t=tid, b=ba); return tid, ba
TID, BA = raster(); MASK = TID >= 0
_fi = TID[MASK] // 2; _k = TID[MASK] % 2
TV = np.where(_k[:, None] == 0, Q[_fi][:, [0, 1, 2]], Q[_fi][:, [0, 2, 3]])
def bake(attr): # атрибут вершин -> картинка
    a = attr[TV]; r = (a * BA[MASK][:, :, None]).sum(1) if a.ndim == 3 else (a * BA[MASK]).sum(1)
    im = np.zeros((RES, RES) + attr.shape[1:]); im[MASK] = r; return im
def dilate(im):
    i = distance_transform_edt(~MASK, return_distances=False, return_indices=True); return im[tuple(i)]
def vmask(S):
    m = np.zeros(len(VB)); n = np.zeros(len(VB))
    for f in range(len(Q)):
        n[Q[f]] += 1; m[Q[f]] += f in S
    return m / np.maximum(n, 1)
VLIP, VSC, VLID = vmask(LIPS), vmask(SCALP), vmask(LIDS)
rng = np.random.default_rng(7)
NOI = [rng.random((64, 64, 64)) for _ in range(3)]
def noise3(P, f, k=0):
    from scipy.ndimage import map_coordinates
    return map_coordinates(NOI[k], (P * f).T % 64, order=1, mode='grid-wrap')
def fbm(P, f, o=4): return sum(noise3(P + i * 3.1, f * 2 ** i, i % 3) / 2 ** i for i in range(o)) / sum(1 / 2 ** i for i in range(o))
def rgb(h): return np.array([int(h[i:i + 2], 16) for i in (1, 3, 5)]) / 255.

def eyes(V):
    r = []
    for s in 'lr':
        p = V[np.unique(G[f'helper-{s}-eye'][0])]; A = np.c_[2 * p, np.ones(len(p))]
        x = np.linalg.lstsq(A, (p ** 2).sum(1), rcond=None)[0]; c = x[:3]
        r.append((c, np.sqrt(x[3] + c @ c)))
    return r

def paint_skin(name, c, V):
    N = mh.vnormals(V, Q); E = eyes(V); ec = (E[0][0] + E[1][0]) / 2; ex = E[0][0][0]
    lips = V[np.nonzero(VLIP > .9)[0]]; lips = lips[lips[:, 2] > np.quantile(lips[:, 2], .3)]; mo = lips.mean(0); D = ec[1] - mo[1]
    P = bake(V)[MASK]; Nn = bake(N)[MASK]; isl = ISL[_fi]
    X, Y, Z = P[:, 0] / ex, (P[:, 1] - ec[1]) / D, P[:, 2]; ax = np.abs(X); head = isl == 0
    base = rgb(c['skin']); col = np.tile(base, (len(P), 1)); old = c.get('age', 0)
    n1, n2 = fbm(P, 3.), fbm(P + 9, 14.)
    col *= (1 + (n1 - .5) * .16 + (n2 - .5) * .10)[:, None]
    red = np.zeros(len(P))
    red += .55 * np.exp(-(((ax - 1.25) / .55) ** 2 + ((Y + .55) / .32) ** 2)) * c.get('blush', .6)
    red += .5 * np.exp(-((ax / .3) ** 2 + ((Y + .55) / .18) ** 2)) * (Nn[:, 2] > 0) * c.get('blush', .6)
    red += .25 * ((isl == 3) | (head & (ax > 2.2) & (np.abs(Y + .1) < .6)))
    red += .22 * (isl == 2) * (noise3(P, 5) > .5)
    red *= head | (isl > 1)
    red = np.clip(red, 0, 1)[:, None]; col = col * (1 - red) + col * np.array([1.06, .80, .76]) * red
    # глазницы, тень у переносицы
    sh = np.exp(-(((ax - 1) / .62) ** 2 + ((Y - .02) / .22) ** 2)) * head * c.get('sockets', .35); col *= (1 - sh[:, None] * np.array([.28, .42, .38]))
    lid = bake(VLID)[MASK] * head; d = np.sqrt(((ax - 1) / .55) ** 2 + (Y / .16) ** 2)
    liner = np.exp(-((d - .95) / .16) ** 2) * (ax > .42) * lid * c.get('liner', .3); col *= (1 - .85 * liner)[:, None]
    # губы
    lm = sm(bake(VLIP)[MASK], .25, .85); crease = .5 + .5 * np.sin(X * 60 + noise3(P, 9) * 5)
    lc = rgb(c['lips']) * (1 + .03 * (crease[:, None] - .5)) * (1 + .15 * (n2[:, None] - .5)); col = col * (1 - .68 * lm[:, None]) + lc * .68 * lm[:, None]
    seam = np.exp(-((P[:, 1] - mo[1]) / .012) ** 2) * lm; col *= (1 - .35 * seam)[:, None]
    # брови
    t = (ax - .42) / (1.86 - .42); bt = c.get('brow', 1.); by = c.get('browy', .39) + .10 * np.sin(np.clip(t, 0, 1) * 2.3) - .06 * np.clip(t - .6, 0, 1) * 2
    hw = (.066 * bt) * (1 - .72 * np.clip(t, 0, 1) ** 1.6) * sm(t, -.04, .1); inb = np.clip(1 - np.abs(Y - by) / np.maximum(hw, 1e-3), 0, 1) * (t > -.03) * (t < 1) * head
    ang = .9 - 1.0 * np.clip(t, 0, 1); ca, sa = np.cos(ang), np.sin(ang); a, b = ax * ca * ex + Y * sa * D, -ax * sa * ex + Y * ca * D
    st = noise3(np.stack([a * 14, b * 150, np.sign(X) * 5], 1), 1.); bm = sm(inb, .0, .55) * (.45 + .55 * sm(st, .3, .62)); hc = rgb(c.get('browc', c['hair']))
    col = col * (1 - .92 * bm[:, None]) + hc * .75 * .92 * bm[:, None]
    # кожа под волосами
    sc = sm(bake(VSC)[MASK] + (noise3(P, 24) - .5) * .5, .35, .9) * head * c.get('cap', 1.); hb = hc * .8 * (1 + .5 * (noise3(P * [1, .15, 1], 40) - .5))[:, None]; col = col * (1 - sc[:, None]) + hb * sc[:, None]
    # щетина/борода
    if c.get('stubble', 0):
        z = sm(-Y, .62, .82) * head * (Nn[:, 1] > -.95); z = np.maximum(z * sm(2.35 - ax, 0, .5), sm(ax, 1.75, 2.1) * sm(-Y, .1, .5) * head * (ax < 2.6)); z *= (1 - lm) * (1 - np.exp(-((ax / .45) ** 2 + ((Y + 1.22) / .05) ** 2)))
        z *= c['stubble'] * (.35 + .65 * sm(noise3(P, 90), .3, .7)); col = col * (1 - z[:, None]) + hc * .55 * z[:, None]
    if c.get('freckles', 0):
        z = sm(noise3(P, 30, 1), .74, .86) * np.exp(-((ax / 1.7) ** 2 + ((Y + .4) / .3) ** 2)) * head * c['freckles']; col *= (1 - z[:, None] * np.array([.25, .42, .5]))
    if c.get('scar'):
        z = np.exp(-(((X - .95 - (Y + .5) * .35) / .035) ** 2)) * sm(Y, -.95, -.85) * sm(-Y, -.55, -.45) * head * (Z > ec[2] * .5) * (np.abs(Y) > .2); col = col * (1 - z[:, None] * .6) + np.array([.86, .62, .58]) * z[:, None] * .6
    wr = np.zeros(len(P))
    if old > .3:
        fo = np.sin((Y + .03 * np.sin(X * 2.2)) * 48) * np.exp(-((Y - .85) / .22) ** 2) * (ax < 1.7) * head
        cr = np.sin(np.arctan2(Y, ax - 1.5) * 16) * np.exp(-(((ax - 2.05) / .28) ** 2 + (Y / .28) ** 2)) * head; wr = (np.maximum(fo, 0) ** 3 + np.maximum(cr, 0) ** 3) * old; col *= (1 - .16 * wr)[:, None]
        sp = sm(fbm(P + 4, 8.), .62, .72) * .12 * old; col *= (1 - sp[:, None] * np.array([.5, 1, 1]))
    # затенение вогнутостей
    im = np.zeros((RES, RES, 3)); im[MASK] = np.clip(col, 0, 1); im = dilate(im)
    Image.fromarray((np.clip(im, 0, 1) * 255).astype('u1')).save(f'{OUT}/{name}_skin.png')
    h = np.zeros((RES, RES)); h[MASK] = -.35 * sm(noise3(P, 60, 2), .55, .8) + .3 * n2 - 1.1 * wr - .10 * lm * (crease ** 4) + .5 * bm; h = gaussian_filter(dilate(h), .7)
    gy, gx = np.gradient(h); k = 1.5; n = np.stack([-gx * k, gy * k, np.ones_like(h)], -1); n /= np.linalg.norm(n, axis=-1, keepdims=True)
    Image.fromarray(((n * .5 + .5) * 255).astype('u1')).resize((512, 512), Image.LANCZOS).save(f'{OUT}/{name}_skin_n.png')

# ---------- геометрия ----------
def top4(W):
    o = np.argsort(-W, 1)[:, :4]; w = np.take_along_axis(W, o, 1); w /= w.sum(1, keepdims=True); return o, w
def pad(W): return np.hstack([W, np.zeros((len(W), 2))])
def quads_prim(V, N, W, Fq, UVc, mat, morphs=None, flip=False):
    """грани-четырёхугольники с UV по углам -> примитив с разрезанными вершинами"""
    n = len(Fq); key = np.c_[Fq.reshape(-1), np.round(UVc.reshape(-1, 2) * 8192).astype(int)]
    u, first, inv = np.unique(key, axis=0, return_index=True, return_inverse=True); inv = inv.reshape(n, 4); vi = u[:, 0]
    I = np.vstack([inv[:, [0, 1, 2]], inv[:, [0, 2, 3]]]); I = I[(I[:, 0] != I[:, 1]) & (I[:, 1] != I[:, 2]) & (I[:, 0] != I[:, 2])]
    if flip: I = I[:, ::-1]
    uv = UVc.reshape(-1, 2)[first]; J, w = top4(W[vi])
    p = dict(P=V[vi] * .1, N=N[vi], UV=np.c_[uv[:, 0], 1 - uv[:, 1]], I=I, J=J, W=w, mat=mat)
    if morphs is not None: p['M'] = [(m - V)[vi] * .1 for m, _ in morphs]; p['MN'] = [(mn - N)[vi] for _, mn in morphs]
    return p
def merge(ps):
    o = 0; r = {k: [] for k in ('P', 'N', 'UV', 'I', 'J', 'W')}
    for p in ps:
        for k in r: r[k].append(p[k] + o if k == 'I' else p[k])
        o += len(p['P'])
    return dict({k: np.vstack(v) for k, v in r.items()}, mat=ps[0]['mat'])
def compact(V, F): u, i = np.unique(F, return_inverse=True); return u, i.reshape(F.shape)
def lap(V, F, it, pin=None, lam=.5):
    e = np.vstack([F[:, [0, 1]], F[:, [1, 2]], F[:, [2, 3]], F[:, [3, 0]]]); e = e[e[:, 0] != e[:, 1]]; V = V.copy()
    for _ in range(it):
        s = np.zeros_like(V); c = np.zeros(len(V))
        for a, b in ((0, 1), (1, 0)): np.add.at(s, e[:, a], V[e[:, b]]); np.add.at(c, e[:, a], 1)
        d = s / np.maximum(c, 1)[:, None] - V
        if pin is not None: d[pin] = 0
        V += lam * d
    return V
def boundary(F):
    d = {}
    for f in F:
        for a, b in ((f[0], f[1]), (f[1], f[2]), (f[2], f[3]), (f[3], f[0])):
            if a != b: d[(a, b)] = 1
    return [(a, b) for a, b in d if (b, a) not in d]
def level(P, bd):
    """выравнивает ступенчатые края одежды по плоскости петли"""
    P = P.copy(); nx = dict(bd); seen = set()
    for st in list(nx):
        if st in seen: continue
        lp = [st]; seen.add(st)
        while nx[lp[-1]] in nx and nx[lp[-1]] not in seen: lp.append(nx[lp[-1]]); seen.add(lp[-1])
        if len(lp) < 8: continue
        q = P[lp]; c = q.mean(0); _, _, vh = np.linalg.svd(q - c); n = vh[2]
        for _ in range(3): q = (np.roll(q, 1, 0) + 2 * q + np.roll(q, -1, 0)) / 4
        P[lp] = q - ((q - c) @ n)[:, None] * n * .85
    return P
HN = {'upperarm', 'lowerarm', 'hand', 'thigh', 'calf', 'foot'}
def limb_uv(V, W, Fq, H, tile=.25):
    """развёртка ткани вдоль конечностей и вокруг туловища"""
    dom = W[Fq].mean(1)[:, :len(ORDER)]; out = np.zeros((len(Fq), 4, 2))
    grp = np.zeros((len(Fq), 5))
    for i, b in enumerate(ORDER):
        g = 0
        if b.startswith(('upperarm', 'lowerarm', 'hand')): g = 1 if b.endswith('_l') else 2
        elif b.startswith(('thigh', 'calf', 'foot')): g = 3 if b.endswith('_l') else 4
        grp[:, g] += dom[:, i]
    grp = grp.argmax(1); J = lambda n: H[B[n]]
    ax = [(np.array([0, J('pelvis')[1], 0.]), np.array([0, J('neck_01')[1], 0.]), 6)] + [(J(f'upperarm_{s}'), J(f'hand_{s}'), 2) for s in 'lr'] + [(J(f'thigh_{s}'), J(f'foot_{s}'), 3) for s in 'lr']
    for g, (a, b, rep) in enumerate(ax):
        m = grp == g
        if not m.any(): continue
        d = b - a; d /= np.linalg.norm(d); P = V[Fq[m]] - a; h = P @ d; R = P - h[..., None] * d
        x = np.cross([0, 0, 1.], d); x /= np.linalg.norm(x); z = np.cross(d, x); an = np.arctan2(R @ x, -(R @ z)) / (2 * np.pi)
        an = an - np.round(an - an[:, :1]); out[m] = np.stack([an * rep, h * .1 / tile], -1)
    return out
def tights(V, N0, H, sel, off, smooth, mat, hem=.12, tile=.25, noise=0., group='helper-tights', post=None, seed=0):
    F = G[group][0]; c = V[F].mean(1); dom = WT[F].mean(1).argmax(1); m = sel(c, np.array([ORDER[d] for d in dom]))
    u, Fq = compact(V, F[m]); P = V[u]; W = pad(WT[u]); N = mh.vnormals(P, Fq); d = off(P, W) if callable(off) else off
    P = P + N * (np.asarray(d).reshape(-1, 1) if np.ndim(d) else d); bd = boundary(Fq); bv = np.unique(bd)
    P = level(P, bd); P = lap(P, Fq, smooth, bv); N = mh.vnormals(P, Fq)
    if noise: P = P + N * ((fbm(P + seed, 1.7, 3) - .5) * noise)[:, None]
    if post: P = post(P)
    N = mh.vnormals(P, Fq); UVc = limb_uv(P, W, Fq, H, tile)
    prim = [quads_prim(P, N, W, Fq, UVc, mat)]
    if hem: # подворот края
        k = {v: i for i, v in enumerate(bv)}; n = len(bv); P2 = np.vstack([P[bv], P[bv] - N[bv] * hem]); e = np.array([[k[b], k[a], k[a] + n, k[b] + n] for a, b in bd]); prim.append(quads_prim(P2, np.vstack([N[bv]] * 2), np.vstack([W[bv]] * 2), e, np.zeros((len(e), 4, 2)), mat))
    return merge(prim), P, W
def loft(rings, mat, W, closed=True, uvs=(4, 1), flip=False):
    """rings: [n][m][3], W: веса на кольцо или на вершину"""
    R = np.array(rings, float); n, m = R.shape[:2]; P = R.reshape(-1, 3); q = []; uv = []
    for i in range(n - 1):
        for j in range(m if closed else m - 1):
            k = (j + 1) % m; q.append([i * m + j, i * m + k, (i + 1) * m + k, (i + 1) * m + j]); uv.append([[j / m, i / (n - 1)], [(j + 1) / m, i / (n - 1)], [(j + 1) / m, (i + 1) / (n - 1)], [j / m, (i + 1) / (n - 1)]])
    q = np.array(q); uv = np.array(uv); ce = P.mean(0); fc = P[q].mean(1) - ce; fn = np.cross(P[q[:, 1]] - P[q[:, 0]], P[q[:, 3]] - P[q[:, 0]]); rad = np.linalg.norm(fc, axis=1); far = rad >= np.quantile(rad, .7)
    if closed: flip = ((fc * fn).sum(1)[far]).sum() < 0
    q = q[:, ::-1] if flip else q; uv = (uv[:, ::-1] if flip else uv) * list(uvs)
    W = np.repeat(W[:, None], m, 1).reshape(-1, W.shape[-1]) if W.ndim == 2 and len(W) == n and n * m != len(W) else W
    return quads_prim(P, mh.vnormals(P, q), W, q, uv, mat)
def nearW(P, V, W): _, i = cKDTree(V).query(P, k=4); return W[i].mean(1)
def ball(c, r, mat, w, sc=(1, 1, 1), n=8):
    a = np.linspace(0, np.pi, n // 2 + 2); b = np.linspace(0, 2 * np.pi, n, endpoint=False)
    R = [[[c[0] + r * sc[0] * np.sin(t) * np.cos(f), c[1] + r * sc[1] * np.cos(t), c[2] + r * sc[2] * np.sin(t) * np.sin(f)] for f in b] for t in a]
    return loft(R, mat, np.tile(w, (len(a) * n, 1)))
def neckring(V, y, tilt, scale, off, m=28):
    """кольцо вокруг шеи: сечение тела плоскостью"""
    nb = np.unique(Q[[is_b(d, 'neck', 'spine_03', 'clavicle', 'head') for d in DOM]]); P = V[nb]; c = np.array([0, y, 0]); s = P[np.abs(P[:, 1] - (y + tilt * P[:, 2])) < .16]; cz = (s[:, 2].min() + s[:, 2].max()) / 2; an = np.linspace(0, 2 * np.pi, m, endpoint=False); out = []
    A = np.arctan2(s[:, 0], s[:, 2] - cz); rr = np.hypot(s[:, 0], s[:, 2] - cz)
    r = np.array([np.quantile(rr[np.abs(np.angle(np.exp(1j * (A - a)))) < .35], .75) if (np.abs(np.angle(np.exp(1j * (A - a)))) < .35).any() else np.nan for a in an]); r = np.where(np.isnan(r), np.nanmean(r), r)
    for _ in range(3): r = (np.roll(r, 1) + 2 * r + np.roll(r, -1)) / 4
    r = r * scale + off; return np.stack([r * np.sin(an), y + tilt * (r * np.cos(an) + cz), r * np.cos(an) + cz], 1)

def boots(V, W, H, top, mat, heel=.0):
    import bpy
    out = []
    for s in 'lr':
        sg = 1 if s == 'l' else -1; f = np.unique(Q[[ORDER[d] in (f'foot_{s}', f'ball_{s}', f'calf_{s}') for d in DOM]]); P = V[f]; y0 = V[:13380, 1].min()
        P = P[P[:, 1] < y0 + top + .2]; ank = y0 + 1.1; me = []
        def hull(p, off):
            c = p.mean(0); p = p + (p - c) / np.linalg.norm(p - c, axis=1, keepdims=True) * off
            m = bpy.data.meshes.new('h'); m.from_pydata(p.tolist(), [], []); import bmesh; bm = bmesh.new(); bm.from_mesh(m); r = bmesh.ops.convex_hull(bm, input=bm.verts); bmesh.ops.delete(bm, geom=[g for g in r['geom_interior'] if isinstance(g, bmesh.types.BMVert)], context='VERTS'); bmesh.ops.triangulate(bm, faces=bm.faces); bm.to_mesh(m); me.append(m)
        ft = P[P[:, 1] < ank]; zs = np.quantile(ft[:, 2], [0, .35, .6, 1])
        hull(ft[ft[:, 2] <= zs[2]], .13); hull(ft[ft[:, 2] >= zs[1]], .13)
        ys = np.linspace(y0 + .5, y0 + top, max(3, int(top / .8) + 1))
        for a, b in zip(ys[:-1], ys[1:]): hull(P[(P[:, 1] > a - .15) & (P[:, 1] < b + .02) & (P[:, 2] < zs[2])], .24)
        bpy.ops.wm.read_factory_settings(use_empty=True) if False else None
        allv = []; allf = []; 
        for m in me: o = len(allv); allv += [v.co[:] for v in m.vertices]; allf += [[o + i for i in p.vertices] for p in m.polygons]
        m = bpy.data.meshes.new('b'); m.from_pydata(allv, [], allf); ob = bpy.data.objects.new('b', m); bpy.context.scene.collection.objects.link(ob)
        r = ob.modifiers.new('r', 'REMESH'); r.mode = 'VOXEL'; r.voxel_size = .11; sm_ = ob.modifiers.new('s', 'SMOOTH'); sm_.iterations = 14; sm_.factor = .5; d = ob.modifiers.new('d', 'DECIMATE'); d.ratio = min(1, 1000 / 5200)
        dg = bpy.context.evaluated_depsgraph_get(); e = ob.evaluated_get(dg).to_mesh(); e.calc_loop_triangles(); vv = np.array([v.co[:] for v in e.vertices]); ff = np.array([t.vertices[:] for t in e.loop_triangles]); ob.evaluated_get(dg).to_mesh_clear(); bpy.data.objects.remove(ob)
        # подошва
        vv[:, 1] = np.clip(vv[:, 1], y0 - .12, y0 + top - .1); w = nearW(vv, V[f], pad(WT[f])); Fq = np.c_[ff, ff[:, 2]]; n = mh.vnormals(vv, Fq)
        uv = np.stack([vv[:, 2] * .1 / .2, vv[:, 1] * .1 / .2], 1)[Fq]; soleF = vv[ff].mean(1)[:, 1] < y0 + .08
        out.append(quads_prim(vv, n, w, Fq[~soleF], uv[~soleF], mat)); out.append(dict(quads_prim(vv, n, w, Fq[soleF], uv[soleF], mat)))
    return merge(out)

# ---------- волосы ----------
def hair_cards(V, c, st, seed=1):
    r = np.random.default_rng(seed); E = eyes(V); ec = (E[0][0] + E[1][0]) / 2; sf = np.array(sorted(SCALP)); allb = np.unique(np.r_[Q[[is_b(d, 'head', 'neck', 'spine_03', 'spine_02', 'clavicle', 'upperarm') for d in DOM]].ravel()])
    N = mh.vnormals(V, Q); tree = cKDTree(V[allb]); BP, BN = V[allb], N[allb]; ctr = V[np.unique(Q[sf])].mean(0); top = V[np.unique(Q[sf])][:, 1].max(); prims = []
    if st.get('cards', 1) == 0: return []
    area = np.linalg.norm(np.cross(V[Q[sf][:, 1]] - V[Q[sf][:, 0]], V[Q[sf][:, 3]] - V[Q[sf][:, 0]]), axis=1); 
    # рост по слоям: снизу вверх
    n = st.get('n', 230); fi = r.choice(len(sf), n, p=area / area.sum()); a, b = r.random(n), r.random(n); q = V[Q[sf][fi]]
    root = (q[:, 0] * ((1 - a) * (1 - b))[:, None] + q[:, 1] * (a * (1 - b))[:, None] + q[:, 2] * (a * b)[:, None] + q[:, 3] * ((1 - a) * b)[:, None])
    # дополнительный ряд вдоль линии роста и пробора
    he = [e for e in boundary(Q[sf])]; hv = V[np.unique(he)]; hv = hv[hv[:, 1] > ec[1] - .5]; root = np.vstack([root, hv[r.random(len(hv)) < st.get('edge', .9)]])
    if 'part' in st:
        zz = np.linspace(ec[2] - 1.6, ec[2] - .02, 26); 
        for sd in (-1, 1, -3, 3, -6, 6):
            pp = np.stack([np.full(26, st['part'] + sd * .05), np.full(26, top + 1), zz], 1); _, i = tree.query(pp * [1, 1, 1]); 
            cand = V[np.unique(Q[sf])]; k = [np.argmin(((cand[:, [0, 2]] - p[[0, 2]]) ** 2).sum(1) - .2 * cand[:, 1]) for p in pp]; pr = cand[k]; root = np.vstack([root, pr])
    order = np.argsort(root[:, 1]); root = root[order]; SEG = st.get('seg', 9); L0 = st['len']; W0 = st.get('w', .34); out = []
    for ri, p0 in enumerate(root):
        _, i = tree.query(p0); n0 = BN[i]; h = (p0[1] - ec[1]) / (top - ec[1]); lay = st.get('vol', .16) * (.25 + .75 * r.random()) * (1 + .4 * max(h, 0))
        part = st.get('part', 0); side = np.sign(p0[0] - part) or 1; front = p0[2] > ec[2] - .75
        L = (L0(p0, r, front, h) if callable(L0) else L0) * r.uniform(.88, 1.08); mode = st['mode']
        if mode == 'long': d = np.array([side * 1.0, .0, -.5 if front else -.3]); n0 = n0; g0 = 1.6 if front else 1.
        elif mode == 'back': d = np.array([p0[0] * .25, .55 if front else .1, -1.])
        elif mode == 'crop': d = np.array([side * .55 + p0[0] * .3, .1, .55 if h > .5 else -.2])
        elif mode == 'messy': d = np.array([side * .8, .6 * r.random(), -.55 if front else -.7]) + r.normal(0, .35, 3)
        elif mode == 'bun': d = np.array([0, ctr[1] + .55, ctr[2] - 1.35]) - p0
        d /= np.linalg.norm(d); d = d - n0 * (d @ n0); d /= np.linalg.norm(d) + 1e-9; pts = [p0 - n0 * .03]; nrm = [n0]; ds = L / SEG; g = st.get('grav', .35); curl = st.get('curl', 0); ph = r.random() * 6.28
        for k in range(SEG):
            f = (k + 1) / SEG; tgt = np.array([0, -1., 0]) + np.array([0, 0, st.get('zflow', -.12)]); fg = .12 if (mode == 'long' and front and abs(pts[-1][0]) < .68 and pts[-1][1] > ec[1]) else 1.; dd = d + tgt * g * fg * (.4 + 1.2 * f)
            if mode == 'long' and front and pts[-1][1] > ec[1] - .1: dd = dd + np.array([side * .55, 0, -.75]) * max(0, 1.2 - abs(pts[-1][0]) * .75)
            if mode == 'bun': dd = (np.array([0, ctr[1] + .55, ctr[2] - 1.35]) - pts[-1])
            if mode == 'long':
                q0 = pts[-1]
                if front and q0[2] > ec[2] - .55 and abs(q0[0]) > .55: dd = dd + np.array([0, 0, -.9])
                if q0[1] < ec[1] - .7: dd = dd + np.array([-np.sign(q0[0]) * max(0, abs(q0[0]) - .75) * 2.2, 0, 0])
            if curl: dd = dd / np.linalg.norm(dd) + curl * f * np.array([np.sin(ph + k * 1.2), 0, np.cos(ph + k * 1.2)])
            dd /= np.linalg.norm(dd); p = pts[-1] + dd * ds; q_, i = tree.query(p, k=3); bn = BN[i].mean(0); bn /= np.linalg.norm(bn); bp = BP[i].mean(0); want = .06 + lay * min(1, .35 + f * 1.6) + st.get('over', .3) * sm(ec[1] - 1.05 - p[1], 0, .5)
            s = (p - bp) @ bn
            if s < want and q_.min() < 1.2: p = p + bn * (want - s)
            elif p[1] > ec[1] - 1.0 and s > want * 1.25: p = p - bn * (s - want * 1.25) * .85
            elif mode == 'long' and s > want + .12: p = p - bn * (s - want - .12) * .35
            if mode == 'long' and p[2] > ec[2] - .8: # лицо остаётся открытым
                lim = .95 * sm(ec[1] + 1.05 - p[1], 0, .75)
                if side * p[0] < lim: p = np.array([side * lim, p[1], p[2] - .25 * (lim - side * p[0])])
            d = p - pts[-1]; d /= np.linalg.norm(d) + 1e-9; pts.append(p); nrm.append(bn if q_.min() < 1.2 else nrm[-1])
        pts = np.array(pts); nrm = np.array(nrm); tg = np.gradient(pts, axis=0); wv = np.cross(tg, nrm); wv /= np.linalg.norm(wv, axis=1, keepdims=True) + 1e-9; tw = r.normal(0, .18); wv = wv * np.cos(tw) + nrm * np.sin(tw)
        ff = np.linspace(0, 1, SEG + 1); wd = W0 * r.uniform(.8, 1.25) * (.75 + .5 * np.sin(np.pi * np.clip(ff * .9 + .1, 0, 1))) * (1 - .35 * ff ** 3); A, C = pts - wv * wd[:, None] / 2, pts + wv * wd[:, None] / 2; M = pts + nrm * wd[:, None] * .12
        P = np.stack([A, M, C], 1).reshape(-1, 3); fq = []; uv = []; col = r.integers(0, 4)
        for k in range(SEG):
            for j in range(2): fq.append([k * 3 + j, k * 3 + j + 1, k * 3 + j + 4, k * 3 + j + 3]); u0, u1 = (col + j / 2) / 4, (col + (j + 1) / 2) / 4; uv.append([[u0, 1 - ff[k]], [u1, 1 - ff[k]], [u1, 1 - ff[k + 1]], [u0, 1 - ff[k + 1]]])
        nn = np.stack([nrm - wv * .45, nrm, nrm + wv * .45], 1).reshape(-1, 3); nn = nn * .6 + .4 * (P - ctr) / np.linalg.norm(P - ctr, axis=1, keepdims=True); nn /= np.linalg.norm(nn, axis=1, keepdims=True)
        w = np.zeros((len(P), len(NAMES))); jaw = ec[1] - .95; t = sm(jaw - P[:, 1], -.1, 1.6) * .8; w[:, B['head']] = 1 - t; w[:, B['spine_03']] = t * .75; w[:, B['neck_01']] = t * .25
        pr = quads_prim(P, nn, w, np.array(fq), np.array(uv), 'hair'); out.append(pr)
    m = merge(out)
    if mode == 'bun':
        bc = np.array([0, ctr[1] + .5, ctr[2] - 1.42]); w = np.eye(len(NAMES))[B['head']]; b = ball(bc, .52, 'hair', w, (1.05, .95, .8), 14); b['UV'] = b['UV'] * [.25, .5]; m = merge([m, b])
    return [m]
def scalp_cap(V, off):
    """подложка под карточками, чтобы не просвечивала кожа"""
    sf = np.array(sorted(SCALP)); u, Fq = compact(V, Q[sf]); N = mh.vnormals(V, Q)[u]; b = np.unique(boundary(Fq)); o = np.full(len(u), off); o[b] = .01; P = V[u] + N * o[:, None]; w = np.zeros((len(u), len(NAMES))); w[:, B['head']] = 1; UVc = np.stack([(P[:, 0] * .35) % 1 * 0 + .02 + .2 * (np.abs(P[:, 0]) % 1), .6 + .3 * (P[:, 1] - P[:, 1].min()) / np.ptp(P[:, 1])], 1)[Fq]; return quads_prim(P, N, w, Fq, UVc, 'haircap')

MORPHS = {'blink': {'eye-left-closure': 1, 'eye-right-closure': 1}, 'open': {'mouth-open': 1}, 'smile': {'mouth-corner-puller': 1, 'eye-left-slit': .25, 'eye-right-slit': .25}, 'sad': {'mouth-depression': .8, 'eyebrows-left-inner-up': 1, 'eyebrows-right-inner-up': 1}, 'angry': {'eyebrows-left-down': 1, 'eyebrows-right-down': 1, 'mouth-compression': .5, 'nose-compression': .4}, 'round': {'mouth-protusion': .8, 'mouth-open': .3}, 'surprise': {'eyebrows-left-up': 1, 'eyebrows-right-up': 1, 'eye-left-opened-up': .7, 'eye-right-opened-up': .7}}

def build(name):
    c = CAST[name]; V = mh.human(c.get('g', 'female'), c.get('age', 0), c.get('muscle', .5), c.get('weight', .5), .5 + (c.get('height', .5) - .5) * .45, c.get('prop', 1.), c.get('ethnic'), c.get('detail'))
    V = V - [0, V[:13380, 1].min(), 0]; H, _ = mh.joint_pos(V); H[0] = 0; N = mh.vnormals(V, Q); W = pad(WT); E = eyes(V); L = c['look']
    if c.get('skin_tex', True): paint_skin(name, c, V)
    g = glb.GLB(); heads = np.vstack([H, E[0][0], E[1][0]]) * .1; root = glb.skeleton(g, NAMES, PARENTS, heads); prims = []
    # голова с мимикой
    MV = []
    for k, d in MORPHS.items():
        m = V.copy()
        for t, w in d.items(): mh.add(m, f'expression/units/caucasian/{t}', w)
        MV.append(m)
    hf = np.array([is_b(d, 'head') for d in DOM]) | (SKINF & (yy[:, 1] > 5.55) & (np.abs(yy[:, 0]) < .9)); hf &= SKINF
    MN = [(m, mh.vnormals(m, Q)) for m in MV]; head = [quads_prim(V, N, W, Q[hf], UVN[hf], 'skin', MN)]
    lash = []
    for s in 'lr':
        for k in '12':
            F, Tt = G[f'helper-{s}-eyelashes-{k}']; uv = VT[Tt]; a = uv.reshape(-1, 2); lo, hi = a.min(0), a.max(0); uv = (uv - lo) / (hi - lo); nn = mh.vnormals(V, F); lash.append((F, uv, nn))
    F = np.vstack([l[0] for l in lash]); nn = sum(l[2] for l in lash); head.append(quads_prim(V, nn, W * 0 + np.eye(len(NAMES))[B['head']], F, np.concatenate([l[1] for l in lash]), 'lashes', [(m, nn) for m in MV]))
    for grp, mt in (('helper-upper-teeth', 'teeth'), ('helper-lower-teeth', 'teeth'), ('helper-tongue', 'tongue')):
        F, Tt = G[grp]; nn = mh.vnormals(V, F); head.append(quads_prim(V, nn, W * 0 + np.eye(len(NAMES))[B['head']], F, VT[Tt], mt, [(m, nn) for m in MV]))
    g.node(name='Head', mesh=g.mesh('Head', head, list(MORPHS)), skin=0)
    # глаза
    ey = []
    for k, (cc, r) in enumerate(E):
        n = 16; lat = np.r_[np.linspace(0, .62, 6), np.linspace(.8, np.pi, 6)]; R = []
        for a in lat: rr = r * (1.0 + .05 * np.exp(-(a / .4) ** 2)); R.append([[cc[0] + rr * np.sin(a) * np.cos(f), cc[1] + rr * np.sin(a) * np.sin(f), cc[2] + rr * np.cos(a)] for f in np.linspace(0, 2 * np.pi, n, endpoint=False)])
        w = np.zeros((len(lat) * n, len(NAMES))); w[:, len(ORDER) + k] = 1; p = loft(R, 'eye', w); d = (p['P'] * 10 - cc) / r; a = np.arccos(np.clip(d[:, 2] / np.linalg.norm(d, axis=1), -1, 1)); f = np.arctan2(d[:, 1], d[:, 0]); q = np.minimum(a / 1.6, 1) * .5; p['UV'] = np.stack([.5 + q * np.cos(f), .5 - q * np.sin(f)], 1); p['N'] = d / np.linalg.norm(d, axis=1, keepdims=True); ey.append(p)
    prims.append(merge(ey))
    # кисти и шея
    y3 = V[Q].mean(1); arm = np.array([is_b(d, 'hand', 'index', 'middle', 'ring', 'pinky', 'thumb') for d in DOM]); nk = SKINF & ~hf & ~arm & (yy[:, 1] > c.get('chest', 4.7)) & (np.abs(yy[:, 0]) < 1.2)
    fa = np.array([is_b(d, 'lowerarm') for d in DOM]); el = np.linalg.norm(V[Q].mean(1) - H[B['hand_l']] * np.where(y3[:, :1] > 0, 1, [-1, 1, 1]) , axis=1) < c.get('forearm', .5); bf = arm | nk | (fa & el); prims.append(quads_prim(V, N, W, Q[bf], UVN[bf], 'skin'))
    # одежда
    for it in L: prims += CLOTH[it[0]](V, N, H, W, *it[1:])
    st = c.get('hairstyle')
    if st: prims += hair_cards(V, c, st, c.get('seed', 1)); prims.append(scalp_cap(V, st.get('capoff', .02)))
    if c.get('beard'): prims += beard(V, c)
    g.node(name='Body', mesh=g.mesh('Body', prims), skin=0)
    g.j['scenes'][0]['nodes'] = [root, len(g.j['nodes']) - 2, len(g.j['nodes']) - 1]; g.save(f'{OUT}/{name}.glb')
    print(name, 'tris', sum(len(p['I']) for p in prims + head), 'height', round(V[:13380, 1].max() * .1, 2))

def beard(V, c):
    r = np.random.default_rng(5); E = eyes(V); ec = (E[0][0] + E[1][0]) / 2; ex = E[0][0][0]; lips = V[np.nonzero(VLIP > .9)[0]]; mo = lips[lips[:, 2] > np.quantile(lips[:, 2], .3)].mean(0); D = ec[1] - mo[1]; N = mh.vnormals(V, Q); hf = np.array([is_b(d, 'head') for d in DOM]) & (ISL == 0); C = V[Q].mean(1); X, Y = np.abs(C[:, 0]) / ex, (C[:, 1] - ec[1]) / D
    m = hf & (VLIP[Q].max(1) < .1) & (C[:, 2] > ec[2] - 1.0) & (((Y < -1.18) & (X < 2.2)) | ((Y < -.74) & (Y > -.98) & (X < .95)) | ((X > .85) & (X < 2.4) & (Y < -.8 + .0 * X)) | ((X > 1.75) & (Y < -.3))) & (N[Q].mean(1)[:, 1] > -.9); fi = np.nonzero(m)[0]; fi = r.choice(fi, c['beard'].get('n', 260)); out = []; L = c['beard']['len']
    for f in fi:
        p = V[Q[f]].mean(0); n = N[Q[f]].mean(0); up = Y[f] > -1.0 and X[f] < .95; d = np.array([np.sign(p[0]) * (.9 if up else .1), -.8, .25]); d = d - n * (d @ n) * .8; d /= np.linalg.norm(d); l = L * (.45 if up else 1) * r.uniform(.7, 1.2); pts = [p - n * .01]
        for k in range(3): d = d + np.array([0, -.25, 0]) + n * .10; d /= np.linalg.norm(d); pts.append(pts[-1] + d * l / 3)
        pts = np.array(pts); wv = np.cross(d, n); wv /= np.linalg.norm(wv) + 1e-9; w = .2; P = np.stack([pts - wv * w / 2, pts + n * .03, pts + wv * w / 2], 1).reshape(-1, 3); fq = []; uv = []; col = r.integers(0, 4)
        for k in range(3):
            for j in range(2): fq.append([k * 3 + j, k * 3 + j + 1, k * 3 + j + 4, k * 3 + j + 3]); a, b = (col + j / 2) / 4, (col + (j + 1) / 2) / 4; v0, v1 = 1 - (.3 + .7 * k / 3), 1 - (.3 + .7 * (k + 1) / 3); uv.append([[a, v0], [b, v0], [b, v1], [a, v1]])
        ww = np.tile(np.eye(len(NAMES))[B['head']], (len(P), 1)); out.append(quads_prim(P, np.tile(n, (len(P), 1)), ww, np.array(fq), np.array(uv), 'hair'))
    return [merge(out)]

# ---------- предметы одежды ----------
def J(H, b): return H[B[b]]
def c_top(V, N, H, W, mat, off=.14, smooth=6, hip=-.6, noise=.12, sleeve=0., tile=.25, neck=.0, loose=0.):
    hy = J(H, 'pelvis')[1] + hip; ny = J(H, 'neck_01')[1] - .1 + neck
    def o(P, Wt): return off + loose * sm(J(H, 'spine_02')[1] - P[:, 1], -.5, 1.5)
    def sel(c, d): arm = np.char.startswith(d, 'upperarm') | np.char.startswith(d, 'lowerarm') | np.char.startswith(d, 'hand'); leg = np.char.startswith(d, 'calf') | np.char.startswith(d, 'foot'); return (arm & (np.linalg.norm(c * [0, 1, 1] + [0, 0, 0] - J(H, 'hand_l') * [0, 1, 1], axis=1) > sleeve - .05)) | (~arm & ~leg & (c[:, 1] > hy) & (c[:, 1] < ny))
    return [tights(V, N, H, sel, o, smooth, mat, tile=tile, noise=noise)[0]]
def c_pants(V, N, H, W, mat, off=.07, noise=.08, low=0., tile=.25, wide=0., top=-.15):
    y1 = J(H, 'pelvis')[1] + top; ya = J(H, 'foot_l')[1]; kn = J(H, 'calf_l')[1]
    return [tights(V, N, H, lambda c, d: (c[:, 1] < y1) & (c[:, 1] > ya + low) & ~(np.char.startswith(d, 'lowerarm') | np.char.startswith(d, 'hand') | np.char.startswith(d, 'upperarm')), lambda P, w: off - .05 * (P[:, 1] > y1 - .8) + wide * sm(kn + 1.5 - P[:, 1], 0, 3), 4, mat, tile=tile, noise=noise, seed=5)[0]]
def c_skirt(V, N, H, W, mat, length=4., off=.1, top=.75, flare=.0, noise=.15, tile=.25, open_=0.):
    y1 = J(H, 'pelvis')[1] + top
    def post(P):
        P = P.copy(); t = np.clip((y1 - P[:, 1]) / 6, 0, 1); an = np.arctan2(P[:, 0], P[:, 2]); P[:, [0, 2]] *= (1 + flare * t + .05 * t * np.sin(an * 9))[:, None]; return P
    return [tights(V, N, H, lambda c, d: (c[:, 1] < y1) & (c[:, 1] > y1 - length), off, 5, mat, group='helper-skirt', noise=noise, tile=tile, post=post)[0]]
def c_boots(V, N, H, W, mat, top=2.2): return [boots(V, W, H, top, mat)]
def c_collar(V, N, H, W, mat, kind='turtle', h=.75, off=.12):
    y = J(H, 'neck_01')[1]
    if kind == 'turtle': R = [neckring(V, y - .45, -.25, 1.0, off + .12), neckring(V, y - .1, -.3, 1, off + .02), neckring(V, y + h * .5, -.3, 1, off), neckring(V, y + h, -.3, 1, off + .02), neckring(V, y + h * .9, -.3, 1, off + .12), neckring(V, y + h * .35, -.3, 1, off + .16)]
    elif kind == 'scarf':
        R = []
        for k in range(7): a = k / 6 * np.pi * 1.6 - .9; R.append(neckring(V, y + .15 + .42 * np.sin(a), -.3, 1, .34 + .28 * np.cos(a)))
        for k in range(len(R)): R[k] = R[k] + .07 * np.sin(np.arange(28)[:, None] * 1.9 + k) * [1, 1, 1]
    elif kind == 'stand': R = [neckring(V, y - .5, -.3, 1.02, off + .16), neckring(V, y - .1, -.3, 1, off + .12), neckring(V, y + h, -.42, 1.04, off + .16), neckring(V, y + h, -.42, 1.04, off + .08), neckring(V, y - .1, -.3, 1, off + .02)]
    elif kind == 'lapel': R = [neckring(V, y - .1, -.35, 1, off), neckring(V, y + h * .7, -.42, 1.02, off + .05), neckring(V, y + h * .72, -.42, 1.02, off + .14), neckring(V, y + .12, -.42, 1.08, off + .28), neckring(V, y - .2, -.42, 1.12, off + .34)]
    R = np.array(R); w = nearW(R.reshape(-1, 3), V[:13380], W[:13380]); return [loft(R, mat, w, uvs=(5, 1.5))]
def front_z(V, y, x=0.):
    b = np.unique(Q[[is_b(d, 'spine', 'pelvis', 'clavicle', 'breast', 'thigh', 'neck') for d in DOM]]); P = V[b]; m = (np.abs(P[:, 1] - y) < .35) & (np.abs(P[:, 0] - x) < .35); return P[m][:, 2].max() if m.any() else 0
def c_placket(V, N, H, W, mat, bmat='metal', off=.2, y0=-.5, n=5, width=.16, x=0., skirt=0.):
    a, b = J(H, 'pelvis')[1] + y0, J(H, 'neck_01')[1] - .55; ys = np.linspace(a, b, 12); z = np.array([front_z(V, y, x) for y in ys])
    for _ in range(3): z[1:-1] = (z[:-2] + 2 * z[1:-1] + z[2:]) / 4
    z = np.maximum(z, np.interp(ys, [ys[0], ys[-1]], [z[0], z[-1]])) + off; R = [[[x - width, y, q - .06], [x - width * .7, y, q + .03], [x + width * .7, y, q + .03], [x + width, y, q - .06]] for y, q in zip(ys, z)]; R = np.array(R); w = nearW(R.reshape(-1, 3), V[:13380], W[:13380]); out = [loft(R, mat, w, closed=False, uvs=(1, 6))]
    if n:
        bb = []
        for y in np.linspace(ys[0] + .3, ys[-1] - .15, n): p = np.array([x, y, np.interp(y, ys, z) + .05]); bb.append(ball(p, .085, bmat, nearW(p[None], V[:13380], W[:13380])[0], (1, 1, .5)))
        out.append(merge(bb))
    return out
def c_belt(V, N, H, W, mat, y=.5, off=.2, h=.17, buckle='metal'):
    y = J(H, 'pelvis')[1] + y; F = G['helper-tights'][0]; P = V[np.unique(F)]; s = P[(np.abs(P[:, 1] - y) < .3) & (np.abs(P[:, 0]) < 1.9)]; cz = (s[:, 2].min() + s[:, 2].max()) / 2; an = np.linspace(0, 2 * np.pi, 32, endpoint=False); A = np.arctan2(s[:, 0], s[:, 2] - cz); rr = np.hypot(s[:, 0], s[:, 2] - cz); r = np.array([rr[np.abs(np.angle(np.exp(1j * (A - a)))) < .3].max() for a in an]) + off
    for _ in range(4): r = (np.roll(r, 1) + 2 * r + np.roll(r, -1)) / 4
    ring = lambda y, o: np.stack([(r + o) * np.sin(an), np.full(32, y), (r + o) * np.cos(an) + cz], 1); R = np.array([ring(y - h, -.1), ring(y - h, .03), ring(y + h, .03), ring(y + h, -.1)]); w = nearW(R.reshape(-1, 3), V[:13380], W[:13380]); p = np.array([0, y, r[0] + cz + .06]); return [loft(R, mat, w, uvs=(6, 1)), ball(p, .2, buckle, nearW(p[None], V[:13380], W[:13380])[0], (1, .8, .3), 8)]
def c_pendant(V, N, H, W, mat='metal', drop=1.3, off=.24, gem='gem'):
    y = J(H, 'neck_01')[1]; out = []; z = front_z(V, y - drop); p = np.array([0, y - drop, z + off]); w = nearW(p[None], V[:13380], W[:13380])[0]; out.append(ball(p, .13, gem, w, (.8, 1.2, .5), 8)); pts = []
    for s in (-1, 1):
        for t in np.linspace(0, 1, 9): q = np.array([s * (.05 + .55 * t ** .8), y - drop + (drop + .15) * t, 0]); q[2] = np.interp(t, [0, .75, 1], [z + off, front_z(V, y - .6) + off * .8, front_z(V, y - .3) - .1]); pts.append(ball(q, .035, mat, w, n=6))
    return out + [merge(pts)]
def c_glasses(V, N, H, W, mat='metal'):
    E = eyes(V); w = np.eye(len(NAMES))[B['head']]; out = []
    for cc, r in E:
        c = cc + [0, -.02, r + .10]; a = np.linspace(0, 2 * np.pi, 20, endpoint=False); R = [[[c[0] + (.25 + .018 * np.cos(t)) * np.cos(f), c[1] + (.2 + .018 * np.cos(t)) * np.sin(f), c[2] + .018 * np.sin(t)] for f in a] for t in np.linspace(0, 2 * np.pi, 5)]; out.append(loft(R, mat, np.tile(w, (100, 1)), flip=True)); s = np.sign(cc[0]); 
        for t in np.linspace(0, 1, 16): out.append(ball([c[0] + s * (.25 + .16 * min(1, t * 3)), c[1] + .05, c[2] - 1.15 * t], .02, mat, w, (1, 1, 2.4), 4))
    for t in np.linspace(-1, 1, 5): out.append(ball([t * .06, E[0][0][1] + .04, E[0][0][2] + E[0][1] + .13], .02, mat, w, n=4))
    return [merge(out)]
def c_cap(V, N, H, W, mat):
    sf = np.array(sorted(SCALP)); P = V[np.unique(Q[sf])]; E = eyes(V); y = E[0][0][1] + .62; t = P[:, 1].max(); an = np.linspace(0, 2 * np.pi, 28, endpoint=False); cz = P[P[:, 1] > y][:, 2]; c = (cz.min() + cz.max()) / 2; rz = np.ptp(cz) / 2 + .2; rx = np.abs(P[P[:, 1] > y][:, 0]).max() + .2; w = np.eye(len(NAMES))[B['head']]; prof = [(y, 1), (y + .35, 1.03), (y + .7, 1.14), (t + .28, .95), (t + .36, .5), (t + .38, .01)]
    R = [[[rx * k * np.sin(a), yy_ + .12 * np.cos(a), c + rz * k * np.cos(a)] for a in an] for yy_, k in prof]; v = np.linspace(-1.05, 1.05, 14); Vz = [[[rx * k * np.sin(a), y + .12 * np.cos(a) - d, c + rz * k * np.cos(a) + e] for a in v] for k, d, e in ((1, 0, 0), (1.05, .06, .35), (1.05, .10, .34), (1., .04, 0))]; em = ball([0, y + .42, c + rz * 1.06], .14, 'metal', w, (1, 1, .4)); return [loft(R, mat, np.tile(w, (28 * 6, 1))), loft(Vz, 'leather_0f0c0a', np.tile(w, (14 * 4, 1)), closed=False), em]
# --- доспехи и плащи героев «Хранителей Разлома»
def c_armor(V, N, H, W, kind, *a, **k):
    import rigid
    E = eyes(V); hd = np.vstack([H, E[0][0], E[1][0]]) * .1; R = rigid.Rig({n: hd[i] for i, n in enumerate(NAMES)}, NAMES); rigid.ARMOR[kind](R, *a, **k); return R.prims()
def c_plate(V, N, H, W, mat, part='torso', off=.3, smooth=9, lo=.35, hi=-.55):
    """облегающая пластина: кираса, наручи, поножи"""
    y0, y1 = J(H, 'pelvis')[1] + lo, J(H, 'neck_01')[1] + hi; sh = abs(J(H, 'upperarm_l')[0])
    def sel(c, d):
        arm = np.char.startswith(d, 'upperarm') | np.char.startswith(d, 'lowerarm') | np.char.startswith(d, 'hand')
        if part == 'torso': return ~arm & (c[:, 1] > y0) & (c[:, 1] < y1) & (np.abs(c[:, 0]) < sh * .93)
        if part == 'fore': return np.char.startswith(d, 'lowerarm')
        if part == 'thigh': return np.char.startswith(d, 'thigh') & (c[:, 1] < y0 - 1.4)
        return np.char.startswith(d, 'calf')
    return [tights(V, N, H, sel, lambda P, w: np.full(len(P), off), smooth, mat, noise=0.)[0]]
def c_cape(V, N, H, W, mat, length=9.5, w0=1.5, w1=3.0):
    y = J(H, 'neck_01')[1] - .35; b = np.unique(Q[[is_b(d, 'spine', 'pelvis', 'clavicle', 'thigh') for d in DOM]]); R = []; w = []; n = 9; m = 15; zp = 0
    for i in range(n):
        t = i / (n - 1); yy_ = y - length * t; P = V[b]; q = P[np.abs(P[:, 1] - max(yy_, J(H, 'pelvis')[1] - .6)) < .5]; zb = (q[:, 2].min() if len(q) else zp) - .28 - .55 * t; zp = min(zb, zp) if i else zb; wd = w0 + (w1 - w0) * t ** .7; row = []
        for x in np.linspace(-1, 1, m): row.append([x * wd, yy_ + (.35 * (1 - x * x) if i == 0 else 0), zp + .55 * x * x * (1 - .5 * t) + .16 * t * np.sin(x * 8)]); k = np.zeros(len(NAMES)); a, c_ = sm(t, 0., .4), sm(t, .35, 1.); k[B['spine_03']] = (1 - a); k[B['spine_01']] = a * (1 - c_); k[B['pelvis']] = a * c_ * .6; k[B['thigh_l' if x > 0 else 'thigh_r']] = a * c_ * .4 * abs(x); k[B['pelvis']] += a * c_ * .4 * (1 - abs(x)); w.append(k / k.sum())
        R.append(row)
    return [loft(R, mat, np.array(w), closed=False, uvs=(3, 5))]
def c_hood(V, N, H, W, mat, off=.42):
    p = scalp_cap(V, off); P = p['P'] * 10; c = P.mean(0); d = P - c; back = np.clip(-d[:, 2], 0, 2); P = P + np.c_[np.zeros(len(P)), .15 * (d[:, 1] > .6), -.18 * back]; p['P'] = P * .1; p['mat'] = mat; p['UV'] = p['UV'] * 5; y = J(H, 'neck_01')[1]
    R = np.array([neckring(V, y + h, -.42, k, o) for h, k, o in ((1.15, 1.25, .5), (.75, 1.2, .44), (.35, 1.12, .42), (-.05, 1.15, .4), (-.35, 1.3, .3))]); w = nearW(R.reshape(-1, 3), V[:13380], W[:13380]); return [p, loft(R, mat, w, uvs=(5, 2))]
CLOTH = dict(armor=c_armor, plate=c_plate, cape=c_cape, hood=c_hood, top=c_top, pants=c_pants, skirt=c_skirt, boots=c_boots, collar=c_collar, placket=c_placket, belt=c_belt, pendant=c_pendant, glasses=c_glasses, cap=c_cap)
if __name__ == '__main__':
    for n in (sys.argv[1:] or CAST): build(n)
