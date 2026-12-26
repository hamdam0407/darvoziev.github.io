"""Минимальный писатель GLB: скиннинг, морфы, анимации."""
import json, struct
import numpy as np
class GLB:
    def __init__(s): s.j = dict(asset=dict(version='2.0'), scene=0, scenes=[dict(nodes=[])], nodes=[], meshes=[], accessors=[], bufferViews=[], materials=[]); s.b = bytearray(); s.mats = {}
    def acc(s, a, typ, ct=5126, mm=False, target=None):
        a = np.ascontiguousarray(a); d = a.tobytes()
        while len(s.b) % 4: s.b.append(0)
        bv = dict(buffer=0, byteOffset=len(s.b), byteLength=len(d))
        if target: bv['target'] = target
        s.j['bufferViews'].append(bv); s.b += d
        e = dict(bufferView=len(s.j['bufferViews']) - 1, componentType=ct, count=len(a), type=typ)
        if mm: e['min'] = np.atleast_1d(a.min(0)).tolist(); e['max'] = np.atleast_1d(a.max(0)).tolist()
        s.j['accessors'].append(e); return len(s.j['accessors']) - 1
    def mat(s, name, color=(1, 1, 1, 1)):
        if name not in s.mats:
            s.mats[name] = len(s.j['materials']); s.j['materials'].append(dict(name=name, doubleSided=False, pbrMetallicRoughness=dict(baseColorFactor=list(color), metallicFactor=0, roughnessFactor=.8)))
        return s.mats[name]
    def node(s, **k): s.j['nodes'].append(k); return len(s.j['nodes']) - 1
    def mesh(s, name, prims, morphs=None):
        """prims: dict(P,N,UV,I,mat[,J,W][,M=[dP..]][,C])"""
        out = []
        for p in prims:
            f = lambda k: p[k].astype('<f4')
            at = dict(POSITION=s.acc(f('P'), 'VEC3', mm=True, target=34962), NORMAL=s.acc(f('N'), 'VEC3', target=34962), TEXCOORD_0=s.acc(f('UV'), 'VEC2', target=34962))
            if 'C' in p: at['COLOR_0'] = s.acc(f('C'), 'VEC4', target=34962)
            if 'J' in p:
                at['JOINTS_0'] = s.acc(p['J'].astype('<u2'), 'VEC4', 5123, target=34962); at['WEIGHTS_0'] = s.acc(f('W'), 'VEC4', target=34962)
            d = dict(attributes=at, indices=s.acc(p['I'].astype('<u4').ravel(), 'SCALAR', 5125, target=34963), material=s.mat(p['mat']))
            if morphs: d['targets'] = [dict(POSITION=s.acc(m.astype('<f4'), 'VEC3', mm=True), NORMAL=s.acc(n.astype('<f4'), 'VEC3')) for m, n in zip(p['M'], p['MN'])]
            out.append(d)
        m = dict(name=name, primitives=out)
        if morphs: m['extras'] = dict(targetNames=morphs); m['weights'] = [0] * len(morphs)
        s.j['meshes'].append(m); return len(s.j['meshes']) - 1
    def save(s, path):
        while len(s.b) % 4: s.b.append(0)
        s.j['buffers'] = [dict(byteLength=len(s.b))]
        if not s.j['materials']: del s.j['materials']
        j = json.dumps(s.j, separators=(',', ':')).encode(); j += b' ' * (-len(j) % 4)
        open(path, 'wb').write(struct.pack('<4sII', b'glTF', 2, 28 + len(j) + len(s.b)) + struct.pack('<I4s', len(j), b'JSON') + j + struct.pack('<I4s', len(s.b), b'BIN\0') + s.b)

def skeleton(g, names, parents, heads):
    """узлы без поворота в позе покоя — анимации переносятся между героями без искажений"""
    base = len(g.j['nodes'])
    for i, n in enumerate(names):
        t = heads[i] - (heads[parents[i]] if parents[i] >= 0 else 0)
        g.node(name=n, translation=[float(x) for x in t])
    for i, p in enumerate(parents):
        if p >= 0: g.j['nodes'][base + p].setdefault('children', []).append(base + i)
    ib = np.tile(np.eye(4), (len(names), 1, 1)); ib[:, 3, :3] = -heads
    g.j['skins'] = [dict(joints=[base + i for i in range(len(names))], skeleton=base, inverseBindMatrices=g.acc(ib.astype('<f4').reshape(-1, 16), 'MAT4'))]
    return base
