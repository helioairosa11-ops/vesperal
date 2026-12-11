"""Tira da folha os quadros que já nenhuma animação usa e volta a arrumar o resto (folha mais pequena).
Uso: python3 tools/compact_sheet.py <chave> [...]"""
import json, sys
from PIL import Image
d = json.load(open('data/sprites.json'))
for key in sys.argv[1:]:
    v = d[key]; sh = Image.open(f'art/sprites/{key}.png').convert('RGBA')
    used = sorted({i for a in v['anims'].values() for i in a['frames']})
    remap = {}; frames = []; ims = []; seen = {}
    for i in used:
        f = dict(v['frames'][i]); remap[i] = len(frames)
        im = sh.crop((f['x'], f['y'], f['x'] + f['w'], f['y'] + f['h']))
        h = (im.size, im.tobytes())
        if h in seen:   # o mesmo desenho já está na folha: partilha o retângulo
            f['_dup'] = seen[h]
        else:
            seen[h] = len(frames)
        ims.append(im); frames.append(f)
    MW = max(2048, max(im.width for im in ims)); x = y = rowh = 0
    order = sorted([k for k in range(len(ims)) if '_dup' not in frames[k]], key=lambda k: -ims[k].height)
    pos = {}
    for k in order:
        im = ims[k]
        if x + im.width > MW: x = 0; y += rowh + 2; rowh = 0
        pos[k] = (x, y); x += im.width + 2; rowh = max(rowh, im.height)
    out = Image.new('RGBA', (MW, y + rowh), (0, 0, 0, 0))
    for k, (px, py) in pos.items():
        out.paste(ims[k], (px, py)); frames[k]['x'] = px; frames[k]['y'] = py
    for f in frames:
        if '_dup' in f:
            o = frames[f.pop('_dup')]; f['x'] = o['x']; f['y'] = o['y']
    for a in v['anims'].values(): a['frames'] = [remap[i] for i in a['frames']]
    v['frames'] = frames
    out.save(f'art/sprites/{key}.png', optimize=True)
    print(key, len(used), 'quadros; folha', sh.size, '->', out.size)
json.dump(d, open('data/sprites.json', 'w'), separators=(',', ':'))
