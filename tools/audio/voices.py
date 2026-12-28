#!/usr/bin/env python3
"""Озвучка всех реплик сценария (Supertonic 3 через sherpa-onnx, локально).
  python3 tools/audio/voices.py <каталог модели> [часть всего]     — синтез недостающих файлов
  python3 tools/audio/voices.py check <каталог whisper> [часть всего] — проверка разборчивости
Имя файла = md5("кто|текст")[:12], поэтому после правки реплики пересинтезируется только она."""
import sys, re, glob, os, hashlib, json
import numpy as np, soundfile as sf
ROOT = os.path.dirname(os.path.abspath(__file__)) + '/../../game/'; OUT = ROOT + 'audio/voice/'
# кто: (голос, скорость, высота, эффект)
CAST = dict(vera=(3, 1.02, 1.0, ''), think=(3, .98, 1.0, 'mind'), rita=(1, 1.08, 1.0, ''), kassia=(0, .98, .97, ''), agata=(4, .92, .88, ''), mistress=(2, .85, .93, 'ghost'), townf=(0, 1.05, 1.08, ''), note=(2, .96, 1.0, ''),
            ilmar=(7, .94, 1.0, ''), dan=(8, 1.06, 1.0, ''), severin=(6, .90, .96, 'hall'), tihon=(9, .95, .92, ''), gromov=(5, 1.05, .88, ''), pavel=(5, 1.06, 1.0, ''), townm=(8, 1.0, .92, ''),
            neira=(4, 1.06, 1.05, ''), nulla=(2, .9, .9, 'ghost'), proc=(6, 1.0, .84, 'robot'), king=(9, .86, .84, 'hall'), root=(5, .84, .74, 'hall'), zero=(8, .9, .80, 'ghost'), icel=(7, .82, .76, 'hall'), laval=(5, .86, .70, 'hall'), sun=(6, .92, .88, 'ghost'),
            bran=(5, 1.02, .90, ''), yara=(1, 1.02, .98, ''), kai=(8, 1.12, 1.04, ''), orvin=(9, 1.0, .94, ''), astra=(0, 1.04, 1.02, 'robot'), eon=(7, .9, .90, 'hall'))
SAY = [('в 1612-м', 'в тысяча шестьсот двенадцатом'), ('чумной год 1612', 'чумной год тысяча шестьсот двенадцатый'), ('чума 1612 года', 'чума тысяча шестьсот двенадцатого года'), ('Могилы 1612 года', 'Могилы тысяча шестьсот двенадцатого года'), ('год — 1612', 'год, тысяча шестьсот двенадцатый'), ('Чума, 1612', 'Чума, тысяча шестьсот двенадцатый год'), ('с 1897 года', 'с тысяча восемьсот девяносто седьмого года'), ('1897 год,', 'тысяча восемьсот девяносто седьмой год,'), ('В 1897-м', 'В тысяча восемьсот девяносто седьмом'), ('в 1931-м', 'в тысяча девятьсот тридцать первом'), ('в 1896-м', 'в тысяча восемьсот девяносто шестом'), ('в 1900-м', 'в тысяча девятисотом'), ('1961', 'тысяча девятьсот шестьдесят первый'), ('И.»', 'И.»')]
def lines():
    out = {}
    for f in sorted(glob.glob(ROOT + 'data/story/*.txt')):
        for l in open(f, encoding='utf8'):
            m = re.match(r'^([a-z]+)\s*(?:\(\w+\))?\s*:\s*(.+)$', l.strip())
            if m: out[hashlib.md5(f'{m[1]}|{m[2].strip()}'.encode()).hexdigest()[:12]] = (m[1], m[2].strip())
    return out
def speech(t):
    for a, b in SAY: t = t.replace(a, b)
    t = re.sub(r'[«»"]', '', t).replace('…', '... ').replace('—', ',').replace(' ,', ','); return re.sub(r'\s+', ' ', t).strip(' ,')
def fx(x, sr, pitch, kind):
    from scipy.signal import resample, fftconvolve, butter, sosfilt
    if pitch != 1: x = resample(x, int(len(x) / pitch))
    def verb(x, t, w, lp):
        r = np.random.default_rng(1); n = int(sr * t); h = r.normal(size=n) * np.exp(-np.linspace(0, 6, n)); h = sosfilt(butter(2, lp, fs=sr, output='sos'), h); h /= np.sqrt((h ** 2).sum()); y = np.concatenate([x, np.zeros(n)]); return y + w * fftconvolve(y, h)[:len(y)]
    if kind == 'mind': x = verb(sosfilt(butter(1, [180, 6500], 'band', fs=sr, output='sos'), x), .7, .30, 4000)
    if kind == 'robot': t = np.arange(len(x)) / sr; x = verb(.72 * x + .42 * x * np.sin(2 * np.pi * 62 * t) + .22 * np.roll(x, int(.011 * sr)), .35, .16, 6000)
    if kind == 'hall': x = verb(x, 1.1, .22, 3500)
    if kind == 'ghost': y = resample(x, int(len(x) / .84)); y = np.interp(np.linspace(0, len(y) - 1, len(x)), np.arange(len(y)), y); x = verb(x + .5 * np.roll(y, int(.03 * sr)), 1.8, .6, 5000)
    i = np.where(abs(x) > .012 * abs(x).max() + 1e-6)[0]; x = x[max(0, i[0] - 400):i[-1] + int(.12 * sr)]; g = x * (.085 / (np.sqrt((x[abs(x) > .02 * abs(x).max()] ** 2).mean()) + 1e-9)); return np.tanh(g * 1.1) * .92
def synth(d, part, total, only=None, seed=0):
    import sherpa_onnx as s
    from scipy.signal import resample_poly
    d += '/'; t = s.OfflineTts(s.OfflineTtsConfig(model=s.OfflineTtsModelConfig(supertonic=s.OfflineTtsSupertonicModelConfig(d + 'duration_predictor.int8.onnx', d + 'text_encoder.int8.onnx', d + 'vector_estimator.int8.onnx', d + 'vocoder.int8.onnx', d + 'tts.json', d + 'unicode_indexer.bin', d + 'voice.bin'), num_threads=1)))
    os.makedirs(OUT, exist_ok=True); n = 0
    for i, (k, (who, text)) in enumerate(sorted(lines().items())):
        p = OUT + k + '.ogg'
        if i % total != part or (only is None and os.path.exists(p)) or (only is not None and k not in only): continue
        sid, sp, pi, ef = CAST[who]; g = s.GenerationConfig(); g.sid = sid; g.speed = sp * (.93 if seed else 1.) / 1; g.num_steps = 12 + 4 * seed; g.extra = {'lang': 'ru'}; a = t.generate(speech(text), g)
        x = fx(np.array(a.samples), a.sample_rate, pi, ef); x = resample_poly(x, 24000, a.sample_rate); sf.write(p, x.astype(np.float32), 24000, format='OGG', subtype='VORBIS', compression_level=.72); n += 1
    print('синтезировано', n)
def check(d, part, total):
    import sherpa_onnx as s
    r = s.OfflineRecognizer.from_whisper(encoder=d + '/small-encoder.int8.onnx', decoder=d + '/small-decoder.int8.onnx', tokens=d + '/small-tokens.txt', language='ru', num_threads=1)
    norm = lambda t: re.sub(r'[^а-я ]', '', speech(t).lower().replace('ё', 'е').replace('-', ' ')).replace(' ', ''); bad = []; tot = []
    for i, (k, (who, text)) in enumerate(sorted(lines().items())):
        if i % total != part or not os.path.exists(OUT + k + '.ogg'): continue
        x, sr = sf.read(OUT + k + '.ogg'); st = r.create_stream(); st.accept_waveform(sr, x.astype(np.float32)); r.decode_stream(st); a, b = norm(text), norm(st.result.text)
        D = list(range(len(b) + 1))
        for u, c in enumerate(a, 1):
            q, D[0] = D[0], u
            for v, e in enumerate(b, 1): q, D[v] = D[v], min(D[v] + 1, D[v - 1] + 1, q + (c != e))
        cer = D[-1] / max(1, len(a)); tot.append(cer)
        if cer > .25: bad.append(k); print(f'{k} {who} {cer:.2f} | {text[:70]} => {st.result.text.strip()[:70]}', flush=True)
    print(f'ИТОГО проверено {len(tot)}, средняя ошибка по буквам {np.mean(tot):.3f}, плохих {len(bad)}'); json.dump(bad, open(f'/tmp/bad_{part}.json', 'w'))
if __name__ == '__main__':
    a = sys.argv[1:]; m = a[0]; pt = [int(x) for x in a[-2:]] if len(a) >= 3 and a[-1].isdigit() else [0, 1]
    if m == 'check': check(a[1], *pt)
    elif m == 'redo': synth(a[1], *pt, only=set(sum([json.load(open(f)) for f in glob.glob('/tmp/bad_*.json')], [])), seed=1)
    else: synth(m, *pt)
