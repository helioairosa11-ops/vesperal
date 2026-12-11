"""Alinha os quadros de uma animação pela cabeça (o corpo não salta para os lados entre quadros).
Uso: python3 tools/anchor_head.py <chave> <animação>"""
import json, sys
import numpy as np
from PIL import Image
key, an = sys.argv[1], sys.argv[2]
d = json.load(open('data/sprites.json')); v = d[key]
sh = np.array(Image.open(f'art/sprites/{key}.png'))
hx = []
for i in v['anims'][an]['frames']:
    f = v['frames'][i]; s = f.get('s', v['scale'])
    a = sh[f['y']:f['y'] + f['h'], f['x']:f['x'] + f['w'], 3] > 100
    ys, xs = np.nonzero(a); top = ys.min()
    band = ys < top + f['h'] * 0.12
    hx.append(f['ox'] + xs[band].mean() / s)
m = float(np.median(hx))
for i, h in zip(v['anims'][an]['frames'], hx):
    v['frames'][i]['ox'] = round(v['frames'][i]['ox'] + (m - h), 3)
json.dump(d, open('data/sprites.json', 'w'), separators=(',', ':'))
print(key, an, 'cabeça em', round(m, 2), 'desvios', [round(h - m, 1) for h in hx])
