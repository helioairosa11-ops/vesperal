"""Chama do menu em pixel art, animada (12 quadros que repetem sem costura), com 4 cores:
âmbar (antes de acabar o jogo), vermelha (fim "A Nova Chama"), azul (fim "O Cálice de Cinza") e branca-dourada (fim "Aurora").
Feita por código (ruído que sobe dentro de uma silhueta de gota), sem IA. Escreve godot/art/ui/flame.png (linhas = cores)."""
import math, sys
import numpy as np
from PIL import Image

OUT = sys.argv[1] if len(sys.argv) > 1 else "godot/art/ui/flame.png"
FW, FH, N = 44, 64, 12
BASE = 58            # pé da chama
P = 64               # período vertical do ruído (= repetição da animação)
BAYER = np.array([[0, 8, 2, 10], [12, 4, 14, 6], [3, 11, 1, 9], [15, 7, 13, 5]]) / 16.0

def vnoise_wrap(h, w, sx, sy, seed):
    r = np.random.default_rng(seed)
    gx = w // sx + 2; gy = h // sy
    g = r.random((gy, gx))
    def at(yy, xx): return g[yy % gy, xx % gx]
    ys = np.arange(h) / sy; xs = np.arange(w) / sx
    y0 = np.floor(ys).astype(int); x0 = np.floor(xs).astype(int); fy = ys - y0; fx = xs - x0
    fy = fy * fy * (3 - 2 * fy); fx = fx * fx * (3 - 2 * fx)
    Y0, X0 = np.meshgrid(y0, x0, indexing="ij"); FY, FX = np.meshgrid(fy, fx, indexing="ij")
    a = at(Y0, X0); b = at(Y0, X0 + 1); c = at(Y0 + 1, X0); d = at(Y0 + 1, X0 + 1)
    return (a * (1 - FX) + b * FX) * (1 - FY) + (c * (1 - FX) + d * FX) * FY

# campo de ruído alto (2 períodos) que se desloca para cima: o quadro f lê-o com deslocamento P*f/N
NOISE = (vnoise_wrap(P * 2, FW, 8, 8, 3) * 0.6 + vnoise_wrap(P * 2, FW, 4, 4, 9) * 0.3 + vnoise_wrap(P * 2, FW, 2, 2, 17) * 0.1)

PAL = {
    "amber": ["#fffbe8", "#ffe08a", "#ffb03c", "#f0701e", "#b8381a", "#5a1810"],
    "red":   ["#fff2ee", "#ffb0a0", "#ff5a40", "#e0201e", "#8a0c18", "#3e0610"],
    "blue":  ["#f4fcff", "#b0ecff", "#58c0ff", "#2a78f0", "#1a3aa8", "#0c1648"],
    "dawn":  ["#ffffff", "#fff6d8", "#ffe6a0", "#ffc870", "#d8904a", "#6a4024"],
}
def hexc(s): return [int(s[i:i + 2], 16) for i in (1, 3, 5)]

def frame(f, pal):
    th = f / N * math.tau
    img = np.zeros((FH, FW, 4), np.uint8)
    off = int(round(P * f / N))
    cx = FW / 2
    rng = np.random.default_rng(100 + f)
    for y in range(FH):
        hgt = (BASE - y) / 50.0                      # 0 no pé, 1 na ponta
        if hgt < -0.06 or hgt > 1.15:
            continue
        sway = math.sin(th + y * 0.18) * 2.2 * max(0, hgt) ** 1.3 + math.sin(th * 2 + y * 0.31) * 0.8 * max(0, hgt)
        # largura da gota: redonda em baixo, afunila em língua
        half = 10.5 * (max(0.0, 1 - max(0, hgt) ** 1.1)) ** 0.85 * math.sqrt(max(0.0, 1 - (max(0, -hgt) / 0.07) ** 2))
        for x in range(FW):
            u = (x + 0.5 - cx - sway) / max(0.5, half)
            env = 1 - u * u
            if env <= -0.6:
                continue
            nz = NOISE[(y + off) % (P * 2), x]
            heat = env * (1.0 - 0.7 * max(0, hgt)) - (nz - 0.5) * (0.95 + 0.7 * max(0, hgt))
            heat += 0.25 * max(0, 0.25 - abs(hgt - 0.05)) * 4 * (1 - abs(u))        # brasa na base
            levels = [0.9, 0.7, 0.5, 0.33, 0.18, 0.08]
            idx = next((i for i, lv in enumerate(levels) if heat > lv), None)
            if idx is None:
                continue
            if idx == 5 and BAYER[y % 4, x % 4] > 0.5:          # orla de fumo pontilhada
                continue
            img[y, x] = (*hexc(pal[idx]), 255 if idx < 5 else 200)
    # contorno: o píxel da orla ganha o tom mais escuro (dá forma e textura)
    a = img[..., 3] > 0
    edge = a & ~(np.roll(a, 1, 0) & np.roll(a, -1, 0) & np.roll(a, 1, 1) & np.roll(a, -1, 1))
    dark = np.array(hexc(pal[4]))
    for yy, xx in zip(*np.nonzero(edge)):
        if tuple(img[yy, xx, :3]) in (tuple(hexc(pal[0])), tuple(hexc(pal[1]))):
            img[yy, xx, :3] = hexc(pal[3])
        elif tuple(img[yy, xx, :3]) != tuple(hexc(pal[5])):
            img[yy, xx, :3] = dark
    # brasas na base
    for k in range(9):
        bx = int(cx - 8 + k * 2 + (1 if (k + f) % 3 == 0 else 0)); by = BASE + 1 + (k % 2)
        if 0 <= by < FH:
            img[by, bx] = (*hexc(pal[2 if (k + f // 2) % 3 else 1]), 255); img[by, bx + 1] = (*hexc(pal[4]), 255)
    # faúlhas que sobem e repetem com o ciclo
    for k in range(5):
        ph = (f / N + k / 5) % 1.0
        sx = int(cx + math.sin(k * 2.3 + ph * 6) * (4 + k) )
        sy = int(BASE - 40 - ph * 22)
        if 0 <= sy < FH and 0 <= sx < FW and ph < 0.85:
            img[sy, sx] = (*hexc(pal[1 if ph < 0.4 else 2]), 255)
    return img

rows = list(PAL)
sheet = np.zeros((FH * len(rows), FW * N, 4), np.uint8)
for r, nm in enumerate(rows):
    for f in range(N):
        sheet[r * FH:(r + 1) * FH, f * FW:(f + 1) * FW] = frame(f, PAL[nm])
Image.fromarray(sheet, "RGBA").save(OUT)
print(OUT, rows, FW, FH, N)
