"""Все объекты мира: python3 tools/props/props.py  ->  game/art/props/*.glb + props.json"""
import os, json, numpy as np
from kit import M
OUT = os.path.join(os.path.dirname(__file__), '../../game/art/props'); os.makedirs(OUT, exist_ok=True); ALL = {}
def prop(f): m = M(); f(m); ALL[f.__name__] = m; return f
def reg(name, f, *a, **k): m = M(); f(m, *a, **k); ALL[name] = m
WD, DK, ST, IR = 'planks', 'color_241a14', 'stonewall', 'color_1b1d20'
# ---------- дома ----------
def window(m, p, r=0, w=1., h=1.4, lit=False, fr='color_c9c4b8', cur=True, sh=None):
    with m.at(p, (0, r, 0)):
        g = 'glasslit' if lit else 'glass'; m.quad(g, [-w / 2, 0, .03], [w / 2, 0, .03], [w / 2, h, .03], [-w / 2, h, .03], uv=np.array([[0, 1], [1, 1], [1, 0], [0, 0]]))
        for x in (-w / 2, w / 2): m.box(fr, (.10, h + .1, .12), (x, -.05, .05))
        for y in (0, h): m.box(fr, (w + .1, .10, .12), (0, y - .05, .05))
        m.box(fr, (.05, h, .07), (0, 0, .05)); m.box(fr, (w, .05, .07), (0, h * .55, .05)); m.box(fr, (w + .3, .07, .24), (0, -.12, .08))
        if sh:
            for x in (-1, 1): m.box(sh, (.42, h + .1, .05), (x * (w / 2 + .27), -.05, .04))
def door(m, p, r=0, w=1., h=2.15, c='planks', fr='color_c9c4b8', glass=False):
    with m.at(p, (0, r, 0)):
        m.box(c, (w, h, .08), (0, 0, .03)); [m.box(fr, (.13, h + .1, .18), (x * (w / 2 + .05), 0, .05)) for x in (-1, 1)]; m.box(fr, (w + .36, .15, .2), (0, h, .05)); m.loft('metal', [(-.04, .02), (-.02, .04), (.02, .04), (.04, .02)], 8, (w * .38, 1.02, .11))
        for y in (.25, 1.2): m.box(c, (w * .7, .75, .03), (0, y, .075), bev=.012)
        if glass: m.quad('glasslit', [-w * .32, 1.2, .1], [w * .32, 1.2, .1], [w * .32, 1.95, .1], [-w * .32, 1.95, .1])
def gable(m, w, d, y, rise, over=.45, mat='roof', wall='siding', trim='color_c9c4b8'):
    """двускатная крыша, конёк вдоль x"""
    hd = d / 2 + over; hw = w / 2 + over; e = y - over * rise / (d / 2)
    for s in (1, -1):
        a = [[-hw * s, e, hd * s], [hw * s, e, hd * s], [hw * s, y + rise, 0], [-hw * s, y + rise, 0]]; m.quad(mat, *a); b = [[q[0], q[1] - .14, q[2]] for q in a]; m.quad(WD, b[1], b[0], b[3], b[2]); m.quad(trim, b[0], b[1], a[1], a[0])
        x = w / 2 * s; tl = 2.2; m.add(wall, [[x, y, d / 2 * s], [x, y, -d / 2 * s], [x, y + rise, 0]], np.tile([s, 0, 0], (3, 1)), [[0, 0], [d / tl, 0], [d / 2 / tl, -rise / tl]], [[0, 1, 2]])
        for t in (1, -1): X = hw * s; q = [[X, e - .16, hd * t], [X, y + rise - .16, 0], [X, y + rise + .04, 0], [X, e + .04, hd * t]]; q = q if t * s < 0 else q[::-1]; m.quad(trim, *q)
def chimney(m, p, h=1.6): m.box('brick', (.7, h, .7), p); m.box('color_3a3c3e', (.86, .12, .86), (p[0], p[1] + h, p[2]))
def house(m, w=8, d=7, fl=2, wall='siding', trim='color_c9c4b8', lit=(0, 3), porch=True, sh=None, rise=2.4, dcol='color_4a1f1f', wf=3, ddx=0.):
    H = 2.9 * fl; m.box('stonewall', (w + .1, .5, d + .1)); m.box(wall, (w, H, d), (0, .5, 0)); [m.box(trim, (.2, H, .2), (x * w / 2, .5, z * d / 2)) for x in (-1, 1) for z in (-1, 1)]; gable(m, w, d, H + .5, rise, wall=wall, trim=trim); m.box(trim, (w + .06, .16, d + .06), (0, H + .36, 0)); chimney(m, (w * .28, H + 1.2, -d * .12), rise + .6); m.cbox((w, H + 1, d)); n = 0
    for f in range(fl):
        y = .5 + f * 2.9 + .95
        for sd, L, dep in ((0, w, d), (180, w, d), (90, d, w), (270, d, w)):
            k = wf if L == w else 2
            for i in range(k):
                x = (i + .5) / k * L - L / 2
                if sd == 0 and f == 0 and abs(x - ddx) < 1.05: continue
                a = np.radians(sd); window(m, (x * np.cos(a) + dep / 2 * np.sin(a), y, -x * np.sin(a) + dep / 2 * np.cos(a)), sd, lit=n % 5 in lit, sh=sh); n += 1
        if fl > 1 and f == 0: m.box(trim, (w + .08, .14, d + .08), (0, 3.33, 0))
    for sd in (1, -1): window(m, (sd * w / 2, H + .9, 0), 90 * sd, .7, .9, lit=False)
    door(m, (ddx, .5, d / 2), c=dcol, fr=trim); m.box('stonewall', (1.8, .25, .6), (ddx, 0, d / 2 + 1.75 if porch else d / 2 + .3), col=True)
    if porch:
        m.box(WD, (w * .72, .5, 1.6), (0, 0, d / 2 + .8), col=True); [m.box(trim, (.14, 2.5, .14), (x * w * .34, .5, d / 2 + 1.45)) for x in (-1, -.35, .35, 1)]; m.quad('roof', [-w * .38, 2.95, d / 2 + 1.8], [w * .38, 2.95, d / 2 + 1.8], [w * .38, 3.5, d / 2], [-w * .38, 3.5, d / 2]); m.box(trim, (w * .76, .16, .1), (0, 2.8, d / 2 + 1.74)); m.quad(WD, [-w * .38, 3.4, d / 2], [w * .38, 3.4, d / 2], [w * .38, 2.85, d / 2 + 1.8], [-w * .38, 2.85, d / 2 + 1.8])
        for a, b in ((-1, -.35), (.35, 1)): m.box(trim, ((b - a) * w * .34, .07, .08), ((a + b) / 2 * w * .34, 1.35, d / 2 + 1.45)); [m.box(trim, (.05, .85, .05), (x * w * .34, .5, d / 2 + 1.45)) for x in np.linspace(a, b, 8)]
        m.loft('emis_ffc27a', [(0, .05), (.08, .1), (.2, .08), (.26, .02)], 8, (ddx + .85, 2.35, d / 2 + .16)); m.light((ddx + .6, 2.4, d / 2 + .7), '#ffb469', 1.6, 7)
reg('house_vera', house, 8.4, 7, 2, 'siding', dcol='color_7a2a24', sh='color_2c3b40', lit=(0, 2)); reg('house_brick', house, 8, 7.5, 2, 'brick', porch=False, lit=(1,), dcol='color_24382e'); reg('house_plaster', house, 7.4, 6.6, 2, 'plaster', trim='color_3a2a20', lit=(0, 3), rise=3., dcol='color_33445a', porch=False); reg('house_small', house, 7, 6, 1, 'siding', trim='color_d8d2c4', lit=(2,), rise=2.2, dcol='color_5a4020', wf=2, sh='color_5a2a24'); reg('house_dark', house, 7.6, 7, 2, 'plaster', trim='color_2a2a2c', lit=(4,), rise=2.6, dcol='color_3a1c1c')
def shop(m, w, d, wall, sign, awn, lit=True, fl=2, dcol='planks'):
    H = 3.2 * fl; m.box(wall, (w, H, d)); m.box('color_2b2d30', (w + .3, .3, d + .3), (0, H, 0)); m.box(wall, (w + .1, .6, .3), (0, H + .3, d / 2)); m.cbox((w, H + 1, d)); m.box(DK, (w - .2, .5, .16), (0, 0, d / 2)); door(m, (w * .3, .02, d / 2 + .08), c=dcol, glass=True); g = 'glasslit' if lit else 'glass'
    m.box(DK, (w * .56, 2.3, .14), (-w * .16, .45, d / 2 + .02)); m.quad(g, [-w * .42, .6, d / 2 + .1], [w * .10, .6, d / 2 + .1], [w * .10, 2.6, d / 2 + .1], [-w * .42, 2.6, d / 2 + .1]); [m.box(DK, (.07, 2., .1), (-w * .42 + i * w * .52 / 3, .6, d / 2 + .1)) for i in range(4)]
    m.box(DK, (w * .94, .62, .18), (0, 2.95, d / 2 + .06), bev=.03); m.quad('sign_' + sign, [-w * .3, 3.0, d / 2 + .17], [w * .3, 3.0, d / 2 + .17], [w * .3, 3.52, d / 2 + .17], [-w * .3, 3.52, d / 2 + .17], uv=np.array([[0, 1], [1, 1], [1, 0], [0, 0]]))
    if awn:
        for i in range(12): x0, x1 = -w * .46 + i * w * .58 / 12, -w * .46 + (i + 1) * w * .58 / 12; m.quad(awn if i % 2 else 'color_c8bfae', [x0, 2.45, d / 2 + 1.3], [x1, 2.45, d / 2 + 1.3], [x1, 2.92, d / 2 + .1], [x0, 2.92, d / 2 + .1], two=True); m.quad(awn if i % 2 else 'color_c8bfae', [x0, 2.25, d / 2 + 1.3], [x1, 2.25, d / 2 + 1.3], [x1, 2.45, d / 2 + 1.3], [x0, 2.45, d / 2 + 1.3], two=True)
    for i in range(3): window(m, ((i - 1) * w * .3, 4.1, d / 2), 0, 1.1, 1.5, lit=i == 1 and lit, fr='color_d0c8b8')
    for i in range(2): [window(m, (s * w / 2, 4.1, (i - .5) * d * .45), 90 * s, lit=False) for s in (1, -1)]
    m.light((-w * .16, 1.9, d / 2 + 1.4), '#ffc27e' if lit else '#9fb4d0', 1.8, 8)
reg('cafe', shop, 10, 8, 'brick', 'cafe', 'color_6b2420'); reg('police', shop, 10, 8, 'plaster', 'police', None, dcol='color_1f2c44'); reg('shop_books', shop, 8, 7, 'siding', 'books', 'color_2a4034', lit=False); reg('shop_clock', shop, 7, 7, 'brick', 'clock', None, lit=False)
@prop
def school(m):
    w, d = 26, 12; H = 8; m.box('stonewall', (w + .3, .8, d + .3)); m.box('brick', (w, H, d), (0, .8, 0)); m.box('brick', (7, H + 1.6, d + 1.6), (0, .8, .4)); m.cbox((w, 12, d)); m.cbox((7, 12, d + 1.6), (0, 0, .4)); gable(m, w, d, H + .8, 2.6, wall='brick')
    with m.at((0, 0, .4), (0, 90, 0)): gable(m, d + 1.6, 7, H + 2.4, 2.4, wall='brick')
    n = 0
    for f in range(2):
        for sg in (-1, 1):
            for i in range(4): window(m, (sg * (4.8 + i * 2.35), 1.9 + f * 3.9, d / 2), 0, 1.35, 2.1, lit=n % 4 == 1, fr='color_ded6c4'); window(m, (sg * (4.8 + i * 2.35), 1.9 + f * 3.9, -d / 2), 180, 1.35, 2.1, fr='color_ded6c4'); n += 1
            for i in range(3): window(m, (sg * w / 2, 1.9 + f * 3.9, (i - 1) * 3.4), 90 * sg, 1.35, 2.1, fr='color_ded6c4')
    z = d / 2 + 1.2; [window(m, (x, 5.8, z), 0, 1.2, 2.1, lit=True, fr='color_ded6c4') for x in (-2, 0, 2)]
    for x in (-2.6, 2.6): m.loft('plaster', [(0, .42), (.25, .42), (.3, .3), (3.7, .25), (3.8, .4), (4, .4)], 14, (x, .8, z + 1.8), col=True)
    m.box('plaster', (7, .5, 2.8), (0, 4.8, z + 1.2)); m.box('stonewall', (7, .8, 2.8), (0, 0, z + 1.2), col=True); [m.box('stonewall', (6, .27 * (3 - i), .4), (0, 0, z + 2.8 + i * .4), col=True) for i in range(3)]; m.at((0, 0, 0)); m.st.pop(); door(m, (-.55, .8, z + .02), w=1.1, h=2.7, c='color_2b3d33', fr='color_ded6c4', glass=True); door(m, (.55, .8, z + .02), w=1.1, h=2.7, c='color_2b3d33', fr='color_ded6c4', glass=True)
    m.loft('color_e6dfcf', [(0, .75), (.12, .75)], 24, (0, 9.7, z + .02), (90, 0, 0)); m.box(DK, (.06, .5, .04), (0, 9.7, z + .18)); m.box(DK, (.36, .06, .04), (.16, 9.68, z + .18)); m.quad('sign_school', [-2.6, 4.9, z + 2.63], [2.6, 4.9, z + 2.63], [2.6, 5.25, z + 2.63], [-2.6, 5.25, z + 2.63], uv=np.array([[0, 1], [1, 1], [1, 0], [0, 0]])); m.light((0, 3.6, z + 1.6), '#ffd09a', 2., 10)
@prop
def manor(m):
    w, d, H = 24, 14, 9; tr = 'color_4a4c50'; m.box('stonewall', (w + .5, 1.2, d + .5)); m.box('stonewall', (w, H, d), (0, 1.2, 0)); m.cbox((w, 14, d)); gable(m, w, d, H + 1.2, 5.2, wall='stonewall', trim=tr)
    for sg in (-1, 1):
        m.loft('stonewall', [(0, 2.9), (1.2, 2.9), (1.25, 2.6), (12, 2.5), (12.1, 2.9), (12.8, 2.9)], 12, (sg * w / 2, 0, d / 2 - 1), smooth=False, col=True); m.loft('roof', [(12.8, 3.1), (15, 2.0), (19, .05)], 12, (sg * w / 2, 0, d / 2 - 1), smooth=False, cap=False); m.loft('metal', [(19, .06), (20.5, .01)], 6, (sg * w / 2, 0, d / 2 - 1))
        for f in range(3): window(m, (sg * w / 2, 2.6 + f * 3.4, d / 2 + 1.52), 0, .9, 1.9, lit=f == 1, fr=tr)
    m.box('stonewall', (6.5, H + 2.5, 3), (0, 1.2, d / 2 + 1)); m.cbox((6.5, 14, 3), (0, 0, d / 2 + 1)); z = d / 2 + 2.5
    with m.at((0, 0, d / 2 + .8), (0, 90, 0)): gable(m, 3.4, 6.5, H + 3.7, 4., wall='stonewall', trim=tr)
    for f in range(2):
        for i in range(3): [window(m, (sg * (4.6 + i * 2.3), 2.5 + f * 4.2, d / 2), 0, 1.2, 2.7, lit=(i + f) % 3 == 1, fr=tr) for sg in (-1, 1)]
    for a in np.linspace(0, 2 * np.pi, 13)[:-1]: m.quad('emis_a03a4a', [0, 9.2, z + .05], [1.25 * np.cos(a), 9.2 + 1.25 * np.sin(a), z + .05], [1.25 * np.cos(a + .26), 9.2 + 1.25 * np.sin(a + .26), z + .05], [1.25 * np.cos(a + .5), 9.2 + 1.25 * np.sin(a + .5), z + .05])
    m.loft(tr, [(0, 1.5), (.2, 1.5), (.2, 1.25), (0, 1.25)], 24, (0, 9.2, z), (90, 0, 0), cap=False); door(m, (-.75, 1.2, z), w=1.5, h=3.3, c='color_1c1210', fr=tr); door(m, (.75, 1.2, z), w=1.5, h=3.3, c='color_1c1210', fr=tr); m.box('stonewall', (5, 1.2, 1.6), (0, 0, z + .8), col=True); [m.box('stonewall', (5, .3 * (3 - i), .5), (0, 0, z + 1.8 + i * .5), col=True) for i in range(3)]
    for sg in (-1, 1): m.box('stonewall', (.7, 2.2, .7), (sg * 2.7, 0, z + 1.6)); m.loft('emis_ff9a4a', [(2.2, .12), (2.5, .22), (2.8, .02)], 8, (sg * 2.7, 0, z + 1.6)); m.light((sg * 2.7, 2.8, z + 1.8), '#ff9a50', 2.4, 9); chimney(m, (sg * 7, 12, -2), 5)
@prop
def cabin(m):
    w, d = 7, 5.5; m.box('stonewall', (w + .2, .4, d + .2))
    for i in range(8): m.cyl('logs', .2, w + .8, (-w / 2 - .4, .6 + i * .36, d / 2), (0, 0, -90), 8); m.cyl('logs', .2, w + .8, (-w / 2 - .4, .6 + i * .36, -d / 2), (0, 0, -90), 8); m.cyl('logs', .2, d + .8, (w / 2, .78 + i * .36, -d / 2 - .4), (90, 0, 0), 8); m.cyl('logs', .2, d + .8, (-w / 2, .78 + i * .36, -d / 2 - .4), (90, 0, 0), 8)
    m.box('logs', (w, 3, d), (0, .4, 0)); m.cbox((w + .4, 5, d + .4)); gable(m, w, d, 3.4, 2.4, .7, 'planks', 'logs', 'color_3a2a1c'); door(m, (0, .4, d / 2 + .14), c='planks', fr='color_3a2a1c'); [window(m, (x, 1.3, d / 2 + .16), 0, .9, .9, lit=True, fr='color_3a2a1c') for x in (-2.1, 2.1)]; chimney(m, (2.2, 3.5, -.8), 3.); m.box('stonewall', (1.6, .2, .7), (0, 0, d / 2 + .5), col=True); m.light((0, 2.3, d / 2 + 1.2), '#ffa95a', 1.6, 7)
@prop
def chapel(m):
    for p, s in (((-3, 0, 0), (.7, 5, 9)), ((3, 0, -1.5), (.7, 4, 6)), ((0, 0, -4.4), (6.7, 6, .7)), ((-2.2, 0, 4.4), (2.2, 3.4, .7)), ((2.4, 0, 4.4), (1.8, 5, .7))): m.box('stonewall', s, p, col=True)
    for x in (-3, 3): [m.box('stonewall', (.9, 3 + (i * 7 % 3), .9), (x, 0, -3 + i * 2.4)) for i in range(3)]
    m.box('stonewall', (1.6, 1, .8), (0, 0, -3), col=True); m.box('rock', (2, .15, 1), (0, 1, -3)); [m.loft('emis_ffb060', [(0, .03), (.06, .05), (.16, 0)], 6, (x, 1.32, -3)) or m.cyl('color_d8d0bc', .05, .18, (x, 1.15, -3), n=6) for x in (-.6, .3, .7)]; m.light((0, 2, -2.6), '#ffa860', 1.4, 7)
    for i in range(9): m.box('stonewall', (.6, .4, .5), (-2 + (i * 37 % 40) / 10, 0, -2 + (i * 53 % 55) / 10), (0, i * 40, i * 7))
# ---------- улица ----------
@prop
def lamp(m):
    m.loft('color_16181a', [(0, .18), (.12, .18), (.2, .1), (.9, .07), (3.4, .05), (3.45, .12), (3.55, .12)], 10); m.cbox((.25, 3.5, .25)); m.loft('emis_ffd090', [(3.58, .10), (3.95, .15)], 6, smooth=False); m.loft('color_16181a', [(3.95, .24), (4.1, .12), (4.25, .02)], 6, smooth=False)
    for a in range(6): m.box('color_16181a', (.02, .42, .02), (.15 * np.sin(a * np.pi / 3), 3.54, .15 * np.cos(a * np.pi / 3)))
    m.light((0, 3.7, 0), '#ffc27a', 3.2, 11)
@prop
def bench(m):
    for x in (-.75, .75): m.box('color_16181a', (.06, .45, .5), (x, 0, 0)); m.box('color_16181a', (.06, .5, .06), (x, .45, -.24), (-10, 0, 0))
    [m.box(WD, (1.8, .04, .11), (0, .45, -.18 + i * .13), bev=.008) for i in range(4)]; [m.box(WD, (1.8, .11, .04), (0, .6 + i * .15, -.27 - i * .025), (-10, 0, 0), bev=.008) for i in range(3)]; m.cbox((1.8, .9, .55))
@prop
def fence(m): [m.box('color_b9b3a4', (.09, 1.05, .03), (-1.35 + i * .3, .05, 0)) for i in range(10)]; [m.box('color_a59f90', (3, .08, .05), (0, y, -.04)) for y in (.3, .8)]; m.box('color_a59f90', (.12, 1.2, .12), (-1.5, 0, -.04)); m.cbox((3, 1.2, .2))
@prop
def fence_iron(m): [m.loft('color_141618', [(0, .015), (1.9, .015), (1.95, .035), (2.1, 0)], 5, (-1.35 + i * .3, 0, 0)) for i in range(10)]; [m.box('color_141618', (3, .05, .04), (0, y, 0)) for y in (.25, 1.7)]; m.box('stonewall', (.45, 2.3, .45), (-1.5, 0, 0)); m.box('stonewall', (.6, .15, .6), (-1.5, 2.3, 0)); m.cbox((3, 2.4, .4))
@prop
def wall_stone(m): m.box('stonewall', (4, 1.1, .5), col=True); m.box('rock', (4.05, .12, .62), (0, 1.1, 0))
@prop
def mailbox(m): m.box(WD, (.1, 1.05, .1)); m.box('color_6b1f1f', (.24, .2, .46), (0, 1.05, .06), bev=.05); m.box('color_d8d0c0', (.02, .16, .06), (.13, 1.2, -.05)); m.cbox((.3, 1.2, .4))
@prop
def busstop(m):
    [m.box('color_20262a', (.08, 2.4, .08), (x, 0, z)) for x in (-1.6, 1.6) for z in (-.6, .6)]; m.box('color_20262a', (3.6, .1, 1.7), (0, 2.4, 0)); m.quad('glass', [-1.6, .3, -.6], [1.6, .3, -.6], [1.6, 2.2, -.6], [-1.6, 2.2, -.6], two=True); m.box(WD, (2.6, .06, .4), (0, .45, -.3)); m.box('color_20262a', (2.4, .4, .06), (0, .05, -.3)); m.box('color_2c5a7a', (.5, .5, .04), (1.95, 2, .6)); m.quad('sign_bus', [1.7, 2, .63], [2.2, 2, .63], [2.2, 2.5, .63], [1.7, 2.5, .63], uv=np.array([[0, 1], [1, 1], [1, 0], [0, 0]])); m.cbox((3.4, 2.4, .2), (0, 0, -.6)); m.cbox((2.6, .5, .4), (0, 0, -.3)); m.light((0, 2.2, 0), '#cfe0ff', 1.6, 6)
def car(m, c, pickup=False):
    P = [(-2.2, .55), (-2.2, .95), (-1.9, 1.05), (-.95, 1.1), (-.45, 1.62), (.75, 1.66) if not pickup else (.35, 1.66), (1.4, 1.12) if not pickup else (.55, 1.12), (2.2, 1.05), (2.25, .55)]; w = .88
    for i in range(len(P) - 1):
        (z0, y0), (z1, y1) = P[i], P[i + 1]; g = i in (3, 5) ; k0, k1 = (w - .12 if y0 > 1.5 else w), (w - .12 if y1 > 1.5 else w); m.quad('glass' if g else c, [-k0, y0, -z0], [k0, y0, -z0], [k1, y1, -z1], [-k1, y1, -z1])
    for s in (1, -1):
        b = [[s * w, .4, 2.2], [s * w, .4, -2.25], [s * w, 1.05, -2.2], [s * w, 1.08, 2.0]]; m.quad(c, *(b if s > 0 else b[::-1])); t = [[s * w, 1.1, .95], [s * w, 1.1, -1.4 if not pickup else -.55], [s * (w - .12), 1.62, -.75 if not pickup else -.35], [s * (w - .12), 1.62, .45]]; m.quad('glass', *(t if s > 0 else t[::-1])); m.box(c, (.05, .56, .1), (s * (w - .05), 1.08, -.15))
        for z in (1.35, -1.4): m.loft('color_0e0e0f', [(-.11, .3), (-.09, .34), (.09, .34), (.11, .3)], 16, (s * .80, .34, z), (0, 0, 90)); m.loft('metal', [(0, .2), (.02, .18)], 10, (s * .92, .34, z), (0, 0, -90 * s))
        m.box('emis_ffe9c0', (.26, .14, .05), (s * .62, .78, 2.2)); m.box('emis_c01a1a', (.2, .14, .05), (s * .66, .8, -2.24)); m.box('color_1a1a1c', (.14, .1, .16), (s * .98, 1.12, .8))
    m.box('metal', (1.8, .14, .12), (0, .42, 2.24)); m.box('metal', (1.8, .14, .12), (0, .42, -2.28)); m.box('color_111214', (.9, .2, .04), (0, .68, 2.21)); m.cbox((1.9, 1.6, 4.5))
reg('car_blue', car, 'paint_2c3f52'); reg('car_red', car, 'paint_4f1c1a'); reg('pickup', car, 'paint_3e4a3a', True); reg('car_police', car, 'paint_c4c8cc')
@prop
def monument(m):
    m.loft('stonewall', [(0, 2.6), (.35, 2.6), (.35, 2.2), (.7, 2.2), (.7, 1.3), (2.1, 1.1), (2.2, 1.35), (2.4, 1.35)], 8, smooth=False); m.cbox((4.6, .7, 4.6)); m.cbox((2.4, 2.4, 2.4))
    for i, a in enumerate((0, 120, 240)): # три сестры-основательницы
        with m.at((0, 2.4, 0), (0, a, 0)): m.loft('rock', [(0, .42), (.5, .34), (1.0, .22), (1.3, .3), (1.5, .26), (1.6, .1)], 10, (0, 0, .5)); m.loft('rock', [(1.58, .06), (1.68, .13), (1.84, .13), (1.95, .02)], 8, (0, 0, .5)); m.loft('rock', [(0, .07), (.55, .05)], 6, (.2, 1.4, .55), (50, 30, 0))
@prop
def well(m): m.loft('stonewall', [(0, 1), (.9, 1), (.95, 1.08), (1.02, 1.08), (1.02, .75), (.2, .72)], 14, cap=False); m.loft('color_05080a', [(.25, .74), (.26, .01)], 14, cap=False); [m.box(WD, (.12, 2.2, .12), (x, 0, 0)) for x in (-1, 1)]; m.at((0, 0, 0)); gable(m, 2.4, 1.6, 2.2, .7, .2, 'planks', 'planks', DK); m.st.pop(); m.cbox((2, 1, 2))
@prop
def signpost(m): m.box(WD, (.12, 2.5, .12)); [m.box(WD, (.95, .2, .05), (s * .45, y, .07), (0, r, 0), bev=.01) for s, y, r in ((1, 2.1, 12), (-1, 1.8, -20), (1, 1.5, -8))]; m.cbox((.2, 2.4, .2))
@prop
def bridge(m):
    [m.box(WD, (.28, .07, 3), (-3.9 + i * .3, .0 + .5 * np.cos((-3.9 + i * .3) / 4 * np.pi / 2), 0)) for i in range(27)]
    for z in (-1.4, 1.4): [m.box('logs', (.14, 1.1, .14), (x, .5 * np.cos(x / 4 * np.pi / 2), z)) for x in (-3.8, -1.9, 0, 1.9, 3.8)]; [m.box(WD, (1.96, .09, .07), (x, 1.0 + .5 * np.cos(x / 4 * np.pi / 2), z), (0, 0, -np.degrees(np.arctan(.196 * np.sin(x / 4 * np.pi / 2))) * 4)) for x in (-2.85, -.95, .95, 2.85)]; m.cbox((8, 1.6, .15), (0, 0, z))
    [m.cbox((1.1, .12, 3), (x, .5 * np.cos(x / 4 * np.pi / 2) - .05, 0), (0, 0, -np.degrees(np.arctan(.196 * np.sin(x / 4 * np.pi / 2))))) for x in np.linspace(-3.6, 3.6, 8)]
# ---------- природа ----------
def fir(m, H, seed, dens=1., trunk='bark', snow=False):
    r = np.random.default_rng(seed); m.loft(trunk, [(-.3, H * .022 + .06), (.3, H * .017 + .03), (H * .5, H * .010), (H * 1.0, .012)], 7); m.cbox((.45, 3, .45)); n = int(H * 1.75 * dens)
    for i in range(n):
        t = i / (n - 1); y = H * (.15 + .84 * t); L = (H * .23) * (1 - t) ** .85 + .16; k = 5 if t < .7 else 4; a0 = r.random() * 360
        for j in range(k):
            a = a0 + j * 360 / k + r.uniform(-14, 14); l = L * r.uniform(.85, 1.15); sag = r.uniform(14, 26) + 24 * max(0, t - .8) * 5 * .5
            with m.at((0, y, 0), (0, a, 0)): v = .55 + .45 * t; w = l * .92; ca, sa = np.cos(np.radians(sag)), np.sin(np.radians(sag)); P = [[-w / 2, -sa * l * .1 - w * .10, l * .05], [w / 2, -sa * l * .1 - w * .10, l * .05], [w / 2, -sa * l - w * .10, ca * l], [-w / 2, -sa * l - w * .10, ca * l], [0, 0, 0], [0, -sa * l, ca * l * 1.03]]; N = [[-.5, .8, .3], [.5, .8, .3], [.5, .6, .6], [-.5, .6, .6], [0, 1, .2], [0, .8, .6]]; cc = np.array([[v * .55] * 3 + [1], [v * .55] * 3 + [1], [v] * 3 + [1], [v] * 3 + [1], [v * .5] * 3 + [1], [v * 1.1] * 3 + [1]]); cc[:, :3] = np.minimum(cc[:, :3], 1); m.add('fir', P, N, [[0, 1], [1, 1], [1, 0], [0, 0], [.5, 1], [.5, 0]], [[0, 4, 5], [0, 5, 3], [4, 1, 2], [4, 2, 5]], cc)
reg('fir_a', fir, 13, 1); reg('fir_b', fir, 10, 2); reg('fir_c', fir, 16, 3, .9); reg('fir_s', fir, 4.5, 4, 1.3)
def leafy(m, H, seed, trunk, leaf='leaves', dens=1.):
    r = np.random.default_rng(seed); m.loft(trunk, [(-.2, .24), (.4, .17), (H * .4, .12), (H * .75, .06), (H * .95, .02)], 7, bend=lambda y: [.25 * np.sin(y * .5 + seed), 0, .2 * np.cos(y * .4)]); m.cbox((.4, 3, .4))
    for i in range(int(7 * dens)): y = H * r.uniform(.35, .8); a = r.random() * 360; l = H * r.uniform(.16, .3); m.loft(trunk, [(0, .06), (l, .012)], 5, (.25 * np.sin(y * .5 + seed), y, .2 * np.cos(y * .4)), (r.uniform(35, 65), a, 0))
    for i in range(int(20 * dens)):
        t = r.uniform(.42, 1.); a = r.random() * 6.28; q = H * .24 * np.sin(np.pi * min(1, (t - .3) * 1.25)) * r.uniform(.3, 1.1) + .2; s = r.uniform(1.4, 2.2) * H / 8
        c = r.uniform(.7, 1.); 
        with m.at((np.cos(a) * q, H * t - s / 2, np.sin(a) * q), (r.uniform(-25, 25), r.random() * 360, r.uniform(-20, 20))): m.add(leaf, [[-s / 2, 0, 0], [s / 2, 0, 0], [s / 2, s, 0], [-s / 2, s, 0]], np.tile([0, .8, .4], (4, 1)), [[0, 1], [1, 1], [1, 0], [0, 0]], [[0, 1, 2], [0, 2, 3]], np.tile([c, c, c, 1], (4, 1)))
reg('birch_a', leafy, 9, 1, 'birch'); reg('birch_b', leafy, 11, 5, 'birch', dens=.9); reg('oak', leafy, 10, 3, 'bark', 'ivy', 1.5)
@prop
def deadtree(m):
    r = np.random.default_rng(2); m.loft('bark', [(-.2, .38), (.5, .26), (3, .2), (5.5, .1), (7, .03)], 8, bend=lambda y: [.4 * np.sin(y * .6), 0, .25 * np.sin(y)], rough=.08); m.cbox((.6, 3, .6))
    for i in range(12): y = r.uniform(2, 6); a = r.random() * 360; l = r.uniform(1, 2.6) * (1.2 - y / 8); m.loft('bark', [(0, .09), (l * .5, .05), (l, .01)], 5, (.4 * np.sin(y * .6), y, .25 * np.sin(y)), (r.uniform(30, 75), a, 0), bend=lambda q: [0, 0, -.15 * q * q])
@prop
def bush(m): [m.card('ivy', 1.5, 1.3, (.25 * np.cos(i), -.12, .25 * np.sin(i * 2)), (0, i * 36, 0)) for i in range(5)]
@prop
def bush_red(m): [m.card('leaves', 1.4, 1.2, (.25 * np.cos(i), -.12, .25 * np.sin(i * 2)), (0, i * 36, 0)) for i in range(5)]
@prop
def fern(m): [m.card('fern', 1.0, .8, (0, -.05, 0), (22, i * 60, 0)) for i in range(6)]
@prop
def tuft(m): [m.card('tuft', .85, .55, (0, -.03, 0), (0, i * 60, 0)) for i in range(3)]
def rock(m, s, seed, sc):
    r = np.random.default_rng(seed); pr = [(-.25, .75), (.05, .95), (.35, .9), (.65, .62), (.85, .3), (.9, .02)]; m.loft('rock', [(y * s * sc, q * s) for y, q in pr], 9, sc=(1, r.uniform(.7, 1.)), rough=.17, seed=seed, col=True)
reg('rock_a', rock, 1., 1, 1.); reg('rock_b', rock, .5, 2, 1.1); reg('rock_c', rock, 2.2, 3, 1.); reg('rock_d', rock, 1.3, 7, 2.6)
@prop
def cliff(m): r = np.random.default_rng(5); [m.loft('rock', [(-1, 3.2), (2, 3.4), (5, 2.9), (8, 2.4), (10.5, 1.2), (11, .1)], 9, (i * 3.4 - 5, r.uniform(-1, 1), r.uniform(-.6, .6)), (0, r.random() * 360, 0), rough=.14, seed=i, smooth=False) for i in range(4)]; m.cbox((15, 12, 5))
@prop
def log(m): m.loft('bark', [(0, .3), (4.2, .24)], 9, (-2.1, .24, 0), (0, 0, -90), rough=.05); m.cbox((4.2, .55, .6))
@prop
def stump(m): m.loft('bark', [(-.1, .55), (.15, .38), (.5, .34)], 9, rough=.08, cap=False); m.loft('planks', [(.49, .34), (.5, .001)], 9, cap=False); m.cbox((.7, .5, .7))
@prop
def woodpile(m): [m.cyl('bark', .12, 1., (-.9 + (i % 7) * .27 + (.13 if (i // 7) % 2 else 0), .12 + (i // 7) * .22, -.5), (90, 0, 0), 7) for i in range(26)]; m.cbox((2, .9, 1))
@prop
def campfire(m):
    [m.loft('rock', [(-.05, .13), (.08, .16), (.18, .08)], 6, (.62 * np.cos(a), 0, .62 * np.sin(a)), rough=.2, seed=i) for i, a in enumerate(np.linspace(0, 6.28, 11)[:-1])]; [m.cyl('bark', .07, .9, (0, .5, 0), (118, a, 0), 6) for a in (0, 72, 144, 216, 288)]; m.loft('emis_ff7a24', [(.02, .3), (.08, .02)], 8); m.light((0, .9, 0), '#ff8a3a', 4.5, 12); m.cbox((1.3, .3, 1.3))
@prop
def totem(m):
    m.loft('logs', [(0, .36), (.3, .3), (3.4, .27), (3.5, .32)], 10, col=True)
    for y, a in ((.8, 0), (1.9, 0), (2.9, 0)): m.box('logs', (.5, .5, .5), (0, y, .06), bev=.1); [m.loft('emis_d8742a', [(0, .05), (.03, .02)], 6, (x, y + .32, .31), (90, 0, 0)) for x in (-.12, .12)]; m.box('logs', (.2, .2, .32), (0, y + .06, .34), bev=.05); [m.loft('logs', [(0, .1), (.26, .01)], 4, (x, y + .46, .05)) for x in (-.18, .18)]
@prop
def standing(m): m.loft('rock', [(-.3, .5), (.8, .48), (2.2, .4), (2.9, .22), (3, .02)], 7, sc=(1, .55), rough=.08, seed=4, smooth=False, col=True); m.box('emis_4fb4e0', (.05, .7, .02), (0, 1.2, .25)); m.box('emis_4fb4e0', (.3, .05, .02), (0, 1.6, .25), (0, 0, 30)); m.box('emis_4fb4e0', (.3, .05, .02), (0, 1.35, .25), (0, 0, -30))
@prop
def grave(m): m.box('rock', (.7, 1., .16), (0, 0, 0), (-4, 0, 3), bev=.04, col=True); m.box('dirt', (.8, .1, 1.7), (0, -.02, .95), bev=.05)
@prop
def grave_cross(m): m.box('rock', (.16, 1.4, .14), r=(3, 0, -4), col=True); m.box('rock', (.7, .16, .14), (0, .9, 0), (3, 0, -4)); m.box('stonewall', (.6, .2, .4))
@prop
def mine(m):
    for x in (-1.5, 1.5): m.box('logs', (.35, 2.9, .4), (x, 0, 0), col=True)
    m.box('logs', (3.8, .4, .45), (0, 2.8, 0)); m.quad('color_020304', [-1.4, 0, -.4], [1.4, 0, -.4], [1.4, 2.8, -.4], [-1.4, 2.8, -.4]); r = np.random.default_rng(1)
    for x, y, s in ((-3.2, 0, 2.2), (3.3, 0, 2.3), (-2.4, 2.6, 1.6), (2.2, 2.7, 1.7), (0, 3.2, 1.8), (-4.6, 0, 1.8), (4.8, 0, 1.7)): m.loft('rock', [(-.4 * s, .8 * s), (.2 * s, s), (.8 * s, .7 * s), (1.2 * s, .1)], 8, (x, y, -1.2), rough=.15, seed=int(x * 10) % 99, smooth=False)
    m.cbox((3, 4, .6), (0, 0, -.8)); m.cbox((4, 6, 3), (-3.6, 0, -1.2)); m.cbox((4, 6, 3), (3.6, 0, -1.2)); m.quad('sign_mine', [-.9, 2.86, .24], [.9, 2.86, .24], [.9, 3.16, .24], [-.9, 3.16, .24], uv=np.array([[0, 1], [1, 1], [1, 0], [0, 0]])); [m.box('metal', (.07, .08, 5), (x, 0, 2)) for x in (-.5, .5)]; [m.box(WD, (1.6, .06, .2), (0, 0, i * .7)) for i in range(7)]
@prop
def crystal(m): r = np.random.default_rng(3); [m.loft('crystal', [(0, .16 * s), (.9 * s, .2 * s), (1.25 * s, .01)], 6, (r.uniform(-.4, .4), -.1, r.uniform(-.4, .4)), (r.uniform(-30, 30), r.random() * 360, 0), smooth=False) for s in (1.4, .9, .7, .8, .5)]; m.light((0, 1, 0), '#6ad0ff', 1.8, 7); m.cbox((.9, 1.4, .9))
@prop
def spring(m):
    m.loft('stonewall', [(0, 3.2), (.5, 3.2), (.55, 3.35), (.7, 3.35), (.7, 2.8), (.3, 2.7)], 24, cap=False); m.loft('emis_3fb8e8', [(.45, 2.75), (.46, .01)], 24, cap=False); m.loft('rock', [(0, .7), (.9, .4), (1.2, .55), (1.35, .55)], 10, rough=.05, col=True); m.loft('crystal', [(1.35, .16), (2.2, .3), (3.1, .01)], 6, smooth=False); m.light((0, 2.2, 0), '#6ad0ff', 4, 14)
    for a in range(0, 360, 30): R = 3.1; x, z = R * np.sin(np.radians(a)), R * np.cos(np.radians(a)); m.cbox((1.7, .75, .5), (x, 0, z), (0, a, 0))
@prop
def arch(m): [m.box('stonewall', (.9, 3.4, .9), (x, 0, 0), col=True) for x in (-1.9, 1.9)]; [m.box('stonewall', (.9, .75, .85), (1.9 * np.cos(a), 3.3 + 1.6 * np.sin(a), 0), (0, 0, np.degrees(a) - 90)) for a in np.linspace(.1, np.pi - .1, 8)]
@prop
def column(m): m.box('marble', (1, .25, 1)); m.loft('stonewall', [(.25, .42), (.4, .42), (.45, .34), (4.4, .30), (4.5, .42), (4.75, .5)], 12); m.box('stonewall', (1.1, .25, 1.1), (0, 4.75, 0)); m.cbox((.9, 5, .9))
@prop
def mirror_stand(m): m.loft('metal', [(0, .4), (.08, .4), (.1, .08), (1., .06)], 10); m.loft('mirror', [(0, .62), (.03, .62)], 20, (0, 1.55, .0), (90, 0, 0)); m.loft('gold', [(-.02, .7), (.05, .7), (.05, .6), (-.02, .6)], 20, (0, 1.55, 0), (90, 0, 0), cap=False); m.cbox((.8, 2, .4))
# ---------- интерьер ----------
@prop
def bed(m): m.box(WD, (1.7, .3, 2.1), (0, .12, 0), bev=.02); m.box(WD, (1.7, 1.15, .08), (0, 0, -1.05), bev=.02); m.box(WD, (1.7, .6, .08), (0, 0, 1.05), bev=.02); m.box('color_c9c2b4', (1.55, .22, 2.), (0, .4, 0), bev=.07); m.box('plaid', (1.64, .16, 1.35), (0, .52, .33), bev=.06); [m.box('color_ddd8cc', (.65, .16, .4), (x, .6, -.75), (8, 0, 0), bev=.07) for x in (-.38, .38)]; m.cbox((1.7, .7, 2.1))
@prop
def wardrobe(m): m.box(WD, (1.5, 2.1, .6), (0, .05, 0), bev=.02, col=True); m.box(DK, (1.6, .1, .68), (0, 2.12, 0)); [m.box('parquet', (.68, 1.85, .03), (x, .18, .31), bev=.01) for x in (-.36, .36)]; [m.box('metal', (.03, .14, .03), (x, 1.05, .34)) for x in (-.06, .06)]
def table(m, w, d, h=.76, mat='parquet', leg=.07): m.box(mat, (w, .05, d), (0, h - .05, 0), bev=.01); m.box(mat, (w - .16, .1, d - .16), (0, h - .15, 0)); [m.box(mat, (leg, h - .05, leg), (x * (w / 2 - .09), 0, z * (d / 2 - .09))) for x in (-1, 1) for z in (-1, 1)]; m.cbox((w, h, d))
reg('table', table, 1.5, .9); reg('table_s', table, .8, .8); reg('table_long', table, 6, 1.4, .8, 'parquet', .14)
@prop
def desk(m): table(m, 1.4, .7); m.box('parquet', (.42, .55, .6), (.42, .15, 0)); [m.box('metal', (.12, .02, .02), (.42, .3 + i * .18, .31)) for i in range(3)]; m.box('color_7a2620', (.2, .04, .28), (-.3, .76, 0), (0, 14, 0)); m.box('color_e6e0d0', (.21, .01, .3), (.0, .76, .05), (0, -8, 0)); m.loft('metal', [(.76, .09), (.78, .09), (.79, .015), (1.1, .015)], 10, (.5, 0, -.15)); m.loft('emis_ffcf8a', [(1.08, .16), (1.26, .08)], 12, (.5, 0, -.15)); m.light((.5, 1.25, .05), '#ffbf78', 1.5, 5)
@prop
def chair(m): m.box(WD, (.44, .04, .44), (0, .45, 0), bev=.01); [m.box(WD, (.04, .45, .04), (x, 0, z)) for x in (-.18, .18) for z in (-.18, .18)]; [m.box(WD, (.04, .55, .04), (x, .47, -.2), (-6, 0, 0)) for x in (-.18, .18)]; [m.box(WD, (.4, .09, .025), (0, y, -.2 - (y - .47) * .1), (-6, 0, 0)) for y in (.65, .85, .98)]; m.cbox((.45, .9, .45))
@prop
def shelf(m): m.box(WD, (1.6, 2.3, .06), (0, 0, -.17)); [m.box(WD, (.05, 2.3, .38), (x, 0, 0)) for x in (-.8, .8)]; [m.box(WD, (1.6, .04, .38), (0, .06 + i * .56, 0)) for i in range(5)]; m.quad('books', [-.77, .1, .1], [.77, .1, .1], [.77, 2.3, .1], [-.77, 2.3, .1], uv=np.array([[0, 1], [1, 1], [1, 0], [0, 0]])); m.cbox((1.65, 2.3, .4))
@prop
def sofa(m): c = 'wool_4a5a50'; m.box(c, (2., .28, .85), (0, .14, 0), bev=.05); [m.box(c, (.92, .18, .7), (x, .4, .06), bev=.06) for x in (-.46, .46)]; m.box(c, (2., .6, .24), (0, .36, -.36), (-8, 0, 0), bev=.08); [m.box(c, (.22, .52, .85), (x, .14, 0), bev=.07) for x in (-1, 1)]; m.box('plaid', (.45, .4, .14), (.6, .56, -.12), (-20, 10, 0), bev=.06); m.cbox((2.2, .8, .9))
@prop
def armchair(m): c = 'leather_4a2018'; m.box(c, (.95, .3, .85), (0, .14, 0), bev=.05); m.box(c, (.66, .18, .7), (0, .42, .06), bev=.06); m.box(c, (.9, .8, .22), (0, .36, -.36), (-8, 0, 0), bev=.08); [m.box(c, (.2, .55, .85), (x, .14, 0), bev=.07) for x in (-.42, .42)]; m.cbox((1, .9, .9))
@prop
def fireplace(m): m.box('stonewall', (.5, 1.2, .7), (-.85, 0, 0)); m.box('stonewall', (.5, 1.2, .7), (.85, 0, 0)); m.box('stonewall', (2.2, .4, .7), (0, 1.1, 0)); m.box('parquet', (2.5, .1, .85), (0, 1.5, 0), bev=.02); m.box('stonewall', (1.6, 1.9, .55), (0, 1.6, -.07)); m.box('color_0a0808', (1.3, 1.1, .05), (0, 0, -.3)); [m.cyl('bark', .07, .8, (-.4, .1 + i * .1, -.05 + i * .06), (0, 12 * i - 10, -90), 7) for i in range(3)]; m.loft('emis_ff7a24', [(.05, .32), (.16, .05)], 8, (0, 0, 0), sc=(1, .5)); m.light((0, .7, .7), '#ff8c40', 3.2, 9); m.cbox((2.3, 3, .75)); m.loft('gold', [(0, .06), (.02, .06), (.03, .02), (.2, .02), (.21, .04)], 8, (-.9, 1.6, .1)); m.loft('gold', [(0, .06), (.02, .06), (.03, .02), (.2, .02), (.21, .04)], 8, (.9, 1.6, .1))
@prop
def lamp_floor(m): m.loft('metal', [(0, .16), (.03, .16), (.05, .02), (1.45, .02)], 10); m.loft('emis_ffcf90', [(1.4, .24), (1.72, .14)], 14, cap=False); m.light((0, 1.6, 0), '#ffc080', 1.8, 6); m.cbox((.3, 1.6, .3))
@prop
def chandelier(m):
    m.loft('metal', [(.5, .02), (2, .02)], 6); m.loft('metal', [(0, .06), (.1, .12), (.5, .04)], 10)
    for a in range(0, 360, 45):
        with m.at((0, 0, 0), (0, a, 0)): m.cyl('metal', .018, .75, (0, .12, 0), (82, 0, 0), 6); m.cyl('color_ddd6c4', .025, .16, (0, .24, .74), n=6); m.loft('emis_ffc070', [(.4, .015), (.44, .028), (.52, 0)], 6, (0, 0, .74))
    m.light((0, .1, 0), '#ffb060', 3.2, 12)
@prop
def candelabra(m): m.loft('metal', [(0, .2), (.05, .2), (.08, .03), (1.5, .025)], 10); [m.cyl('metal', .015, .25, (0, 1.4, 0), (70, a, 0), 5) for a in (0, 120, 240)]; [(m.cyl('color_ddd6c4', .025, .18, (.24 * np.sin(np.radians(a)), 1.49, .24 * np.cos(np.radians(a))), n=6), m.loft('emis_ffc070', [(1.67, .012), (1.71, .025), (1.79, 0)], 6, (.24 * np.sin(np.radians(a)), 0, .24 * np.cos(np.radians(a))))) for a in (0, 120, 240)]; m.light((0, 1.9, 0), '#ffa050', 2., 6.5); m.cbox((.3, 1.6, .3))
@prop
def throne(m): m.box('stonewall', (2.6, .3, 2.2), col=True); m.box(DK, (1., .45, .8), (0, .3, 0), bev=.03); m.box('silk_6a1420', (.8, .12, .7), (0, .75, .04), bev=.04); m.box(DK, (1.1, 1.9, .14), (0, .3, -.42), bev=.03); m.box('silk_6a1420', (.75, 1.2, .08), (0, .9, -.34), bev=.03); [m.loft('gold', [(0, .05), (.35, .06), (.6, .01)], 6, (x, 2.2, -.42)) for x in (-.5, 0, .5)]; [m.box(DK, (.13, .35, .7), (x, .75, 0), bev=.02) for x in (-.5, .5)]; m.cbox((1.1, 2, .9))
@prop
def piano(m): c = 'paint_0a0a0c'; m.box(c, (1.5, 1.2, .5), (0, 0, -.1), bev=.02); m.box(c, (1.5, .12, .35), (0, .62, .28), bev=.02); m.box('color_e8e4d8', (1.36, .02, .16), (0, .745, .34)); [m.box('color_0a0a0a', (.018, .02, .09), (-.64 + i * .056, .76, .31)) for i in range(24) if i % 7 not in (2, 6)]; [m.box(c, (.08, .62, .08), (x, 0, .4)) for x in (-.66, .66)]; m.box('color_e6e0d0', (.4, .3, .01), (0, 1.0, .17), (-12, 0, 0)); m.cbox((1.5, 1.2, .8)); m.box(c, (.9, .06, .35), (0, .45, .95), bev=.02); [m.box(c, (.05, .45, .05), (x, 0, .95)) for x in (-.38, .38)]
@prop
def blackboard(m): m.box(WD, (3.6, 1.5, .06), (0, .9, 0), bev=.01); m.quad('sign_board', [-1.7, 1., .04], [1.7, 1., .04], [1.7, 2.3, .04], [-1.7, 2.3, .04], uv=np.array([[0, 1], [1, 1], [1, 0], [0, 0]])); m.box(WD, (3.4, .04, .12), (0, .9, .07))
@prop
def schooldesk(m): m.box('parquet', (1.2, .035, .5), (0, .72, .1), (6, 0, 0), bev=.006); [m.box('metal', (.04, .72, .04), (x, 0, z)) for x in (-.5, .5) for z in (-.08, .28)]; [m.box('parquet', (1.2, .03, .3), (0, .43, -.55), bev=.006), m.box('parquet', (1.2, .3, .03), (0, .6, -.72), (-8, 0, 0), bev=.006)]; [m.box('metal', (.04, .85, .04), (x, 0, -.7)) for x in (-.5, .5)]; [m.box('metal', (.04, .04, .8), (x, .1, -.3)) for x in (-.5, .5)]; m.box('color_2f4a5a', (.18, .03, .24), (.2, .75, .1), (6, 10, 0)); m.cbox((1.2, .75, .5), (0, 0, .1)); m.cbox((1.2, .8, .3), (0, 0, -.6))
@prop
def locker(m): [(m.box('paint_3c5a5c', (.4, 1.9, .45), (x, .05, 0), bev=.012), m.box('paint_46686a', (.35, 1.8, .02), (x, .1, .23)), [m.box('color_101414', (.18, .012, .01), (x, 1.6 + i * .04, .245)) for i in range(4)], m.box('metal', (.03, .1, .03), (x + .13, 1., .25))) for x in (-.8, -.4, 0, .4, .8)]; m.cbox((2., 1.95, .48))
@prop
def counter(m): m.box('planks', (4, 1.02, .7), col=True); m.box('parquet', (4.2, .06, .85), (0, 1.02, 0), bev=.015); m.box('metal', (.6, .5, .45), (-1.3, 1.08, -.05), bev=.03); [m.loft('color_e6e0d4', [(0, .03), (.02, .04), (.09, .045)], 10, (.2 + i * .15, 1.08, .15)) for i in range(5)]; m.loft('glass', [(0, .2), (.22, .2), (.3, .05)], 14, (1.3, 1.08, 0)); m.loft('color_9a5a2a', [(0, .16), (.08, .15), (.1, .02)], 12, (1.3, 1.09, 0))
@prop
def stool(m): m.loft('metal', [(0, .2), (.03, .2), (.05, .03), (.68, .03)], 12); m.loft('leather_5a1f1a', [(.68, .19), (.7, .2), (.76, .19), (.78, .15)], 14); m.cbox((.35, .75, .35))
@prop
def kitchen(m): m.box('color_8f9a90', (2.4, .88, .6), col=True); m.box('marble', (2.5, .05, .66), (0, .88, 0)); [m.box('color_a2ada2', (.54, .72, .03), (-.9 + i * .6, .08, .31), bev=.01) for i in range(4)]; [m.box('metal', (.14, .02, .03), (-.9 + i * .6, .7, .34)) for i in range(4)]; m.box('color_8f9a90', (2.4, .7, .34), (0, 1.55, -.12)); [m.box('color_a2ada2', (.54, .62, .03), (-.9 + i * .6, 1.59, .06), bev=.01) for i in range(4)]; m.box('color_18191b', (.56, .02, .5), (.6, .93, 0)); m.loft('metal', [(0, .1), (.14, .13), (.2, .06), (.22, .02)], 12, (.7, .95, 0))
@prop
def fridge(m): m.box('paint_c8cfc8', (.7, 1.75, .65), bev=.05, col=True); m.box('metal', (.03, .3, .04), (.27, 1.1, .34)); m.box('metal', (.03, .3, .04), (.27, .6, .34)); m.box('color_30363a', (.7, .015, .02), (0, 1.02, .325))
@prop
def painting(m): m.box('gold', (1.0, 1.3, .05), base=False, bev=.02); m.quad('sign_portrait', [-.42, -.56, .03], [.42, -.56, .03], [.42, .56, .03], [-.42, .56, .03], uv=np.array([[0, 1], [1, 1], [1, 0], [0, 0]]))
@prop
def clock_grand(m): m.box('parquet', (.6, .4, .4), bev=.02); m.box('parquet', (.42, 1.2, .32), (0, .4, 0), bev=.01); m.box('parquet', (.58, .55, .4), (0, 1.6, 0), bev=.02); m.loft('color_e8e0cc', [(0, .2), (.02, .2)], 18, (0, 1.88, .2), (90, 0, 0)); m.box(DK, (.02, .15, .01), (0, 1.88, .225)); m.box(DK, (.1, .02, .01), (.05, 1.87, .225)); m.quad('glass', [-.15, .5, .165], [.15, .5, .165], [.15, 1.5, .165], [-.15, 1.5, .165]); m.loft('gold', [(0, .07), (.02, .07)], 12, (0, .8, .17), (90, 0, 0)); m.cbox((.6, 2.1, .4))
@prop
def curtain_win(m):
    window(m, (0, .9, 0), 0, 1.5, 1.7, fr='color_c9c4b8')
    for s in (-1, 1): m.loft('wool_5a2f34', [(0, .17), (.9, .11), (1.2, .13), (2.1, .2)], 14, (s * .95, .6, .14), sc=(1.3, .45), rough=.12, seed=3)
    m.cyl('metal', .02, 2.5, (-1.25, 2.72, .16), (0, 0, -90), 8)
@prop
def gothic_win(m):
    w, h = 1.3, 3.4; m.quad('glass_night', [-w / 2, 0, .02], [w / 2, 0, .02], [w / 2, h, .02], [-w / 2, h, .02]); [m.box('stonewall', (.18, h + .2, .2), (x, -.1, .05)) for x in (-w / 2, w / 2)]; m.box('stonewall', (w + .5, .2, .35), (0, -.2, .1)); m.loft('stonewall', [(0, w / 2 + .1), (.2, w / 2 + .1)], 5, (0, h, .0), (90, 0, 0), smooth=False); [m.box('color_1a1a1c', (.04, h, .04), (x, 0, .04)) for x in (-.2, .2)]; [m.box('color_1a1a1c', (w, .04, .04), (0, y, .04)) for y in (.8, 1.6, 2.4)]; [m.loft('silk_4a1018', [(0, .2), (1.6, .13), (3.6, .24)], 14, (s * .92, 0, .2), sc=(1.2, .45), rough=.12, seed=3) for s in (-1, 1)]
@prop
def door_in(m): door(m, (0, 0, 0), c='parquet', fr='color_4a3524')
@prop
def crate(m): m.box(WD, (.7, .6, .6), bev=.01, col=True); [m.box(DK, (.74, .08, .64), (0, y, 0)) for y in (.04, .48)]
@prop
def barrel(m): m.loft('planks', [(0, .27), (.4, .34), (.8, .27)], 12, col=True); [m.loft('metal', [(y, r), (y + .05, r)], 12, cap=False) for y, r in ((.14, .305), (.6, .31))]
@prop
def rug(m): m.box('carpet', (3, .015, 2), (0, .002, 0))
@prop
def rug_long(m): m.box('silk_5a1420', (2.4, .015, 14), (0, .002, 0)); [m.box('gold', (.08, .017, 14), (x, .002, 0)) for x in (-1.05, 1.05)]
@prop
def book(m): m.box('leather_3a2218', (.24, .06, .32), bev=.008); m.box('color_d8cca8', (.22, .045, .3), (.012, .008, 0)); m.box('gold', (.08, .003, .08), (0, .06, 0), (0, 45, 0))
@prop
def letter(m): m.box('color_e2d8bc', (.3, .01, .2)); m.loft('color_8a1420', [(.01, .03), (.02, .025)], 10)
@prop
def pendant_item(m): m.loft('gold', [(0, .06), (.02, .08), (.04, .06)], 14); m.loft('crystal', [(.03, .04), (.07, .01)], 6); 
@prop
def herb(m): [m.card('fern', .35, .4, (0, 0, 0), (12, i * 60, 0)) for i in range(6)]; [m.loft('emis_9fd8ff', [(0, .012), (.03, .03), (.06, .005)], 6, (.08 * np.cos(i * 1.3), .28 + .03 * (i % 3), .08 * np.sin(i * 1.3))) for i in range(6)]; m.light((0, .4, 0), '#8fd0ff', .8, 2.5)
@prop
def dagger(m): m.loft('metal', [(0, .005), (.05, .02), (.3, .026), (.31, .026)], 4, (0, 0, 0), sc=(1, .3), smooth=False); m.box('gold', (.14, .02, .03), (0, .31, 0), bev=.004); m.loft('leather_2a1510', [(.33, .014), (.43, .016)], 8); m.loft('crystal', [(.43, .012), (.45, .022), (.48, .004)], 6)
@prop
def lantern(m): m.loft('metal', [(0, .09), (.03, .09), (.03, .06)], 8); m.loft('emis_bfe4ff', [(.03, .055), (.2, .055)], 8); m.loft('metal', [(.2, .09), (.27, .03), (.32, .01)], 8); [m.box('metal', (.01, .18, .01), (.075 * np.sin(a), .03, .075 * np.cos(a))) for a in (0, 1.57, 3.14, 4.71)]
@prop
def radio(m): m.box('parquet', (.5, .3, .2), bev=.03); m.quad('wool_8a7a58', [-.2, .05, .105], [.02, .05, .105], [.02, .25, .105], [-.2, .25, .105]); m.box('emis_ffc070', (.16, .05, .01), (.13, .18, .1)); [m.loft('gold', [(0, .025), (.02, .022)], 10, (x, .09, .1), (90, 0, 0)) for x in (.09, .17)]
@prop
def cello(m): m.loft('parquet', [(.12, .1), (.2, .2), (.4, .23), (.55, .15), (.65, .15), (.8, .19), (.92, .12), (.95, .02)], 14, (0, 0, 0), (-12, 0, 0), sc=(1, .35)); m.box(DK, (.04, .7, .03), (0, .9, -.13), (-12, 0, 0)); m.box(DK, (.05, .5, .02), (0, .38, .03), (-12, 0, 0)); m.cyl('metal', .01, .15, (0, 0, .02), n=5)
@prop
def stairs(m):
    for i in range(12): m.box('parquet', (1.4, .05, .3), (0, .2 * (i + 1) - .05, -.28 * i)); m.box('color_c9c4b8', (1.4, .2, .03), (0, .2 * i, -.28 * i + .13)); m.box('parquet', (.05, .9, .05), (.68, .2 * (i + 1), -.28 * i))
    m.box('parquet', (.08, .08, 4.1), (.68, 2.25, -1.55), (-35.5, 0, 0), base=False); m.cbox((1.4, .1, 4.2), (0, 1.15, -1.55), (-35.5, 0, 0), base=False)
if __name__ == '__main__':
    J = {}
    for n, m in ALL.items(): m.save(n, OUT); J[n] = dict(col=m.col, lights=m.lights)
    json.dump(J, open(f'{OUT}/props.json', 'w')); T = {n: m.tris() for n, m in ALL.items()}; print(len(ALL), 'объектов; самые тяжёлые:', sorted(T.items(), key=lambda x: -x[1])[:8]); print(sorted({k for m in ALL.values() for k in m.g}))
