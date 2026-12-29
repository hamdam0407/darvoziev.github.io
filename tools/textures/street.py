"""Витрины Неон-Сити: python3 tools/textures/street.py -> shop.png (восемь магазинов 4x2) и signs2.png (вывески-лопатки)"""
import os, numpy as np
from PIL import Image, ImageDraw, ImageFont, ImageFilter
D = os.path.dirname(os.path.abspath(__file__)); O = D + '/../../game/art/textures/'; F = D + '/../../game/ui/fonts/PTS75F.ttf'; r = np.random.default_rng(5)
W, H = 256, 256; im = Image.new('RGB', (W * 4, H * 2)); f = ImageFont.truetype(F, 34)
S = [('РАМЕН', '#ffb45a', '#5a2c10'), ('АПТЕКА', '#7dffb0', '#143a2c'), ('НОЧЬ', '#ff6ab0', '#3c1434'), ('РЕМОНТ', '#8ad8ff', '#16303e'), ('ЧАЙ', '#ffd890', '#4a3014'), ('ИГРЫ', '#b08aff', '#241646'), ('КНИГИ', '#ffe6b8', '#46321c'), ('ЦВЕТЫ', '#a8ffc0', '#20402a')]
for i, (t, c, b) in enumerate(S):
    s = Image.new('RGB', (W, H), '#15181b'); d = ImageDraw.Draw(s)
    g = np.array(Image.new('RGB', (W, 150), b)).astype(float); yy = np.linspace(1.5, .55, 150)[:, None, None]; s.paste(Image.fromarray(np.clip(g * yy * 1.5, 0, 255).astype('uint8')), (0, 66))
    for y in (112, 146, 180): # полки с товаром
        x = 8
        while x < 170:
            w = int(r.integers(6, 18)); h = int(r.integers(10, 27)); k = r.uniform(.35, 1.); q = tuple(int(v * k) for v in Image.new('RGB', (1, 1), ['#ffcf90', '#e07050', '#70b0c0', '#d8d0b0', '#80a060', c][r.integers(0, 6)]).getpixel((0, 0))); d.rectangle([x, y - h, x + w, y], fill=q); x += w + int(r.integers(1, 5))
        d.rectangle([4, y, 172, y + 3], fill='#1c1410')
    for x in (30, 90, 150): d.ellipse([x - 7, 70, x + 7, 80], fill='#fff4d8')
    if i % 3 != 1: x = 120 if i % 2 else 60; d.ellipse([x - 9, 118, x + 9, 140], fill='#0c0c0e'); d.rounded_rectangle([x - 19, 139, x + 19, 215], 9, fill='#0c0c0e')
    d.rectangle([184, 74, 246, 246], fill='#22282c'); d.rectangle([190, 82, 240, 206], fill=b); d.rectangle([190, 82, 240, 130], fill=c); d.ellipse([233, 160, 239, 172], fill='#c8c8c0')
    d.rectangle([0, 216, 178, 256], fill='#24282a'); [d.line([0, y, 178, y], fill='#171a1c', width=2) for y in (228, 242)]
    for x in (0, 88, 174, 250): d.rectangle([x, 66, x + 6, 256], fill='#101214')
    d.rectangle([0, 4, 256, 60], fill='#0a0c0e'); gl = Image.new('RGB', (W, H)); dg = ImageDraw.Draw(gl); bb = dg.textbbox((0, 0), t, font=f); dg.text(((W - bb[2]) / 2, 12), t, font=f, fill=c); dg.rectangle([6, 8, 249, 56], outline=c, width=2)
    a = np.array(s).astype(float) + np.array(gl).astype(float) + np.array(gl.filter(ImageFilter.GaussianBlur(9))).astype(float) * 1.1; im.paste(Image.fromarray(np.clip(a, 0, 255).astype('uint8')), (i % 4 * W, i // 4 * H))
im.save(O + 'shop.png', optimize=True)
im = Image.new('RGB', (512, 512)); f = ImageFont.truetype(F, 52)
for i, (t, c) in enumerate([('ОТЕЛЬ', '#ff5a6a'), ('КАФЕ', '#ffb45a'), ('БАР', '#5ae0ff'), ('ЛАПША', '#ffe070'), ('24', '#8affb0'), ('ДЖАЗ', '#d080ff'), ('САУНА', '#ff80b8'), ('ТАКСИ', '#ffd040')]):
    s = Image.new('RGB', (64, 512), '#0a0c10'); g = Image.new('RGB', (64, 512)); d = ImageDraw.Draw(g); d.rounded_rectangle([4, 4, 59, 507], 8, outline=c, width=3); n = len(t); k = 470 / n if n > 2 else 150
    for j, ch in enumerate(t): bb = d.textbbox((0, 0), ch, font=f); d.text(((64 - bb[2] - bb[0]) / 2, 256 + (j - n / 2) * k + (k - 64) / 2), ch, font=f, fill=c)
    a = np.array(s).astype(float) + np.array(g).astype(float) + np.array(g.filter(ImageFilter.GaussianBlur(8))).astype(float) * 1.2; im.paste(Image.fromarray(np.clip(a, 0, 255).astype('uint8')), (i * 64, 0))
im.save(O + 'signs2.png', optimize=True)
