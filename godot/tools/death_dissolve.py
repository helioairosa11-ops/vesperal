"""Gera a animação de morte (desfazer-se em cinza e brasas) a partir do quadro parado de cada inimigo.
Uso: python3 tools/death_dissolve.py en_husk en_wisp ...   (sem argumentos: todos os inimigos comuns)
Substitui a animação "death" por quadros novos acrescentados ao fundo da folha."""
import json, sys
import numpy as np
from PIL import Image

ASH = {"en_crawler": "#ff6010", "en_wisp": "#ffb040", "en_torch": "#ffa030", "en_slag": "#ff8020", "en_smelter": "#ff8020"}

def hexrgb(h):
    h = h.lstrip('#'); return np.array([int(h[i:i+2], 16) for i in (0, 2, 4)], float)

def frames_for(base, n, ember, seed):
    rng = np.random.default_rng(seed)
    H, W = base.shape[:2]
    al = base[..., 3] > 0
    rgb = base[..., :3].astype(float)
    yy, xx = np.mgrid[0:H, 0:W]
    from scipy import ndimage as ndi
    nz = ndi.gaussian_filter(rng.random((H, W)), 1.6)
    nz = (nz - nz.min()) / max(1e-6, nz.max() - nz.min())
    v = 0.45 * nz + 0.55 * (yy / max(1, H - 1))                  # o topo desfaz-se primeiro, em manchas
    top = int(H * 0.45)                                                # espaço por cima para a cinza a subir
    ash = np.array([108, 100, 104], float)
    out = []
    for k in range(n):
        p = 0.06 + 1.0 * (k / max(1, n - 1)) ** 1.15
        img = np.zeros((H + top, W, 4), float)
        keep = al & (v >= p)
        edge = keep & (v < p + 0.05)
        body = rgb.copy()
        # a matéria que fica escurece e acinzenta à medida que se desfaz
        g = min(1.0, p * 0.9)
        lum = body.mean(2, keepdims=True)
        body = body * (1 - 0.55 * g) + lum * 0.55 * g * np.array([0.95, 0.9, 0.88])
        body[edge] = ember * 0.75 + body[edge] * 0.25          # orla em brasa
        body = np.clip(body, 0, 255)
        img[top:, :, :3][keep] = body[keep]
        img[top:, :, 3][keep] = 255
        # cinza e faúlhas a subir: píxeis recém-desfeitos, deslocados para cima e para os lados
        gone = al & (v < p) & (v > p - 0.35)
        ys, xs = np.nonzero(gone)
        if len(ys):
            pick = rng.random(len(ys)) < 0.09
            ys, xs = ys[pick], xs[pick]
            age = (p - v[ys, xs]) / 0.35
            ny = (ys + top - age * top * 0.9 - rng.random(len(ys)) * 4).astype(int)
            nx = (xs + rng.normal(0, 1.5 + 4 * age, len(xs))).astype(int)
            ok = (ny >= 0) & (ny < H + top) & (nx >= 0) & (nx < W)
            hot = rng.random(len(ys)) < 0.35
            for y, x, h in zip(ny[ok], nx[ok], hot[ok]):
                img[y, x, :3] = ember if h else ash
                img[y, x, 3] = 255
        out.append(img.astype(np.uint8))
    return out, top

def run(keys):
    d = json.load(open('data/sprites.json'))
    if not keys:
        keys = [k for k in d if k.startswith('en_') and not k.startswith('en_b_')]
    for k in keys:
        v = d[k]; A = v['anims']
        if 'death' not in A:
            continue
        sh = Image.open(f'art/sprites/{k}.png').convert('RGBA'); S = v['scale']
        src = (A.get('idle') or A.get('perch') or A.get('move'))['frames'][0]
        f0 = v['frames'][src]; s = f0.get('s', S)
        base = np.array(sh.crop((f0['x'], f0['y'], f0['x'] + f0['w'], f0['y'] + f0['h'])))
        n = max(6, len(A['death']['frames']))
        fr, top = frames_for(base, n, hexrgb(ASH.get(k, '#ff9040')), abs(hash(k)) % 10000)
        # acrescenta uma faixa ao fundo da folha
        y0 = sh.height + 2; x = 0; rowh = 0; places = []
        for im in fr:
            places.append((x, y0)); x += im.shape[1] + 2; rowh = max(rowh, im.shape[0])
        new = Image.new('RGBA', (max(sh.width, x), y0 + rowh), (0, 0, 0, 0)); new.paste(sh, (0, 0))
        idx = []
        for (px, py), im in zip(places, fr):
            new.paste(Image.fromarray(im), (px, py))
            nf = {'x': px, 'y': py, 'w': im.shape[1], 'h': im.shape[0], 'ox': f0['ox'], 'oy': round(f0['oy'] - top / s, 3),
                  'pts': {}, 'dur': None}
            if 's' in f0: nf['s'] = f0['s']
            v['frames'].append(nf); idx.append(len(v['frames']) - 1)
        A['death']['frames'] = idx
        new.save(f'art/sprites/{k}.png', optimize=True)
        print(k, 'morte nova', len(idx), 'quadros; folha', new.size)
    json.dump(d, open('data/sprites.json', 'w'), separators=(',', ':'))

if __name__ == '__main__':
    run(sys.argv[1:])
