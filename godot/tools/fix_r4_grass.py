"""Relva da Região 4 (Jardins Afogados): troca as lâminas finas em forma de "^" (pareciam arame/espinhos)
por tufos de erva em pixel art, assentes na tira de musgo das salas. Uso: python3 tools/fix_r4_grass.py"""
import glob, random
import numpy as np
from PIL import Image

BLADE = np.array([143, 192, 112])
STRIP = np.array([78, 122, 70])
PAL = [(40, 62, 44), (59, 88, 60), (78, 122, 70), (104, 150, 86), (128, 176, 98), (150, 198, 116)]
PX = 3   # tamanho do "píxel" da arte das salas (50 px por tile = 20 unidades de jogo x 2,5)

def fix(path):
    im = np.array(Image.open(path).convert('RGBA')).astype(int)
    H, W = im.shape[:2]
    rgb = im[..., :3]; a = im[..., 3]
    near_blade = (np.abs(rgb - BLADE).sum(-1) < 40) & (a > 0)
    near_strip = (np.abs(rgb - STRIP).sum(-1) < 30) & (a > 200)
    # 1) apagar lâminas: píxeis cor de lâmina que tenham tira de musgo até 16 px por baixo
    below = np.zeros_like(near_strip)
    for k in range(1, 17):
        below[:-k] |= near_strip[k:]
    kill = near_blade & below
    # mas não a própria tira (as 3 linhas de topo antialiased ficam)
    im[kill] = 0
    # 2) topo da tira, coluna a coluna
    out = im.astype(np.uint8)
    rng = random.Random(path)
    tops = {}
    for x in range(W):
        col = near_strip[:, x]
        ys = np.nonzero(col & ~np.roll(col, 1))[0]
        for y in ys:
            if y > 4 and a[y - 4, x] == 0 or kill[max(0, y - 4), x]:
                tops.setdefault(y, []).append(x)
    # 3) tufos: grupos de 2-4 lâminas grossas (PX), alturas 2-5 "píxeis", cores do escuro para o claro
    for y, xs in tops.items():
        xs = sorted(xs)
        x = xs[0] if xs else 0
        xset = set(xs)
        while x <= (xs[-1] if xs else 0):
            if x not in xset:
                x += 1; continue
            if rng.random() < 0.55:
                n = rng.randint(2, 4)
                lean = rng.choice([-1, 0, 0, 1])
                for b in range(n):
                    bx = x + b * PX * rng.randint(1, 2)
                    if bx not in xset: break
                    h = rng.randint(2, 5)
                    for k in range(h):
                        t = k / max(1, h - 1)
                        c = PAL[min(5, 1 + int(t * 4.5))]
                        ox = bx + (lean * PX if k >= h - 2 and h > 3 else 0)
                        y0 = y + 1 - (k + 1) * PX
                        w = PX if k < h - 1 else max(1, PX - 1)
                        if y0 >= 0:
                            out[y0:y0 + PX, ox:ox + w, :3] = c
                            out[y0:y0 + PX, ox:ox + w, 3] = 255
                x += rng.randint(PX * 3, PX * 8)
            else:
                x += rng.randint(PX * 2, PX * 5)
    Image.fromarray(out).save(path)
    return int(kill.sum())

for f in sorted(glob.glob('art/rooms/r4_*_tiles.png')):
    print(f, fix(f))
