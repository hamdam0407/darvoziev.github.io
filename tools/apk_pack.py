#!/usr/bin/env python3
"""Дожимает APK после экспорта из Godot: apk_pack.py вход.apk выход.apk
Godot кладёт текстуры без сжатия, хотя они сжимаются в 3–4 раза. Система читает сжатые файлы прозрачно.
После этого шага APK нужно заново подписать (apksigner), старая подпись убирается. Выравнивание по 4 байта сохраняется."""
import sys, zipfile, zlib
from concurrent.futures import ThreadPoolExecutor
try: # libdeflate (pip install deflate) жмёт на 3–4 % плотнее обычного zlib, формат тот же
    import deflate
    class Dense:
        def __init__(s): s.b = []
        def compress(s, d): s.b.append(bytes(d)); return b''
        def flush(s): return bytes(deflate.deflate_compress(b''.join(s.b), 12))
    zipfile._get_compressor = lambda t, level=None: Dense() if t == zipfile.ZIP_DEFLATED else None
except ImportError: print('libdeflate не найден: APK получится немного больше')
def main(a, b):
    zi = zipfile.ZipFile(a); L = [i for i in zi.infolist() if not (i.filename.startswith('META-INF/') and i.filename.endswith(('.SF', '.RSA', '.MF', '.EC')))]
    zo = zipfile.ZipFile(b, 'w', zipfile.ZIP_DEFLATED, compresslevel=9)
    for i in L:
        d = zi.read(i); n = zipfile.ZipInfo(i.filename, (2020, 1, 1, 0, 0, 0)); n.external_attr = i.external_attr
        keep = i.filename == 'resources.arsc' or len(zlib.compress(d, 1)) > len(d) * .985   # таблица ресурсов обязана лежать несжатой
        n.compress_type = zipfile.ZIP_STORED if keep else zipfile.ZIP_DEFLATED
        if keep: n.extra = b'\0' * ((4 - (zo.fp.tell() + 30 + len(n.filename.encode())) % 4) % 4)
        zo.writestr(n, d, compresslevel=9)
    zo.close()
main(*sys.argv[1:3])
