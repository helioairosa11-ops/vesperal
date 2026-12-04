"""Iguala o tamanho do bicho entre animações da mesma folha (algumas animações novas vinham maiores ou menores
que o idle e o boneco "crescia do nada"). Mede o tamanho pelo corpo (área dos píxeis opacos sem brilhos/efeitos)
e corrige a escala de cada quadro (s, ox, oy, pts) para bater com o idle.
Uso: python3 tools/normalize_scale.py folha:anim[,anim...] ...   (sem anims: todas as que fugirem >12%)"""
import json, re, sys, pathlib
import numpy as np
from PIL import Image
ROOT = pathlib.Path(__file__).resolve().parents[1]; SP = ROOT / 'assets' / 'sprites'
def load(n):
    t = (SP / f'{n}.js').read_text(encoding='utf-8'); m = re.search(r'= (\{.*\});', t)
    return t, m, json.loads(m.group(1))
def body(im, f, sc):
    s = f.get('s', sc); a = im[f['y']:f['y'] + f['h'], f['x']:f['x'] + f['w']]
    mx = a[..., :3].max(-1); mn = a[..., :3].min(-1)
    fx = ((mx > 170) & ((mx - mn) > 70)) | (mx > 215)
    return np.sqrt(((a[..., 3] > 100) & ~fx).sum()) / s
for arg in sys.argv[1:]:
    n, _, want = arg.partition(':'); want = [w for w in want.split(',') if w]
    t, m, M = load(n); im = np.asarray(Image.open(SP / f'{n}.png').convert('RGBA')).astype(int)
    F = M['frames']; sc = M['scale']
    size = {an: float(np.median([body(im, F[i], sc) for i in a['frames']])) for an, a in M['anims'].items()}
    base = size['idle']; done = set()
    for an, a in M['anims'].items():
        r = size[an] / base
        if an == 'idle' or (want and an not in want) or (not want and abs(r - 1) < 0.12): continue
        for i in a['frames']:
            if i in done: continue
            done.add(i); f = F[i]
            f['s'] = round(f.get('s', sc) * r, 5); f['ox'] = round(f['ox'] / r, 3); f['oy'] = round(f['oy'] / r, 3)
            for k, p in (f.get('pts') or {}).items():
                if isinstance(p, list) and len(p) == 2 and all(isinstance(v, (int, float)) for v in p): f['pts'][k] = [round(p[0] / r, 2), round(p[1] / r, 2)]
        print(f'{n} {an}: x{1 / r:.2f}')
    (SP / f'{n}.js').write_text(t[:m.start(1)] + json.dumps(M, separators=(',', ':')) + t[m.end(1):], encoding='utf-8')
