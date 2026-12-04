"""Cálice gótico de ferro e bronze em pixel art (para a chama do menu): taça larga com coroa de espinhos na borda,
faixa com três gemas, nó trabalhado na haste e pé em degraus. Luz quente vinda de cima (da chama).
Feito por código, sem IA. Escreve godot/art/ui/chalice.png (64x60)."""
import math, sys
import numpy as np
from PIL import Image

OUT = sys.argv[1] if len(sys.argv) > 1 else "godot/art/ui/chalice.png"
W, H = 64, 60
cx = W / 2
img = np.zeros((H, W, 4), np.uint8)
def hexc(s): return np.array([int(s[i:i + 2], 16) for i in (1, 3, 5)], np.uint8)
TONES = ["#120c0a", "#2a1c14", "#46301e", "#6e4a2a", "#a2723c", "#dca460", "#ffd890"]
mask = np.zeros((H, W), bool)
shade = np.zeros((H, W))      # 0 escuro .. 1 claro

def put(x, y, v):
    if 0 <= x < W and 0 <= y < H:
        mask[y, x] = True; shade[y, x] = v

# taça: de y=10 (borda) a y=30, largura a diminuir em curva
for y in range(9, 31):
    k = (y - 9) / 21.0
    hw = 22 * (1 - k ** 1.8) + 4 * k
    for x in range(int(cx - hw), int(cx + hw) + 1):
        u = (x + 0.5 - cx) / max(1, hw)
        light = 0.55 + 0.35 * (1 - k) - 0.45 * u * u - 0.25 * max(0, u)     # luz de cima e da esquerda
        put(x, y, light)
# borda (elipse fina) com brilho forte
for x in range(int(cx - 23), int(cx + 24)):
    u = (x + 0.5 - cx) / 23
    if abs(u) <= 1:
        put(x, 9, 0.95 - 0.3 * u * u); put(x, 10, 0.75 - 0.3 * u * u)
# coroa de espinhos na borda
for i in range(9):
    sx = cx - 20 + i * 5
    h = 5 if i % 2 == 0 else 3
    for j in range(h):
        put(int(sx), 8 - j, 0.85 - j * 0.1)
    put(int(sx) - 1, 8, 0.6); put(int(sx) + 1, 8, 0.6)
# faixa ornamentada
for x in range(int(cx - 19), int(cx + 20)):
    if mask[17, x]:
        shade[17, x] = 0.25; shade[19, x] = 0.25
        shade[18, x] = 0.62 if (x // 2) % 2 == 0 else 0.45
# haste com nó
for y in range(30, 46):
    hw = 2.5 + (2.5 if 35 <= y <= 39 else 0) * math.sin((y - 35) / 4 * math.pi)
    for x in range(int(cx - hw), int(cx + hw) + 1):
        u = (x + 0.5 - cx) / max(1, hw)
        put(x, y, 0.5 - 0.4 * u * u - 0.2 * max(0, u) + (0.25 if 35 <= y <= 39 else 0))
# pé em degraus
for y in range(46, 58):
    k = (y - 46) / 11
    hw = 6 + 14 * k ** 0.7
    for x in range(int(cx - hw), int(cx + hw) + 1):
        u = (x + 0.5 - cx) / hw
        top = 0.25 if y in (46, 51) else 0.0
        put(x, y, 0.42 - 0.3 * u * u - 0.15 * max(0, u) + top - 0.15 * k)

for y in range(H):
    for x in range(W):
        if mask[y, x]:
            i = int(np.clip(shade[y, x], 0, 0.999) * 6) + 0
            img[y, x] = (*hexc(TONES[min(6, max(1, i))]), 255)
# gemas vermelhas na faixa (o engine fá-las brilhar)
for gx in (int(cx - 12), int(cx), int(cx + 12)):
    for dx, dy in ((0, 0), (1, 0), (0, 1), (1, 1), (0, -1), (1, -1)):
        img[18 + dy, gx + dx] = (*hexc("#c0182a" if dy >= 0 else "#ff6a6a"), 255)
    img[17, gx] = (*hexc("#ffd0c0"), 255)
# contorno de 1 píxel
a = img[..., 3] > 0
out = (~a) & (np.roll(a, 1, 0) | np.roll(a, -1, 0) | np.roll(a, 1, 1) | np.roll(a, -1, 1))
img[out] = (*hexc(TONES[0]), 255)
Image.fromarray(img, "RGBA").save(OUT)
print(OUT)
