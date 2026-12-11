"""Troca só uma animação de uma folha que já existe (o resto fica igual), a partir de uma tira nova (fundo já tirado).
Uso: python3 tools/replace_anim.py <chave> <animação> <tira.png> <nquadros> [--h ALTURA_DE_PE_NA_TIRA] [--scale K] [--first I --take N]
Os quadros novos vão para baixo da folha; ficam à altura no mundo do quadro parado e com a âncora nos pés."""
import json, sys
import numpy as np
from PIL import Image
sys.path.insert(0, 'tools')
from build_enemy import split, pts_for

args = [a for a in sys.argv[1:] if not a.startswith('--')]
key, an, strip, n = args[0], args[1], args[2], int(args[3])
opt = {sys.argv[i][2:]: float(sys.argv[i + 1]) for i in range(len(sys.argv) - 1) if sys.argv[i].startswith('--')}
d = json.load(open('data/sprites.json'))
old = d[key]; S0 = old['scale']; A0 = old['anims']
f0 = old['frames'][A0['idle']['frames'][0]]
sheet = Image.open(f'art/sprites/{key}.png').convert('RGBA')
a0 = np.array(sheet)[f0['y']:f0['y'] + f0['h'], f0['x']:f0['x'] + f0['w'], 3] > 40
yy = np.nonzero(a0)[0]
H_units = (yy.max() - yy.min() + 1) / f0.get('s', S0)
fr = split(strip, n)
if 'first' in opt or 'take' in opt:   # só parte dos quadros da tira
    f0i = int(opt.get('first', 0)); fr = fr[f0i:f0i + int(opt.get('take', len(fr)))]
hmed = opt.get('h') or float(np.median([c.shape[0] for c, *_ in fr]))
S = max(4.0, f0.get('s', S0))
k = S * H_units / hmed * opt.get('scale', 1.0)
imgs = []; frames = []
for crop, fx, bo in fr:
    im = Image.fromarray(crop)
    im = im.resize((max(1, round(im.width * k)), max(1, round(im.height * k))), Image.LANCZOS)
    a = np.array(im).astype(int); a[a[..., 3] < 12, 3] = 0
    g = a[..., 1]; rb = np.maximum(a[..., 0], a[..., 2]); sp = (g > rb + 12) & (a[..., 3] > 0); a[..., 1][sp] = rb[sp]
    a = a.astype(np.uint8); w, h = a.shape[1], a.shape[0]
    ax = fx * k; ay = bo * k - 0.5 * S
    frames.append({'ox': round(-ax / S, 3), 'oy': round(-ay / S, 3), 'pts': pts_for(a, ax, ay, S), 'dur': None, 'w': w, 'h': h, 's': round(S, 4)})
    imgs.append(Image.fromarray(a))
# arruma os quadros novos em filas por baixo da folha
MW = max(sheet.width, 2048); x = 0; y = sheet.height + 2; rowh = 0; pos = []
for im in imgs:
    if x + im.width > MW:
        x = 0; y += rowh + 2; rowh = 0
    pos.append((x, y)); x += im.width + 2; rowh = max(rowh, im.height)
out = Image.new('RGBA', (MW, y + rowh), (0, 0, 0, 0)); out.paste(sheet, (0, 0))
idx = []
for (px, py), im, f in zip(pos, imgs, frames):
    out.paste(im, (px, py)); f['x'] = px; f['y'] = py
    old['frames'].append(f); idx.append(len(old['frames']) - 1)
A = A0.get(an, {'fps': 8.0, 'loop': an in ('idle', 'move'), 'phases': None})
A = dict(A); A['frames'] = idx; A.pop('w', None)
A0[an] = A
out.save(f'art/sprites/{key}.png', optimize=True)
json.dump(d, open('data/sprites.json', 'w'), separators=(',', ':'))
print(key, an, len(idx), 'quadros novos; altura', round(H_units, 1), 'un.; folha', out.size)
