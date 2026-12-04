"""Tira restos do fundo verde/rosa (chroma) nas bordas dos sprites: píxeis da orla (até 2 px da transparência)
com o verde ou o magenta a dominar passam a neutros (a cor do contorno). Não mexe em folhas onde o verde é da arte.
Uso: python3 tools/defringe.py [pasta]   (por omissão assets/sprites)"""
import sys, glob, pathlib
import numpy as np
from PIL import Image
from scipy import ndimage
GREEN_ART = {'en_b_sineiro', 'en_drowned', 'en_drowned_big', 'en_moth', 'en_b_elowen', 'en_wisp', 'en_thornmaid', 'en_b_mariposa', 'fx_proj', 'fx'}
d = sys.argv[1] if len(sys.argv) > 1 else 'assets/sprites'
tot = 0
for p in sorted(glob.glob(f'{d}/*.png')):
    n = pathlib.Path(p).stem
    if n.startswith('_'): continue
    im = Image.open(p).convert('RGBA'); a = np.asarray(im).astype(int)
    r, g, b, al = a[..., 0], a[..., 1], a[..., 2], a[..., 3]
    vis = al > 30
    edge = vis & ndimage.binary_dilation(~vis, iterations=2)
    m = np.maximum(r, b)
    gf = edge & (g > r + 25) & (g > b + 25) if n not in GREEN_ART else np.zeros_like(edge)
    pf = edge & (r > g + 40) & (b > g + 40) & (np.abs(r - b) < 80)
    k = int(gf.sum() + pf.sum())
    if k == 0: continue
    out = a.copy()
    out[..., 1] = np.where(gf, m, out[..., 1])
    gm = (r + b) // 2
    lo = np.minimum(gm, g + 15)
    out[..., 0] = np.where(pf, lo, out[..., 0]); out[..., 2] = np.where(pf, lo, out[..., 2])
    Image.fromarray(out.astype(np.uint8), 'RGBA').save(p)
    tot += k; print(n, k)
print('total', tot)
