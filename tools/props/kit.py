"""Мини-набор для моделирования: тела с развёрткой в метрах, группировка по материалам, коллизии."""
import sys, os; sys.path.insert(0, os.path.join(os.path.dirname(__file__), '../characters'))
import numpy as np, glb
TILE = dict(siding=2.2, brick=1.6, plaster=3, planks=1.6, parquet=1.8, logs=1.5, roof=2.2, cobble=2, asphalt=4, stonewall=2.2, rock=3, bark=1, birch=1, metal=1, wallpaper=1.6, wallpaper2=1.6, carpet=2, marble=2.4, tile=1.6, books=1.3, dirt=3, forest=3, grass=3, snow=4, leather=.5, wool=.5, plaid=.6, silk=.6, knit=.4, water=3)
def rotm(r):
    x, y, z = np.radians(r); cx, sx, cy, sy, cz, sz = np.cos(x), np.sin(x), np.cos(y), np.sin(y), np.cos(z), np.sin(z)
    return np.array([[cy, 0, sy], [0, 1, 0], [-sy, 0, cy]]) @ np.array([[1, 0, 0], [0, cx, -sx], [0, sx, cx]]) @ np.array([[cz, -sz, 0], [sz, cz, 0], [0, 0, 1]])
class M:
    def __init__(s): s.g = {}; s.col = []; s.st = [(np.eye(3), np.zeros(3))]; s.lights = []
    def at(s, p=(0, 0, 0), r=(0, 0, 0), k=1.): R, t = s.st[-1]; s.st.append((R @ rotm(r) * k, R @ np.array(p, float) + t)); return s
    def __enter__(s): return s
    def __exit__(s, *a): s.st.pop()
    def add(s, mat, P, N, UV, I, C=None):
        R, t = s.st[-1]; P = np.asarray(P, float) @ R.T + t; k = np.cbrt(np.linalg.det(R)); N = np.asarray(N, float) @ (R / k).T; g = s.g.setdefault(mat, [[], [], [], [], [], 0]); C = np.ones((len(P), 4)) if C is None else C
        g[0].append(P); g[1].append(N); g[2].append(np.asarray(UV, float)); g[3].append(np.asarray(I) + g[5]); g[4].append(C); g[5] += len(P)
    def quad(s, mat, a, b, c, d, uv=None, C=None, two=False):
        P = np.array([a, b, c, d], float); n = np.cross(P[1] - P[0], P[3] - P[0]); n /= np.linalg.norm(n) + 1e-9; tl = TILE.get(mat.split('_')[0], 1)
        if uv is None: u = (P[1] - P[0]); L = np.linalg.norm(u); u = u / (L + 1e-9); v = np.cross(n, u); uv = np.stack([(P - P[0]) @ u, -((P - P[0]) @ v)], 1) / tl
        s.add(mat, P, np.tile(n, (4, 1)), uv, [[0, 1, 2], [0, 2, 3]], C)
        if two: s.add(mat, P, np.tile(-n, (4, 1)), uv, [[0, 2, 1], [0, 3, 2]], C)
    def box(s, mat, size, p=(0, 0, 0), r=(0, 0, 0), bev=0., col=False, base=True, top=None):
        """p — центр нижней грани (base) или центр тела"""
        w, h, d = np.array(size, float) / 2; tl = TILE.get(mat.split('_')[0], 1); c = np.array(p, float) + ([0, h, 0] if base else 0); b = min(bev, w * .9, h * .9, d * .9)
        with s.at(c, r):
            R, t = s.st[-1]; off = np.array(p, float)
            for ax, sg in ((0, 1), (0, -1), (1, 1), (1, -1), (2, 1), (2, -1)):
                u = np.array([0, 0, -1.]) * sg if ax == 0 else np.array([1., 0, 0]) if ax == 1 else np.array([1., 0, 0]) * sg; n = np.eye(3)[ax] * sg; v = np.cross(n, u); H = np.array([w, h, d]); hu, hv = abs(u) @ H - b, abs(v) @ H - b; ce = n * (abs(n) @ H); P = np.array([ce - u * hu - v * hv, ce + u * hu - v * hv, ce + u * hu + v * hv, ce - u * hu + v * hv]); W = P + off; uv = np.stack([W @ u, -(W @ v)], 1) / tl; s.add(mat if not (top and ax == 1 and sg == 1) else top, P, np.tile(n, (4, 1)), uv, [[0, 1, 2], [0, 2, 3]])
            if b > 0:
                H = np.array([w, h, d])
                for a in range(3):
                    i, k = (a + 1) % 3, (a + 2) % 3
                    for si in (1, -1):
                        for sk in (1, -1):
                            e = np.eye(3); p1 = e[i] * si * H[i] + e[k] * sk * (H[k] - b); p2 = e[i] * si * (H[i] - b) + e[k] * sk * H[k]; L = e[a] * (H[a] - b); q = [p1 - L, p1 + L, p2 + L, p2 - L]; n = np.cross(q[1] - q[0], q[3] - q[0]); fl = n @ (e[i] * si + e[k] * sk) < 0; q = q[::-1] if fl else q; nn = [e[i] * si if np.allclose(abs(x @ e[i]), H[i]) else e[k] * sk for x in q]; s.add(mat, q, nn, np.array([[0, 0], [2 * (H[a] - b), 0], [2 * (H[a] - b), b], [0, b]]) / tl, [[0, 1, 2], [0, 2, 3]])
        if col: s.cbox(size, p, r, base)
        return s
    def cbox(s, size, p=(0, 0, 0), r=(0, 0, 0), base=True): R, t = s.st[-1]; c = np.array(p, float) + ([0, size[1] / 2, 0] if base else 0); s.col.append(dict(s=[float(x) for x in size], p=(R @ c + t).tolist(), m=(R @ rotm(r)).T.ravel().tolist()))
    def loft(s, mat, prof, n=12, p=(0, 0, 0), r=(0, 0, 0), sc=(1, 1), cap=True, smooth=True, rough=0., seed=0, col=False, a0=0., bend=None):
        """prof: [(y, радиус)...] снизу вверх"""
        rg = np.random.default_rng(seed); prof = np.array(prof, float); m = len(prof); an = np.linspace(0, 2 * np.pi, n + 1) + a0; tl = TILE.get(mat.split('_')[0], 1); jit = 1 + rg.uniform(-rough, rough, (m, n)); jit = np.c_[jit, jit[:, 0]]; P = np.zeros((m, n + 1, 3)); P[..., 0] = np.sin(an) * prof[:, 1:2] * jit * sc[0]; P[..., 2] = np.cos(an) * prof[:, 1:2] * jit * sc[1]; P[..., 1] = prof[:, 0:1]
        if bend is not None: P += np.array([bend(y) for y in prof[:, 0]])[:, None, :]
        rm = max(prof[:, 1].mean(), .05); ln = np.r_[0, np.cumsum(np.hypot(np.diff(prof[:, 0]), np.diff(prof[:, 1])))]; U, Vv = np.meshgrid(np.arange(n + 1) / n * max(1, round(2 * np.pi * rm / tl)), -ln / tl)
        with s.at(p, r):
            Q = np.array([[i * (n + 1) + k, i * (n + 1) + k + 1, (i + 1) * (n + 1) + k + 1, (i + 1) * (n + 1) + k] for i in range(m - 1) for k in range(n)]); PP = P.reshape(-1, 3); uv = np.stack([U, Vv], -1).reshape(-1, 2)
            if smooth:
                T = np.vstack([Q[:, [0, 1, 2]], Q[:, [0, 2, 3]]]); fn = np.cross(PP[T[:, 1]] - PP[T[:, 0]], PP[T[:, 2]] - PP[T[:, 0]]); N = np.zeros_like(PP); [np.add.at(N, T[:, k], fn) for k in range(3)]; N = N.reshape(m, n + 1, 3); N[:, 0] += N[:, -1]; N[:, -1] = N[:, 0]; N = N.reshape(-1, 3); N /= np.linalg.norm(N, axis=1, keepdims=True) + 1e-9; s.add(mat, PP, N, uv, T)
            else:
                q = PP[Q]; fn = np.cross(q[:, 1] - q[:, 0], q[:, 3] - q[:, 0]) + np.cross(q[:, 3] - q[:, 2], q[:, 1] - q[:, 2]); fn /= np.linalg.norm(fn, axis=1, keepdims=True) + 1e-9; I = np.arange(len(Q) * 4).reshape(-1, 4); s.add(mat, q.reshape(-1, 3), np.repeat(fn, 4, 0), uv[Q].reshape(-1, 2), np.vstack([I[:, [0, 1, 2]], I[:, [0, 2, 3]]]))
            if cap:
                for i, up in ((0, -1), (m - 1, 1)):
                    if prof[i, 1] < 1e-3: continue
                    c = P[i, :-1]; T = [[0, k, k + 1] if up > 0 else [0, k + 1, k] for k in range(1, n - 1)]; s.add(mat, c, np.tile([0, up, 0], (n, 1)), c[:, [0, 2]] / tl, T)
        if col: rr = prof[:, 1].max(); s.cbox((2 * rr * sc[0], np.ptp(prof[:, 0]), 2 * rr * sc[1]), np.array(p) + [0, prof[0, 0], 0])
        return s
    def cyl(s, mat, r, h, p=(0, 0, 0), rr=(0, 0, 0), n=12, **k): return s.loft(mat, [(0, r), (h, r)], n, p, rr, **k)
    def card(s, mat, w, h, p=(0, 0, 0), r=(0, 0, 0), nrm=None):
        with s.at(p, r):
            P = [[-w / 2, 0, 0], [w / 2, 0, 0], [w / 2, h, 0], [-w / 2, h, 0]]; N = np.tile([0, .7, .7] if nrm is None else nrm, (4, 1)); s.add(mat, P, N, [[0, 1], [1, 1], [1, 0], [0, 0]], [[0, 1, 2], [0, 2, 3]])
    def light(s, p, c, e, r): R, t = s.st[-1]; s.lights.append(dict(p=(R @ np.array(p, float) + t).tolist(), c=c, e=e, r=r))
    def tris(s): return sum(sum(len(i) for i in g[3]) for g in s.g.values())
    def save(s, name, out):
        # однотонные и светящиеся детали — в общий материал с цветом вершин (меньше вызовов отрисовки)
        for k in [k for k in s.g if k.startswith(('color_', 'emis_', 'paint_'))]:
            v = s.g.pop(k); h = k.split('_')[1]; c = (np.array([int(h[i:i + 2], 16) for i in (0, 2, 4)]) / 255.) ** 2.2; t = s.g.setdefault(k.split('_')[0], [[], [], [], [], [], 0])
            for P, N, U, I, C in zip(*v[:5]): t[3].append(I - 0); t[0].append(P); t[1].append(N); t[2].append(U); t[4].append(C * np.r_[c, 1])
            pass
        for v in s.g.values(): # пересчёт индексов
            o = 0; I2 = []
            for P, I in zip(v[0], v[3]): I2.append(np.asarray(I) - np.min(I) + o); o += len(P)
            v[3] = I2
        g = glb.GLB(); pr = [dict(P=np.vstack(v[0]), N=np.vstack(v[1]), UV=np.vstack(v[2]), I=np.vstack(v[3]), C=np.vstack(v[4]), mat=k) for k, v in s.g.items()]; g.j['scenes'][0]['nodes'] = [g.node(name=name, mesh=g.mesh(name, pr))]; g.save(f'{out}/{name}.glb')
