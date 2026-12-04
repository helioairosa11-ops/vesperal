"""Passa para pixel art os ícones do inventário que ainda tinham o traço liso da arte antiga:
reduz a 32x32 (cor média, sem brilhos difusos), limita a paleta a 14 tons, junta contorno escuro de 1 píxel
e volta a 128x128 sem suavizar (cada píxel = 4x4). Uso: python3 tools/pixelize_icons.py <pasta> <nomes...>"""
import sys
import numpy as np
from PIL import Image
D = sys.argv[1]
for nm in sys.argv[2:]:
    im = Image.open(f"{D}/{nm}.png").convert("RGBA")
    a = np.array(im).astype(float)
    a[..., 3] = np.where(a[..., 3] > 150, 255, 0)              # tira o halo difuso
    rgb = a[..., :3] * (a[..., 3:] / 255)
    small = Image.fromarray(np.dstack([rgb, a[..., 3]]).astype(np.uint8), "RGBA").resize((32, 32), Image.BOX)
    s = np.array(small).astype(int)
    m = s[..., 3] > 110
    s[..., :3] = np.where(m[..., None], (s[..., :3] * 255 / np.maximum(s[..., 3:], 1)).clip(0, 255), 0)
    pal = Image.fromarray(s[..., :3].astype(np.uint8), "RGB").quantize(14, method=Image.MEDIANCUT).convert("RGB")
    out = np.zeros((32, 32, 4), np.uint8)
    out[..., :3] = np.array(pal); out[..., 3] = m * 255
    # contorno escuro (cor do objeto escurecida) à volta
    ring = (~m) & (np.roll(m, 1, 0) | np.roll(m, -1, 0) | np.roll(m, 1, 1) | np.roll(m, -1, 1))
    out[ring] = (22, 16, 18, 255)
    # luz de cima à esquerda: os píxeis da borda superior/esquerda clareiam um tom
    tl = m & ~(np.roll(m, 1, 0) & np.roll(m, 1, 1))
    out[tl, :3] = np.clip(out[tl, :3].astype(int) + 28, 0, 255)
    Image.fromarray(out, "RGBA").resize((128, 128), Image.NEAREST).save(f"{D}/{nm}.png")
    print(nm)
