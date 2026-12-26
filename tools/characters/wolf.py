"""Волк из модели Fox (Khronos glTF Sample Assets; меш CC0 — PixelMannen, риг и анимации CC-BY 4.0 — tomkranis)."""
import json, struct, io, os, numpy as np
from PIL import Image
from scipy.ndimage import gaussian_filter
SRC = os.environ.get('FOX', '/home/user/khronosgroup/gltf-sample-assets/Models/Fox/glTF-Binary/Fox.glb'); OUT = os.path.join(os.path.dirname(__file__), '../../game/art/characters/')
d = open(SRC, 'rb').read(); jl = struct.unpack('<I', d[12:16])[0]; j = json.loads(d[20:20 + jl]); b = bytearray(d[28 + jl:])
def arr(i, wr=None):
    a = j['accessors'][i]; bv = j['bufferViews'][a['bufferView']]; o = bv.get('byteOffset', 0) + a.get('byteOffset', 0); n = {'SCALAR': 1, 'VEC2': 2, 'VEC3': 3, 'VEC4': 4, 'MAT4': 16}[a['type']]; t = {5126: '<f4', 5123: '<u2', 5121: 'u1'}[a['componentType']]
    r = np.frombuffer(b, t, a['count'] * n, o).reshape(-1, n).copy()
    if wr is not None: b[o:o + wr.astype(t).nbytes] = wr.astype(t).tobytes(); a['min'] = wr.min(0).tolist(); a['max'] = wr.max(0).tolist()
    return r
p = j['meshes'][0]['primitives'][0]['attributes']; P = arr(p['POSITION']); J = arr(p['JOINTS_0']); W = arr(p['WEIGHTS_0']); names = [j['nodes'][k]['name'] for k in j['skins'][0]['joints']]
dom = J[np.arange(len(J)), W.argmax(1)]; dn = np.array([names[k] for k in dom])
print(names, P.min(0), P.max(0), len(P))
tail = np.char.find(dn, 'Tail') >= 0; head = np.char.find(dn, 'Head') >= 0; Q = P.copy()
if tail.any():
    z = P[tail][:, 2]; c = np.array([np.median(P[tail][np.abs(z - q) < 8], 0) for q in z]); Q[tail] = c + (P[tail] - c) * [.62, .62, 1]; zm = z.max(); Q[tail, 2] = zm + (Q[tail, 2] - zm) * .72
h = P[head]; top = np.quantile(h[:, 1], .80); ear = head & (P[:, 1] > top); Q[ear, 1] = top + (P[ear, 1] - top) * .58; Q[ear, 0] *= .92; hc = np.median(h, 0); Q[head] = hc + (Q[head] - hc) * [1.12, 1.05, 1.1]
body = ~head & ~tail & (P[:, 1] > np.quantile(P[:, 1], .35)); Q[body, 0] *= 1.22
im = j['images'][0]; bv = j['bufferViews'][im['bufferView']]; o = bv.get('byteOffset', 0); I = np.array(Image.open(io.BytesIO(bytes(b[o:o + bv['byteLength']]))).convert('RGB')).astype(float) / 255; l = I @ [.35, .5, .15]; r = np.random.default_rng(1); n = gaussian_filter(r.random(l.shape), (6, 1.2)); n = (n - n.min()) / np.ptp(n)
g = np.clip((l - .1) / .8, 0, 1); col = np.array([.085, .08, .078]) + g[..., None] ** 1.2 * np.array([.30, .285, .265]); col *= (.72 + .55 * n)[..., None]; TEX = np.clip(col, 0, 1); Image.fromarray((TEX * 255).astype('u1')).save(OUT + 'wolf_fur.png')
# --- сглаживание: два шага подразделения Лупа со сваркой вершин ---
UV = arr(p['TEXCOORD_0']); F = np.arange(len(P)).reshape(-1, 3) if 'indices' not in j['meshes'][0]['primitives'][0] else arr(j['meshes'][0]['primitives'][0]['indices']).reshape(-1, 3)
_, fi, inv = np.unique(np.round(P, 2), axis=0, return_index=True, return_inverse=True); X = Q[fi]; WW = np.zeros((len(fi), len(names))); np.put_along_axis(WW, J[fi].astype(int), W[fi], 1); T = inv.reshape(-1)[F]; TU = UV[F]
def loop(X, WW, T, TU):
    E = np.sort(np.vstack([T[:, [0, 1]], T[:, [1, 2]], T[:, [2, 0]]]), 1); op = np.r_[T[:, 2], T[:, 0], T[:, 1]]; ue, ie = np.unique(E, axis=0, return_inverse=True); ie = ie.reshape(-1); so = np.zeros((len(ue), 3)); co = np.zeros(len(ue)); np.add.at(so, ie, X[op]); np.add.at(co, ie, 1); mid = X[ue].mean(1); inn = co == 2; ep = np.where(inn[:, None], .75 * mid + .125 * so, mid)
    nb = np.zeros_like(X); c = np.zeros(len(X)); np.add.at(nb, ue[:, 0], X[ue[:, 1]]); np.add.at(nb, ue[:, 1], X[ue[:, 0]]); np.add.at(c, ue[:, 0], 1); np.add.at(c, ue[:, 1], 1); bd = np.zeros(len(X), bool); bd[ue[~inn].ravel()] = True; be = 3 / (8 * np.maximum(c, 1)); X2 = np.where(bd[:, None], X, X * (1 - c * be)[:, None] + nb * be[:, None])
    X2 = X * .35 + X2 * .65; k = len(T); e01, e12, e20 = ie[:k] + len(X), ie[k:2 * k] + len(X), ie[2 * k:] + len(X); T2 = np.vstack([np.c_[T[:, 0], e01, e20], np.c_[e01, T[:, 1], e12], np.c_[e20, e12, T[:, 2]], np.c_[e01, e12, e20]]); a, b_, c_ = TU[:, 0], TU[:, 1], TU[:, 2]; ab, bc, ca = (a + b_) / 2, (b_ + c_) / 2, (c_ + a) / 2
    return np.vstack([X2, ep]), np.vstack([WW, WW[ue].mean(1)]), T2, np.concatenate([np.stack(z, 1) for z in ((a, ab, ca), (ab, b_, bc), (ca, bc, c_), (ab, bc, ca))])
for _ in range(2): X, WW, T, TU = loop(X, WW, T, TU)
import sys; sys.path.insert(0, os.path.dirname(__file__)); import mh, glb
from build import quads_prim, merge
N = mh.vnormals(X, np.c_[T, T[:, 2]]); full = np.hstack([WW, np.zeros((len(WW), 0))])
main = quads_prim(X * 10, N, full, np.c_[T, T[:, 2]], np.concatenate([TU, TU[:, 2:]], 1) * [1, -1] + [0, 1], 'wolf'); main['C'] = np.ones((len(main['P']), 4))
# меховые пряди
rr = np.random.default_rng(3); C = X[T].mean(1); dm = full[T].mean(1).argmax(1); nm = np.array(names)[dm]; ar = np.linalg.norm(np.cross(X[T[:, 1]] - X[T[:, 0]], X[T[:, 2]] - X[T[:, 0]]), axis=1); ok = np.array([any(k in q for k in ('Spine', 'Hip', 'Neck', 'Tail', 'UpperArm', 'Leg01', 'Root', 'Head')) for q in nm]) & ~((np.char.find(nm, 'Head') >= 0) & (C[:, 2] > np.quantile(C[np.char.find(nm, 'Head') >= 0][:, 2], .35)))
w = ar * ok * np.where(np.char.find(nm, 'Neck') >= 0, 2.2, 1); out = []
for f in rr.choice(len(T), 760, p=w / w.sum()):
    c, n_ = C[f], N[T[f]].mean(0); d = np.array([0, -.35, -1.]); d = d - n_ * (d @ n_) + n_ * .30; d /= np.linalg.norm(d); L = rr.uniform(9, 15) * (1.25 if 'Neck' in nm[f] or 'Tail' in nm[f] else 1); wv = np.cross(d, n_); wv /= np.linalg.norm(wv) + 1e-6; wd = rr.uniform(5, 8); pts = [c - n_ * .6, c + d * L * .5 + n_ * .4, c + d * L - n_ * .8]; PP = np.array([[q - wv * wd / 2, q + wv * wd / 2] for q in pts]).reshape(-1, 3); fq = np.array([[0, 1, 3, 2], [2, 3, 5, 4]]); u0 = rr.integers(0, 4) / 4; uv = np.array([[[u0, .75], [u0 + .25, .75], [u0 + .25, .35], [u0, .35]], [[u0, .35], [u0 + .25, .35], [u0 + .25, 0], [u0, 0]]]); q = quads_prim(PP * 10, np.tile(n_, (6, 1)), np.tile(full[T[f]].mean(0), (6, 1)), fq, uv, 'wolfhair'); t = TU[f].mean(0) % 1; co = TEX[int(t[1] * (TEX.shape[0] - 1)), int(t[0] * (TEX.shape[1] - 1))]; q['C'] = np.tile(np.r_[np.clip((co / .30) ** 1.6, .1, 1.3), 1], (len(q['P']), 1)); out.append(q)
hair = merge(out); hair['C'] = np.vstack([q['C'] for q in out])
g_ = glb.GLB(); g_.j, g_.b = j, b
del j['images'], j['textures'], j['samplers']; j['materials'] = []
j['meshes'] = []; g_.mesh('fox', [main, hair]); print('волк: треугольников', len(main['I']) + len(hair['I']))
while len(b) % 4: b.append(0)
for k in ('extensionsUsed', 'extensionsRequired'): j.pop(k, None)
j['buffers'] = [dict(byteLength=len(b))]
js = json.dumps(j).encode(); js += b' ' * (-len(js) % 4); open(OUT + 'wolf.glb', 'wb').write(struct.pack('<4sII', b'glTF', 2, 28 + len(js) + len(b)) + struct.pack('<I4s', len(js), b'JSON') + js + struct.pack('<I4s', len(b), b'BIN\0') + b)
