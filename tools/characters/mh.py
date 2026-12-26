"""Чтение базовой сетки MakeHuman (CC0), морф-таргетов, рига и весов."""
import json, gzip, os, functools
import numpy as np
MH = os.environ.get('MAKEHUMAN_DATA', '/home/user/makehumancommunity/makehuman/makehuman/data')
MP = os.environ.get('MPFB_DATA', '/home/user/makehumancommunity/mpfb2/src/mpfb/data')

@functools.lru_cache(None)
def base():
    V, VT, F, g = [], [], {}, None
    for l in open(f'{MH}/3dobjs/base.obj'):
        p = l.split()
        if not p: continue
        if p[0] == 'v': V.append([float(x) for x in p[1:4]])
        elif p[0] == 'vt': VT.append([float(x) for x in p[1:3]])
        elif p[0] == 'g': g = p[1]
        elif p[0] == 'f':
            c = [x.split('/') for x in p[1:]]
            vi = [int(x[0]) - 1 for x in c]; ti = [int(x[1]) - 1 if len(x) > 1 and x[1] else 0 for x in c]
            if len(vi) == 3: vi.append(vi[2]); ti.append(ti[2])
            F.setdefault(g, []).append((vi, ti))
    G = {k: (np.array([f[0] for f in v]), np.array([f[1] for f in v])) for k, v in F.items()}
    return np.array(V), np.array(VT), G

@functools.lru_cache(None)
def target(rel):
    idx, d = [], []
    for l in open(f'{MH}/targets/{rel}.target'):
        if l[0] == '#' or not l.strip(): continue
        p = l.split(); idx.append(int(p[0])); d.append([float(x) for x in p[1:4]])
    return np.array(idx, int), np.array(d).reshape(-1, 3)

def add(V, rel, w):
    if abs(w) < 1e-4: return
    i, d = target(rel); np.add.at(V, i, d * w)

def tri(x, names):
    """0..1 -> линейная смесь трёх ступеней"""
    lo, mid, hi = names
    return [(n, w) for n, w in ((lo, max(0, 1 - 2 * x)), (mid, 1 - abs(2 * x - 1)), (hi, max(0, 2 * x - 1))) if w > 0]

def human(gender='female', age=0.0, muscle=.5, weight=.5, height=.5, prop=1.0, ethnic=None, detail=None):
    """age: 0 — молодой, 1 — старый. detail: {цель: сила}; 'eyes/*-x' применяется к l- и r-."""
    V0, _, _ = base(); V = V0.copy()
    ages = [('young', 1 - age), ('old', age)]
    for a, wa in ages:
        if wa <= 0: continue
        for e, we in (ethnic or {'caucasian': 1}).items(): add(V, f'macrodetails/{e}-{gender}-{a}', wa * we)
        for m, wm in tri(muscle, ('minmuscle', 'averagemuscle', 'maxmuscle')):
            for w, ww in tri(weight, ('minweight', 'averageweight', 'maxweight')):
                add(V, f'macrodetails/universal-{gender}-{a}-{m}-{w}', wa * wm * ww)
        h = 'maxheight' if height > .5 else 'minheight'
        add(V, f'macrodetails/height/{gender}-{a}-averagemuscle-averageweight-{h}', wa * abs(2 * height - 1))
        add(V, f'macrodetails/proportions/{gender}-{a}-averagemuscle-averageweight-idealproportions', wa * prop)
    for k, w in (detail or {}).items():
        for r in ([k.replace('*', 'l'), k.replace('*', 'r')] if '*' in k else [k]): add(V, r, w)
    return V

@functools.lru_cache(None)
def rig():
    r = json.load(open(f'{MP}/rigs/standard/rig.game_engine.json')); r = r.get('bones', r)
    w = json.load(open(f'{MP}/rigs/standard/weights.game_engine.json'))['weights']
    order = []
    def visit(b):
        order.append(b)
        for c in sorted(r):
            if r[c]['parent'] == b: visit(c)
    visit('Root')
    joints = {}
    names = {k: k for k in order}
    V, _, G = base()
    for b in order:
        for end in ('head', 'tail'):
            e = r[b][end]
            if e['strategy'] == 'CUBE': ids = np.unique(G[e['cube_name']][0])
            elif e['strategy'] == 'MEAN': ids = np.array(e['vertex_indices'])
            elif e['strategy'] == 'VERTEX': ids = np.array([e['vertex_index']])
            else: raise ValueError(e)
            joints[b, end] = ids
    parents = [order.index(r[b]['parent']) if r[b]['parent'] else -1 for b in order]
    W = np.zeros((len(V), len(order)))
    for b, l in w.items():
        for v, x in l: W[v, order.index(b)] = x
    s = W.sum(1); W[s == 0, order.index('head')] = 1; W /= W.sum(1, keepdims=True)
    return order, parents, joints, W

def joint_pos(V):
    order, parents, joints, _ = rig()
    return np.array([V[joints[b, 'head']].mean(0) for b in order]), np.array([V[joints[b, 'tail']].mean(0) for b in order])

def uvmask(name):
    """набор граней тела из слоёв MPFB (губы, веки, скальп)"""
    d = json.load(gzip.open(f'{MP}/uv_layers/{name}.json.gz'))
    return {int(f): sorted(int(v) for v in vs) for f, vs in d.items()}

def vnormals(V, Q):
    T = np.vstack([Q[:, [0, 1, 2]], Q[:, [0, 2, 3]]])
    n = np.cross(V[T[:, 1]] - V[T[:, 0]], V[T[:, 2]] - V[T[:, 0]])
    N = np.zeros_like(V)
    for k in range(3): np.add.at(N, T[:, k], n)
    return N / np.maximum(np.linalg.norm(N, axis=1, keepdims=True), 1e-9)
