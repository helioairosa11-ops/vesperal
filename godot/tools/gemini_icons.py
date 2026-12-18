"""Ícones do inventário a partir de uma folha 4x4 da Gemini com fundo magenta (tools/art_src/icons_gemini_*.png, na raiz).
Recorta cada casa, tira o magenta (e a franja), passa a pixel art (1 píxel de arte = 2 px do ícone de 128),
contorno escuro, e grava art/icons/<nome>.png (128x128, fundo transparente).
Uso (na pasta godot/): python3 tools/gemini_icons.py <folha.png> nome0 nome1 ... nome15   ("-" salta uma casa)"""
import sys
import numpy as np
from PIL import Image
src = Image.open(sys.argv[1]).convert("RGB")
names = sys.argv[2:]
cw, ch = src.width // 4, src.height // 4
for i, nm in enumerate(names):
    if nm == "-": continue
    cell = np.array(src.crop(((i % 4) * cw, (i // 4) * ch, (i % 4 + 1) * cw, (i // 4 + 1) * ch))).astype(int)
    r, g, b = cell[..., 0], cell[..., 1], cell[..., 2]
    bg = (r > 150) & (b > 150) & (g < 110)
    fringe = (r - g > 70) & (b - g > 70)
    a = np.where(bg | fringe, 0, 255).astype(np.uint8)
    # restos de magenta misturados nas bordas e no fumo: puxa para cinzento
    spill = (r - g > 35) & (b - g > 35) & (a > 0)
    gray = ((r + g + b) / 3 * 0.8).astype(int)
    cell[spill] = np.stack([gray[spill]] * 3, -1)
    # tirar linhas da grelha da folha (cinzento claro nas bordas)
    a[:6, :] = 0; a[-6:, :] = 0; a[:, :6] = 0; a[:, -6:] = 0
    rgba = np.dstack([cell.astype(np.uint8), a])
    im = Image.fromarray(rgba, "RGBA")
    bb = im.getbbox()
    im = im.crop(bb)
    s = 112.0 / max(im.size)
    im = im.resize((max(1, round(im.width * s)), max(1, round(im.height * s))), Image.LANCZOS)
    canvas = Image.new("RGBA", (128, 128), (0, 0, 0, 0))
    canvas.alpha_composite(im, ((128 - im.width) // 2, (128 - im.height) // 2))
    # pixel art: 64x64 com alfa binário e paleta curta, depois x2 sem suavizar
    small = canvas.resize((64, 64), Image.BOX)
    arr = np.array(small)
    al = arr[..., 3] > 100
    rgb = Image.fromarray(arr[..., :3]).quantize(colors=24, method=Image.Quantize.MEDIANCUT, dither=Image.Dither.NONE).convert("RGB")
    arr2 = np.dstack([np.array(rgb), np.where(al, 255, 0).astype(np.uint8)])
    # contorno de 1 píxel de arte
    edge = ~al & (np.roll(al, 1, 0) | np.roll(al, -1, 0) | np.roll(al, 1, 1) | np.roll(al, -1, 1))
    arr2[edge] = (14, 10, 12, 255)
    Image.fromarray(arr2, "RGBA").resize((128, 128), Image.NEAREST).save(f"art/icons/{nm}.png")
    print(nm)
