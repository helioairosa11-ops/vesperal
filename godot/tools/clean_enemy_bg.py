"""Tira restos do fundo original de algumas folhas de inimigos (manchas claras, letras soltas)."""
import json
import numpy as np
from PIL import Image
from scipy import ndimage as ndi

d = json.load(open('data/sprites.json'))

def each(k, anims):
    v = d[k]; seen = set()
    for a in anims:
        for i in v['anims'].get(a, {}).get('frames', []):
            f = v['frames'][i]
            if (f['x'], f['y']) in seen or f.get('ox') is None:
                continue
            seen.add((f['x'], f['y'])); yield i, f

def comps(c, minsz):
    lab, n = ndi.label(c, structure=np.ones((3, 3))); rm = np.zeros_like(c)
    for j in range(1, n + 1):
        m = lab == j
        if m.sum() >= minsz: rm |= m
    return rm

def sexton(a):
    rgb = a[..., :3].astype(int); lum = rgb.mean(2); sat = rgb.max(2) - rgb.min(2)
    H, W = lum.shape; yy, xx = np.mgrid[0:H, 0:W]
    c = ((a[..., 3] > 0) & (lum > 95) & (sat < 45) | (a[..., 3] > 0) & (rgb[..., 2] > rgb[..., 0] + 40)) & (xx > W * 0.5) & (yy > H * 0.35)
    return comps(c, 25)

def thorn(a):
    rgb = a[..., :3].astype(int); lum = rgb.mean(2); sat = rgb.max(2) - rgb.min(2)
    return comps((a[..., 3] > 0) & (((lum > 85) & (sat < 35)) | ((lum > 48) & (sat < 16))), 10)

def loose(maxs):
    def f(a):
        al = a[..., 3] > 0; lab, n = ndi.label(al, structure=np.ones((3, 3))); out = np.zeros_like(al)
        if n < 2: return out
        sz = ndi.sum(al, lab, range(1, n + 1)); main = int(np.argmax(sz)) + 1; dist = ndi.distance_transform_edt(lab != main)
        for j in range(1, n + 1):
            m = lab == j
            if j != main and sz[j - 1] < maxs and dist[m].min() > 3: out |= m
        return out
    return f

JOBS = [('en_sexton', ['idle', 'hurt', 'stagger'], sexton), ('en_thornmaid', ['idle', 'dormant', 'atk_whip', 'atk_burst', 'hurt', 'stagger'], thorn),
        ('en_thrall', ['idle', 'hurt', 'stagger'], loose(60)), ('en_gargoyle', ['move'], loose(400))]
for k, anims, fn in JOBS:
    sh = np.array(Image.open(f'art/sprites/{k}.png').convert('RGBA')); tot = 0
    for i, f in each(k, anims):
        a = sh[f['y']:f['y'] + f['h'], f['x']:f['x'] + f['w']]
        m = fn(a); a[m, 3] = 0; tot += int(m.sum())
    Image.fromarray(sh).save(f'art/sprites/{k}.png'); print(k, 'píxeis tirados', tot)

# Fogo-fátuo: o recorte deixou o centro da chama verde-menta e píxeis verde-água na orla
sh = np.array(Image.open('art/sprites/en_wisp.png').convert('RGBA')).astype(float)
r, g, b, al = sh[..., 0], sh[..., 1], sh[..., 2], sh[..., 3] > 0
teal = al & (g > r + 50)
lum = (r + g + b) / 3
sh[teal, 0] = 235; sh[teal, 1] = 140; sh[teal, 2] = 55
mint = al & ~teal & (g > r)
k = lum[mint] / 255.0
sh[mint, 0] = np.clip(255 * k * 1.04, 0, 255); sh[mint, 1] = np.clip(240 * k * 1.04, 0, 255); sh[mint, 2] = np.clip(205 * k * 1.04, 0, 255)
Image.fromarray(sh.astype(np.uint8)).save('art/sprites/en_wisp.png'); print('en_wisp verde corrigido', int(teal.sum()), int(mint.sum()))
