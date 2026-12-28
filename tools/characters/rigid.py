"""Жёсткие детали на костях: броня героев и целые тела роботов, рыцарей, големов.
python3 tools/characters/rigid.py [имя ...] -> game/art/characters/<имя>.glb"""
import sys, os; sys.path[:0] = [os.path.dirname(__file__), os.path.join(os.path.dirname(__file__), '../props')]
import numpy as np, glb
from kit import M
def unit(v): return np.asarray(v, float) / (np.linalg.norm(v) + 1e-9)
class Rig:
    def __init__(s, joints, names): s.J = joints; s.names = names; s.m = {}
    def on(s, bone): return s.m.setdefault(bone, M())
    def seg(s, bone, a=None, b=None, fwd=(0, 0, 1)):
        """локальные оси: y вдоль отрезка a→b, z вперёд, начало в a"""
        m = s.on(bone); a = np.array(s.J[bone] if a is None else a, float); b = np.array(s.J[b] if isinstance(b, str) else (b if b is not None else a + [0, 1, 0]), float); y = unit(b - a); z = np.array(fwd, float); z = unit(z - y * (z @ y)); m.st.append((np.stack([np.cross(y, z), y, z], 1), a)); return m
    def prims(s):
        by = {}
        for bone, m in s.m.items():
            i = s.names.index(bone)
            for mat, g in m.g.items():
                P, N, UV = np.vstack(g[0]), np.vstack(g[1]), np.vstack(g[2]); I = np.vstack(g[3]); d = by.setdefault(mat, [[], [], [], [], [], 0]); d[0].append(P); d[1].append(N); d[2].append(UV); d[3].append(I + d[5]); d[4].append(np.tile([i, 0, 0, 0], (len(P), 1))); d[5] += len(P)
        return [dict(P=np.vstack(d[0]), N=np.vstack(d[1]), UV=np.vstack(d[2]), I=np.vstack(d[3]), J=np.vstack(d[4]), W=np.tile([1., 0, 0, 0], (d[5], 1)), mat=k) for k, d in by.items()]
def dome(m, mat, r, p=(0, 0, 0), rr=(0, 0, 0), sc=(1, 1), h=1., n=14, lip=None):
    a = np.linspace(0, np.pi / 2, 6); m.loft(mat, [(-.02, r * 1.02)] + [(r * h * np.sin(t), max(r * np.cos(t), .002)) for t in a], n, p, rr, sc)
    if lip: m.loft(lip, [(-.035, r * 1.05), (-.01, r * 1.09), (.02, r * 1.03)], n, p, rr, sc, cap=False)
def spike(m, mat, r, l, p, rr=(0, 0, 0), n=6, bend=0.): m.loft(mat, [(0, r), (l * .4, r * .7), (l * .75, r * .35), (l, .003)], n, p, rr, bend=(lambda y: (0, 0, bend * (y / l) ** 2)))
S2 = (('l', 1), ('r', -1))
# ---------- броня героев ----------
def pauldron(R, mat, trim, k=1., spikes=None):
    for s, g in S2:
        a = R.J['upperarm_' + s]; e = R.J['lowerarm_' + s]
        with R.seg('upperarm_' + s, a + (e - a) * .02 + np.array([g * .012, .02, 0]), a + np.array([g * .75, .66, 0])) as m:
            dome(m, mat, .098 * k, (0, -.012, 0), sc=(1, 1.02), h=.62, lip=trim)
            if spikes: [spike(m, spikes, .018 * k, .13 * k, (g * 0, .045, z)) for z in (-.045, .045)]
        with R.seg('upperarm_' + s, a + (e - a) * .30, e) as m: m.loft(mat, [(-.05, .078 * k), (.0, .075 * k), (.05, .066 * k)], 14); m.loft(trim, [(.045, .068 * k), (.055, .070 * k), (.063, .066 * k)], 14)
def cuffs(R, mat, trim, k=1.):
    for s, g in S2:
        a, b = R.J['lowerarm_' + s], R.J['hand_' + s]
        with R.seg('lowerarm_' + s, a + (b - a) * .35, b) as m: L = np.linalg.norm(b - a) * .55; m.loft(mat, [(0, .052 * k), (L * .5, .046 * k), (L, .040 * k)], 14); [m.loft(trim, [(y - .008, .05 * k * q), (y, .054 * k * q), (y + .008, .05 * k * q)], 14, cap=False) for y, q in ((.004, 1.06), (L, .86))]
def greaves(R, mat, trim, k=1.):
    for s, g in S2:
        a, b = R.J['calf_' + s], R.J['foot_' + s]
        with R.seg('calf_' + s, a, b) as m:
            L = np.linalg.norm(b - a); m.loft(mat, [(L * .12, .064 * k), (L * .35, .072 * k), (L * .85, .054 * k)], 14); m.loft(trim, [(L * .10, .066 * k), (L * .12, .070 * k), (L * .15, .066 * k)], 14, cap=False); dome(m, mat, .052 * k, (0, 0, .025), (90, 0, 0), h=.7, lip=trim)
def halo(R, mat, r=.24, rays=0):
    h = R.J['head'] + np.array([0, .10, -.13]); m = R.on('head')
    with m.at(h, (90, 0, 0)):
        a = np.linspace(0, 2 * np.pi, 41); [m.box(mat, (.012, .010, 2 * np.pi * r / 40 * 1.05), (r * np.cos(t), 0, r * np.sin(t)), (0, -np.degrees(t), 0)) for t in a[:-1]]
        for i in range(rays): t = i / rays * 2 * np.pi; m.box(mat, (.09 if i % 2 else .05, .008, .012), ((r + .05) * np.cos(t), 0, (r + .05) * np.sin(t)), (0, -np.degrees(t), 0))
def crown(R, mat, gem, r=.105, n=7, h=.13):
    m = R.on('head'); c = R.J['head'] + np.array([0, .135, .012]); m.loft(mat, [(0, r), (.03, r * 1.03), (.032, r * .97)], 20, c, cap=False)
    for i in range(n): t = i / n * 2 * np.pi; spike(m, mat, .014, h * (1.25 if i == 0 else .8), (c[0] + r * np.sin(t), c[1] + .02, c[2] + r * np.cos(t)), (12 * np.cos(t), 0, -12 * np.sin(t)), 5)
    m.box(gem, (.025, .035, .02), (c[0], c[1] + .0, c[2] + r))
def strips(R, mat):
    """светящиеся линии костюма"""
    for s, g in S2:
        for bone, nx in (('upperarm', 'lowerarm'), ('lowerarm', 'hand'), ('thigh', 'calf'), ('calf', 'foot')):
            a, b = R.J[f'{bone}_{s}'], R.J[f'{nx}_{s}']; r = {'upperarm': .062, 'lowerarm': .052, 'thigh': .092, 'calf': .066}[bone]
            with R.seg(f'{bone}_{s}', a, b) as m: L = np.linalg.norm(b - a); m.box(mat, (.008, L * .5, .012), (g * r, L * .25, 0))
    c = R.J['spine_03']; R.on('spine_03').loft(mat, [(0, .034), (.012, .03), (.016, .01)], 12, (0, c[1] + .06, c[2] + .155), (80, 0, 0))
ARMOR = dict(pauldron=pauldron, cuffs=cuffs, greaves=greaves, halo=halo, crown=crown, strips=strips)
# ---------- целые тела ----------
def pose(k=1., arm=1., wide=0.):
    """кости базового рига; у громил длиннее руки и шире плечи"""
    from anims import HH
    from build import NAMES
    J = {n: HH[i].copy() for i, n in enumerate(NAMES)}
    for s, g in S2:
        c = J['upperarm_' + s].copy()
        for b in NAMES:
            if b.endswith('_' + s) and b.split('_')[0] in ('upperarm', 'lowerarm', 'hand', 'index', 'middle', 'ring', 'pinky', 'thumb'): J[b] = c + (J[b] - c) * arm + np.array([g * wide, 0, 0])
    return J, NAMES
def limbs(R, fn): # fn(m, bone, side, L)
    for s, g in S2:
        for bone, nx in (('upperarm', 'lowerarm'), ('lowerarm', 'hand'), ('thigh', 'calf'), ('calf', 'foot')):
            a, b = R.J[f'{bone}_{s}'], R.J[f'{nx}_{s}']
            with R.seg(f'{bone}_{s}', a, b) as m: fn(m, bone, g, np.linalg.norm(b - a))
def hands(R, mat, r=.045, l=.12, claws=None):
    for s, g in S2:
        a, b = R.J['hand_' + s], R.J['middle_01_' + s]
        with R.seg('hand_' + s, a, b) as m:
            m.box(mat, (.035 + r, l * .8, .05 + r), (0, 0, 0), bev=.012)
            for k in range(4): (spike(m, claws, .014, l * 1.1, (0, l * .7, (k - 1.5) * .03), (8, 0, 0)) if claws else m.box(mat, (.022, l * .75, .02), (0, l * .75, (k - 1.5) * .026), (0, 0, -g * 22), bev=.004))
def feet(R, mat, w=.10, l=.26, h=.09):
    for s, g in S2: a = R.J['foot_' + s]; R.on('foot_' + s).box(mat, (w, h, l), (a[0], 0, a[2] + l * .26), bev=.02)
def droid(R, c1='metal_c4ccd2', c2='metal_2a2f36', gl='glow_59d8ff', big=1., cannon=False):
    J = R.J; y1, y2 = J['pelvis'][1], J['spine_03'][1]; z = J['spine_02'][2]
    m = R.on('pelvis'); m.box(c2, (.24 * big, .13, .17 * big), (0, y1 - .06, z), bev=.03); m.box(c1, (.15 * big, .15, .05), (0, y1 - .1, z + .085 * big), bev=.015)
    m = R.on('spine_01'); m.cyl(c2, .085 * big, .16, (0, y1 + .05, z), n=12); [m.cyl('metal_6a7078', .1 * big, .018, (0, y1 + .07 + i * .045, z), n=14) for i in range(3)]
    m = R.on('spine_03'); m.loft(c1, [(0, .115 * big), (.06, .165 * big), (.2, .2 * big), (.3, .17 * big), (.34, .08 * big)], 8, (0, y2 - .10, z), sc=(1.12, .78), smooth=False, a0=np.pi / 8); m.box(c2, (.2 * big, .22, .09), (0, y2 - .02, z - .16 * big), bev=.02); m.loft(gl, [(0, .042 * big), (.014, .036 * big), (.018, .01)], 14, (0, y2 + .09, z + .145 * big), (78, 0, 0)); [m.box(gl, (.012, .1, .01), (x * .12 * big, y2 + .02, z + .125 * big), (-8, x * 25, 0)) for x in (-1, 1)]
    h = J['head']; m = R.on('head'); m.cyl(c2, .045, .1, (0, h[1] - .09, h[2] - .01), n=10); m.loft(c1, [(0, .07), (.05, .098), (.14, .105), (.2, .085), (.235, .03)], 10, (0, h[1] - .02, h[2] + .01), sc=(.86, 1.05)); m.box(c2, (.135, .07, .05), (0, h[1] + .055, h[2] + .075), bev=.015); m.box(gl, (.11, .018, .012), (0, h[1] + .085, h[2] + .1)); [m.cyl(c2, .02, .03, (x * .085, h[1] + .08, h[2]), (0, 0, -x * 90), n=8) for x in (-1, 1)]; m.cyl(c2, .005, .13, (.07, h[1] + .15, h[2] - .03), n=5)
    def f(m, b, g, L):
        r = {'upperarm': .048, 'lowerarm': .045, 'thigh': .066, 'calf': .054}[b] * big; m.cyl(c2, r * .62, L, n=10); m.loft(c1, [(L * .16, r * .9), (L * .24, r * 1.25), (L * .7, r * 1.15), (L * .86, r * .8)], 8, smooth=False); m.loft(gl, [(L * .74, r * 1.17), (L * .765, r * 1.17)], 8, cap=False); m.loft('metal_6a7078', [(-r * .8, r * .3), (-r * .4, r * .95), (r * .4, r * .95), (r * .8, r * .3)], 10)
    limbs(R, f); hands(R, c2, .035); feet(R, c1, .11 * big, .27)
    for s, g in S2:
        a = J['upperarm_' + s]
        with R.seg('upperarm_' + s, a + [g * .01, .03, 0], a + np.array([g * .7, .72, 0])) as m: dome(m, c1, .09 * big, h=.7, n=8, lip=c2)
    if cannon:
        for s, g in S2:
            m = R.on('spine_03'); p = (g * .17 * big, y2 + .27, z - .05); m.box(c2, (.12, .12, .3), p, bev=.02); [m.cyl('metal_6a7078', .026, .2, (p[0] + q * .03, p[1] + .06, p[2] + .13), (90, 0, 0), n=8) for q in (-1, 1)]; [m.cyl(gl, .016, .206, (p[0] + q * .03, p[1] + .06, p[2] + .13), (90, 0, 0), n=8) for q in (-1, 1)]
def knight(R, st='metal_7d8288', tr='gold', cl='wool_3a2028', gl='glow_ff7a3a', cr=False, big=1., cape=True, horns=False):
    J = R.J; y1, y2 = J['pelvis'][1], J['spine_03'][1]; z = J['spine_02'][2]; m = R.on('pelvis'); m.loft(st, [(-.16, .2 * big), (-.06, .175 * big), (.08, .15 * big)], 16, (0, y1, z), sc=(1, .85)); m.loft(tr, [(.05, .158 * big), (.07, .166 * big), (.1, .156 * big)], 16, (0, y1, z), sc=(1, .85), cap=False)
    m.quad(cl, [-.09, y1 - .52, z + .19], [.09, y1 - .52, z + .19], [.10, y1 + .02, z + .165 * big], [-.10, y1 + .02, z + .165 * big], two=True); m.quad(cl, [.10, y1 - .5, z - .2], [-.10, y1 - .5, z - .2], [-.11, y1 + .02, z - .15 * big], [.11, y1 + .02, z - .15 * big], two=True)
    m = R.on('spine_01'); m.loft(st, [(0, .145 * big), (.09, .135 * big), (.2, .15 * big)], 16, (0, y1 + .06, z), sc=(1, .8)); m = R.on('spine_03'); m.loft(st, [(-.1, .15 * big), (.02, .195 * big), (.14, .205 * big), (.25, .16 * big), (.3, .085 * big)], 18, (0, y2, z), sc=(1.05, .82)); m.box(tr, (.012, .24, .02), (0, y2 - .05, z + .165 * big), (-6, 0, 0)); m.loft(tr, [(.24, .165 * big), (.26, .15 * big), (.275, .12 * big)], 18, (0, y2, z), sc=(1.05, .82), cap=False); m.loft(gl, [(0, .02), (.01, .012)], 6, (0, y2 + .1, z + .175 * big), (85, 0, 0))
    h = J['head']; m = R.on('head'); m.loft(st, [(-.09, .075), (-.02, .1), (.08, .108), (.16, .095), (.21, .05), (.225, .01)], 14, (0, h[1], h[2] + .01), sc=(.88, 1.06)); m.loft(st, [(0, .02), (.05, .035), (.15, .02)], 5, (0, h[1] - .06, h[2] + .1), (-10, 0, 0)); [m.box(gl, (.036, .010, .012), (x * .033, h[1] + .062, h[2] + .108), (0, x * 22, -x * 10)) for x in (-1, 1)]; m.box(tr, (.014, .16, .02), (0, h[1] + .07, h[2] + .1), (-16, 0, 0))
    if cr: crown(R, tr, gl, .1, 9, .19)
    if horns: [spike(m, 'bark_8a7a66', .024, .26, (x * .08, h[1] + .13, h[2]), (-20, 0, -x * 50), 7, .10) for x in (-1, 1)]
    def f(m, b, g, L):
        r = {'upperarm': .055, 'lowerarm': .05, 'thigh': .078, 'calf': .062}[b] * big; m.loft(st, [(0, r * .8), (L * .15, r * 1.08), (L * .6, r), (L * .95, r * .78)], 12); m.loft(tr, [(L * .13, r * 1.08), (L * .15, r * 1.14), (L * .18, r * 1.08)], 12, cap=False)
        if b in ('lowerarm', 'calf'): dome(m, st, r * 1.05, (0, 0, .012), (90 if b == 'calf' else -90, 0, 0), h=.8, lip=tr)
    limbs(R, f); hands(R, st, .03); feet(R, st, .1 * big, .28); pauldron(R, st, tr, 1.12 * big, spikes=st if horns or cr else None)
    if cape:
        m = R.on('spine_03'); X = np.linspace(-1, 1, 9); rows = [(.22, .17, -.13), (.0, .22, -.2), (-.35, .27, -.25), (-.75, .33, -.31), (-1.12, .38, -.38)]
        for (ya, wa, za), (yb, wb, zb) in zip(rows[:-1], rows[1:]):
            for i in range(8): q = lambda x, y, w, zz: [x * w * big, y2 + y, z + zz + .05 * x * x + .018 * np.sin(x * 9)]; m.quad(cl, q(X[i + 1], yb, wb, zb), q(X[i], yb, wb, zb), q(X[i], ya, wa, za), q(X[i + 1], ya, wa, za), two=True)
def golem(R, rk='rock_7a8088', gl='glow_7fd4ff', cr='gem_9fe0ff', seed=1, big=1.25, sp=8, crownh=0.):
    J = R.J; r = np.random.default_rng(seed); y1, y2 = J['pelvis'][1], J['spine_03'][1]; z = J['spine_02'][2]
    def blob(m, y, rr, h, p=(0, 0, 0), sc=(1, 1), n=9): m.loft(rk, [(-h / 2, rr * .55), (-h * .25, rr * .95), (h * .1, rr * 1.05), (h * .35, rr * .8), (h / 2, rr * .3)], n, (p[0], y + p[1], p[2]), sc=sc, rough=.16, seed=int(r.integers(999)), smooth=False)
    blob(R.on('pelvis'), y1 - .02, .17 * big, .26, (0, 0, z), (1.15, .9)); blob(R.on('spine_01'), y1 + .16, .14 * big, .2, (0, 0, z), (1.1, .9)); m = R.on('spine_01'); m.loft(gl, [(-.12, .12 * big), (.14, .13 * big)], 10, (0, y1 + .15, z), sc=(1.02, .84)); m = R.on('spine_03'); blob(m, y2 + .10, .25 * big, .46, (0, 0, z), (1.2, .88), 11); m.loft(gl, [(-.02, .05 * big), (.02, .07 * big), (.03, .02)], 6, (0, y2 + .06, z + .21 * big), (80, 0, 0))
    for i in range(sp): a = r.uniform(-.9, .9); l = r.uniform(.16, .36) * big; m.loft(cr, [(-.05, .03 * big), (l * .6, .035 * big), (l, .004)], 5, (a * .2 * big, y2 + .2 + r.uniform(-.12, .1), z - .13 * big), (-r.uniform(25, 60), 0, -a * 38), smooth=False)
    h = J['head']; m = R.on('head'); blob(m, h[1] + .05, .105 * big ** .5, .25, (0, 0, h[2] + .02), (.95, 1.), 8); [m.box(gl, (.034, .016, .02), (x * .042, h[1] + .06, h[2] + .115 * big ** .5), (0, x * 18, -x * 14)) for x in (-1, 1)]; m.box(rk, (.17, .05, .09), (0, h[1] + .085, h[2] + .075), (12, 0, 0), bev=.015); m.box(rk, (.13, .06, .08), (0, h[1] - .07, h[2] + .06), bev=.015)
    for i in range(int(crownh * 20)): t = i / (crownh * 20) * 2 * np.pi; m.loft(cr, [(0, .02), (crownh * .5, .022), (crownh * (1.3 if i % 2 else .9), .003)], 5, (.08 * np.sin(t), h[1] + .13, h[2] + .02 + .08 * np.cos(t)), (18 * np.cos(t), 0, -18 * np.sin(t)), smooth=False)
    def f(m, b, g, L):
        q = {'upperarm': .075, 'lowerarm': .09, 'thigh': .1, 'calf': .092}[b] * big; m.loft(rk, [(L * .06, q * .55), (L * .2, q * 1.0), (L * .6, q * 1.12), (L * .85, q * .9), (L * .97, q * .45)], 8, rough=.15, seed=int(r.integers(999)), smooth=False); m.loft(gl, [(-.045, .02), (-.02, q * .55), (.03, q * .55), (.05, .02)], 8)
        if b == 'lowerarm': [m.loft(cr, [(0, .02), (.12, .004)], 5, (g * q * .8, L * (.3 + .22 * k), 0), (0, 0, -g * 60), smooth=False) for k in range(3)]
    limbs(R, f); hands(R, rk, .05, .15); feet(R, rk, .15 * big, .3, .12)
    for s, g in S2: a = J['upperarm_' + s]; blob(R.on('upperarm_' + s), a[1] + .04, .13 * big, .2, (a[0] + g * .02, 0, a[2]), (1.1, 1), 8)
def treant(R, bk='bark_6a5a44', gl='glow_9dff6a', lf='leaves', big=1.1, seed=2, ant=1., leaf=True):
    J = R.J; r = np.random.default_rng(seed); y1, y2 = J['pelvis'][1], J['spine_03'][1]; z = J['spine_02'][2]; m = R.on('spine_01'); m.loft(bk, [(-.16, .12 * big), (0, .13 * big), (.12, .1 * big), (.26, .13 * big)], 10, (0, y1 + .04, z), rough=.12, seed=4); m = R.on('spine_03'); m.loft(bk, [(-.12, .12 * big), (.05, .19 * big), (.2, .2 * big), (.32, .1 * big)], 11, (0, y2, z), sc=(1.1, .8), rough=.12, seed=5); m.loft(gl, [(-.01, .035), (.02, .05), (.03, .01)], 7, (0, y2 + .08, z + .15 * big), (80, 0, 0))
    for i in range(9): a = r.uniform(-1, 1); spike(m, bk, .022, r.uniform(.15, .34) * big, (a * .17 * big, y2 + .2, z - .06), (-r.uniform(5, 60), 0, -a * 60), 6, -.05)
    h = J['head']; m = R.on('head'); m.loft(bk, [(-.12, .05), (-.04, .085), (.08, .1), (.18, .07), (.24, .02)], 9, (0, h[1], h[2] + .01), sc=(.85, 1.05), rough=.1, seed=6); [m.loft(gl, [(0, .016), (.01, .012)], 7, (x * .038, h[1] + .06, h[2] + .1), (85, x * 14, 0)) for x in (-1, 1)]; spike(m, bk, .03, .13, (0, h[1] - .01, h[2] + .09), (75, 0, 0), 6)
    for x in (-1, 1):
        for k in range(4): spike(m, bk, .026 - .003 * k, (.5 - .08 * k) * ant, (x * .05, h[1] + .13, h[2] - .01), (-8 - 16 * k, 0, -x * (22 + 20 * k)), 6, .10)
        if leaf: [m.card(lf, .2 * ant ** .5, .2 * ant ** .5, (x * (.12 + .055 * k) * ant, h[1] + (.42 - .055 * k) * ant, h[2] - .03 - .02 * k), (0, 50 * k * x, -x * 30)) for k in range(5)]; [m.loft(gl, [(-.02, .003), (0, .02), (.02, .003)], 6, (x * (.10 + .08 * k) * ant, h[1] + (.36 - .06 * k) * ant, h[2] + .01)) for k in range(3)]
    def f(m, b, g, L):
        q = {'upperarm': .05, 'lowerarm': .055, 'thigh': .078, 'calf': .07}[b] * big; m.loft(bk, [(-.02, q * .7), (L * .2, q * 1.1), (L * .6, q * .9), (L, q * .75)], 9, rough=.12, seed=int(r.integers(999)))
        for k in range(2): spike(m, bk, .014, .12 * big, (g * q * .7, L * (.3 + .35 * k), 0), (0, 0, -g * 55), 5)
        if leaf and b in ('upperarm', 'thigh'): m.card(lf, .28, .28, (g * .06, L * .1, 0), (0, 70, g * 20))
    limbs(R, f); hands(R, bk, .03, .15, claws=bk)
    for s, g in S2:
        a = J['foot_' + s]; m = R.on('foot_' + s); m.box(bk, (.1, .09, .16), (a[0], 0, a[2] + .03), bev=.03); [spike(m, bk, .03, .2, (a[0] + (k - 1) * .04, .035, a[2] + .07), (84, (k - 1) * 24, 0), 6) for k in range(3)]
def mutant(R, sk='leather_5a3a4a', pl='leather_2a2028', gl='glow_c6ff4a', big=1.1, seed=3, tail=False):
    J = R.J; r = np.random.default_rng(seed); y1, y2 = J['pelvis'][1], J['spine_03'][1]; z = J['spine_02'][2]; m = R.on('pelvis'); m.loft(sk, [(-.12, .1), (0, .14 * big), (.12, .1 * big)], 12, (0, y1, z)); m = R.on('spine_01'); m.loft(sk, [(-.02, .1 * big), (.1, .085 * big), (.24, .13 * big)], 12, (0, y1 + .06, z)); m = R.on('spine_03'); m.loft(sk, [(-.1, .13 * big), (.06, .2 * big), (.2, .2 * big), (.3, .1 * big)], 14, (0, y2, z), sc=(1.1, .85), rough=.05); [m.box(pl, (.30 * big - .05 * k, .05, .07), (0, y2 + .15 - .075 * k, z + .125 * big - .012 * k), (-14, 0, 0), bev=.02) for k in range(4)]; [m.loft(gl, [(-.05, .01), (0, .03 + .012 * k), (.05, .01)], 9, (x * .1 * big, y2 + .16 - .1 * k, z - .15 * big)) for x in (-1, 1) for k in range(3)]; [spike(m, pl, .024, .2 - .02 * k, (0, y2 + .26 - .09 * k, z - .14 * big), (-70, 0, 0), 5) for k in range(4)]
    h = J['head']; m = R.on('head'); m.loft(sk, [(-.08, .06), (0, .08), (.08, .09), (.15, .07), (.19, .02)], 12, (0, h[1], h[2] - .01), sc=(.85, 1.3)); m.loft(pl, [(0, .09), (.05, .08), (.1, .02)], 9, (0, h[1] + .1, h[2] - .02), (-20, 0, 0), sc=(.9, 1.3), smooth=False); [m.loft(gl, [(0, .013), (.008, .009)], 7, (x * (.028 + .016 * k), h[1] + .07 - .022 * k, h[2] + .1 - .012 * k), (80, x * 20, 0)) for x in (-1, 1) for k in range(2)]; [spike(m, pl, .013, .09, (x * .028, h[1] - .045, h[2] + .09), (150, 0, x * 12), 5) for x in (-1, 1)]
    def f(m, b, g, L):
        q = {'upperarm': .058, 'lowerarm': .052, 'thigh': .078, 'calf': .06}[b] * big; m.loft(sk, [(-.03, q * .6), (L * .12, q), (L * .4, q * 1.05), (L * .97, q * .6)], 11); m.loft(pl, [(L * .15, q * .8), (L * .3, q * 1.16), (L * .62, q * .9), (L * .7, q * .6)], 7, (0, 0, -.008), smooth=False)
        if b == 'lowerarm': spike(m, pl, .022, .3 * big, (g * q * .7, L * .3, 0), (0, 0, -g * 16), 5)
    limbs(R, f); hands(R, sk, .025, .13, claws=pl); feet(R, pl, .09, .26, .07)
def guardian(R, st='sandstone_c8a878', gd='gold', gl='glow_ffd25a', big=1.15, arms4=False):
    J = R.J; y1, y2 = J['pelvis'][1], J['spine_03'][1]; z = J['spine_02'][2]; m = R.on('pelvis'); m.loft(st, [(-.3, .21 * big), (-.05, .17 * big), (.08, .14 * big)], 12, (0, y1, z), smooth=False); m.loft(gd, [(.04, .152 * big), (.06, .16 * big), (.1, .15 * big)], 12, (0, y1, z), cap=False); m.box(gd, (.1, .42, .02), (0, y1 - .38, z + .19 * big), bev=.006); m = R.on('spine_01'); m.loft(st, [(0, .12 * big), (.2, .14 * big)], 12, (0, y1 + .07, z), sc=(1, .85)); m = R.on('spine_03'); m.loft(st, [(-.1, .14 * big), (.05, .2 * big), (.2, .21 * big), (.29, .1 * big)], 14, (0, y2, z), sc=(1.12, .8)); m.loft(gd, [(.1, .215 * big), (.2, .22 * big), (.27, .13 * big)], 18, (0, y2, z), sc=(1.13, .82)); m.loft(gl, [(0, .04), (.015, .03), (.02, .01)], 8, (0, y2 + .06, z + .165 * big), (82, 0, 0))
    h = J['head']; m = R.on('head'); m.loft(gd, [(-.09, .06), (-.02, .088), (.08, .095), (.15, .085)], 14, (0, h[1], h[2] + .02), sc=(.85, 1)); m.loft(st, [(-.16, .13), (.0, .14), (.12, .125), (.2, .07), (.22, .01)], 12, (0, h[1], h[2] - .035), sc=(1.05, .8), smooth=False); [m.box(gl, (.036, .012, .012), (x * .034, h[1] + .055, h[2] + .108), (0, x * 20, 0)) for x in (-1, 1)]; m.box(gd, (.024, .09, .03), (0, h[1] - .14, h[2] + .1), bev=.006); [m.box(gd, (.03, .34, .05), (x * .115, h[1] - .2, h[2] + .02), (0, 0, x * 4), bev=.008) for x in (-1, 1)]; spike(m, gd, .02, .13, (0, h[1] + .13, h[2] + .08), (50, 0, 0), 6, -.06)
    def f(m, b, g, L):
        q = {'upperarm': .056, 'lowerarm': .056, 'thigh': .085, 'calf': .07}[b] * big; m.loft(st, [(0, q * .8), (L * .15, q * 1.05), (L * .55, q), (L * .97, q * .72)], 10, smooth=False); [m.loft(gd, [(L * y, q * 1.1), (L * (y + .09), q * 1.08)], 10) for y in ((.72,) if b in ('lowerarm', 'calf') else (.35,))]
    limbs(R, f); hands(R, st, .03); feet(R, st, .11 * big, .28)
    for s, g in S2:
        a = J['upperarm_' + s]
        with R.seg('upperarm_' + s, a + [g * .01, .02, 0], a + np.array([g * .8, .6, 0])) as m: dome(m, gd, .1 * big, h=.6, lip=st)
    if arms4: # вторая пара рук повторяет движение первой
        for b in ('upperarm', 'lowerarm', 'hand'):
            for s, g in S2:
                for mt, d in R.on(f'{b}_{s}').g.items():
                    P = [p + np.array([g * .02, -.17, -.07]) for p in d[0]]; n0 = len(d[0])
                    for k in range(n0): d[0].append(P[k]); d[1].append(d[1][k]); d[2].append(d[2][k]); d[4].append(d[4][k]); d[3].append(d[3][k] - d[3][k].min() + d[5]); d[5] += len(P[k])
def drone(R, c1='metal_c4ccd2', c2='metal_2a2f36', gl='glow_ff5a4a'):
    y = R.J['pelvis'][1] + .25; m = R.on('pelvis'); m.loft(c1, [(-.1, .06), (-.05, .17), (.03, .19), (.09, .12), (.12, .03)], 12, (0, y, 0), smooth=False); m.loft(c2, [(-.02, .195), (.0, .21), (.02, .195)], 12, (0, y, 0)); m.loft(gl, [(0, .055), (.02, .045), (.03, .01)], 14, (0, y, .165), (88, 0, 0))
    for a in (45, 135, 225, 315):
        t = np.radians(a); p = (.32 * np.sin(t), y + .02, .32 * np.cos(t)); m.box(c2, (.03, .025, .2), (.22 * np.sin(t), y + .01, .22 * np.cos(t)), (0, a, 0)); m.loft(c1, [(-.03, .1), (0, .115), (.03, .1)], 14, p, cap=False); m.loft(gl, [(-.022, .03), (.0, .085), (.004, .02)], 12, p)
    [m.cyl(c2, .014, .16, (x * .06, y - .11, .1), (90, 0, 0), n=7) for x in (-1, 1)]
BODY = dict(
 droid=(droid, {}, {}), droid_dark=(droid, dict(c1='metal_4a5058', c2='metal_16181c', gl='glow_ff4a3a'), {}), drone=(drone, {}, {}),
 knight=(knight, {}, {}), golem_ice=(golem, dict(rk='rock_9fb4c8'), dict(arm=1.18, wide=.05)), golem_lava=(golem, dict(rk='rock_4a3a36', gl='glow_ff6a1a', cr='gem_ff7a2a', seed=7), dict(arm=1.18, wide=.05)),
 treant=(treant, {}, dict(arm=1.15)), mutant=(mutant, {}, dict(arm=1.12)), guardian=(guardian, {}, {}),
 b_city=(droid, dict(c1='metal_e0dcd2', c2='metal_1c2026', gl='glow_ff3a6a', big=1.45, cannon=True), dict(arm=1.15, wide=.06)),
 b_king=(knight, dict(st='metal_4a4e58', cl='wool_5a1420', gl='glow_7affc8', cr=True, big=1.18), dict(arm=1.06, wide=.03)),
 b_root=(treant, dict(bk='bark_4a4438', gl='glow_ff5ac8', big=1.35, seed=9, ant=1.6), dict(arm=1.3, wide=.04)),
 b_zero=(mutant, dict(sk='leather_6a2a4a', pl='metal_2a2a34', gl='glow_5affd0', big=1.35, seed=8), dict(arm=1.3, wide=.05)),
 b_ice=(golem, dict(rk='rock_b8cfe6', gl='glow_a0eaff', cr='gem_c8f2ff', big=1.4, sp=16, crownh=.34, seed=5), dict(arm=1.25, wide=.1)),
 b_lava=(golem, dict(rk='rock_2e2624', gl='glow_ffa02a', cr='gem_ff4a1a', big=1.5, sp=20, crownh=.26, seed=11), dict(arm=1.3, wide=.12)),
 b_sun=(guardian, dict(st='sandstone_8a8478', gl='glow_ffc02a', big=1.3, arms4=True), dict(arm=1.1, wide=.05)))
def save(name):
    from build import NAMES, PARENTS
    f, a, p = BODY[name]; J, names = pose(**p); R = Rig(J, names); f(R, **a); g = glb.GLB(); heads = np.array([J[n] for n in names]); root = glb.skeleton(g, names, PARENTS, heads); pr = R.prims(); g.node(name='Body', mesh=g.mesh('Body', pr), skin=0); g.j['scenes'][0]['nodes'] = [root, len(g.j['nodes']) - 1]; g.save(os.path.join(os.path.dirname(__file__), '../../game/art/characters', name + '.glb')); print(name, 'треугольников', sum(len(q['I']) for q in pr), 'материалов', len(pr))
if __name__ == '__main__':
    for n in sys.argv[1:] or BODY: save(n)
