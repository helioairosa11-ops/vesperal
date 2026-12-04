"""Gera godot/art/sprites/fx_atk.png: efeitos de ataque em pixel art (1 píxel = 1 unidade do mundo).

Linhas da folha (células):
  0 slash   (6 quadros, 96x96)  camada para tingir (tons de branco)
  1 slashc  (6 quadros, 96x96)  núcleo fixo (branco quente)
  2 burst   (5 quadros, 40x40)  faíscas de impacto, para tingir
  3 orb     (4 quadros, 20x20)  halo do orbe, para tingir
  4 orbc    (4 quadros, 20x20)  núcleo do orbe
  5 ring    (5 quadros, 96x24)  onda de choque no chão, para tingir
  6 glow    (1 quadro, 32x32)   brilho em degraus com pontilhado
Sem gradientes: só 3-4 tons por camada e pontilhado ordenado (Bayer) para desvanecer.
"""
import math, json, sys
import numpy as np
from PIL import Image

BAYER = np.array([[0, 8, 2, 10], [12, 4, 14, 6], [3, 11, 1, 9], [15, 7, 13, 5]]) / 16.0

def dither(alpha, x, y):
    return alpha > BAYER[y % 4, x % 4]

ROWS = [("slash", 6, 96, 96), ("slashc", 6, 96, 96), ("burst", 5, 40, 40), ("orb", 4, 20, 20), ("orbc", 4, 20, 20), ("ring", 5, 96, 24), ("glow", 1, 32, 32), ("cut", 4, 56, 16), ("cutc", 4, 56, 16)]
W = max(n * w for _, n, w, _ in ROWS)
H = sum(h for *_, h in ROWS)
sheet = np.zeros((H, W, 4), np.uint8)
meta = {}

def put(img, row_y, i, w):
    sheet[row_y:row_y + img.shape[0], i * w:i * w + img.shape[1]] = img

TINT = [(255, 255, 255), (214, 214, 214), (150, 150, 150)]   # tons para tingir: claro, médio, escuro
CORE = [(255, 252, 236), (255, 236, 196)]

def slash_frame(k, core):
    S = 96; c = S / 2; R = 40.0
    img = np.zeros((S, S, 4), np.uint8)
    a_from, a_to = -1.95, 1.1
    u = k / 5.0
    head = a_from + (a_to - a_from) * min(1.0, (u + 0.2) / 0.6)
    tail = a_from + (head - a_from) * min(1.0, max(0.0, (u - 0.3) / 0.7)) ** 0.9
    fade = 1.0 if u < 0.8 else 0.55
    span = head - tail
    if span < 0.05:
        return img
    for y in range(S):
        for x in range(S):
            dx, dy = x + 0.5 - c, y + 0.5 - c
            r = math.hypot(dx, dy); a = math.atan2(dy, dx)
            if a < tail or a > head:
                continue
            q = (a - tail) / span                      # 0 na cauda, 1 na cabeça
            wid = 4 + 14 * math.sin(min(1.0, q) * math.pi * 0.9 + 0.05) * (0.55 + 0.45 * q)
            d = R - r                                 # distância para dentro a partir do gume
            if d < -1 or d > wid:
                continue
            al = fade * min(1.0, q / 0.35) * (1.0 if d < wid * 0.75 else 0.5)
            if al < 1.0 and not dither(al, x, y):
                continue
            t = d / max(1.0, wid)
            if core:
                if d < 2.2 and q > 0.25:
                    img[y, x] = (*CORE[0 if q > 0.6 else 1], 255)
            else:
                col = TINT[0] if t < 0.3 else (TINT[1] if t < 0.65 else TINT[2])
                img[y, x] = (*col, 255)
    return img

def burst_frame(k):
    S = 40; c = S / 2
    img = np.zeros((S, S, 4), np.uint8)
    rng = np.random.default_rng(7)
    rays = [(i / 10 * math.tau + rng.uniform(-0.2, 0.2), rng.uniform(0.6, 1.0)) for i in range(10)]
    u = k / 4.0
    r0 = 3 + 13 * u; r1 = 7 + 12 * u ** 0.6
    for a, ln in rays:
        for s in np.arange(r0 * ln, r1 * ln + 0.01, 0.5):
            x = int(c + math.cos(a) * s); y = int(c + math.sin(a) * s)
            if 0 <= x < S and 0 <= y < S:
                tone = TINT[0] if s > (r0 + r1) / 2 * ln else TINT[1]
                img[y, x] = (*tone, 255)
    if k <= 1:   # clarão central quadrado no primeiro quadro
        rr = 5 - 2 * k
        for y in range(S):
            for x in range(S):
                if abs(x + 0.5 - c) + abs(y + 0.5 - c) < rr:
                    img[y, x] = (*TINT[0], 255)
    return img

def orb_frame(k, core):
    S = 20; c = S / 2
    img = np.zeros((S, S, 4), np.uint8)
    for y in range(S):
        for x in range(S):
            dx, dy = x + 0.5 - c, y + 0.5 - c
            r = math.hypot(dx, dy)
            if core:
                if r < 2.6:
                    img[y, x] = (*CORE[0], 255)
                elif r < 3.6:
                    img[y, x] = (*CORE[1], 255)
            else:
                if r < 5.2:
                    img[y, x] = (*TINT[0], 255)
                elif r < 7.2 and dither(0.75 - 0.15 * (k % 2), x, y):
                    img[y, x] = (*TINT[1], 255)
                elif r < 9.2 and dither(0.35, x + k, y):
                    img[y, x] = (*TINT[2], 255)
    if core:   # cintilação em cruz que roda
        L = 4 + (k % 2) * 2
        diag = k >= 2
        for s in range(4, 4 + L):
            for sx, sy in ((1, 0), (-1, 0), (0, 1), (0, -1)):
                if diag:
                    sx, sy = (sx + sy, sy - sx)
                    sx = int(math.copysign(1, sx)) if sx else 0; sy = int(math.copysign(1, sy)) if sy else 0
                x = int(c + sx * s * (0.7 if diag else 1)); y = int(c + sy * s * (0.7 if diag else 1))
                if 0 <= x < S and 0 <= y < S:
                    img[y, x] = (*CORE[1], 255)
    return img

def ring_frame(k):
    Wd, Hh = 96, 24; c = (Wd / 2, Hh - 4)
    img = np.zeros((Hh, Wd, 4), np.uint8)
    u = k / 4.0
    rx = 10 + 36 * u ** 0.7; ry = rx * 0.22; th = 3.2 * (1 - u) + 1
    for y in range(Hh):
        for x in range(Wd):
            dx, dy = (x + 0.5 - c[0]) / rx, (y + 0.5 - c[1]) / ry
            e = math.hypot(dx, dy)
            d = abs(e - 1) * rx
            if d < th and dither(1.0 - u * 0.7, x, y):
                img[y, x] = (*(TINT[0] if d < th * 0.4 else TINT[1]), 255)
    return img

def cut_frame(k, core):
    # risco do golpe ao acertar: lente afilada na horizontal que cresce e depois afina
    Wd, Hh = 56, 16; c = (Wd / 2, Hh / 2)
    img = np.zeros((Hh, Wd, 4), np.uint8)
    L = [18, 26, 26, 22][k]; T = [3.0, 4.2, 2.6, 1.4][k]
    for y in range(Hh):
        for x in range(Wd):
            u = (x + 0.5 - c[0]) / L
            if abs(u) >= 1:
                continue
            half = T * (1 - u * u) * (1 - 0.35 * u)      # mais grosso atrás, ponta fina à frente
            d = abs(y + 0.5 - c[1] + u * 1.5)
            if d > half:
                continue
            if core:
                if d < half * 0.4 and abs(u) < 0.85:
                    img[y, x] = (*CORE[0], 255)
            else:
                if k == 3 and not dither(0.6, x, y):
                    continue
                img[y, x] = (*(TINT[0] if d < half * 0.6 else TINT[1]), 255)
    return img

def glow_frame():
    S = 32; c = S / 2
    img = np.zeros((S, S, 4), np.uint8)
    for y in range(S):
        for x in range(S):
            r = math.hypot(x + 0.5 - c, y + 0.5 - c) / c
            if r >= 1:
                continue
            # quatro degraus de opacidade, com pontilhado entre eles
            lv = 1.0 - r
            a = 255 if lv > 0.7 else (170 if lv > 0.45 else (100 if lv > 0.22 else 45))
            if lv < 0.12 and not dither(lv / 0.12, x, y):
                continue
            img[y, x] = (255, 255, 255, a)
    return img

y0 = 0
for name, n, w, h in ROWS:
    for i in range(n):
        if name == "slash": f = slash_frame(i, False)
        elif name == "slashc": f = slash_frame(i, True)
        elif name == "burst": f = burst_frame(i)
        elif name == "orb": f = orb_frame(i, False)
        elif name == "orbc": f = orb_frame(i, True)
        elif name == "ring": f = ring_frame(i)
        elif name == "cut": f = cut_frame(i, False)
        elif name == "cutc": f = cut_frame(i, True)
        else: f = glow_frame()
        put(f, y0, i, w)
    meta[name] = {"y": y0, "n": n, "w": w, "h": h}
    y0 += h

out = sys.argv[1] if len(sys.argv) > 1 else "godot/art/sprites/fx_atk.png"
Image.fromarray(sheet, "RGBA").save(out)
print(json.dumps(meta))
