"""Внешность героев «Инея и пепла». Все персонажи оригинальные; имена и лица вымышлены.
Материалы одежды: <ткань>_<цвет hex>. Значения detail — силы морф-таргетов MakeHuman (0..1)."""
def ll(l): return lambda p, r, front, h: l * (.8 if front else 1)
def top_long(a, b): return lambda p, r, front, h: a if h > .45 else b
LONG = dict(mode='long', part=.22, len=ll(4.6), n=230, seg=12, w=.40, vol=.2, curl=.12, grav=.75, over=.62)
CAST = dict(
 # Вера Лесницкая, 21 год — главная героиня
 vera=dict(g='female', muscle=.42, weight=.38, height=.55, skin='#dcae95', lips='#b4635f', hair='#4a2616', blush=.6, liner=.55, brow=.85, freckles=.7,
  detail={'eyes/*-eye-scale-incr': .35, 'mouth/mouth-lowerlip-volume-decr': .35, 'mouth/mouth-upperlip-volume-decr': .3, 'mouth/mouth-scale-vert-decr': .3, 'head/head-oval': .4, 'nose/nose-width2-decr': .3, 'cheek/*-cheek-bones-incr': .3, 'nose/nose-point-up': .2},
  look=[('top', 'knit_7a2f35', .13, 5, -.7, .1, 0., .14), ('collar', 'knit_7a2f35', 'turtle', .6), ('pants', 'denim_2f4260'), ('boots', 'leather_4a2f20', 2.6), ('collar', 'wool_3f4a55', 'scarf')], hairstyle=LONG, seed=3),
 # Ильмар Вейс — вампир, выглядит на 26, родился в 1871
 ilmar=dict(g='male', muscle=.55, weight=.36, height=.72, skin='#d9c2b6', lips='#a86a66', hair='#17120f', blush=.15, liner=.5, brow=1.15, sockets=.55, cap=.9,
  detail={'cheek/*-cheek-bones-incr': .8, 'chin/chin-width-incr': .2, 'chin/chin-prominent-incr': .3, 'cheek/*-cheek-volume-decr': .5, 'nose/nose-greek-incr': .4, 'eyes/*-eye-scale-incr': .15, 'mouth/mouth-lowerlip-volume-decr': .5, 'mouth/mouth-upperlip-volume-decr': .4, 'mouth/mouth-scale-vert-decr': .3, 'head/head-oval': .3},
  look=[('top', 'wool_1b1e26', .22, 8, -.6, .14, 0., .3), ('skirt', 'wool_1b1e26', 4.6, .16, .85, .22), ('placket', 'wool_14161c', 'metal', .3, -.6, 5, .2), ('collar', 'wool_1b1e26', 'stand', .62), ('pants', 'wool_14151a'), ('boots', 'leather_120f0e', 2.4)],
  hairstyle=dict(mode='back', len=top_long(1.7, 1.1), n=260, seg=8, w=.34, vol=.3, grav=.35, over=.1), seed=5),
 # Северин Аргаст — глава клана Инея
 severin=dict(g='male', age=.38, muscle=.5, weight=.38, height=.8, skin='#d3c4bb', lips='#8f5f5d', hair='#b9b6b2', browc='#6b6764', blush=.1, liner=.4, brow=1.1, sockets=.7, cap=.75,
  detail={'cheek/*-cheek-bones-incr': 1., 'cheek/*-cheek-volume-decr': .8, 'nose/nose-hump-incr': .5, 'nose/nose-scale-vert-incr': .3, 'chin/chin-height-incr': .35, 'head/head-rectangular': .5, 'eyebrows/eyebrows-angle-down': .5},
  look=[('top', 'silk_2a0f16', .16, 7, -.6, .06), ('skirt', 'wool_120d12', 6.6, .2, .95, .3), ('top', 'wool_120d12', .3, 9, -.3, .12, .5, .3), ('placket', 'silk_4a1420', 'gold', .36, -.3, 6, .34), ('collar', 'wool_120d12', 'lapel', .7, .2), ('collar', 'silk_4a1420', 'stand', .5, .04), ('pants', 'wool_0e0c10'), ('boots', 'leather_0c0a0a', 2.6), ('pendant', 'gold', 1.5, .5, 'gem_8a1020')],
  hairstyle=dict(mode='back', len=top_long(3.6, 2.6), n=250, seg=10, w=.36, vol=.2, grav=.5, over=.35), seed=8),
 # Кассия — клан Инея, военачальница Северина
 kassia=dict(g='female', muscle=.55, weight=.33, height=.75, skin='#d8c6bf', lips='#7a1f2a', hair='#c9b48a', browc='#6a5636', blush=.1, liner=1., brow=.9, sockets=.5,
  detail={'cheek/*-cheek-bones-incr': .9, 'eyes/*-eye-corner1-up': .5, 'chin/chin-triangle': .4, 'cheek/*-cheek-volume-decr': .5, 'mouth/mouth-upperlip-volume-incr': .3, 'nose/nose-width2-decr': .4},
  look=[('top', 'leather_1d1418', .1, 4, -.5, .05), ('skirt', 'silk_1a1016', 6.8, .1, .8, .45), ('belt', 'leather_0d0a0a', .55, .16, .2, 'metal'), ('collar', 'leather_1d1418', 'stand', .7), ('boots', 'leather_0c0a0a', 2.8), ('pants', 'leather_141012')],
  hairstyle=dict(mode='bun', len=2.2, n=280, seg=8, w=.36, vol=.12, over=.1), seed=4),
 # Данияр Волох — оборотень, лесник, 24 года
 dan=dict(g='male', muscle=.8, weight=.52, height=.68, skin='#b98463', lips='#93574b', hair='#20130c', blush=.45, brow=1.35, stubble=.6, sockets=.35, scar=True, ethnic={'caucasian': .6, 'asian': .4},
  detail={'chin/chin-width-incr': .4, 'chin/chin-jaw-drop-incr': .2, 'head/head-square': .3, 'nose/nose-width2-incr': .2},
  look=[('top', 'plaid_ffffff', .16, 6, -.75, .14, 0., .5), ('top', 'leather_3a271a', .28, 8, -.35, .14, 0., .3, -.2), ('collar', 'wool_8c7d66', 'lapel', .55, .2), ('placket', 'plaid_ffffff', None, .30, -.3, 0, .3), ('pants', 'denim_26303c', .1, .12, 0., .25, .12), ('belt', 'leather_2a1a10', -.1, .22, .16), ('boots', 'leather_33231a', 2.3)],
  hairstyle=dict(mode='messy', len=1.35, n=300, seg=7, w=.3, vol=.34, grav=.4, over=.1), seed=9),
 # Агата Волох — старейшина стаи
 agata=dict(g='female', age=.85, muscle=.5, weight=.5, height=.45, skin='#b5876b', lips='#8d574e', hair='#8f8a84', browc='#5a544e', blush=.3, brow=1., sockets=.5, ethnic={'caucasian': .6, 'asian': .4},
  detail={'cheek/*-cheek-bones-incr': .5, 'nose/nose-hump-incr': .3},
  look=[('top', 'wool_5b4632', .16, 6, -.5, .14), ('skirt', 'wool_3b2c2a', 7., .14, .9, .3, .25), ('collar', 'wool_7c3b28', 'scarf'), ('belt', 'leather_2a1a10', .6, .22, .18, 'metal'), ('boots', 'leather_33231a', 2.2), ('pendant', 'leather_2a1a10', 2., .55, 'gem_c0702a')],
  hairstyle=dict(LONG, part=.0, len=ll(4.0), curl=.1), seed=6),
 # Рита Соколова — учительница истории, подруга
 rita=dict(g='female', muscle=.4, weight=.5, height=.42, skin='#e0b79d', lips='#c05a62', hair='#8a4a1c', browc='#5b3216', blush=.8, liner=.6, brow=.8, freckles=1.,
  detail={'head/head-round': .5, 'cheek/*-cheek-volume-incr': .3, 'nose/nose-point-up': .4, 'eyes/*-eye-scale-incr': .3},
  look=[('top', 'wool_c08a3a', .14, 6, .3, .1), ('skirt', 'wool_4a5a44', 4.6, .24, 1.0, .3), ('belt', 'leather_3a2414', .85, .38, .14), ('collar', 'silk_b8a890', 'lapel', .4, .08), ('pants', 'wool_2a2428'), ('boots', 'leather_5a3420', 2.8), ('glasses', 'metal')],
  hairstyle=dict(mode='bun', len=2.0, n=280, seg=8, w=.36, vol=.22, over=.1), seed=2),
 # Тихон Савич — сторож школы, хранитель преданий
 tihon=dict(g='male', age=.95, muscle=.4, weight=.5, height=.5, skin='#cfa48c', lips='#9b6a60', hair='#c8c4bd', browc='#a8a39c', blush=.7, brow=1.5, sockets=.5, cap=.5,
  detail={'nose/nose-volume-incr': .4}, look=[('top', 'wool_4a4f45', .2, 7, -.8, .18, 0., .3), ('placket', 'wool_3c4038', 'leather_1a1410', .3, -.7, 5, .16), ('collar', 'wool_4a4f45', 'lapel', .5, .1), ('collar', 'knit_6b6258', 'turtle', .4, .04), ('pants', 'wool_2e2c2a', .1, .14, 0., .25, .12), ('boots', 'leather_1f1813', 2.6)],
  hairstyle=dict(mode='crop', len=.8, n=240, seg=5, w=.3, vol=.12, grav=.3, over=.1), beard=dict(len=1.5, n=300), seed=7),
 # Лейтенант Громов
 gromov=dict(g='male', age=.3, muscle=.6, weight=.62, height=.6, skin='#d2a48a', lips='#a06a60', hair='#3a2a1e', blush=.5, brow=1.2, stubble=.45, sockets=.45,
  detail={'head/head-square': .5, 'chin/chin-width-incr': .4}, look=[('top', 'wool_202a3a', .2, 7, -.6, .12, 0., .3), ('placket', 'wool_1a2230', 'gold', .3, -.5, 6, .15), ('collar', 'wool_202a3a', 'lapel', .5, .12), ('collar', 'silk_a8b4c4', 'stand', .3, .03), ('belt', 'leather_0f0c0a', .3, .3, .2, 'gold'), ('pants', 'wool_1a2230', .08, .1, 0., .25, .08), ('boots', 'leather_0f0c0a', 2.), ('cap', 'wool_202a3a')],
  hairstyle=dict(mode='crop', len=.6, n=220, seg=4, w=.28, vol=.06, grav=.4, over=.1), seed=1),
 # Павел — хозяин кафе «Маяк»
 pavel=dict(g='male', age=.25, muscle=.45, weight=.75, height=.52, skin='#ddae92', lips='#ab6f63', hair='#5a3a20', blush=.8, brow=1.2, stubble=.3,
  detail={'head/head-round': .5}, look=[('top', 'silk_c9c2b2', .12, 6, -.5, .12, .6), ('skirt', 'denim_3b2f28', 3.6, .16, .7, .1), ('collar', 'silk_c9c2b2', 'lapel', .35, .06), ('belt', 'leather_3a2616', .55, .22, .12), ('pants', 'denim_2c2a2c'), ('boots', 'leather_2a1c12', 1.4)], forearm=1.,
  hairstyle=dict(mode='crop', len=.9, n=260, seg=5, w=.3, vol=.16, grav=.3, over=.1), beard=dict(len=.6, n=300), seed=12),
 # горожане
 townm=dict(g='male', age=.45, muscle=.45, weight=.55, height=.55, skin='#cfa38a', lips='#9c6a5e', hair='#4a4038', blush=.5, brow=1.1, stubble=.5,
  look=[('top', 'wool_3d4a3c', .22, 8, -.8, .16, 0., .3), ('placket', 'wool_333e32', 'leather_14100c', .32, -.7, 5, .16), ('collar', 'wool_5a4a3a', 'scarf'), ('pants', 'denim_262c36', .09), ('boots', 'leather_241a14', 2.)],
  hairstyle=dict(mode='crop', len=.8, n=230, seg=5, w=.3, vol=.14, grav=.3, over=.1), seed=13),
 townf=dict(g='female', age=.3, muscle=.4, weight=.52, height=.48, skin='#d9ab92', lips='#a85c5a', hair='#2c1e16', blush=.5, liner=.4, brow=.9, ethnic={'caucasian': .7, 'asian': .3},
  look=[('top', 'wool_5a4256', .2, 7, -.4, .14, 0., .3), ('skirt', 'wool_5a4256', 4.8, .16, .9, .28), ('placket', 'wool_4a3648', 'metal', .3, -.5, 5, .16), ('collar', 'knit_8a8078', 'scarf'), ('pants', 'wool_1f1c20'), ('boots', 'leather_1c1512', 2.6)],
  hairstyle=dict(LONG, part=-.2, len=ll(2.6), curl=.02), seed=14),
 # порождение Мглы и её Хозяйка
 shade=dict(g='male', muscle=.7, weight=.1, height=.9, skin='#101318', lips='#101318', hair='#0a0c10', blush=0, brow=.0, skin_tex=False, forearm=9.,
  detail={'cheek/*-cheek-volume-decr': 1., 'eyes/*-eye-push1-in': 1.}, look=[('top', 'shade', .12, 3, -.3, .5, 2.2), ('skirt', 'shade', 6.2, .1, .9, .35, .6), ('collar', 'shade', 'scarf')]),
 mistress=dict(g='female', muscle=.4, weight=.2, height=.95, skin='#9aa6b0', lips='#3a3f4a', hair='#dfe6ec', browc='#8a949c', blush=0, liner=1., brow=.7, sockets=1.,
  detail={'cheek/*-cheek-bones-incr': 1., 'cheek/*-cheek-volume-decr': 1., 'eyes/*-eye-scale-incr': .6},
  look=[('top', 'silk_8fa3b5', .1, 5, -.3, .1), ('skirt', 'silk_8fa3b5', 7.6, .12, .9, .7, .5), ('belt', 'metal', .5, .12, .12, 'gem_9fe0ff')],
  hairstyle=dict(LONG, part=0., len=ll(7.5), seg=16, w=.36, curl=.2, over=.35), seed=21),
 # ================= «Хранители Разлома» =================
 # Бран Железный Дол — воин, кузнец разрушенного королевства
 bran=dict(g='male', age=.4, muscle=.92, weight=.6, height=.72, skin='#c99a80', lips='#96635a', hair='#5a2c16', browc='#4a2412', blush=.7, brow=1.4, sockets=.5,
  detail={'head/head-square': .6, 'chin/chin-width-incr': .5, 'nose/nose-hump-incr': .4, 'cheek/*-cheek-bones-incr': .4},
  look=[('top', 'wool_4a2a22', .16, 6, -.7, .12, 0., .1), ('skirt', 'wool_6a201c', 3.6, .2, .6, .22), ('plate', 'metal_7a828a', 'torso', .34, 10), ('belt', 'leather_2a1a10', .5, .5, .24, 'gold'), ('pants', 'leather_3a2c22', .08, .06), ('boots', 'leather_241811', 2.2), ('collar', 'wool_5a4636', 'scarf'), ('armor', 'pauldron', 'metal_7a828a', 'gold', 1.3), ('armor', 'cuffs', 'metal_7a828a', 'gold', 1.2), ('armor', 'greaves', 'metal_7a828a', 'gold', 1.12), ('cape', 'wool_5a1a18')],
  hairstyle=dict(mode='back', len=top_long(1.5, 1.6), n=260, seg=7, w=.34, vol=.2, grav=.5, over=.12), beard=dict(len=1.7, n=360), seed=31),
 # Яра Северная — охотница ледяных гор
 yara=dict(g='female', muscle=.6, weight=.4, height=.6, skin='#c9987c', lips='#a85f58', hair='#14100e', browc='#1a1210', blush=.6, liner=.8, brow=1., ethnic={'caucasian': .45, 'asian': .55},
  detail={'cheek/*-cheek-bones-incr': .5, 'head/head-oval': .4, 'eyes/*-eye-scale-incr': .25},
  look=[('top', 'leather_3a4a44', .13, 6, -.6, .08), ('plate', 'leather_6a4a30', 'torso', .24, 8, .3, -1.0), ('skirt', 'leather_4a3626', 2.6, .16, .55, .2), ('belt', 'leather_241a12', .5, .34, .18, 'metal'), ('pants', 'wool_2c3432', .08), ('boots', 'leather_5a4028', 4.2), ('hood', 'wool_2e4640'), ('cape', 'wool_2e4640', 6.5, 1.4, 2.4), ('armor', 'pauldron', 'leather_6a4a30', 'metal_9aa4aa', .95), ('armor', 'cuffs', 'leather_6a4a30', 'metal_9aa4aa')],
  hairstyle=dict(LONG, part=.1, len=ll(3.2), curl=.05), seed=32),
 # Кай Полутень — ассасин из нижнего города
 kai=dict(g='male', muscle=.6, weight=.3, height=.62, skin='#d8b49c', lips='#a06c64', hair='#1a1820', browc='#141218', blush=.3, liner=.7, brow=1., sockets=.5, ethnic={'caucasian': .5, 'asian': .5},
  detail={'cheek/*-cheek-volume-decr': .4, 'head/head-diamond': .4, 'chin/chin-width-decr': .2},
  look=[('top', 'leather_1c1c26', .13, 6, -.6, .06), ('plate', 'leather_2c2438', 'torso', .24, 8, .2, -.6), ('belt', 'leather_0f0d14', .55, .34, .2, 'metal'), ('skirt', 'wool_1c1826', 3.0, .16, .5, .24), ('pants', 'leather_16161e', .07, .04), ('boots', 'leather_100e14', 3.2), ('collar', 'wool_4a2a6a', 'scarf'), ('cape', 'wool_1a1624', 6.0, 1.2, 1.9), ('armor', 'pauldron', 'metal_2a2a36', 'glow_9a5aff', .9), ('armor', 'cuffs', 'metal_2a2a36', 'glow_9a5aff')],
  hairstyle=dict(mode='messy', len=1.7, n=300, seg=7, w=.32, vol=.4, grav=.45, over=.1), seed=33),
 # Орвин Пепельный — архимаг огня
 orvin=dict(g='male', age=.72, muscle=.45, weight=.42, height=.7, skin='#d3aa92', lips='#94605a', hair='#d6d0c6', browc='#a89c8e', blush=.5, brow=1.5, sockets=.6,
  detail={'nose/nose-hump-incr': .5, 'cheek/*-cheek-bones-incr': .6, 'head/head-rectangular': .4},
  look=[('top', 'silk_5a1a1e', .2, 8, -.6, .12, 0., .2), ('skirt', 'silk_5a1a1e', 7.4, .2, .95, .42), ('placket', 'silk_c08a3a', 'gold', .34, -.6, 6, .2), ('belt', 'leather_2a160e', .7, .4, .2, 'gem_ff8a3a'), ('collar', 'silk_c08a3a', 'lapel', .5, .16), ('boots', 'leather_1a100c', 2.), ('pants', 'wool_2a1416'), ('cape', 'wool_2e1014', 10.2, 1.6, 3.2), ('armor', 'pauldron', 'gold', 'glow_ff8a3a', 1.1), ('armor', 'cuffs', 'gold', 'glow_ff8a3a'), ('pendant', 'gold', 1.6, .5, 'gem_ff7a2a')],
  hairstyle=dict(mode='back', len=top_long(2.0, 2.6), n=280, seg=8, w=.34, vol=.22, grav=.5, over=.15), beard=dict(len=2.1, n=300), seed=34),
 # Астра-7 — пилот орбитальной станции, повелительница молний
 astra=dict(g='female', muscle=.55, weight=.36, height=.66, skin='#8a5a44', lips='#8a4a48', hair='#e6e2da', browc='#3a2a22', blush=.3, liner=.9, brow=.9, ethnic={'african': .7, 'caucasian': .3},
  detail={'cheek/*-cheek-bones-incr': .6, 'eyes/*-eye-scale-incr': .35, 'head/head-oval': .3},
  look=[('top', 'leather_20262e', .12, 6, -.6, .02), ('plate', 'metal_dfe4e8', 'torso', .26, 10, .55, -.7), ('collar', 'metal_dfe4e8', 'stand', .5, .16), ('belt', 'metal_39424c', .35, .24, .22, 'gem_59d8ff'), ('pants', 'leather_20262e', .07, .0), ('plate', 'metal_dfe4e8', 'thigh', .2, 8), ('boots', 'leather_c8ced4', 3.6), ('armor', 'pauldron', 'metal_dfe4e8', 'glow_59d8ff', 1.1), ('armor', 'cuffs', 'metal_dfe4e8', 'glow_59d8ff', 1.1), ('armor', 'greaves', 'metal_dfe4e8', 'glow_59d8ff', 1.02), ('armor', 'strips', 'glow_59d8ff')],
  hairstyle=dict(mode='crop', len=1.0, n=280, seg=5, w=.3, vol=.2, grav=.2, over=.08), seed=35),
 # Эон — тот, кто помнит время
 eon=dict(g='male', age=.2, muscle=.5, weight=.3, height=.86, skin='#8f94b8', lips='#6a6a98', hair='#f0f2ff', browc='#c8ccee', blush=.0, liner=.6, brow=.8, sockets=.4,
  detail={'cheek/*-cheek-bones-incr': .8, 'cheek/*-cheek-volume-decr': .5, 'head/head-oval': .6, 'eyes/*-eye-scale-incr': .4, 'nose/nose-greek-incr': .4},
  look=[('top', 'silk_1c1e4a', .16, 7, -.6, .06, 0., .1), ('skirt', 'silk_1c1e4a', 7.6, .18, .95, .4), ('plate', 'gold', 'torso', .3, 10, 1.2, -.8), ('placket', 'silk_4a4ea8', 'gem_a0a8ff', .34, -3.2, 0, .3), ('belt', 'gold', .7, .4, .16, 'gem_a0a8ff'), ('collar', 'gold', 'stand', .8, .14), ('pants', 'silk_14163a'), ('boots', 'leather_14142a', 2.4), ('cape', 'silk_2a2c6a', 10.4, 1.7, 3.6), ('armor', 'pauldron', 'gold', 'glow_a0a8ff', 1.2, 'glow_a0a8ff'), ('armor', 'cuffs', 'gold', 'glow_a0a8ff'), ('armor', 'halo', 'glow_c8ccff', .27, 12)],
  hairstyle=dict(mode='back', len=top_long(3.6, 4.6), n=300, seg=12, w=.36, vol=.2, grav=.6, over=.4), seed=36),
 # Нейра — архивариус Перекрёстка
 neira=dict(g='female', age=.25, muscle=.4, weight=.36, height=.64, skin='#d8b8a8', lips='#a0605e', hair='#2a3040', browc='#1c2230', blush=.4, liner=.8, brow=.9,
  detail={'cheek/*-cheek-bones-incr': .5, 'eyes/*-eye-scale-incr': .35, 'head/head-oval': .5, 'nose/nose-point-up': .2},
  look=[('top', 'silk_c8d0d8', .13, 6, -.5, .06), ('skirt', 'silk_28506a', 7.4, .16, .95, .4), ('plate', 'silk_28506a', 'torso', .22, 8, .4, -1.3), ('belt', 'metal_b8c4cc', .75, .4, .14, 'gem_6ae0d0'), ('collar', 'silk_28506a', 'stand', .9, .14), ('boots', 'leather_1a2430', 2.), ('cape', 'silk_1c3a50', 10., 1.3, 3.), ('armor', 'pauldron', 'metal_b8c4cc', 'glow_6ae0d0', .85), ('armor', 'cuffs', 'metal_b8c4cc', 'glow_6ae0d0', .9), ('pendant', 'metal', 1.5, .4, 'gem_6ae0d0')],
  hairstyle=dict(LONG, part=.25, len=ll(4.6), curl=.1), seed=37),
 # Нулевая — то, чем Нейра стала в ином исходе
 nulla=dict(g='female', age=.3, muscle=.45, weight=.3, height=.95, skin='#6a6078', lips='#2a2038', hair='#f2eefa', browc='#b0a8c0', blush=0, liner=1., brow=.8, sockets=1.,
  detail={'cheek/*-cheek-bones-incr': .9, 'cheek/*-cheek-volume-decr': .6, 'eyes/*-eye-scale-incr': .5, 'head/head-oval': .5},
  look=[('top', 'silk_1a1028', .13, 6, -.5, .06), ('skirt', 'silk_1a1028', 8., .16, .95, .6, .4), ('plate', 'metal_2a1e3c', 'torso', .26, 9, .3, -.9), ('belt', 'gold', .75, .42, .14, 'gem_ff3a8a'), ('collar', 'metal_2a1e3c', 'stand', 1.3, .2), ('boots', 'leather_0e0a16', 2.), ('cape', 'silk_3a0e3a', 11., 1.6, 4.4), ('armor', 'pauldron', 'metal_2a1e3c', 'glow_ff3a8a', 1.15, 'glow_ff3a8a'), ('armor', 'cuffs', 'metal_2a1e3c', 'glow_ff3a8a'), ('armor', 'halo', 'glow_ff3a8a', .3, 16), ('armor', 'crown', 'metal_2a1e3c', 'glow_ff3a8a', .1, 9, .17)],
  hairstyle=dict(LONG, part=0., len=ll(7.5), seg=16, w=.36, curl=.2, over=.35), seed=38),
)
