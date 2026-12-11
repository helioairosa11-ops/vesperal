"""Mede a passada de cada animação de andar (unidades do mundo por ciclo) seguindo o pé apoiado no chão.
Uso: python3 tools/measure_stride.py [--write] [--weights] [chaves...]"""
import json, sys
import numpy as np
from PIL import Image

def profiles(v, sh, frames, S):
    out = []
    for i in frames:
        f = v['frames'][i]; s = f.get('s', S)
        a = sh[f['y']:f['y'] + f['h'], f['x']:f['x'] + f['w'], 3] > 60
        ys = np.nonzero(a.any(1))[0]
        if not len(ys): out.append(None); continue
        bot = ys.max(); band = a[max(0, bot - max(2, int(f['h'] * 0.05))):bot + 1].any(0)
        xs = np.nonzero(band)[0]
        # perfil do contacto com o chão em unidades do mundo, 0.25 un. por célula
        wx = f['ox'] + xs / s
        out.append(wx)
    return out

def stride(v, sh, frames, S, per=None):
    pr = profiles(v, sh, frames, S); n = len(pr); tot = 0.0; used = 0
    grid = np.arange(-80, 80, 0.25)
    def hist(wx): 
        h = np.zeros(len(grid)); idx = np.clip(((wx + 80) / 0.25).astype(int), 0, len(grid) - 1); h[idx] = 1; return h
    for i in range(n):
        a, b = pr[i], pr[(i + 1) % n]
        if a is None or b is None: continue
        ha, hb = hist(a), hist(b); best, bs = -1, 0
        for sh_ in range(0, 61):           # o pé apoiado só recua (0..15 un.)
            sc = (ha[sh_:] * hb[:len(hb) - sh_]).sum() if sh_ else (ha * hb).sum()
            if sc > best: best, bs = sc, sh_
        tot += bs * 0.25; used += 1
        if per is not None: per.append(bs * 0.25)
    return tot * n / max(1, used)

if __name__ == '__main__':
    args = [a for a in sys.argv[1:] if not a.startswith('--')]; write = '--write' in sys.argv
    d = json.load(open('data/sprites.json'))
    for k, v in sorted(d.items()):
        if not isinstance(v, dict) or 'anims' not in v or (args and k not in args): continue
        m = v['anims'].get('move')
        if not m or len(m['frames']) < 4: continue
        sh = np.array(Image.open(f'art/sprites/{k}.png').convert('RGBA'))
        per = []
        st = stride(v, sh, m['frames'], v['scale'], per)
        print(f"{k:22s} actual={m.get('stride')} medida={st:.1f} fps={m.get('fps')} n={len(m['frames'])} passos={[round(x,1) for x in per]}")
        if write and st > 4: m['stride'] = round(st, 1)
        # --weights: cada quadro dura o que o pé apoiado anda nele (mínimo 3 para não sumir)
        if '--weights' in sys.argv and len(per) == len(m['frames']):
            m['w'] = [round(max(3.0, x), 1) for x in per]
    if write: json.dump(d, open('data/sprites.json', 'w'), separators=(',', ':'))
