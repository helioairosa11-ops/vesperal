"""Chama do menu em pixel art, animada (16 quadros que repetem sem costura), com 4 cores:
âmbar (antes de acabar o jogo), vermelha (fim "A Nova Chama"), azul (fim "O Cálice de Cinza") e branca-dourada (fim "Aurora").
Desenho clássico de fogo em pixel art: várias línguas que sobem e balançam com fases diferentes, faixas de cor bem
definidas (núcleo claro, amarelo, laranja, vermelho e contorno escuro), pedaços que se soltam da ponta e brasas na base.
Feita por código, sem IA. Escreve godot/art/ui/flame.png (uma linha por cor)."""
import math, sys
import numpy as np
from PIL import Image

OUT = sys.argv[1] if len(sys.argv) > 1 else "godot/art/ui/flame.png"
FW, FH, N = 80, 100, 24
BASE = 92
PAL = {
    "amber": ["#fffdf0", "#ffe9a0", "#ffc246", "#ff8a24", "#e04a18", "#8c1e10", "#3a0a08"],
    "red":   ["#fff4f0", "#ffc4b4", "#ff7a5a", "#f43a2a", "#c0141c", "#6a0814", "#2a040a"],
    "blue":  ["#f6fdff", "#c4f0ff", "#7ad2ff", "#3a96ff", "#1e58e0", "#12288a", "#060a38"],
    "dawn":  ["#ffffff", "#fffbe6", "#fff0b8", "#ffd88a", "#f0aa5a", "#9a5a2a", "#3a200e"],
}
def hexc(s): return np.array([int(s[i:i + 2], 16) for i in (1, 3, 5)], np.uint8)

# línguas: (x da base, altura, meia-largura, fase, balanço)
TONGUES = [(0, 76, 15, 0.0, 3.4), (-9, 56, 10.5, 1.9, 3.0), (9, 60, 10.5, 3.7, 3.1), (-18, 38, 8.0, 0.9, 2.2), (18, 41, 8.0, 4.6, 2.3), (-25, 22, 5.5, 2.7, 1.4), (25, 24, 5.5, 5.3, 1.4), (-4, 44, 7, 5.9, 2.6), (5, 47, 7, 2.3, 2.6)]

def frame(f):
    th = f / N * math.tau
    heat = np.zeros((FH, FW))
    cx = FW / 2
    for bx, hh, w, ph, sw in TONGUES:
        h = hh * (1 + 0.2 * math.sin(th + ph) + 0.1 * math.sin(th * 2 + ph * 1.3) + 0.06 * math.sin(th * 3 + ph * 2.1))
        for y in range(FH):
            k = (BASE - y) / h               # 0 no pé, 1 na ponta
            if k < -0.12 or k > 1:
                continue
            kk = max(0.0, k)
            sway = (math.sin(th + ph + y * 0.16) * sw * 1.3 + math.sin(th * 2 + ph + y * 0.29) * sw * 0.5) * kk ** 1.2
            ww = w * (1 - kk) ** 0.8 * (1 + 0.5 * kk * (1 - kk))
            if k < 0:
                ww = w * math.sqrt(max(0.0, 1 - (k / 0.12) ** 2))
            if ww < 0.3:
                continue
            for x in range(FW):
                d = abs(x + 0.5 - (cx + bx + sway)) / ww
                if d < 1:
                    v = (1 - d ** 1.6) * (1 - 0.55 * kk) * (0.62 + 0.38 * min(1.0, max(0.0, k) / 0.22))
                    heat[y, x] = max(heat[y, x], v)
    # fundo arredondado em gota (a chama flutua, não está cortada)
    for y in range(FH):
        kg = (BASE - y) / 26.0
        lim = 2 + 31 * min(1.0, max(0.0, kg + 0.08)) ** 0.5 if kg > -0.08 else -1
        for x in range(FW):
            if abs(x + 0.5 - cx) > lim:
                heat[y, x] = 0
    # pedaços soltos que sobem das pontas e encolhem (4, desfasados)
    for j in range(4):
        ph = (f / N + j / 4) % 1.0
        r = 3.4 * (1 - ph)
        yy = BASE - (64 if j % 2 == 0 else 48) - ph * 18
        xx = cx + math.sin(th + j * 2.1) * 3 + [-1, 0, 1, -0.5][j] * (2 if j % 2 == 0 else 14)
        for y in range(FH):
            for x in range(FW):
                d = math.hypot(x + 0.5 - xx, (y + 0.5 - yy) * 0.8) / max(0.1, r)
                if d < 1:
                    heat[y, x] = max(heat[y, x], (1 - d) * 0.55)
    img = np.zeros((FH, FW, 4), np.uint8)
    bands = [0.87, 0.68, 0.47, 0.27, 0.1]
    idx = np.full((FH, FW), -1)
    for i, b in reversed(list(enumerate(bands))):
        idx[heat > b] = i
    return idx

def paint(idx, pal, f):
    img = np.zeros((FH, FW, 4), np.uint8)
    a = idx >= 0
    for i in range(5):
        img[idx == i] = (*hexc(pal[i]), 255)
    # contorno escuro de 1 píxel (dá a forma do pixel art)
    out = (~a) & (np.roll(a, 1, 0) | np.roll(a, -1, 0) | np.roll(a, 1, 1) | np.roll(a, -1, 1))
    out[0, :] = False; out[-1, :] = False; out[:, 0] = False; out[:, -1] = False   # o np.roll dá a volta: sem contorno nas bordas
    img[out] = (*hexc(pal[5]), 255)
    # faúlhas
    for k in range(6):
        ph = (f / N + k / 6) % 1.0
        sx = int(FW / 2 + math.sin(k * 2.3 + ph * 7) * (5 + k * 1.5))
        sy = int(BASE - 50 - ph * 46)
        if 0 <= sy < FH and 0 <= sx < FW and ph < 0.9:
            img[sy, sx] = (*hexc(pal[1 if ph < 0.35 else (2 if ph < 0.7 else 3)]), 255)
    return img

frames = [frame(f) for f in range(N)]
rows = list(PAL)
sheet = np.zeros((FH * len(rows), FW * N, 4), np.uint8)
for r, nm in enumerate(rows):
    for f in range(N):
        sheet[r * FH:(r + 1) * FH, f * FW:(f + 1) * FW] = paint(frames[f], PAL[nm], f)
Image.fromarray(sheet, "RGBA").save(OUT)
print(OUT, rows, FW, FH, N)
