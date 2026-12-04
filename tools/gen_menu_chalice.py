"""Cálice gótico em ouro velho, pixel art (para a chama do menu): taça canelada (gomos verticais com brilho metálico),
coroa de espinhos na borda, asas em voluta dos dois lados, medalhão com gema vermelha ao centro, nó com anel na haste
e pé largo com friso gravado. Luz quente de cima (da chama) e contorno escuro.
Feito por código, sem IA. Escreve godot/art/ui/chalice.png (96x88)."""
import math, sys
import numpy as np
from PIL import Image

OUT = sys.argv[1] if len(sys.argv) > 1 else "godot/art/ui/chalice.png"
W, H = 96, 88
cx = W / 2
GOLD = ["#140a04", "#341c0a", "#5e3612", "#94601e", "#c88e34", "#ecbe5c", "#fff0b4"]
def hexc(s): return np.array([int(s[i:i + 2], 16) for i in (1, 3, 5)], np.uint8)
shade = np.full((H, W), -1.0)

def put(x, y, v):
    x = int(x); y = int(y)
    if 0 <= x < W and 0 <= y < H:
        shade[y, x] = max(shade[y, x], v)

RIM = 14
# taça canelada
for y in range(RIM, 44):
    k = (y - RIM) / 30.0
    hw = 31 * (1 - k ** 2.1) + 5 * k
    for x in range(int(cx - hw), int(cx + hw) + 1):
        u = (x + 0.5 - cx) / max(1, hw)
        ang = math.asin(max(-1, min(1, u)))
        rib = math.cos(ang * 9) * 0.5 + 0.5                       # gomos
        light = 0.5 + 0.3 * (1 - k) - 0.35 * u * u - 0.18 * u + 0.22 * (rib - 0.5)
        if abs(u) < 0.2 and k < 0.5: light += 0.12                  # reflexo da chama ao centro
        put(x, y, light)
# borda: lábio grosso com brilho
for x in range(int(cx - 33), int(cx + 34)):
    u = (x + 0.5 - cx) / 33
    if abs(u) <= 1:
        put(x, RIM - 1, 0.9 - 0.25 * u * u); put(x, RIM, 0.98 - 0.3 * u * u); put(x, RIM + 1, 0.55 - 0.2 * u * u); put(x, RIM + 2, 0.4)
# coroa de espinhos
for i in range(13):
    sx = cx - 30 + i * 5
    hgt = [6, 3, 8, 3, 6, 3, 9, 3, 6, 3, 8, 3, 6][i]
    for j in range(hgt):
        put(sx, RIM - 2 - j, 0.85 - j * 0.07)
        if j < hgt // 2: put(sx + 1, RIM - 2 - j, 0.55 - j * 0.05)
# friso com bolinhas a meio da taça
for x in range(int(cx - 24), int(cx + 25)):
    y = 26
    if shade[y, x] >= 0:
        shade[y, x] = 0.22; shade[y + 3, x] = 0.22
        shade[y + 1, x] = 0.7 if (x // 3) % 2 == 0 else 0.48; shade[y + 2, x] = 0.6 if (x // 3) % 2 == 0 else 0.4
# asas em voluta (pegas)
for s in (-1, 1):
    for i in range(70):
        tt = i / 69
        r = 9 * (1 - tt * 0.75)
        a = tt * 4.2
        x = cx + s * (31 + 6 - math.cos(a) * r * 0.9 + tt * 4)
        y = RIM + 6 + math.sin(a) * r + tt * 12
        for d in (0, 1, 2):
            put(x + s * d, y, 0.78 - 0.35 * tt + (0.15 if d == 0 else 0) - 0.12 * d)
            put(x, y + 1, 0.35)
# haste com nó e anéis
for y in range(44, 66):
    nk = math.exp(-((y - 54) / 3.2) ** 2)
    hw = 4 + 6 * nk + (2 if y in (47, 61) else 0)
    for x in range(int(cx - hw), int(cx + hw) + 1):
        u = (x + 0.5 - cx) / max(1, hw)
        put(x, y, 0.45 - 0.3 * u * u - 0.15 * u + 0.3 * nk + (0.2 if y in (47, 61) else 0))
# pé largo em dois degraus com friso
for y in range(66, 84):
    k = (y - 66) / 17
    hw = 8 + 24 * k ** 0.6
    for x in range(int(cx - hw), int(cx + hw) + 1):
        u = (x + 0.5 - cx) / hw
        v = 0.48 - 0.32 * u * u - 0.12 * u - 0.12 * k
        if y in (66, 75): v += 0.3
        if y == 79 and (x // 2) % 2 == 0: v += 0.2
        put(x, y, v)
for x in range(int(cx - 33), int(cx + 34)):
    put(x, 84, 0.3); put(x, 85, 0.18)

img = np.zeros((H, W, 4), np.uint8)
m = shade >= 0
idx = np.clip((shade * 7).astype(int), 1, 6)
for i in range(7):
    img[m & (idx == i)] = (*hexc(GOLD[i]), 255)
# medalhão com gema ao centro da taça
gy = 34
for dy in range(-5, 6):
    for dx in range(-5, 6):
        r = math.hypot(dx, dy)
        if r <= 5.2:
            img[gy + dy, int(cx) + dx] = (*hexc(GOLD[5] if r > 4 else GOLD[2]), 255)
for dy in range(-3, 4):
    for dx in range(-3, 4):
        r = math.hypot(dx, dy)
        if r <= 3.3:
            c = "#ffb0a0" if (dx, dy) in ((-1, -2), (-2, -1)) else ("#e01c30" if r < 2.2 else "#8a0a1c")
            img[gy + dy, int(cx) + dx] = (*hexc(c), 255)
# gemas pequenas no friso
for gx in (-18, -9, 9, 18):
    img[27:29, int(cx) + gx:int(cx) + gx + 2] = (*hexc("#c0182a"), 255); img[27, int(cx) + gx] = (*hexc("#ff8a8a"), 255)
# contorno
a = img[..., 3] > 0
out = (~a) & (np.roll(a, 1, 0) | np.roll(a, -1, 0) | np.roll(a, 1, 1) | np.roll(a, -1, 1))
img[out] = (*hexc(GOLD[0]), 255)
Image.fromarray(img, "RGBA").save(OUT)
print(OUT, "gema", int(cx), gy, "borda", RIM)
