"""Põe os quadros de uma folha na grelha de píxeis do jogo (1 unidade = s píxeis da folha) e reduz a paleta.
Uso: python3 tools/pixelize.py <chave> [ncores]"""
import json, sys
import numpy as np
from PIL import Image
key = sys.argv[1]; nc = int(sys.argv[2]) if len(sys.argv) > 2 else 48
d = json.load(open('data/sprites.json')); e = d[key]
sh = Image.open(f'art/sprites/{key}.png').convert('RGBA')
done = set()
for f in e['frames']:
    r = (f['x'], f['y'], f['w'], f['h'])
    if r in done: continue
    done.add(r)
    s = f.get('s', e['scale'])
    im = sh.crop((f['x'], f['y'], f['x'] + f['w'], f['y'] + f['h']))
    sw, shh = max(1, round(f['w'] / s)), max(1, round(f['h'] / s))
    a = np.array(im).astype(float); al = a[..., 3:4] / 255
    pm = Image.fromarray(np.concatenate([a[..., :3] * al, a[..., 3:4]], 2).astype(np.uint8))
    sm = np.array(pm.resize((sw, shh), Image.LANCZOS)).astype(float)
    A = sm[..., 3]; rgb = np.where(A[..., None] > 0, sm[..., :3] / np.maximum(A[..., None], 1) * 255, 0)
    keep = A > 110
    from scipy.ndimage import binary_erosion
    edge = keep & ~binary_erosion(keep)
    rgb = np.clip((rgb - 128) * 1.12 + 128, 0, 255)
    q = Image.fromarray(rgb.clip(0, 255).astype(np.uint8)).quantize(nc, method=Image.Quantize.MEDIANCUT).convert('RGB')
    out = np.zeros((shh, sw, 4), np.uint8); out[..., :3] = np.array(q); out[..., 3] = keep * 255
    out[edge, :3] = (np.array(q)[edge] * 0.35).astype(np.uint8)
    big = Image.fromarray(out).resize((sw * round(s), shh * round(s)), Image.NEAREST).crop((0, 0, f['w'], f['h']))
    sh.paste(Image.new('RGBA', (f['w'], f['h']), (0, 0, 0, 0)), (f['x'], f['y']))
    sh.paste(big, (f['x'], f['y']))
sh.save(f'art/sprites/{key}.png', optimize=True)
print(key, len(done), 'quadros')
