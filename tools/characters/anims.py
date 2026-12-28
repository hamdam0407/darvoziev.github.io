"""Перенос захвата движения CMU на риг игры. Результат: game/art/characters/anims.glb"""
import os, sys; sys.path.insert(0, os.path.dirname(__file__))
import numpy as np, mh, glb
from scipy.spatial.transform import Rotation as Ro, Slerp
from scipy.ndimage import gaussian_filter1d
from build import NAMES, PARENTS, B, eyes, J
CMU = os.environ.get('CMU_DATA', '/home/user/una-dinosauria/cmu-mocap/data'); FPS = 30
def bvh(path, f0, f1):
    names, par, off, ch = [], [], [], []; st = []; L = open(path); fr = None
    for l in L:
        p = l.split()
        if not p: continue
        if p[0] in ('ROOT', 'JOINT'): names.append(p[1]); par.append(st[-1] if st else -1); off.append(None); ch.append([]); st.append(len(names) - 1)
        elif p[0] == 'End': st.append(None)
        elif p[0] == 'OFFSET' and st[-1] is not None: off[st[-1]] = [float(x) for x in p[1:4]]
        elif p[0] == 'CHANNELS': ch[st[-1]] = p[2:]
        elif p[0] == '}': st.pop()
        elif p[0] == 'Frame': dt = float(p[2]); break
    rows = [l for l in L if l.strip()]; f1 = min(f1 if f1 else len(rows), len(rows)); step = max(1, int(round(1 / FPS / dt))); idx = [0] + list(range(f0 + 1, f1, step)); D = np.array([[float(x) for x in rows[i].split()] for i in idx]); n = len(idx); pos = np.zeros((n, 3)); G = []; k = 0; gp = []
    for i, nm in enumerate(names):
        r = Ro.identity(n); t = np.tile(np.array(off[i]), (n, 1))
        for c in ch[i]:
            v = D[:, k]; k += 1
            if c.endswith('position'): t[:, 'XYZ'.index(c[0])] = v if i == 0 else t[:, 'XYZ'.index(c[0])] + 0 * v
            else: r = r * Ro.from_euler(c[0], v[:, None], degrees=True)
        if par[i] >= 0: gp.append(gp[par[i]] + G[par[i]].apply(t)); r = G[par[i]] * r
        else: gp.append(t)
        G.append(r)
    return names, par, G, gp
MAP = dict(pelvis='Hips', spine_01='LowerBack', spine_02='Spine', spine_03='Spine1', neck_01='Neck', head='Head')
for s, S in (('l', 'Left'), ('r', 'Right')): MAP.update({f'clavicle_{s}': S + 'Shoulder', f'upperarm_{s}': S + 'Arm', f'lowerarm_{s}': S + 'ForeArm', f'hand_{s}': S + 'Hand', f'thigh_{s}': S + 'UpLeg', f'calf_{s}': S + 'Leg', f'foot_{s}': S + 'Foot', f'ball_{s}': S + 'ToeBase'})
V = mh.human('female', height=.6); V -= [0, V[:13380, 1].min(), 0]; H, _ = mh.joint_pos(V); H[0] = 0; HH = np.vstack([H, eyes(V)[0][0], eyes(V)[1][0]]) * .1
CH = {}
for i, p in enumerate(PARENTS): CH.setdefault(p, []).append(i)
NEXT = {'upperarm': 'lowerarm', 'lowerarm': 'hand', 'hand': 'middle_01', 'thigh': 'calf', 'calf': 'foot', 'foot': 'ball'}
def rot_between(a, b): a = a / np.linalg.norm(a); b = b / np.linalg.norm(b); c = np.cross(a, b); d = a @ b; return Ro.from_rotvec(c / (np.linalg.norm(c) + 1e-12) * np.arccos(np.clip(d, -1, 1)))
def clip(sub, num, f0=0, f1=None, loop=False, inplace=True, smooth=1., speed=1., mirror=False, face=None, fing=.35):
    names, par, G, gp = bvh(f'{CMU}/{int(sub):03d}/{int(sub):02d}_{int(num):02d}.bvh', f0, f1); I = {n: i for i, n in enumerate(names)}; n = len(gp[0]) - 1; leg = np.linalg.norm(gp[I['LeftUpLeg']][0] - gp[I['LeftFoot']][0]); mine = np.linalg.norm(HH[B['thigh_l']] - HH[B['foot_l']]); sc = mine / leg; world = {}
    hips = gp[I['Hips']][1:] * sc; q = G[I['Hips']][1:] * G[I['Hips']][0].inv(); fw = q.apply([0, 0, 1.]); yaw = np.unwrap(np.arctan2(fw[:, 0], fw[:, 2])); y0 = np.angle(np.exp(1j * yaw).mean()) if loop else yaw[:3].mean()
    if inplace == 'yaw': Y = Ro.from_rotvec(np.outer(-gaussian_filter1d(yaw, 12), [0, 1, 0]))
    else: Y = Ro.from_rotvec(np.outer(np.full(n, -y0), [0, 1, 0]))
    for b, s in MAP.items():
        D = Y * G[I[s]][1:] * G[I[s]][0].inv(); base = b.rsplit('_', 1)[0]
        if base in NEXT and base != 'foot':
            c = f'{NEXT[base]}_{b[-1]}'; sd = b[-1]; a = HH[B[c]] - HH[B[b]]; sn = {'upperarm': 'ForeArm', 'lowerarm': 'Hand', 'hand': None, 'thigh': 'Leg', 'calf': 'Foot'}[base]; S = 'Left' if sd == 'l' else 'Right'
            t = np.array([1. if sd == 'l' else -1., 0, 0]) if base in ('hand', 'upperarm', 'lowerarm') else np.array([0, -1., 0]); D = D * rot_between(a, t)
        world[b] = D
    hips = Y.apply(hips); vel = (hips[-1] - hips[0]) / (n / FPS); d = hips - hips[0]
    if inplace: hips[:, 0] -= np.linspace(hips[0, 0], hips[-1, 0], n) if loop else hips[:, 0]; hips[:, 2] -= np.linspace(hips[0, 2], hips[-1, 2], n) if loop else hips[:, 2]
    rest = HH[B['pelvis']]; tr = hips.copy(); srest = gp[I['Hips']][0][1] * sc; Q_ = np.zeros((n, len(NAMES), 4)); Q_[..., 3] = 1; wl = [None] * len(NAMES)
    for i, nm in enumerate(NAMES):
        p = PARENTS[i]; pw = wl[p] if p >= 0 else Ro.identity(n); wl[i] = world.get(nm, pw); 
        if nm not in world and nm[:-5] in ('index', 'middle', 'ring', 'pinky') : 
            s = 1 if nm.endswith('_l') else -1; wl[i] = pw * Ro.from_rotvec(np.tile([0, 0, -s * fing], (n, 1))) # сгиб пальцев
        Q_[:, i] = (pw.inv() * wl[i]).as_quat()
    for i in range(len(NAMES)):
        for t in range(1, n):
            if Q_[t, i] @ Q_[t - 1, i] < 0: Q_[t, i] *= -1
    if loop: # плавная стыковка
        k = min(n // 4, 10); 
        for t in range(k):
            w = .5 * (1 - (t + 1) / (k + 1)); 
            for A in (Q_, tr): pass
        e = Q_[-1] ; 
        for i in range(len(NAMES)):
            a, b = Ro.from_quat(Q_[0, i]), Ro.from_quat(Q_[-1, i]); dl = (a * b.inv()).as_rotvec(); w = np.linspace(-.5, .5, n)[:, None]; Q_[:, i] = (Ro.from_rotvec(dl * w) * Ro.from_quat(Q_[:, i])).as_quat()
            for t in range(1, n):
                if Q_[t, i] @ Q_[t - 1, i] < 0: Q_[t, i] *= -1
        tr = tr + np.outer(np.linspace(-.5, .5, n), tr[0] - tr[-1])
    if smooth: Q_ = gaussian_filter1d(Q_, smooth, axis=0, mode='wrap' if loop and (Q_[0] * Q_[-1]).sum(-1).min() > 0 else 'nearest'); tr = gaussian_filter1d(tr, smooth, axis=0, mode='nearest')
    Q_ /= np.linalg.norm(Q_, axis=-1, keepdims=True); 
    # опорная нога на полу
    ft = fk(Q_, tr); lo = np.minimum(ft['ball_l'][:, 1], ft['ball_r'][:, 1]) - HH[B['ball_l']][1]; lo2 = np.minimum(ft['foot_l'][:, 1], ft['foot_r'][:, 1]) - HH[B['foot_l']][1]; tr[:, 1] -= np.quantile(np.minimum(lo, lo2), .12)
    return dict(q=Q_, t=tr, dt=1 / FPS / speed, v=np.linalg.norm(vel[[0, 2]]) * speed, loop=loop)
def fk(Q_, tr):
    n = len(Q_); W = []; P = []
    for i in range(len(NAMES)):
        p = PARENTS[i]; q = Ro.from_quat(Q_[:, i])
        if p < 0: W.append(q); P.append(np.zeros((n, 3))); continue
        W.append(W[p] * q); P.append(tr if NAMES[i] == 'pelvis' else P[p] + W[p].apply(HH[i] - HH[p]))
    return {nm: P[i] for i, nm in enumerate(NAMES)}
def find_cycle(sub, num, a, b, **k):
    """вырезает один цикл шага: момент, когда поза повторяется"""
    c = clip(sub, num, a * 4, b * 4, inplace=False, smooth=0); q = c['q'][:, [B[x] for x in ('thigh_l', 'thigh_r', 'calf_l', 'calf_r', 'upperarm_l', 'upperarm_r')]]; best = None; lo, hi = k.pop('period', (22, 44))
    for i in range(0, len(q) - lo):
        for j in range(i + lo, min(i + hi, len(q))):
            e = sum(1 - np.abs((q[i + d] * q[j + d]).sum(-1)).mean() for d in (0, 1) if j + d < len(q))
            if best is None or e < best[0]: best = (e, i, j)
    _, i, j = best; r = clip(sub, num, (a + i) * 4, (a + j) * 4 + 1, loop=True, **k); return r
def keys(times, poses, loop=False, base=None):
    """ручная анимация: {кость: поворот xyz в градусах} поверх стойки; ключи A.. задают направления рук
    ('Al','Fl','Ar','Fr' — плечо/предплечье слева и справа; x влево, y вверх, z вперёд, относительно груди)"""
    n = int(round(times[-1] * FPS)) + 1; T = np.minimum(np.arange(n) / FPS, times[-1]); b = base or IDLE0; Q_ = np.tile(b['q'], (n, 1, 1)); tr = np.tile(b['t'], (n, 1))
    u = np.interp(T, times, np.arange(len(times))); i = np.minimum(u.astype(int), len(times) - 2); f = u - i; f = (f * f * (3 - 2 * f))[:, None]; DK = dict(Al='upperarm_l', Fl='lowerarm_l', Ar='upperarm_r', Fr='lowerarm_r')
    for bn in {k for p in poses for k in p if k != 'pos' and k not in DK}: v = np.array([p.get(bn, (0, 0, 0)) for p in poses], float); Q_[:, B[bn]] = (Ro.from_quat(Q_[:, B[bn]]) * Ro.from_euler('xyz', v[i] * (1 - f) + v[i + 1] * f, degrees=True)).as_quat()
    v = np.array([p.get('pos', (0, 0, 0)) for p in poses], float); tr = tr + v[i] * (1 - f) + v[i + 1] * f
    if any('Al' in p for p in poses):
        R = {}
        for k, bn in DK.items():
            v = np.array([np.array(p.get(k, dict(Al=(.25, -1, .05), Fl=(.1, -1, .25), Ar=(-.25, -1, .05), Fr=(-.1, -1, .25))[k]), float) for p in poses]); v /= np.linalg.norm(v, axis=1, keepdims=True); d = v[i] * (1 - f) + v[i + 1] * f; c = NEXT[bn[:-2]] + bn[-2:]; r0 = HH[B[c]] - HH[B[bn]]; R[bn] = Ro.concatenate([rot_between(r0, x) for x in d])
        for sd in 'lr':
            cl = Ro.identity(n); Q_[:, B['clavicle_' + sd]] = cl.as_quat(); Q_[:, B['upperarm_' + sd]] = R['upperarm_' + sd].as_quat(); Q_[:, B['lowerarm_' + sd]] = (R['upperarm_' + sd].inv() * R['lowerarm_' + sd]).as_quat(); Q_[:, B['hand_' + sd]] = Ro.identity(n).as_quat()
            h = [p.get('hand_' + sd) for p in poses]
            if any(h): v = np.array([x or (0, 0, 0) for x in h], float); Q_[:, B['hand_' + sd]] = Ro.from_euler('xyz', v[i] * (1 - f) + v[i + 1] * f, degrees=True).as_quat()
    return dict(q=Q_, t=tr, dt=1 / FPS, v=0, loop=loop)
if __name__ == '__main__':
    A = {}
    A['idle'] = clip(82, 8, 420, 980, loop=True, smooth=3, inplace='yaw', speed=.7)
    IDLE0 = dict(q=A['idle']['q'][0], t=A['idle']['t'][0]); globals()['IDLE0'] = IDLE0
    A['walk'] = find_cycle(35, 1, 10, 88); A['walk_m'] = find_cycle(7, 1, 5, 78); A['run'] = find_cycle(9, 1, 0, 32, period=(18, 26)) if False else find_cycle(16, 35, 0, 36, period=(18, 26)); A['sad_walk'] = find_cycle(82, 10, 10, 100, period=(26, 55)); A['sneak'] = find_cycle(77, 29, 20, 130, period=(25, 70))
    A['talk1'] = clip(18, 8, 600, 1500, loop=True, smooth=2, inplace='yaw'); A['talk2'] = clip(19, 8, 1190, 1500, loop=True, smooth=2, inplace='yaw'); A['angry'] = clip(18, 10, 500, 1300, loop=True, smooth=2, inplace='yaw')
    import json
    for k, c in A.items(): print(k, len(c['q']), 'v=%.2f' % c['v'], 'y %.2f..%.2f' % (c['t'][:, 1].min(), c['t'][:, 1].max()))
    # боевые и постановочные движения
    m = lambda a, **k: {**a, **k}
    G0 = dict(spine_01=(6, 0, 0), Ar=(-.35, -.8, .5), Fr=(.2, .35, .9), Al=(.35, -.85, .4), Fl=(-.25, .5, .8), thigh_l=(-22, 0, 0), calf_l=(28, 0, 0), thigh_r=(6, 0, 0), calf_r=(22, 0, 0), foot_r=(-12, 0, 0), pos=(0, -.05, 0))
    A['guard'] = keys([0, .6, 1.2], [G0, m(G0, spine_01=(9, 3, 0), pos=(0, -.06, 0)), G0], True)
    A['attack1'] = keys([0, .14, .27, .5], [G0, m(G0, spine_01=(2, -40, 0), Ar=(-.8, .1, -.2), Fr=(-.3, .8, .3)), m(G0, spine_01=(16, 45, 0), spine_03=(4, 20, 0), Ar=(-.1, -.3, 1), Fr=(.7, -.3, .8), thigh_l=(-42, 0, 0), calf_l=(38, 0, 0), pos=(0, -.10, .1)), G0])
    A['attack2'] = keys([0, .12, .26, .5], [G0, m(G0, spine_01=(8, 48, 0), Ar=(.4, -.2, .8), Fr=(.9, .2, .1)), m(G0, spine_01=(10, -45, 0), spine_03=(0, -20, 0), Ar=(-.8, -.05, .6), Fr=(-.9, .0, .5), thigh_r=(-20, 0, 0), pos=(0, -.09, .1)), G0])
    A['attack3'] = keys([0, .22, .36, .72], [G0, m(G0, spine_01=(-20, -10, 0), Ar=(-.3, .9, .1), Fr=(.1, .8, -.6), Al=(.5, .5, .5), pos=(0, .03, 0)), m(G0, spine_01=(38, 8, 0), spine_03=(14, 0, 0), Ar=(-.1, -.1, 1), Fr=(.05, -.5, 1), Al=(.5, -.6, -.4), Fl=(.3, -.7, -.5), thigh_l=(-54, 0, 0), calf_l=(52, 0, 0), pos=(0, -.19, .18)), G0])
    A['cast'] = keys([0, .28, .5, .95], [G0, m(G0, spine_01=(-8, 0, 0), Ar=(-.6, -.6, .1), Fr=(.5, .7, .5), Al=(.6, -.6, .1), Fl=(-.5, .7, .5)), m(G0, spine_01=(8, 0, 0), Ar=(-.25, .05, 1), Fr=(-.1, .15, 1), hand_r=(-60, 0, 0), Al=(.25, .05, 1), Fl=(.1, .15, 1), hand_l=(-60, 0, 0)), G0])
    A['dodge'] = keys([0, .12, .3, .5], [G0, m(G0, spine_01=(35, 0, 0), thigh_l=(-70, 0, 0), calf_l=(80, 0, 0), thigh_r=(-20, 0, 0), calf_r=(70, 0, 0), pos=(0, -.25, 0)), m(G0, spine_01=(30, 20, 0), thigh_r=(-70, 0, 0), calf_r=(80, 0, 0), thigh_l=(10, 0, 0), calf_l=(60, 0, 0), pos=(0, -.22, 0)), G0])
    A['hit'] = keys([0, .1, .4], [G0, m(G0, spine_01=(-18, 25, 0), head=(-15, 20, 0), Al=(.8, -.4, .3), Fl=(.4, .3, .8), pos=(0, -.04, -.08)), G0])
    K = dict(spine_01=(28, 0, 0), neck_01=(12, 0, 0), head=(16, 0, 0), thigh_l=(-85, 0, 0), calf_l=(100, 0, 0), foot_l=(-15, 0, 0), thigh_r=(5, 0, 0), calf_r=(95, 0, 0), foot_r=(40, 0, 0), Al=(.3, -.8, .5), Fl=(-.2, -.4, .9), Ar=(-.3, -.95, .2), Fr=(0, -.9, .4), pos=(0, -.45, 0))
    LY = dict(pelvis=(-82, 0, 0), spine_01=(-4, 0, 0), thigh_l=(-12, 0, 6), calf_l=(20, 0, 0), thigh_r=(-4, 0, -4), calf_r=(8, 0, 0), head=(0, 30, 0), Al=(.6, -.8, .0), Fl=(.2, -.9, .3), Ar=(-.7, -.7, .0), Fr=(-.5, -.8, .1), pos=(0, -.82, -.3))
    A['death'] = keys([0, .45, 1.1, 1.3], [G0, K, LY, LY]); A['kneel'] = keys([0, .7, 1.4], [K, m(K, spine_01=(31, 0, 0)), K], True); A['lie'] = keys([0, 1, 2], [LY, m(LY, spine_02=(-2, 0, 0)), LY], True)
    S_ = dict(thigh_l=(-86, 0, 0), calf_l=(86, 0, 0), thigh_r=(-86, 0, 0), calf_r=(86, 0, 0), spine_01=(4, 0, 0), Al=(.3, -.9, .35), Fl=(-.25, -.45, .9), Ar=(-.3, -.9, .35), Fr=(.25, -.45, .9), pos=(0, -.44, 0)); A['sit'] = keys([0, 1.5, 3], [S_, m(S_, spine_02=(3, 2, 0), head=(3, 8, 0)), S_], True)
    A['interact'] = keys([0, .35, .7, 1.], [dict(Al=(.25, -1, .05)), dict(spine_01=(18, 0, 0), Ar=(-.2, -.5, .9), Fr=(0, -.1, 1)), dict(spine_01=(20, 0, 0), Ar=(-.15, -.45, .9), Fr=(.05, -.05, 1)), {}])
    EM = dict(spine_01=(5, 0, 0), Al=(.5, -.25, .9), Fl=(-.65, .15, .75), Ar=(-.5, -.05, .9), Fr=(.65, .25, .75), head=(4, 24, 0), neck_01=(6, 0, 0)); A['embrace'] = keys([0, 1.5, 3], [EM, m(EM, spine_02=(2, 1, 0)), EM], True)
    CR = dict(Al=(.35, -.9, .35), Fl=(-.95, .12, .4), Ar=(-.35, -.9, .3), Fr=(.95, .25, .5)); A['crossed'] = keys([0, 1.6, 3.2], [CR, m(CR, spine_02=(2, 0, 0), head=(0, 7, 0)), CR], True)
    HV = dict(spine_01=(10, 0, 0), Al=(.8, -.45, .1), Fl=(.6, -.2, .7), Ar=(-.8, -.45, .1), Fr=(-.6, -.2, .7), thigh_l=(10, 0, 0), calf_l=(25, 0, 0), thigh_r=(16, 0, 0), calf_r=(35, 0, 0), foot_l=(35, 0, 0), foot_r=(35, 0, 0), pos=(0, .18, 0)); A['hover'] = keys([0, 1, 2], [HV, m(HV, spine_01=(14, 0, 0), Al=(.9, -.3, .1), Ar=(-.9, -.3, .1), pos=(0, .24, 0)), HV], True)
    A['claw'] = keys([0, .4, .55, .95], [HV, m(HV, spine_01=(-14, -25, 0), Ar=(-.6, .8, -.1), Fr=(-.1, .9, .4), Al=(.9, .1, .1)), m(HV, spine_01=(30, 30, 0), Ar=(-.1, -.2, 1), Fr=(.5, -.6, .7), Al=(.6, -.3, -.6), pos=(0, .1, .3)), HV])
    # --- боевые движения «Хранителей Разлома»: захват ударов руками, ногами и мечом (кадры 30 к/с; hit — момент удара)
    HIT = {}
    def mc(name, sub, num, peak, pre=9, post=11, sp=1., **k):
        c = clip(sub, num, max(0, (peak - pre) * 4), (peak + post) * 4, smooth=.8, speed=sp, **k); n = len(c['q']); g0 = A['guard']['q'][0]; gt = A['guard']['t'][0]
        for t in range(n): # начало и конец приводятся к боевой стойке
            w = max(0, 1 - t / 4) if t < 5 else max(0, (t - (n - 6)) / 5)
            if w > 0:
                w = w * w * (3 - 2 * w)
                for i in range(len(NAMES)): a = Ro.from_quat(c['q'][t, i]); c['q'][t, i] = (a * Ro.from_rotvec((a.inv() * Ro.from_quat(g0[i])).as_rotvec() * w)).as_quat()
                c['t'][t] = c['t'][t] * (1 - w) + gt * w
        A[name] = c; HIT[name] = round(min(pre, peak) * c['dt'], 3)
    mc('punch1', 144, 20, 46, 8, 7, 1.); mc('punch2', 144, 13, 73, 8, 8, 1.); mc('punch3', 2, 5, 77, 10, 10, 1.1)
    mc('kick1', 135, 4, 91, 11, 12, 1.25); mc('kick2', 135, 7, 108, 12, 12, 1.2); mc('kick3', 135, 11, 89, 12, 12, 1.2)
    mc('sword1', 2, 7, 217, 9, 9, 1.1); mc('sword2', 2, 8, 130, 9, 9, 1.1); mc('sword3', 2, 9, 125, 11, 10, 1.05); mc('sword4', 2, 8, 205, 10, 10, 1.1)
    mc('spinkick', 90, 5, 45, 16, 16, 1.2); mc('flip', 88, 1, 40, 16, 22, 1.35)
    UP = dict(Al=(.45, .55, .5), Fl=(.1, .8, .5), Ar=(-.45, .55, .5), Fr=(-.1, .8, .5))
    A['smash'] = keys([0, .26, .42, .85], [G0, m(G0, UP, spine_01=(-24, 0, 0), pos=(0, .04, -.03)) if False else {**G0, **UP, 'spine_01': (-24, 0, 0), 'pos': (0, .04, -.03)}, m(G0, spine_01=(44, 0, 0), spine_03=(16, 0, 0), Ar=(-.12, -.5, 1), Fr=(.02, -.6, .9), Al=(.12, -.5, 1), Fl=(-.02, -.6, .9), thigh_l=(-62, 0, 0), calf_l=(66, 0, 0), pos=(0, -.25, .2)), G0]); HIT['smash'] = .4
    BL = m(G0, spine_01=(10, 8, 0), Al=(.25, -.25, .95), Fl=(-.7, .65, .35), Ar=(-.3, -.35, .9), Fr=(.75, .6, .3), thigh_l=(-34, 0, 0), calf_l=(42, 0, 0), pos=(0, -.1, 0)); A['block'] = keys([0, .5, 1.], [BL, m(BL, spine_01=(12, 8, 0)), BL], True)
    A['parry'] = keys([0, .1, .24, .5], [BL, m(BL, spine_01=(4, -30, 0), Al=(.8, .2, .7), Fl=(.6, .7, .2)), m(BL, spine_01=(8, -36, 0), Al=(1., .1, .3), Fl=(.8, .4, .1)), G0])
    BO = m(G0, spine_01=(2, 62, 0), head=(0, -58, 0), Al=(.2, .05, 1.), Fl=(.1, .05, 1.), Ar=(-.6, .0, .7), Fr=(.5, .1, .85)); A['bow'] = keys([0, .22, .42, .5, .8], [G0, BO, m(BO, Ar=(-.95, .05, .05), Fr=(.85, .12, .5)), m(BO, Ar=(-1., .1, -.25), Fr=(.4, .2, .5)), G0]); HIT['bow'] = .46
    A['cast1'] = keys([0, .2, .34, .7], [G0, m(G0, spine_01=(-4, -35, 0), Ar=(-.7, .25, -.1), Fr=(.1, .8, .5)), m(G0, spine_01=(12, 32, 0), Ar=(-.05, .08, 1), Fr=(.05, .12, 1), hand_r=(-55, 0, 0), thigh_l=(-38, 0, 0), calf_l=(36, 0, 0), pos=(0, -.09, .08)), G0]); HIT['cast1'] = .32
    A['ult'] = keys([0, .35, .8, 1.05, 1.5], [G0, m(G0, spine_01=(24, 0, 0), Al=(.5, -.6, .5), Fl=(-.6, -.2, .7), Ar=(-.5, -.6, .5), Fr=(.6, -.2, .7), pos=(0, -.16, 0)), dict(spine_01=(-16, 0, 0), head=(-18, 0, 0), Al=(.75, .8, .1), Fl=(.35, .95, .1), Ar=(-.75, .8, .1), Fr=(-.35, .95, .1), pos=(0, .05, 0)), dict(spine_01=(-18, 0, 0), head=(-20, 0, 0), Al=(.85, .75, .1), Fl=(.45, .9, .1), Ar=(-.85, .75, .1), Fr=(-.45, .9, .1), pos=(0, .06, 0)), G0]); HIT['ult'] = .9
    JU = dict(spine_01=(8, 0, 0), Al=(.6, .2, .6), Fl=(.2, .8, .5), Ar=(-.6, .2, .6), Fr=(-.2, .8, .5), thigh_l=(-65, 0, 0), calf_l=(75, 0, 0), thigh_r=(-15, 0, 0), calf_r=(50, 0, 0), foot_r=(30, 0, 0)); FA = dict(spine_01=(14, 0, 0), Al=(.9, .15, .1), Fl=(.7, .5, .3), Ar=(-.9, .15, .1), Fr=(-.7, .5, .3), thigh_l=(-40, 0, 0), calf_l=(55, 0, 0), thigh_r=(-8, 0, 0), calf_r=(40, 0, 0), foot_l=(20, 0, 0), foot_r=(30, 0, 0))
    A['jump'] = keys([0, .16, .5], [m(G0, pos=(0, -.18, 0), spine_01=(24, 0, 0)), JU, FA]); A['fall'] = keys([0, .4, .8], [FA, m(FA, Al=(.9, .25, .0), Ar=(-.9, .25, .0)), FA], True); A['plunge'] = keys([0, .18, .5], [FA, m(FA, Ar=(-.2, .9, -.1), Fr=(.1, .9, -.5), Al=(.2, .9, -.1), Fl=(-.1, .9, -.5), spine_01=(-14, 0, 0)), m(FA, Ar=(-.1, -.6, .9), Fr=(.1, -.9, .4), Al=(.1, -.6, .9), Fl=(-.1, -.9, .4), spine_01=(34, 0, 0))])
    A['stun'] = keys([0, .5, 1., 1.5, 2.], [dict(spine_01=(20, 6, 6), head=(18, 14, 0), thigh_l=(-14, 0, 0), calf_l=(24, 0, 0), calf_r=(16, 0, 0), pos=(0, -.05, 0)), dict(spine_01=(24, 0, 0), head=(22, 0, 8), thigh_l=(-14, 0, 0), calf_l=(24, 0, 0), calf_r=(16, 0, 0), pos=(.03, -.05, 0)), dict(spine_01=(20, -6, -6), head=(18, -14, 0), thigh_l=(-14, 0, 0), calf_l=(24, 0, 0), calf_r=(16, 0, 0), pos=(0, -.05, 0)), dict(spine_01=(24, 0, 0), head=(22, 0, -8), thigh_l=(-14, 0, 0), calf_l=(24, 0, 0), calf_r=(16, 0, 0), pos=(-.03, -.05, 0)), dict(spine_01=(20, 6, 6), head=(18, 14, 0), thigh_l=(-14, 0, 0), calf_l=(24, 0, 0), calf_r=(16, 0, 0), pos=(0, -.05, 0))], True)
    A['down'] = keys([0, .18, .42, 1.0, 1.5], [m(G0, spine_01=(-26, 0, 0), pos=(0, .1, -.1)), m(LY, pos=(0, -.45, -.3)), LY, m(LY, pos=(0, -.82, -.3)), K]); A['getup'] = keys([0, .35, .6], [K, m(G0, pos=(0, -.2, 0), spine_01=(26, 0, 0)), G0])
    HE = dict(spine_01=(-3, 0, 0), Al=(.5, -.75, .15), Fl=(-.75, -.35, .5), Ar=(-.35, -.95, .05), Fr=(-.15, -.95, .25), thigh_l=(-6, 0, 6), thigh_r=(2, 0, -6), head=(-4, 10, 0)); A['hero'] = keys([0, 1.5, 3.], [HE, m(HE, spine_02=(3, 2, 0), head=(-3, -4, 0)), HE], True); A['victory'] = keys([0, .5, 1.2, 2.2], [G0, dict(spine_01=(-10, 0, 0), Ar=(-.35, .95, .1), Fr=(-.1, 1, .1), Al=(.5, -.75, .1), Fl=(-.6, -.4, .5), head=(-10, 0, 0)), dict(spine_01=(-12, 0, 0), Ar=(-.4, .95, .05), Fr=(-.15, 1, .05), Al=(.5, -.75, .1), Fl=(-.6, -.4, .5), head=(-12, 0, 0)), HE])
    json.dump(HIT, open(os.path.join(os.path.dirname(__file__), '../../game/data/anim_hits.json'), 'w'))
    g = glb.GLB(); root = glb.skeleton(g, NAMES, PARENTS, HH); g.j['scenes'][0]['nodes'] = [root]; g.j['animations'] = []
    # крошечная сетка, чтобы импортёр создал Skeleton3D
    p = dict(P=np.eye(3) * .001, N=np.eye(3), UV=np.zeros((3, 2)), I=np.array([[0, 1, 2]]), J=np.zeros((3, 4)), W=np.tile([1., 0, 0, 0], (3, 1)), mat='x'); g.node(name='Dummy', mesh=g.mesh('Dummy', [p]), skin=0); g.j['scenes'][0]['nodes'].append(len(g.j['nodes']) - 1); info = {}
    for k, c in A.items():
        t = g.acc((np.arange(len(c['q'])) * c['dt']).astype('<f4'), 'SCALAR', mm=True); ch, sa = [], []
        for i, nm in enumerate(NAMES):
            if nm in ('Root', 'eye_l', 'eye_r') : continue
            sa.append(dict(input=t, output=g.acc(c['q'][:, i].astype('<f4'), 'VEC4'))); ch.append(dict(sampler=len(sa) - 1, target=dict(node=i, path='rotation')))
        sa.append(dict(input=t, output=g.acc(c['t'].astype('<f4'), 'VEC3'))); ch.append(dict(sampler=len(sa) - 1, target=dict(node=B['pelvis'], path='translation'))); g.j['animations'].append(dict(name=k + ('-loop' if c['loop'] else ''), samplers=sa, channels=ch)); info[k] = round(float(c['v']), 3)
    out = os.path.join(os.path.dirname(__file__), '../../game/art/characters/'); g.save(out + 'anims.glb'); json.dump(info, open(out + 'anims_speed.json', 'w')); print(info)
