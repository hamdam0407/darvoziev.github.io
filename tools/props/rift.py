"""Объекты восьми миров, оружие и питомцы: python3 tools/props/rift.py -> game/art/props/*.glb + rift.json"""
import os, sys, json, numpy as np; sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from kit import M, TILE
TILE.update(sandstone=2.6, sand=3, blocks=2.4, ice=2.6, basalt=2.4, lava=3, panel=2.4, hull=2.4, labtile=2, grate=1.6, tower=9, slab=2.6, moss=2.5, ash=3)
OUT = os.path.join(os.path.dirname(os.path.abspath(__file__)), '../../game/art/props'); ALL = {}
def prop(f): m = M(); f(m); ALL[f.__name__] = m; return f
def reg(name, f, *a, **k): m = M(); f(m, *a, **k); ALL[name] = m
UVQ = np.array([[0, 1], [1, 1], [1, 0], [0, 0]])
def panelq(m, mat, w, h, p, r=(0, 0, 0)):
    with m.at(p, r): m.quad(mat, [-w / 2, 0, 0], [w / 2, 0, 0], [w / 2, h, 0], [-w / 2, h, 0], uv=UVQ)
def ring(m, mat, r, w, d, p=(0, 0, 0), rr=(0, 0, 0), n=32, a0=0, a1=360):
    with m.at(p, rr):
        for i in range(n): t = np.radians(a0 + (i + .5) / n * (a1 - a0)); m.box(mat, (2 * np.pi * r * (a1 - a0) / 360 / n * 1.08, w, d), (r * np.cos(t), r * np.sin(t), 0), (0, 0, np.degrees(t) - 90), base=False)
def shard(m, mat, r, h, p=(0, 0, 0), rr=(0, 0, 0), n=6, seed=0): m.loft(mat, [(-.1, r * .8), (h * .55, r), (h, .01)], n, p, rr, smooth=False, rough=.12, seed=seed)
# ---------- город ----------
def shopq(m, k, w, h, p, r=0): # витрина k из картинки shop.png
    u, v = k % 4 / 4, k // 4 % 2 / 2
    with m.at(p, (0, r, 0)): m.quad('shop', [-w / 2, 0, 0], [w / 2, 0, 0], [w / 2, h, 0], [-w / 2, h, 0], uv=[[u + .002, v + .498], [u + .248, v + .498], [u + .248, v + .002], [u + .002, v + .002]])
def signv(m, k, h, p, r=0): # вывеска-лопатка на кронштейне, читается с двух сторон
    w = h / 7.2
    with m.at(p, (0, r, 0)):
        m.box('color_14181c', (w + .08, h + .08, .12), (w / 2 + .25, -.04, 0)); [m.box('metal', (.3, .05, .05), (.12, y, 0)) for y in (h * .15, h * .85)]
        for s in (1, -1): U = [[k / 8, 1], [(k + 1) / 8, 1], [(k + 1) / 8, 0], [k / 8, 0]]; x = w / 2 + .25; m.quad('signs2', [x - s * w / 2, 0, s * .065], [x + s * w / 2, 0, s * .065], [x + s * w / 2, h, s * .065], [x - s * w / 2, h, s * .065], uv=U)
def facade(m, w, d, seed): # первый этаж: ряд магазинов, пилоны, навесы, кондиционеры, трубы
    r = np.random.default_rng(seed); m.box('panel', (w, 3.6, d)); m.box('panel', (w + .5, .35, d + .5), (0, 3.4, 0)); m.box('color_3a3f42', (w + .5, .18, d + .5))
    for a, L, D in ((0, w, d), (90, d, w), (180, w, d), (270, d, w)):
        with m.at((0, 0, 0), (0, a, 0)):
            n = max(2, int(L / 3.4)); b = L / n; z = D / 2
            for i in range(n):
                x = (i + .5) * b - L / 2; k = int(r.integers(0, 8)); c = ['8a3a2a', '2a5a50', '7a6a3a', '3a4a6a', '6a2a4a'][r.integers(0, 5)]; shopq(m, k, b - .35, 3.1, (x, .18, z + .06))
                if r.random() < .6: m.quad('color_' + c, [x - b * .43, 2.3, z + 1.15], [x + b * .43, 2.3, z + 1.15], [x + b * .43, 2.62, z + .05], [x - b * .43, 2.62, z + .05], two=True); m.box('color_' + c, (b * .86, .2, .03), (x, 2.12, z + 1.15))
                if r.random() < .45: m.box('color_9aa0a0', (.8, .6, .4), (x + r.uniform(-.6, .6), 4.1 + r.uniform(0, 1.6), z + .2), bev=.04); m.cyl('metal', .03, 1.2, (x + .6, 3.6, z + .08), n=5)
                if r.random() < .4: signv(m, int(r.integers(0, 8)), 2.9, (x - b / 2, 3.9, z), -90)
            for i in range(n + 1): m.box('panel', (.34, 3.5, .3), (i * b - L / 2, 0, z + .1))
            m.cyl('metal', .07, 9, (L / 2 - .5, 0, z + .16), n=6)
def tower(m, w, d, H, neon, col, steps=2):
    y = 0
    for i in range(steps):
        k = 1 - i * .22; h = H * (.62 if i == 0 else .38 / max(1, steps - 1)); m.box('tower', (w * k, h, d * k), (0, y, 0)); [m.box('panel', (.3, h, .3), (x * w * k / 2, y, z * d * k / 2)) for x in (-1, 1) for z in (-1, 1)]; y += h; m.box('panel', (w * k + .5, .4, d * k + .5), (0, y - .2, 0)); m.box('emis_' + col, (w * k + .56, .1, d * k + .56), (0, y - .05, 0))
    m.cyl('metal', .12, H * .18, (w * .1, y, 0), n=6); m.box('emis_ff3a3a', (.2, .2, .2), (w * .1, y + H * .18, 0)); facade(m, w, d, int(H)); m.box('emis_' + col, (w + .54, .06, d + .54), (0, 3.72, 0)); panelq(m, neon, w * .7, w * .7 / 4, (0, 3.5, d / 2 + .25)); m.cbox((w + .3, 14, d + .3))
    if H > 26: panelq(m, neon, 1.7 * 4, 1.7, (w / 2 + .3, H * .3, 0), (0, 90, 90))
reg('tower_a', tower, 11, 11, 34, 'neon_1', 'ff4a9a'); reg('tower_b', tower, 13, 10, 24, 'neon_2', 'ffb04a', 3); reg('tower_c', tower, 9, 9, 42, 'neon_3', '4ad8ff', 3); reg('tower_d', tower, 14, 12, 18, 'neon_4', '8affc0')
@prop
def hovercar(m): m.loft('paint_8a2440', [(-.05, .3), (.12, .95), (.42, 1.), (.55, .8)], 12, sc=(.95, 2.3), p=(0, .45, 0)); m.loft('glass', [(0, .75), (.3, .62), (.42, .3)], 12, sc=(.9, 1.5), p=(0, .98, -.15)); [m.box('emis_4ad8ff', (.5, .05, .9), (x * .5, .38, z)) for x in (-1, 1) for z in (-1.2, 1.2)]; [m.box('emis_fff0c8', (.3, .09, .05), (x * .55, .78, 2.12)) for x in (-1, 1)]; m.box('emis_ff3a3a', (1.3, .06, .05), (0, .85, -2.2)); m.cbox((2, 1.4, 4.6))
@prop
def barrier(m): m.box('panel', (2.4, .9, .45), bev=.08); m.box('emis_ffb04a', (2.1, .08, .47), (0, .6, 0)); m.box('metal', (2.5, .12, .6)); m.cbox((2.4, 1., .5))
@prop
def vend(m): m.box('panel', (1.1, 2.1, .8), bev=.05); panelq(m, 'glasslit', .75, 1.3, (-.1, .6, .41)); m.box('emis_ff4a9a', (1., .14, .04), (0, 1.95, .41)); m.box('emis_4ad8ff', (.12, .4, .03), (.42, 1.1, .41)); m.cbox((1.1, 2.1, .8)); m.light((0, 1.3, 1.1), '#ff8ac0', 1.3, 5)
@prop
def streetneon(m): m.loft('metal', [(0, .18), (.3, .09), (5.2, .07)], 8); m.box('metal', (.1, .1, 1.7), (0, 5.15, .75)); m.box('emis_ffd8a0', (.22, .06, 1.1), (0, 5.08, 1.)); m.box('emis_ff4a9a', (.05, 2.2, .05), (.1, 1., 0)); m.cbox((.35, 5, .35)); m.light((0, 4.5, 1.), '#ffbe78', 2.2, 11)
@prop
def neongate(m): [m.box('panel', (1.2, 6.5, 1.2), (x * 5, 0, 0), bev=.12, col=True) for x in (-1, 1)]; m.box('panel', (11.4, 1.3, 1.3), (0, 6, 0), bev=.1); panelq(m, 'neon_3', 6.6, 1.65, (0, 5.95, .72)); panelq(m, 'neon_3', 6.6, 1.65, (0, 5.95, -.72), (0, 180, 0)); [m.box('emis_4ad8ff', (.08, 5.6, .08), (x * 4.36, .3, z)) for x in (-1, 1) for z in (-.6, .6)]; m.light((0, 4.5, 0), '#4ad8ff', 2., 12)
@prop
def hoload(m): m.loft('metal', [(0, .7), (.25, .6), (.3, .3)], 12); m.loft('emis_4ad8ff', [(.3, .4), (.34, .4)], 16); panelq(m, 'neon_4', 3.2, .8, (0, 2.2, 0)); panelq(m, 'neon_4', 3.2, .8, (0, 2.2, 0), (0, 180, 0)); m.box('emis_8affc0', (3.3, .03, .03), (0, 2.15, 0)); m.box('emis_8affc0', (3.3, .03, .03), (0, 3.05, 0)); m.cbox((1.3, 1.2, 1.3)); m.light((0, 2.4, .8), '#8affc0', 1.3, 7)
# ---------- разрушенное королевство ----------
def jag(m, mat, w, h, d, seed, p=(0, 0, 0), n=7):
    r = np.random.default_rng(seed)
    for i in range(n): x = (i + .5) / n * w - w / 2; hh = h * r.uniform(.45, 1.) if i not in (n // 2,) else h; m.box(mat, (w / n * 1.02, hh, d), (p[0] + x, p[1], p[2]))
@prop
def ruinwall(m): jag(m, 'stonewall', 6, 3.8, .8, 3); m.box('stonewall', (6.2, .5, 1.1)); [m.box('stonewall', (.7, .5, .6), (x, 0, z), (0, a, 8), bev=.06) for x, z, a in ((-2, 1.2, 20), (.6, 1.5, 60), (2.4, -1.3, 10))]; m.cbox((6, 3, .9))
@prop
def ruintower(m):
    r = np.random.default_rng(4); m.loft('stonewall', [(0, 3.4), (.6, 3.1), (7, 2.8), (7.4, 3.2), (8.2, 3.2)], 14, cap=False); m.loft('stonewall', [(8.2, 2.7), (.6, 2.5)], 14, cap=False)
    for i in range(14): a = i / 14 * 6.28; h = r.uniform(.3, 3.2) if i < 9 else .2; m.box('stonewall', (1.2, h, .6), (2.95 * np.sin(a), 8.1, 2.95 * np.cos(a)), (0, np.degrees(a), 0))
    [m.box('glowwin', (.5, 1.3, .1), (3.02 * np.sin(a), y, 3.02 * np.cos(a)), (0, np.degrees(a), 0)) for a, y in ((0., 5), (2., 3.4), (4, 5.6))]; m.box('color_14100c', (1.4, 2.4, .2), (0, 0, 3.12)); m.cbox((5.4, 9, 5.4))
@prop
def ruinarch(m): [m.box('stonewall', (1.1, 4.4, 1.2), (x * 2.6, 0, 0), bev=.08, col=True) for x in (-1, 1)]; ring(m, 'stonewall', 2.6, 1., 1.15, (0, 4.3, 0), n=13, a0=0, a1=180); m.box('stonewall', (1., .7, 1.3), (0, 6.7, 0), bev=.05); [m.box('stonewall', (.9, .6, .7), (x, 0, 1.4), (0, 40, 0), bev=.08) for x in (-1.8, 2.9)]
@prop
def keep(m):
    m.box('stonewall', (24, 11, 9), (0, 0, -4.5)); [m.loft('stonewall', [(0, 3.4), (13, 3), (13.6, 3.6), (15, 3.6)], 12, (x * 12, 0, -1)) for x in (-1, 1)]; [m.loft('roof', [(15, 3.8), (21, .05)], 12, (x * 12, 0, -1), cap=False) for x in (-1, 1)]
    [m.box('stonewall', (1.3, 1.2, 1), (-10.4 + i * 2.6, 11, -.6)) for i in range(9)]; m.box('color_100c0a', (4.6, 6.2, .3), (0, 0, .05)); ring(m, 'stonewall', 2.6, .8, .7, (0, 5.4, .1), n=11, a0=0, a1=180); [m.box('stonewall', (.8, 5.6, .7), (x * 2.7, 0, .1)) for x in (-1, 1)]; [m.box('glowwin', (.8, 2.4, .1), (x, 6.6, .03)) for x in (-8, -5.4, 5.4, 8)]
    for i in range(6): m.box('metal', (.12, 6, .1), (-2 + i * .8, 0, .25))
    m.cbox((24, 12, 9), (0, 0, -4.5)); m.cbox((6.4, 14, 6.4), (12, 0, -1)); m.cbox((6.4, 14, 6.4), (-12, 0, -1))
@prop
def banner(m): m.cyl('metal', .05, 4.4, n=6); m.box('metal', (1.3, .06, .06), (0, 4.2, 0)); m.quad('wool_6a1a24', [-.55, 1.5, .05], [.55, 1.3, .05], [.6, 4.15, .05], [-.6, 4.15, .05], two=True); m.loft('gold', [(0, .2), (.02, .2)], 10, (0, 3.1, .07), (90, 0, 0)); m.cbox((.2, 3, .2))
@prop
def kingstatue(m): m.box('stonewall', (2.4, 1.2, 2.4), bev=.1, col=True); m.loft('stonewall', [(1.2, .85), (2.6, .55), (3.6, .72), (4.1, .4), (4.3, .18)], 10, sc=(1, .75), rough=.05, smooth=False); m.loft('stonewall', [(4.25, .2), (4.5, .3), (4.8, .24), (4.95, .05)], 9, smooth=False); [m.loft('stonewall', [(0, .02), (.4, .05)], 5, (.24 * np.sin(a), 5.2, .24 * np.cos(a)), (180, 0, 0)) for a in np.linspace(0, 5.2, 6)]; m.box('stonewall', (.22, 2.6, .1), (0, 1.3, .8), bev=.03); m.box('stonewall', (.9, .16, .16), (0, 3.4, .8))
# ---------- волшебный лес ----------
def bigtree(m, seed, h=11):
    r = np.random.default_rng(seed); bd = lambda y: (np.sin(y * .5 + seed) * .5, 0, np.cos(y * .37) * .4); m.loft('bark', [(-.4, 1.9), (.4, 1.25), (2, .9), (h * .6, .62), (h * .85, .3)], 11, rough=.12, seed=seed, bend=bd)
    for i in range(7): a = i / 7 * 6.28; m.loft('bark', [(0, .42), (1.4, .26), (2.8, .05)], 7, (1. * np.sin(a), .55, 1. * np.cos(a)), (np.cos(a) * 112, 0, -np.sin(a) * 112))
    for i in range(6):
        a = r.uniform(0, 6.28); y = h * r.uniform(.45, .8); L = r.uniform(2.4, 4.2); b = np.array(bd(y)); m.loft('bark', [(0, .3), (L, .08)], 6, (b[0], y, b[2]), (np.cos(a) * 58, 0, -np.sin(a) * 58)); c = b + [np.sin(a) * L * .85, y + L * .53, np.cos(a) * L * .85]
        for k in range(4): m.card('mleaf', 3.4, 3.2, (c[0] + r.uniform(-.8, .8), c[1] - 1.2 + r.uniform(-.5, .5), c[2] + r.uniform(-.8, .8)), (r.uniform(-25, 25), r.uniform(0, 180), 0))
        m.loft('emis_7affd0', [(-.12, .01), (0, .1), (.12, .01)], 6, (c[0], c[1] - 1.5, c[2]))
    for i in range(6): a = r.uniform(0, 6.28); y = r.uniform(.8, 3.5); m.loft('emis_5ae0c0', [(0, .02), (.05, .22), (.1, .02)], 8, (.95 * np.sin(a), y, .95 * np.cos(a)))
    m.cbox((1.9, 6, 1.9))
reg('mtree_a', bigtree, 1); reg('mtree_b', bigtree, 5, 14)
def shroom(m, k, c1, c2): m.loft('bone', [(0, .22 * k), (.6 * k, .13 * k), (1.5 * k, .12 * k)], 9, bend=lambda y: (.12 * y * y / k, 0, 0)); x = .12 * 2.25 * k; m.loft('color_' + c1, [(1.35 * k, .82 * k), (1.5 * k, .85 * k), (1.75 * k, .6 * k), (1.95 * k, .2 * k), (1.98 * k, .01)], 16, (x, 0, 0)); m.loft('emis_' + c2, [(1.34 * k, .8 * k), (1.38 * k, .2 * k)], 16, (x, 0, 0), cap=False); [m.loft('emis_' + c2, [(0, .07 * k), (.03 * k, .05 * k), (.04 * k, .01)], 7, (x + .55 * k * np.sin(a), 1.76 * k, .55 * k * np.cos(a)), (np.cos(a) * 40, 0, -np.sin(a) * 40)) for a in (0, 1.4, 2.6, 4, 5.2)]
reg('shroom_a', shroom, 1.6, '5a2a7a', 'ff8af0'); reg('shroom_b', shroom, .55, '2a5a7a', '6af0ff')
@prop
def runestone(m): m.loft('rock', [(0, .75), (1.4, .62), (2.6, .42), (3., .1)], 6, sc=(1, .5), smooth=False, rough=.08); panelq(m, 'runeglow', .9, .9, (0, 1.05, .36), (-4, 0, 0)); [m.box('emis_7affd0', (.05, .26, .03), (x, .45, .40)) for x in (-.2, 0, .2)]; m.cbox((1.3, 3, .8)); m.light((0, 1.5, .9), '#7affd0', 1.4, 6)
@prop
def rootarch(m):
    for z in (-.7, 0, .7):
        P = [(np.cos(t) * 3.1, np.sin(t) * 4.4) for t in np.linspace(0, np.pi, 12)]
        for a, b in zip(P[:-1], P[1:]): L = np.hypot(b[0] - a[0], b[1] - a[1]); m.loft('bark', [(-.12, .34), (L + .12, .32)], 7, (a[0], a[1], z + .25 * np.sin(a[0])), (0, 0, -np.degrees(np.arctan2(b[0] - a[0], b[1] - a[1]))), rough=.12, seed=int(abs(a[0]) * 9))
    [m.loft('emis_7affd0', [(-.1, .01), (0, .08), (.1, .01)], 6, (x, y, .6)) for x, y in ((-2, 2.6), (0, 3.7), (2.1, 2.5))]; [m.cbox((1.2, 4, 2), (x * 3.1, 0, 0)) for x in (-1, 1)]
@prop
def glowflower(m): [(m.box('color_2a5a3a', (.02, .3 + .1 * i, .02), (.12 * np.sin(i * 2.4), 0, .12 * np.cos(i * 2.4))), m.loft('emis_' + c, [(0, .015), (.05, .07), (.09, .02)], 6, (.12 * np.sin(i * 2.4), .3 + .1 * i, .12 * np.cos(i * 2.4)))) for i, c in enumerate(('9ad0ff', 'ff9af0', '9affd8', 'fff0a0'))]
# ---------- лаборатория и станция ----------
@prop
def tank(m): m.loft('metal', [(0, .85), (.4, .8), (.45, .7)], 16); m.loft('metal', [(2.7, .7), (2.8, .8), (3.1, .8), (3.2, .5)], 16); m.loft('tankglass', [(.45, .66), (2.7, .66)], 20, cap=False); [m.box('metal', (.08, 2.3, .08), (.68 * np.sin(a), .45, .68 * np.cos(a))) for a in (.8, 2.35, 3.9, 5.5)]; m.loft('leather_4a2a3a', [(.8, .05), (1.2, .2), (1.7, .24), (2., .14), (2.2, .16), (2.35, .04)], 9, rough=.1, sc=(1, .7)); m.loft('emis_5affd0', [(.44, .6), (.47, .6)], 16); m.cbox((1.6, 3.2, 1.6)); m.light((0, 1.5, 1.2), '#5affd0', 1.6, 6)
@prop
def console(m): m.box('panel', (1.8, .9, .7), bev=.05); m.box('metal', (1.9, .08, .85), (0, .88, .05), (14, 0, 0)); m.box('emis_4ad8ff', (1.4, .02, .4), (0, .97, .1), (14, 0, 0)); panelq(m, 'screen', 1.5, .8, (0, 1.15, -.22), (-8, 0, 0)); m.box('metal', (1.6, .9, .05), (0, 1.1, -.28), (-8, 0, 0)); m.cbox((1.8, 1.8, .8)); m.light((0, 1.6, .7), '#6ad0ff', 1., 4.5)
@prop
def pipes(m): [(m.cyl('metal', .16 - .03 * i, 3.4, (-.6 + .45 * i, 0, 0), n=10), m.loft('metal', [(0, .2), (.1, .2)], 10, (-.6 + .45 * i, .8 + .5 * i, 0))) for i in range(4)]; m.box('emis_ffb04a', (.06, .3, .06), (.1, 1.4, .16)); m.cbox((2, 3.4, .5))
@prop
def reactor(m): m.loft('panel', [(0, 2.2), (.6, 2.), (.8, 1.4)], 16); m.loft('panel', [(4.4, 1.4), (4.7, 2.), (5.4, 2.2)], 16); m.loft('emis_6affe0', [(.8, .55), (2.6, .8), (4.4, .55)], 14); [ring(m, 'metal', 1.25, .14, .2, (0, y, 0), (90, 0, 0), 24) for y in (1.6, 2.6, 3.6)]; [m.box('metal', (.2, 3.7, .2), (1.3 * np.sin(a), .75, 1.3 * np.cos(a))) for a in np.linspace(0, 6.28, 7)[:-1]]; m.cbox((3.6, 5, 3.6)); m.light((0, 2.6, 2.4), '#6affe0', 3., 13)
@prop
def server(m): m.box('panel', (.9, 2.3, .9), bev=.03); [m.box('emis_' + ('4aff9a' if (i * 7) % 3 else 'ff5a4a'), (.06, .03, .02), (-.28 + .14 * (i % 5), .5 + .17 * (i // 5) * 2, .455)) for i in range(25)]; [m.box('metal', (.8, .03, .03), (0, .4 + .34 * i, .45)) for i in range(6)]; m.cbox((.9, 2.3, .9))
@prop
def cryo(m):
    with m.at((0, 1.15, 0), (-65, 0, 0)): m.box('hull', (1.1, 2.3, .5), (0, -1.1, -.3), bev=.1); m.loft('tankglass', [(-.95, .3), (-.8, .42), (.8, .42), (.95, .3)], 14, sc=(1, .6)); m.box('emis_9fdcff', (.9, .04, .06), (0, 1.02, .02))
    m.box('metal', (1.2, .5, 1.6)); m.cbox((1.2, 1.2, 2.4)); m.light((0, 1.6, .3), '#9fdcff', .9, 4)
@prop
def ceillamp(m): m.box('metal', (1.8, .1, .4)); m.box('emis_dff4ff', (1.6, .04, .28), (0, -.03, 0)); m.light((0, -.6, 0), '#d8f0ff', 2.2, 9)
@prop
def redlamp(m): m.box('metal', (.4, .12, .4)); m.loft('emis_ff4a3a', [(-.14, .06), (-.1, .13), (0, .14)], 10); m.light((0, -.5, 0), '#ff5a48', 1.8, 8)
@prop
def antenna(m): m.loft('hull', [(0, 1.1), (.5, .8), (.6, .2), (3, .14)], 10); m.loft('hull', [(0, .12), (.25, .9), (.75, 1.6)], 18, (0, 3., 0), (48, 0, 0), cap=False); m.loft('hull', [(.75, 1.58), (.27, .88), (.03, .1)], 18, (0, 3., 0), (48, 0, 0), cap=False); m.cyl('metal', .03, 1.3, (0, 3.05, 0), (48, 0, 0), n=5); m.cbox((2, 3, 2))
@prop
def solar(m): m.cyl('metal', .12, 2.2, n=8); [m.box('glass_night', (2.6, .06, 1.6), (x * 1.5, 2.2, 0), (28, 0, 0)) for x in (-1, 1)]; [m.box('metal', (2.7, .04, .06), (x * 1.5, 2.2 + .37 * q, q * -.7), (28, 0, 0)) for x in (-1, 1) for q in (-1, 0, 1)]; m.cbox((.4, 2, .4))
@prop
def spacewin(m):
    for x in (-2.4, 0, 2.4): m.box('hull', (.3, 3.4, .4), (x, 0, 0), bev=.05)
    for y in (0, 3.2): m.box('hull', (5.2, .3, .45), (0, y, 0), bev=.05)
    m.quad('tankglass', [-2.4, .2, 0], [2.4, .2, 0], [2.4, 3.3, 0], [-2.4, 3.3, 0]); m.cbox((5.2, 3.5, .4))
@prop
def generator(m): m.loft('panel', [(0, .8), (.25, .8), (.35, .5)], 8, smooth=False); m.loft('emis_ff5a4a', [(.35, .22), (1.1, .34), (1.85, .22)], 8); m.loft('panel', [(1.85, .5), (1.95, .7), (2.2, .5)], 8, smooth=False); [m.box('metal', (.1, 1.6, .1), (.52 * np.sin(a), .3, .52 * np.cos(a))) for a in (0, 1.57, 3.14, 4.71)]
# ---------- лёд, вулкан, храм ----------
@prop
def icespike(m): shard(m, 'ice', .7, 4.2, seed=1); shard(m, 'ice', .45, 2.6, (.7, 0, .2), (8, 0, -18), seed=2); shard(m, 'ice', .4, 2.2, (-.6, 0, .3), (10, 0, 20), seed=3); shard(m, 'ice', .32, 1.6, (.1, 0, .8), (28, 0, 0), seed=4); m.cbox((1.4, 3, 1.4))
@prop
def icearch(m):
    P = [(np.cos(t) * 3.6, np.sin(t) * 5) for t in np.linspace(0, np.pi, 10)]
    for i, (a, b) in enumerate(zip(P[:-1], P[1:])): L = np.hypot(b[0] - a[0], b[1] - a[1]); m.loft('ice', [(-.25, .8), (L / 2, .95), (L + .25, .8)], 7, (a[0], a[1], 0), (0, 0, -np.degrees(np.arctan2(b[0] - a[0], b[1] - a[1]))), rough=.12, seed=i, smooth=False)
    [m.loft('ice', [(0, .01), (.9 + .3 * (i % 2), .12)], 5, (x, y - 1.3, 0)) for i, (x, y) in enumerate(((-1.4, 4.4), (-.4, 4.8), (.7, 4.7), (1.7, 4.2)))]; [m.cbox((1.8, 4, 1.8), (x * 3.6, 0, 0)) for x in (-1, 1)]
@prop
def longboat(m):
    for i in range(9): z = -4 + i; w = 1.5 * np.sin(np.pi * (i + 1) / 10) ** .6; h = .9 + .12 * (i - 4) ** 2 * .5; [m.box('planks', (.14, h, 1.08), (x * w, 0, z), (0, 0, x * -18)) for x in (-1, 1)]; m.box('planks', (w * 1.8, .1, 1.04), (0, .25, z))
    m.cyl('bark', .13, 5, (0, .2, 0), n=7); m.quad('wool_8a8a90', [-1.6, 2., .1], [1.5, 1.6, .3], [1.7, 4.8, .1], [-1.7, 4.8, .1], two=True); m.box('bark', (3.6, .12, .12), (0, 4.8, 0)); [m.loft('bark', [(0, .24), (1.6, .14), (2.4, .02)], 7, (0, .6, z), (a, 0, 0)) for z, a in ((4.3, 28), (-4.3, -28))]; shard(m, 'ice', .8, 1.8, (1.4, 0, 2), (0, 0, -20), seed=3); shard(m, 'ice', .6, 1.4, (-1.5, 0, -2), (0, 0, 22), seed=5); m.cbox((3, 1.6, 9))
def bas(m, seed, n, h):
    r = np.random.default_rng(seed)
    for i in range(n): a = r.uniform(0, 6.28); q = 1.5 * r.uniform(0, 1) ** .5; m.loft('basalt', [(-.3, .46), (h * r.uniform(.4, 1.) * (1.15 - q * .35), .44)], 6, (q * np.sin(a), 0, q * np.cos(a)), smooth=False)
    m.cbox((3, h * .8, 3))
reg('basalt_a', bas, 1, 14, 4.5); reg('basalt_b', bas, 2, 9, 2.2)
@prop
def ribs(m):
    for i in range(6): [m.loft('bone', [(0, .17), (1.6, .2), (3., .12), (4., .02)], 7, (x * .4, .1, -4 + i * 1.6), (0, 0, x * -48), bend=(lambda y, x=x: (-x * .16 * y * y * .8, 0, 0))) for x in (-1, 1)]
    [m.loft('bone', [(-.4, .3), (0, .36), (.5, .26)], 8, (0, .3, -5 + i * .95), (90, 0, 0)) for i in range(12)]; m.loft('bone', [(0, .5), (.8, .75), (1.6, .5), (2.6, .28)], 9, (0, .5, 6.2), (90, 0, 0), sc=(1, .75)); [m.loft('birch', [(0, .16), (1.4, .02)], 6, (x * .4, 1., 6.3), (-55, 0, -x * 25)) for x in (-1, 1)]; [m.loft('color_100804', [(0, .14), (.05, .1)], 8, (x * .38, .85, 7.4), (30, x * 40, 0)) for x in (-1, 1)]; m.cbox((1.6, 1, 11))
@prop
def forge(m): m.box('basalt', (3, 1.1, 1.8), bev=.12); m.box('lavaglow', (2.2, .06, 1.1), (0, 1.09, 0)); m.box('basalt', (3, 2.6, .5), (0, 1, -.9)); m.box('metal', (.5, .5, .5), (2.6, 0, .4)); m.box('metal', (.95, .25, .4), (2.6, .5, .4), bev=.05); m.cbox((3, 1.6, 1.8)); m.cbox((1, .8, .6), (2.6, 0, .4)); m.light((0, 1.8, .4), '#ff8a3a', 2.8, 9)
@prop
def tcolumn(m): m.box('blocks', (2., .6, 2.), bev=.06); m.loft('sandstone', [(.6, .74), (5.4, .62)], 16); [m.loft('gold', [(y, .72 - .02 * i), (y + .14, .72 - .02 * i)], 16) for i, y in enumerate((.7, 2.8, 5.1))]; m.loft('sandstone', [(5.4, .66), (5.9, 1.05), (6.1, 1.05)], 16); m.box('blocks', (2.2, .5, 2.2), (0, 6.1, 0)); m.cbox((1.6, 6, 1.6))
@prop
def tcolbroken(m): m.box('blocks', (2., .6, 2.), bev=.06); m.loft('sandstone', [(.6, .74), (2.1, .70), (2.6, .3)], 12, rough=.06); m.loft('sandstone', [(0, .66), (2.6, .62)], 14, (2.1, .6, 1.), (90, 60, 0)); m.cbox((1.7, 2.4, 1.7)); m.cbox((1.2, 1.2, 2.4), (2.9, 0, 1.6), (0, 60, 0))
@prop
def sphinx(m): m.box('blocks', (3.4, 1.2, 7), bev=.08, col=True); m.loft('sandstone', [(-3, .7), (-2, 1.15), (1.5, 1.05), (2.4, .8)], 12, (0, 2.1, 0), (90, 0, 0)); [m.box('sandstone', (.6, .55, 2.6), (x * .8, 1.2, 2.2), bev=.15) for x in (-1, 1)]; m.loft('sandstone', [(2.4, .85), (3.4, .7), (4., .5)], 12, (0, 0, 2.)); m.loft('sandstone', [(3.6, 1.), (4.4, .95), (5.2, .75), (5.5, .1)], 10, (0, 0, 1.9), smooth=False); m.loft('gold', [(3.9, .5), (4.4, .62), (5., .5)], 14, (0, 0, 2.35)); [m.box('emis_ffd25a', (.2, .07, .05), (x * .22, 4.55, 2.95), (0, x * 16, 0)) for x in (-1, 1)]; m.cbox((2.4, 4, 5), (0, 1, 0))
@prop
def obelisk(m): m.box('blocks', (2.2, .7, 2.2), bev=.06); m.loft('sandstone', [(.7, 1.05), (7.4, .62), (8.4, .02)], 4, a0=np.pi / 4, smooth=False); [m.box('emis_ffd25a', (.28, .28, .04), (0, 1.6 + i * .8, .73 - .038 * i)) for i in range(6)]; m.loft('gold', [(7.3, .66), (8.45, .03)], 4, a0=np.pi / 4, smooth=False); m.cbox((1.8, 7, 1.8))
@prop
def brazier(m): m.loft('gold', [(0, .4), (.08, .36), (.14, .1), (.9, .08), (1.05, .3), (1.3, .46), (1.34, .42)], 12); m.loft('emis_ffb04a', [(1.28, .38), (1.38, .2), (1.42, .02)], 10); m.cbox((.7, 1.3, .7)); m.light((0, 1.9, 0), '#ffb060', 2.4, 9)
@prop
def pyramid(m): [m.box('blocks', (26 - i * 3.6, 1.8, 26 - i * 3.6), (0, i * 1.8, 0)) for i in range(6)]; m.box('sandstone', (5, 4.6, 2), (0, 0, 13)); m.box('color_120c06', (2.4, 3.6, .3), (0, 0, 14)); m.box('emis_ffd25a', (2.6, .12, .3), (0, 3.7, 14)); m.loft('gold', [(10.8, 4.5), (15, .05)], 4, a0=np.pi / 4, smooth=False); m.cbox((26, 6, 26)); m.cbox((5, 5, 2), (0, 0, 13))
# ---------- общее ----------
@prop
def chest(m): m.box('parquet', (1., .5, .62), bev=.03); [m.box('gold', (.07, .52, .65), (x * .4, 0, 0)) for x in (-1, 1)]; m.box('gold', (1.02, .06, .64), (0, .46, 0)); m.box('gold', (.16, .2, .05), (0, .36, .32)); m.box('emis_ffe08a', (.05, .07, .03), (0, .42, .35)); m.cbox((1, .8, .62))
@prop
def chestlid(m): m.loft('parquet', [(-.5, .31), (.5, .31)], 14, (0, 0, .31), (0, 0, 90), a0=np.pi / 2); [m.loft('gold', [(-.035, .325), (.035, .325)], 14, (x * .4, 0, .31), (0, 0, 90)) for x in (-1, 1)]
@prop
def urn(m): m.loft('gold', [(0, .16), (.04, .15), (.1, .2), (.45, .3), (.66, .22), (.72, .14), (.8, .19)], 12, rough=.0)
@prop
def crate_s(m): m.box('panel', (.95, .85, .95), bev=.07); [m.box('emis_ffb04a', (.6, .05, .02), (0, .4, z * .48)) for z in (-1, 1)]; [m.box('metal', (.12, .87, .12), (x * .44, 0, z * .44)) for x in (-1, 1) for z in (-1, 1)]
@prop
def gcrystal(m): [m.loft('emis_' + c, [(-.1, .1 * k), (.5 * k, .15 * k), (.95 * k, .01)], 6, p, r, smooth=False) for k, c, p, r in ((1.3, '6ad0ff', (0, 0, 0), (0, 0, 0)), (.8, '4ab0f0', (.2, 0, .05), (6, 0, -26)), (.7, '8ae0ff', (-.2, 0, .1), (10, 0, 28)), (.6, '4ab0f0', (0, 0, -.2), (-30, 0, 0)))]
@prop
def bpot(m): m.loft('stonewall', [(0, .2), (.3, .36), (.55, .34), (.7, .2), (.8, .26)], 10); m.loft('metal', [(.4, .37), (.46, .37)], 10, cap=False)
@prop
def portalring(m): ring(m, 'stonewall', 2.3, .5, .55, (0, 2.5, 0), n=22); ring(m, 'emis_7ad8ff', 2.02, .08, .3, (0, 2.5, 0), n=28); [m.loft('crystal', [(-.12, .1), (.16, .14), (.5, .01)], 6, (2.6 * np.cos(a), 2.5 + 2.6 * np.sin(a), 0), (0, 0, np.degrees(a) - 90), smooth=False) for a in np.linspace(.5, 2.64, 5)]; m.box('stonewall', (3.4, .5, 1.8), bev=.08); [m.cbox((.8, 4, .8), (x * 2.4, 0, 0)) for x in (-1, 1)]
@prop
def pedestal(m): m.loft('slab', [(0, 1.5), (.12, 1.5), (.14, 1.35), (.26, 1.3)], 28); m.loft('emis_7ad8ff', [(.255, 1.18), (.27, 1.18)], 28); m.loft('slab', [(.26, 1.12), (.285, 1.12)], 28); m.cbox((2.6, .28, 2.6))
@prop
def pillar_hub(m): m.box('slab', (1.4, .5, 1.4), bev=.08); m.loft('slab', [(.5, .5), (7, .42)], 14); [m.loft('gold', [(y, .56), (y + .1, .54)], 14) for y in (.5, 3.6, 6.9)]; m.box('slab', (1.4, .5, 1.4), (0, 7, 0), bev=.08); m.loft('crystal', [(7.6, .05), (8.1, .3), (9., .01)], 6, smooth=False); m.cbox((1.2, 7, 1.2))
def wire(m, L, h, sag, n=14, lamps=0, cols=('ffc878',)): # провод через улицу, с лампочками
    P = [((i / n - .5) * L, h - sag * (1 - (2 * i / n - 1) ** 2), 0) for i in range(n + 1)]
    for a, b in zip(P[:-1], P[1:]): l = np.hypot(b[0] - a[0], b[1] - a[1]); m.box('color_0c0e10', (l * 1.02, .03, .03), ((a[0] + b[0]) / 2, (a[1] + b[1]) / 2, 0), (0, 0, np.degrees(np.arctan2(b[1] - a[1], b[0] - a[0]))), base=False)
    for i in range(1, lamps + 1): q = P[i * n // (lamps + 1)]; m.loft('emis_' + cols[i % len(cols)], [(-.2, .03), (-.12, .1), (-.03, .07), (0, .02)], 6, (q[0], q[1], 0))
@prop
def wires_a(m): [wire(m, 21, 8.6 + i * .35, 1.1 + .25 * i) for i in range(3)]
@prop
def wires_b(m): wire(m, 21, 6.6, 1.3, 16, 7, ('ffc878', 'ff8a5a')); m.light((0, 5.1, 0), '#ffb878', 1.5, 9)
@prop
def trafficlight(m): m.cyl('metal', .08, 5.4, n=8); m.box('metal', (3.6, .1, .1), (-1.8, 5.2, 0)); [(m.box('color_14181a', (.34, .95, .26), (x, 4.75, 0), bev=.04), m.box('emis_ff3a2a', (.2, .2, .02), (x, 5.38, .14)), m.box('color_3a3014', (.2, .2, .02), (x, 5.12, .14)), m.box('emis_28ff9a' if x > -1 else 'color_103a24', (.2, .2, .02), (x, 4.86, .14))) for x in (0, -3.3)]; m.cbox((.3, 5, .3)); m.light((-3.3, 5.1, .7), '#ff5a48', .9, 5)
@prop
def stall(m): # ларёк с лапшой
    m.box('planks_7a5a40', (2.6, 1., 1.), bev=.03); m.box('color_c8b48a', (2.8, .06, 1.2), (0, 1., 0)); [m.box('planks_5a4030', (.08, 2.5, .08), (x * 1.3, 0, z * .5)) for x in (-1, 1) for z in (-1, 1)]; m.quad('color_9a3028', [-1.6, 2.35, 1.2], [1.6, 2.35, 1.2], [1.6, 2.75, 0], [-1.6, 2.75, 0], two=True); m.quad('color_9a3028', [1.6, 2.35, -1.], [-1.6, 2.35, -1.], [-1.6, 2.75, 0], [1.6, 2.75, 0], two=True)
    for i in range(5): m.box('color_e8dcc0' if i % 2 else 'color_9a3028', (.58, .42, .02), (-1.2 + i * .6, 1.93, 1.18))
    [m.loft('emis_ff7a3a', [(-.22, .06), (-.12, .17), (.08, .17), (.2, .06)], 10, (x, 1.75, 1.25)) for x in (-1.45, 1.45)]; [m.cyl('metal', .2, .26, (x, 1.06, -.1), n=12) for x in (-.8, -.2)]; [m.cyl('color_e0d8c8', .09, .07, (.4 + i * .22, 1.06, .2), n=8) for i in range(3)]; [m.cyl('color_6a3a24', .17, .06, (x, .55, 1.25), n=10) or m.cyl('metal', .03, .55, (x, 0, 1.25), n=6) for x in (-.8, 0, .8)]; panelq(m, 'neon_2', 2., .5, (0, 2.62, .42)); m.cbox((2.7, 2.2, 1.2)); m.light((0, 1.9, 1.5), '#ff9a50', 1.7, 7)
def car(m, c, taxi=False): # обычная машина у тротуара, вдоль z
    m.loft('paint_' + c, [(.0, .84), (.2, .92), (.46, .9), (.58, .8)], 18, (0, .32, 0), sc=(1., 2.35)); m.loft('glass', [(0, .78), (.3, .66), (.48, .56)], 16, (0, .86, -.15), sc=(1., 1.55)); m.loft('paint_' + c, [(0, .57), (.05, .5)], 16, (0, 1.33, -.15), sc=(1., 1.5))
    for x in (-1, 1):
        for z in (-1.3, 1.3): m.loft('color_0e1012', [(-.12, .28), (-.09, .33), (.09, .33), (.12, .28)], 14, (x * .78, .33, z), (0, 0, 90)); m.loft('metal', [(0, .2), (.02, .17)], 10, (x * .9, .33, z), (0, 0, -90 * x))
        m.box('emis_fff0c8', (.3, .13, .06), (x * .5, .62, 1.98)); m.box('emis_ff2a20', (.34, .1, .06), (x * .5, .68, -2.02)); m.box('color_14181a', (.16, .12, .1), (x * .93, .95, .75))
    m.box('color_14181a', (1., .16, .06), (0, .42, 2.08))
    if taxi: m.box('emis_ffd040', (.5, .16, .16), (0, 1.38, -.15))
    m.cbox((1.8, 1.4, 4.2))
reg('car_a', car, '6a1c1c'); reg('car_b', car, '1c2c3c'); reg('car_c', car, 'b08420', True); reg('car_d', car, 'a8aca8')
@prop
def bin(m): m.loft('color_2a4038', [(0, .3), (.95, .36), (1., .38), (1.06, .3), (1.12, .05)], 12); m.box('color_101412', (.36, .12, .04), (0, .82, .34)); [m.loft('color_16181a', [(0, .2), (.2, .3), (.4, .2), (.5, .05)], 8, (x, 0, z), rough=.12, seed=i) for i, (x, z) in enumerate([(.62, .1), (.55, -.45)])]; m.cbox((.8, 1.1, .8))
@prop
def bollard(m): m.cyl('metal', .08, .85, n=8); m.box('emis_ffb04a', (.17, .05, .17), (0, .72, 0))
@prop
def planter(m): m.box('panel', (1.8, .5, .6), bev=.04); [m.card('leaves', .9, .9, (x, .4, 0), (0, a, 0)) for x in (-.5, 0, .5) for a in (20, 110)]; m.cbox((1.8, 1., .6))
@prop
def coin(m): m.loft('gold', [(-.02, .1), (-.016, .13), (.016, .13), (.02, .1)], 14, rr=None or (0, 0, 0)) if False else m.loft('gold', [(-.02, .1), (-.016, .13), (.016, .13), (.02, .1)], 14)
@prop
def gem(m): m.loft('emis_b48aff', [(-.16, .01), (0, .12), (.07, .1), (.09, .01)], 6, smooth=False)
@prop
def shardkey(m): m.loft('emis_7ae8ff', [(-.4, .01), (0, .15), (.4, .01)], 5, smooth=False); ring(m, 'gold', .3, .03, .03, n=18)
# ---------- оружие: рукоять в начале координат, клинок вдоль +y ----------
def grip(m, l=.2, mt='leather_2a1a10', g='gold'): m.cyl(mt, .017, l, (0, -l / 2, 0), n=8); m.loft(g, [(-.02, .01), (0, .028), (.03, .012)], 8, (0, -l / 2 - .02, 0))
def blade(m, mat, l, w, t, y=.12, tip=.16, x=0): # ромбическое сечение
    m.loft(mat, [(0, 1), (l - tip, .92), (l, .02)], 4, (x, y, 0), sc=(w, t), smooth=False)
@prop
def w_sword(m): grip(m, .22); m.box('gold', (.24, .035, .05), (0, .1, 0), bev=.01); blade(m, 'metal', .86, .036, .010); m.box('gold', (.012, .5, .022), (0, .13, 0))
@prop
def w_sword2(m): grip(m, .26); [m.loft('gold', [(0, .03), (.2, .008)], 6, (0, .11, 0), (0, 0, x * 74)) for x in (-1, 1)]; blade(m, 'metal', 1.08, .062, .014, tip=.26); m.box('emis_ffb04a', (.014, .74, .030), (0, .15, 0)); m.loft('emis_ffb04a', [(-.03, .01), (0, .035), (.03, .01)], 6, (0, .12, .02))
def shield(m, fine): # круглый щит: доски, обод, умбон; +z — наружу, сзади ремень и рукоять
    R = .37; W = .082; n = 9; F = 'gold' if fine else 'metal'; m.loft('metal' if fine else 'planks', [(-.014, .362), (.001, .362)], 36, r=(90, 0, 0))
    for i in range(n):
        x = (i - (n - 1) / 2) * W; L = 2 * np.sqrt(max(.004, (R - .012) ** 2 - (abs(x) + W * .32) ** 2)); m.box('planks' if not fine else 'metal', (W * .97, L, .018), (x, -L / 2, 0), bev=.004)
    m.loft(F, [(-.02, .345), (-.02, .382), (0, .39), (.02, .382), (.024, .345)], 36, r=(90, 0, 0), cap=False); m.loft(F, [(.024, .345), (.012, .343), (-.02, .345)], 36, r=(90, 0, 0), cap=False)
    m.loft('metal', [(.008, .15), (.02, .145), (.024, .11), (.055, .095), (.085, .06), (.098, .02), (.1, .002)], 24, r=(90, 0, 0), cap=False)
    for a in range(0, 360, 90):
        c, q = np.cos(np.radians(a)), np.sin(np.radians(a)); m.box(F, (.036, .215, .012), (-.245 * q, .245 * c, .014), (0, 0, a), bev=.003, base=False)
        for t in (.17, .32): m.loft(F, [(0, .013), (.008, .01), (.012, .002)], 8, (-t * q, t * c, .019), (90, 0, 0))
    for a in range(0, 360, 30): c, q = np.cos(np.radians(a + 15)), np.sin(np.radians(a + 15)); m.loft(F, [(0, .012), (.007, .009), (.01, .002)], 7, (-.365 * q, .365 * c, .02), (90, 0, 0))
    if fine: ring(m, 'emis_ffb04a', .235, .01, .026, (0, 0, .0), n=40)
    m.box('leather_2a1a10', (.055, .16, .01), (0, .13, -.085), bev=.003, base=False); [m.box('leather_2a1a10', (.055, .01, .085), (0, .13 + y, -.05), base=False) for y in (-.08, .08)]
    m.cyl('leather_2a1a10', .014, .13, (-.065, -.07, -.07), (0, 0, -90), n=8); [m.box('metal', (.014, .02, .07), (x, -.07, -.04), base=False) for x in (-.06, .06)]
@prop
def w_shield(m): shield(m, False)
@prop
def w_shield2(m): shield(m, True)
@prop
def w_dagger(m): grip(m, .13); m.box('metal', (.1, .02, .03), (0, .06, 0)); blade(m, 'metal', .34, .024, .007, .07, .12)
@prop
def w_dagger2(m): grip(m, .13); m.loft('metal', [(0, .02), (.09, .005)], 5, (0, .07, 0), (0, 0, 70)); m.loft('metal', [(0, .02), (.09, .005)], 5, (0, .07, 0), (0, 0, -70)); blade(m, 'metal', .44, .032, .008, .08, .2); m.box('emis_a86aff', (.008, .3, .018), (0, .09, 0))
def bow(m, fancy):
    c = 'emis_9fe8ff' if fancy else 'metal'
    for s in (-1, 1):
        P = [(.0, 0.), (.05, .22), (.0, .46), (-.13, .64)]
        for (a, b), (c1, d) in zip(P[:-1], P[1:]): L = np.hypot(c1 - a, d - b); m.loft('parquet' if not fancy else 'metal', [(-.01, .02), (L + .01, .014)], 7, (0, s * b, a), (np.degrees(np.arctan2(c1 - a, d - b)) if s > 0 else 180 - np.degrees(np.arctan2(c1 - a, d - b)), 0, 0))
        if fancy: [m.loft('metal', [(0, .016), (.13, .003)], 5, (0, s * y, .05), (60 * s, 0, 0)) for y in (.16, .3)]
    m.box(c, (.005, 1.28, .005), (0, -.64, -.13)); m.cyl('leather_2a1a10', .022, .14, (0, -.07, 0), n=8)
reg('w_bow', bow, False); reg('w_bow2', bow, True)
@prop
def arrow(m): m.cyl('parquet', .008, .7, (0, -.35, 0), n=5); m.loft('emis_bfeaff', [(0, .022), (.09, .002)], 4, (0, .35, 0)); [m.box('color_c8d0d8', (.06, .1, .004), (0, -.34, 0), (0, a, 0)) for a in (0, 90)]
@prop
def w_staff(m): m.loft('parquet', [(-.75, .014), (0, .019), (.75, .021)], 8); m.loft('gold', [(.74, .024), (.8, .05), (.84, .03)], 8); [m.loft('gold', [(0, .014), (.17, .005)], 5, (.03 * np.sin(a), .82, .03 * np.cos(a)), (np.cos(a) * 26, 0, -np.sin(a) * 26)) for a in (0, 2.1, 4.2)]; m.loft('emis_ff8a3a', [(-.05, .01), (0, .05), (.07, .01)], 7, (0, .9, 0))
@prop
def w_staff2(m): m.loft('metal', [(-.8, .012), (0, .02), (.8, .022)], 8); [m.loft('gold', [(y, .028), (y + .03, .028)], 8) for y in (-.3, .2, .6)]; ring(m, 'gold', .17, .02, .025, (0, 1., 0), n=20); m.loft('emis_ff7a2a', [(-.11, .01), (0, .085), (.13, .01)], 8, (0, 1., 0)); [m.loft('gold', [(0, .016), (.16, .003)], 5, (.17 * np.cos(a), 1. + .17 * np.sin(a), 0), (0, 0, np.degrees(a) - 90)) for a in (.3, 1.57, 2.84)]
@prop
def w_volt(m): grip(m, .22, 'metal', 'metal'); m.box('hull', (.09, .1, .07), (0, .08, 0), bev=.015); m.box('emis_7ae0ff', (.034, .92, .012), (0, .16, 0)); m.box('emis_e8fbff', (.014, .9, .018), (0, .17, 0))
@prop
def w_volt2(m): grip(m, .24, 'metal', 'metal'); m.box('hull', (.13, .13, .08), (0, .08, 0), bev=.02); [m.box('hull', (.02, .3, .05), (x * .06, .16, 0), (0, 0, -x * 6), bev=.006) for x in (-1, 1)]; m.box('emis_7ae0ff', (.06, 1.08, .012), (0, .18, 0)); m.box('emis_e8fbff', (.022, 1.05, .02), (0, .19, 0)); [m.box('emis_7ae0ff', (.012, .5, .012), (x * .075, .3, 0)) for x in (-1, 1)]
@prop
def w_orb(m): m.loft('emis_b0b8ff', [(-.09, .01), (-.05, .07), (0, .09), (.05, .07), (.09, .01)], 12); ring(m, 'gold', .16, .012, .02, n=24, rr=(70, 0, 0))
@prop
def w_orb2(m): m.loft('emis_c0a8ff', [(-.11, .01), (-.06, .085), (0, .11), (.06, .085), (.11, .01)], 12); [ring(m, 'gold', .17 + .04 * i, .012, .02, n=24, rr=(65, 40 * i, 0)) for i in range(3)]
# ---------- питомцы ----------
@prop
def pet_drone(m): m.loft('hull', [(-.1, .03), (-.05, .13), (.03, .15), (.1, .07)], 12, smooth=False); m.loft('emis_59d8ff', [(0, .06), (.015, .05), (.02, .01)], 12, (0, 0, .13), (88, 0, 0)); [(m.box('metal', (.14, .015, .05), (x * .2, .02, 0)), m.loft('emis_59d8ff', [(0, .06), (.01, .06)], 12, (x * .28, .03, 0))) for x in (-1, 1)]
@prop
def pet_wisp(m): m.loft('emis_9affd8', [(-.12, .01), (-.05, .08), (.02, .1), (.09, .06), (.2, .005)], 10); m.loft('emis_ffffff', [(-.03, .01), (0, .05), (.04, .01)], 8); [m.quad('mwing', [0, -.03, 0], [x * .3, .12, -.08], [x * .34, .3, -.1], [0, .08, 0], uv=UVQ, two=True) for x in (-1, 1)]
@prop
def pet_owl(m): m.loft('crystal', [(-.18, .05), (-.08, .12), (.04, .13), (.1, .11), (.2, .12), (.27, .04)], 9, smooth=False); [m.loft('emis_ffe08a', [(0, .035), (.01, .03)], 9, (x * .05, .16, .105), (88, 0, 0)) for x in (-1, 1)]; m.loft('gold', [(0, .018), (.05, .002)], 5, (0, .12, .115), (100, 0, 0)); [m.loft('crystal', [(0, .03), (.1, .003)], 5, (x * .07, .23, 0), (0, 0, -x * 22)) for x in (-1, 1)]; [m.quad('crystal', [x * .1, -.1, 0], [x * .4, -.02, -.1], [x * .46, .16, -.12], [x * .1, .1, 0], two=True) for x in (-1, 1)]
if __name__ == '__main__':
    J = {}
    for n, m in ALL.items(): m.save(n, OUT); J[n] = dict(col=m.col, lights=m.lights)
    json.dump(J, open(f'{OUT}/rift.json', 'w')); T = {n: m.tris() for n, m in ALL.items()}; print(len(ALL), 'объектов; тяжёлые:', sorted(T.items(), key=lambda x: -x[1])[:6]); print(sorted({k.split('_')[0] for m in ALL.values() for k in m.g}))
