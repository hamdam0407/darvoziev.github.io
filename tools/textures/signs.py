"""Вывески, доска, портрет, иконка приложения"""
from PIL import Image, ImageDraw, ImageFont, ImageFilter
import numpy as np, os
B = os.path.join(os.path.dirname(__file__), '../../game/'); O = B + 'art/textures/'; F = B + 'ui/fonts/'
def G(s): return ImageFont.truetype(F + 'EBGaramond12-Regular.otf', s)
def P(s): return ImageFont.truetype(F + 'PTS75F.ttf', s)
def sign(n, t, w, h, bg, fg, f, s, bd=True):
    im = Image.new('RGB', (w, h), bg); d = ImageDraw.Draw(im); d.text((w / 2, h / 2), t, font=f(s), fill=fg, anchor='mm')
    if bd: d.rectangle([6, 6, w - 7, h - 7], outline=fg, width=3)
    im.save(O + f'sign_{n}.png')
sign('cafe', 'Кафе «Маяк»', 1024, 128, '#2a1512', '#f0c884', G, 92); sign('police', 'ПОЛИЦИЯ', 1024, 128, '#1c2a44', '#dfe6ee', P, 84); sign('books', 'Букинист', 1024, 128, '#1d3026', '#d9c48c', G, 92); sign('clock', 'Часовая мастерская', 1024, 128, '#1c1a18', '#c9a45c', G, 88); sign('school', 'МГЛИНСКАЯ ШКОЛА  ·  1896', 1024, 64, '#d9d1bf', '#3a3228', G, 48, False); sign('mine', 'ШАХТА № 3 — ЗАКРЫТО', 512, 96, '#3a2c1e', '#c8b48a', P, 38, False); sign('bus', '7', 128, 128, '#2c5a7a', '#ffffff', P, 90)
im = Image.new('RGB', (1024, 400), '#22332b'); d = ImageDraw.Draw(im); c = '#cfd8cf'; d.text((40, 24), 'История края. Чума 1612 года', font=G(54), fill=c)
for i, t in enumerate(['— три сестры-основательницы', '— легенда об Источнике', '— почему город не вымер?']): d.text((60, 120 + i * 66), t, font=G(44), fill=c)
d.arc([720, 110, 940, 330], 0, 360, fill=c, width=4); [d.line([(830, 220), (830 + 110 * np.sin(a), 220 - 110 * np.cos(a))], fill=c, width=3) for a in (0, 2.094, 4.189)]; d.text((700, 340), 'иней · пепел · свет', font=G(36), fill=c); a = np.array(im.filter(ImageFilter.GaussianBlur(.7))).astype(float); a += np.random.default_rng(1).normal(0, 7, a.shape[:2])[..., None]; Image.fromarray(np.clip(a, 0, 255).astype('u1')).save(O + 'sign_board.png')
im = Image.new('RGB', (384, 512), '#1a120e'); d = ImageDraw.Draw(im)
for i in range(120): r = 260 - i * 2; d.ellipse([192 - r, 230 - r * 1.2, 192 + r, 230 + r * 1.2], fill=(26 + i // 3, 18 + i // 4, 14 + i // 6))
d.ellipse([92, 330, 292, 640], fill='#220d12'); d.polygon([(150, 380), (192, 330), (234, 380), (192, 520)], fill='#6e6456'); d.rectangle([172, 280, 212, 350], fill='#a88e7c'); d.ellipse([134, 150, 250, 310], fill='#bfa694'); d.pieslice([118, 120, 266, 320], 180, 360, fill='#1c120e'); d.rectangle([118, 215, 140, 380], fill='#1c120e'); d.rectangle([244, 215, 266, 380], fill='#1c120e')
for x in (168, 216): d.ellipse([x - 11, 226, x + 11, 238], fill='#2a1a14'); d.line([(x - 14, 212), (x + 14, 210)], fill='#3a241a', width=4)
d.line([(192, 232), (188, 262), (196, 264)], fill='#8a7060', width=3); d.line([(174, 284), (210, 284)], fill='#7a4038', width=5); im = im.filter(ImageFilter.GaussianBlur(3.2)); a = np.array(im).astype(float); r = np.random.default_rng(2).normal(0, 1, (128, 96)); r = np.array(Image.fromarray(r.astype('f4')).resize((384, 512))); Image.fromarray(np.clip(a * (1 + .09 * r[..., None]), 0, 255).astype('u1')).save(O + 'sign_portrait.png')
# иконка: иней и пепел
n = 432; y, x = (np.mgrid[0:n, 0:n] + .5) / n * 2 - 1; q = np.hypot(x, y); bg = np.zeros((n, n, 3)); t = np.clip((x + 1) / 2, 0, 1)[..., None]; bg = (np.array([24, 44, 70]) * (1 - t) + np.array([70, 26, 14]) * t) * np.clip(1.25 - q * .7, .2, 1)[..., None]; im = Image.fromarray(np.clip(bg, 0, 255).astype('u1')); gl = Image.new('RGB', (n, n)); d = ImageDraw.Draw(gl); c = n / 2
for k in range(3):
    a = np.pi / 3 * k + np.pi / 6 + np.pi
    for m in range(1): pass
for k in range(6):
    a = np.pi / 3 * k + np.pi / 6; ex, ey = c + 120 * np.cos(a), c + 120 * np.sin(a); col = (170, 220, 255) if np.cos(a) < 0 else (255, 150, 70); d.line([(c, c), (ex, ey)], fill=col, width=9)
    for s in (.45, .72):
        for z in (-1, 1): sx, sy = c + 120 * s * np.cos(a), c + 120 * s * np.sin(a); d.line([(sx, sy), (sx + 38 * np.cos(a + z * .8), sy + 38 * np.sin(a + z * .8))], fill=col, width=7)
b = np.array(gl.filter(ImageFilter.GaussianBlur(14))).astype(float) * 1.3 + np.array(gl.filter(ImageFilter.GaussianBlur(1.2))) + np.array(im); im = Image.fromarray(np.clip(b, 0, 255).astype('u1')); im.save(B + 'ui/icon_432.png'); im.resize((192, 192), Image.LANCZOS).save(B + 'icon.png'); Image.fromarray(np.clip(bg, 0, 255).astype('u1')).save(B + 'ui/icon_bg.png'); f = b - np.array(bg); al = np.clip(f.max(2) * 1.2, 0, 255); Image.fromarray(np.dstack([np.clip(f / np.maximum(al, 1)[..., None] * 255, 0, 255), al]).astype('u1')).save(B + 'ui/icon_fg.png')
