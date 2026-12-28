"""Текстуры восьми миров: python3 tools/textures/rift.py"""
import sys, os; sys.path.insert(0, os.path.dirname(__file__))
src = open(os.path.join(os.path.dirname(__file__), 'make.py'), encoding='utf8').read().split('# --- персонажи ---')[0]; __file__ = os.path.abspath(__file__); exec(src)
f1, f2, f3 = fft(2., seed=21), fft(1.4, seed=22), fft(.9, seed=23)
def env(name, c, h, k=3., **kw): save(name, c, h, k, **kw)
# песчаник, песок
la = .5 + .5 * np.sin((Y * 26 + (f1 - .5) * 5) * 2 * np.pi / 2); env('sandstone', mix(hx('#a8875c'), hx('#dcc296'), la * .5 + f2 * .5) * (.8 + .35 * f3[..., None]), la * .4 + f2 * .7 + f3 * .2, 3.)
rp = .5 + .5 * np.sin((Y * 14 + (fft(2.2, seed=5) - .5) * 9) * 2 * np.pi); env('sand', mix(hx('#b08a56'), hx('#e0bf88'), rp * .55 + f1 * .45) * (.9 + .15 * f3[..., None]), rp * .8 + f3 * .15, 1.6)
d, rn, fx, fy = cells(4, 5, .5, seed=13); e = ss(d + (f2 - .5) * .006, .002, .012); env('blocks', mix(hx('#4a3c28'), mix(hx('#a88a5e'), hx('#d0b484'), rn) * (.75 + .5 * f2[..., None]), e), e * 1.2 + f2 * .5, 3.)
# лёд и лава
cr, rs = voro(30, 31); ck = ss(np.abs(fft(1.7, seed=7) - .5), .018, .0); env('ice', mix(hx('#6fa4c4'), hx('#d4ecf8'), f1 * .6 + rs * .4) * (.9 + .15 * f3[..., None]) + ck[..., None] * .25, f1 * .5 + ss(cr, 0, .03) * .5 - ck * .4, 2.2)
v, rs = voro(24, 33); e = ss(v + (f2 - .5) * .02, .006, .05); hot = 1 - e; env('basalt', mix(hx('#5a2410'), mix(hx('#1c1816'), hx('#3e3632'), rs) * (.7 + .6 * f2[..., None]), ss(v, .0, .02)), e * 1.4 + f2 * .4, 3.6)
save('lava', mix(mix(hx('#200802'), hx('#c62a04'), ss(hot + f1 * .5, .3, .7)), hx('#ffd060'), ss(hot * f1 * 2, .5, 1.1)))
# панели города, лаборатории, станции
def panels(name, nx, ny, c0, c1, line, seed, off=0., wear=.2):
    d, rn, fx, fy = cells(nx, ny, off, seed=seed); e = ss(d, .002, .007); r2 = ss(np.minimum(np.minimum(fx, 1 - fx), np.minimum(fy, 1 - fy)), .06, .075); bolt = np.zeros_like(X)
    for a in (.12, .88):
        for b in (.12, .88): bolt = np.maximum(bolt, ss(np.hypot((fx - a) * ny / nx, fy - b), .028, .018))
    c = mix(hx(c0), hx(c1), rn * .7 + f3 * .3) * (1 - wear * ss(f1, .52, .7)[..., None]) * (.94 + .1 * r2[..., None]); env(name, mix(hx(line), c, e) * (1 - .3 * bolt[..., None]), e + r2 * .35 + bolt * .5, 2.)
panels('panel', 3, 4, '#59636c', '#7f8b94', '#14181c', 41, .5); panels('hull', 4, 4, '#a9b1b6', '#cfd6da', '#3a4046', 42, 0., .12); panels('labtile', 6, 6, '#b8c2c0', '#d8e0dc', '#5a6664', 43, 0., .15)
gx = np.abs((X * 16) % 1 - .5); gy = np.abs((Y * 16) % 1 - .5); gr = ss(np.maximum(gx, gy), .30, .38); env('grate', mix(hx('#0c0e10'), hx('#56606a'), gr) * (.8 + .3 * f1[..., None]), gr, 2.4)
# плиты Перекрёстка: тёмный полированный камень с золотыми прожилками
d, rn, fx, fy = cells(3, 3, 0., seed=51); ve = ss(np.abs(fft(1.9, seed=52) - .5), .010, .0) * ss(f1, .35, .6); e = ss(d, .001, .005); c = mix(hx('#20243a'), hx('#3a3f5c'), rn * .4 + f1 * .6) * (.85 + .25 * f3[..., None]) + ve[..., None] * hx('#c8a060') * .7; env('slab', mix(hx('#a88444'), c, e), e * .8 + f1 * .1, 1.4)
# окна небоскрёбов: тёмный фасад и карта свечения
w = np.zeros((N, N, 3)); r = np.random.default_rng(3); em = np.zeros((N, N, 3)); w[:] = hx('#181d26')
for i in range(16):
    for j in range(20):
        x0, y0 = i * 32, int(j * 25.6); s = (slice(y0 + 5, y0 + 21), slice(x0 + 4, x0 + 28)); on = r.random() < .36; c = [hx('#ffcf90'), hx('#9fdcff'), hx('#ff8ac0'), hx('#fff0d0')][r.choice(4, p=[.45, .3, .08, .17])]; w[s] = hx('#0e1620'); em[s] = c * r.uniform(.35, 1.) if on else hx('#101a26') * .5
save('tower', w, None); save('tower_e', em)
# магический лес и мох
env('moss', mix(hx('#16301f'), hx('#4a7a3a'), f3) * (.6 + .7 * f1[..., None]) + ss(f2, .6, .72)[..., None] * hx('#2a4a5a') * .5, f3 + f2 * .5, 2.4)
env('ash', mix(hx('#262220'), hx('#4a4442'), f2) * (.75 + .45 * f3[..., None]), f2 * .7 + f3 * .4, 2.6); env('icesnow', mix(hx('#a8c4dc'), hx('#eaf4fc'), f1 * .7 + f3 * .3), f1 + .2 * f3, 1.6)
# орнаменты и вывески
from PIL import ImageFont
F = os.path.join(os.path.dirname(__file__), '../../game/ui/fonts/')
def sign(name, t, col, font='PTS75F.ttf', sz=88, W=512, H=128):
    im = Image.new('RGB', (W, H), (8, 10, 16)); d = ImageDraw.Draw(im); fo = ImageFont.truetype(F + font, sz); b = d.textbbox((0, 0), t, font=fo); g = Image.new('RGB', (W, H)); dg = ImageDraw.Draw(g); p = ((W - b[2] - b[0]) / 2, (H - b[3] - b[1]) / 2); c = tuple(int(x * 255) for x in hx(col)); dg.text(p, t, font=fo, fill=c); a = np.array(g).astype(float); bl = np.array(g.filter(ImageFilter.GaussianBlur(9))).astype(float) * 1.5; a = a + bl + np.array(im); dg = Image.fromarray(np.clip(a, 0, 255).astype('u1')); dg.save(O + name + '.png')
sign('neon_1', 'НОКТЮРН', '#ff4a9a'); sign('neon_2', 'РАМЕН 24', '#ffb04a'); sign('neon_3', 'ДИРЕКТИВА', '#4ad8ff', sz=76); sign('neon_4', 'ОМНИ', '#8affc0')
G = 256; im = Image.new('L', (G, G), 0); d = ImageDraw.Draw(im); [d.ellipse([a, a, G - a, G - a], outline=255, width=wd) for a, wd in ((6, 5), (26, 3), (74, 4))]
for k in range(12): t = k / 12 * 2 * np.pi; p = (128 + 88 * np.cos(t), 128 + 88 * np.sin(t)); q = (128 + 102 * np.cos(t + .16), 128 + 102 * np.sin(t + .16)); d.line([p, q], fill=255, width=4); d.line([(128 + 54 * np.cos(t), 128 + 54 * np.sin(t)), (128 + 54 * np.cos(t + 2 * np.pi * 5 / 12), 128 + 54 * np.sin(t + 2 * np.pi * 5 / 12))], fill=200, width=2)
a = np.array(im.filter(ImageFilter.GaussianBlur(.8))) / 255.; b = np.array(im.filter(ImageFilter.GaussianBlur(6))) / 255.; save('rune', np.ones((G, G, 3)), alpha=np.clip(a + b * .8, 0, 1))
n = 128; y, x = (np.mgrid[0:n, 0:n] + .5) / n * 2 - 1; save('ring', np.ones((n, n, 3)), alpha=np.exp(-((np.hypot(x, y) - .78) / .09) ** 2)); s_ = np.clip(1 - np.abs(y) / (.16 * (1 - x ** 2) + 1e-3), 0, 1); save('slash', np.ones((n, n, 3)), alpha=s_ ** 1.2)
im = Image.new('L', (128, 256), 0); d = ImageDraw.Draw(im); r = np.random.default_rng(6)
def bolt(p, ang, l, wd):
    while l > 0 and wd > .8:
        q = (p[0] + np.sin(ang) * 14, p[1] + np.cos(ang) * 14); d.line([p, q], fill=255, width=int(wd)); p = q; ang = ang * .5 + r.normal(0, .55); l -= 14
        if r.random() < .16 and wd > 2: bolt(p, r.choice([-1, 1]) * .8, l * .4, wd * .5)
bolt((64, 0), 0, 256, 5); a = np.array(im.filter(ImageFilter.GaussianBlur(.7))) / 255.; b = np.array(im.filter(ImageFilter.GaussianBlur(5))) / 255.; Image.fromarray((np.dstack([np.ones((256, 128, 3)), np.clip(a + b, 0, 1)]) * 255).astype('u1')).save(O + 'bolt.png')
print('готово')
