"""Фото-материалы Poly Haven (CC0) -> game/art/textures: python3 tools/textures/photo.py <папка с jpg> [имя ...]
Файлы: <asset>_d.jpg, _n.jpg (OpenGL), _arm.jpg (AO, шероховатость, металл). Затенение швов впечатывается в цвет, общий тон подгоняется к палитре игры."""
import os, sys, numpy as np
from PIL import Image
T = os.path.dirname(os.path.abspath(__file__)) + '/../../game/art/textures/'
# имя в игре: (материал Poly Haven, средний цвет игры, сила подгонки тона, контраст)
P = dict(asphalt=('asphalt_02', '#3c4044', .7, 1.15), brick=('red_brick_03', '#7a4236', .5, 1.05), cobble=('cobblestone_floor_04', '#62645e', .6, 1.1), dirt=('dirt_floor', '#54432f', .85, 1.35), forest=('forest_leaves_02', '#4a3a22', .75, 1.05),
    grass=('sparse_grass', '#3f5426', .75, 1.05), moss=('mossy_rock', '#34523a', .75, 1.1), rock=('rock_face_03', '#5c5c58', .85, 1.1), sand=('sand_01', '#c9a874', .8, 1.15), snow=('snow_02', '#d3deea', .85, .9), icesnow=('snow_field_aerial', '#c0d6e6', .85, 1.),
    planks=('brown_planks_03', '#5c4632', .8, 1.1), parquet=('wood_floor', '#6b4428', .7, 1.05), bark=('bark_brown_02', '#4c4034', .7, 1.05), roof=('grey_roof_01', '#363a44', .7, 1.1), stonewall=('rustic_stone_wall_02', '#6e6a60', .75, 1.1), plaster=('painted_plaster_wall', '#b4ac9a', .85, 1.1),
    sandstone=('sandstone_cracks', '#c2a074', .8, 1.2), blocks=('sandstone_blocks_05', '#b89a6c', .75, 1.), ash=('burned_ground_01', '#3c3633', .7, 1.), pave=('concrete_pavement', '#6c6e6c', .7, 1.1))
BIG = ('asphalt', 'cobble', 'pave')
# панели станции и лаборатории: рисованные стыки и болты (base/) + потёртости и рельеф настоящего металла
MIX = dict(panel=('blue_metal_plate', '#4c555c', .7), hull=('metal_plate', '#8a9298', .45), labtile=('large_floor_tiles_02', '#93a09c', .7))
D = sys.argv[1]; W = sys.argv[2:]
for n, (a, col, k, ct) in P.items():
    if W and n not in W: continue
    N = 1024 if n in BIG else 512; op = lambda s: np.array(Image.open(f'{D}/{a}_{s}.jpg').convert('RGB').resize((N, N), Image.LANCZOS)).astype(float) / 255
    d = op('d') ** 2.2; ao = op('arm')[..., :1]; m = d.mean((0, 1)); t = (np.array([int(col[i:i + 2], 16) for i in (1, 3, 5)]) / 255) ** 2.2; g = m ** (1 - k) * t ** k
    c = np.clip((d / m) ** ct * g * (.45 + .55 * ao), 0, 1); c *= g / c.mean((0, 1)); Image.fromarray((np.clip(c, 0, 1) ** (1 / 2.2) * 255).astype('uint8')).save(T + n + '.png', optimize=True); Image.fromarray((op('n') * 255).astype('uint8')).resize((512, 512), Image.LANCZOS).save(T + n + '_n.png', optimize=True)
for n, (a, col, k) in MIX.items():
    if W and n not in W: continue
    B = os.path.dirname(os.path.abspath(__file__)) + '/base/'; N = 512; op = lambda f: np.array(Image.open(f).convert('RGB').resize((N, N), Image.LANCZOS)).astype(float) / 255
    b = op(B + n + '.png') ** 2.2; d = op(f'{D}/{a}_d.jpg') ** 2.2; d = d.mean(2, keepdims=True); d = d / d.mean(); t = (np.array([int(col[i:i + 2], 16) for i in (1, 3, 5)]) / 255) ** 2.2; c = b * np.clip(d, .2, 2.2) ** k; c *= t / c.mean((0, 1)); Image.fromarray((np.clip(c, 0, 1) ** (1 / 2.2) * 255).astype('uint8')).save(T + n + '.png', optimize=True)
    q = op(B + n + '_n.png') * 2 - 1; r = op(f'{D}/{a}_n.jpg') * 2 - 1; q[..., :2] += r[..., :2] * .8; q /= np.linalg.norm(q, axis=2, keepdims=True); Image.fromarray(((q * .5 + .5) * 255).astype('uint8')).save(T + n + '_n.png', optimize=True)
