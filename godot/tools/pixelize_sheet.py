"""Passa uma folha de sprites "pintada" (aspeto 2D liso/IA) para pixel art à grelha do jogo:
cada frame é reduzido para 1 píxel = 1 unidade de jogo (o 'scale' do sprites.json), com paleta limitada
e alfa binário, e volta a ser ampliado sem suavizar. Mantém posições e tamanhos dos frames.
Uso: python3 tools/pixelize_sheet.py en_b_coveiro [--unit 1.0] [--colors 28]"""
import argparse, json
from PIL import Image
import numpy as np
ap = argparse.ArgumentParser(); ap.add_argument("name"); ap.add_argument("--unit", type=float, default=1.0); ap.add_argument("--colors", type=int, default=28)
a = ap.parse_args()
meta = json.load(open("data/sprites.json"))[a.name]
sheet = Image.open(f"art/sprites/{a.name}.png").convert("RGBA")
k = meta["scale"] * a.unit          # texels da folha por píxel de arte
out = sheet.copy()
# paleta comum a toda a folha (para os frames não mudarem de cor entre si)
opaque = np.array(sheet)[..., 3] > 128
samp = Image.fromarray(np.array(sheet)[..., :3][opaque].reshape(1, -1, 3).astype(np.uint8))
pal = samp.quantize(colors=a.colors, method=Image.Quantize.MEDIANCUT)
done = set()
for f in meta["frames"]:
    key = (f["x"], f["y"], f["w"], f["h"])
    if key in done: continue
    done.add(key)
    fr = sheet.crop((f["x"], f["y"], f["x"] + f["w"], f["y"] + f["h"]))
    sw, sh = max(1, round(f["w"] / k)), max(1, round(f["h"] / k))
    small = fr.resize((sw, sh), Image.BOX)
    arr = np.array(small)
    al = arr[..., 3] > 110
    # alfa em 3 níveis: opaco, meio (fantasmas, vidro) e vazio — sem as bordas esbatidas de pintura
    a3 = np.where(arr[..., 3] > 200, 255, np.where(al, 150, 0)).astype(np.uint8)
    rgb = Image.fromarray(arr[..., :3]).quantize(palette=pal, dither=Image.Dither.NONE).convert("RGB")
    arr2 = np.dstack([np.array(rgb), a3])
    # contorno escuro de 1 píxel de arte onde o sprite encontra o vazio (leitura clara como em pixel art)
    edge = al & ~(np.roll(al, 1, 0) & np.roll(al, -1, 0) & np.roll(al, 1, 1) & np.roll(al, -1, 1))
    arr2[edge, :3] = (arr2[edge, :3] * 0.55).astype(np.uint8)
    big = Image.fromarray(arr2, "RGBA").resize((f["w"], f["h"]), Image.NEAREST)
    out.paste(Image.new("RGBA", (f["w"], f["h"]), (0, 0, 0, 0)), (f["x"], f["y"]))
    out.paste(big, (f["x"], f["y"]))
out.save(f"art/sprites/{a.name}.png")
print(a.name, "k=%.2f" % k, len(done), "frames")
