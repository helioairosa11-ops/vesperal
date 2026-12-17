"""Passa uma pintura a pixel art: reduz para a grelha de píxeis do jogo, limita a paleta (sem pontilhado),
reforça um pouco o contraste e volta a ampliar sem suavizar.
Uso: python3 tools/pixelize.py <entrada> <saída> [--px 2.5] [--colors 48] [--w 1600]"""
import argparse
from PIL import Image, ImageEnhance, ImageFilter
ap = argparse.ArgumentParser()
ap.add_argument("src"); ap.add_argument("dst")
ap.add_argument("--px", type=float, default=2.5)      # tamanho de cada píxel na imagem final
ap.add_argument("--colors", type=int, default=48)
ap.add_argument("--w", type=int, default=1600)
a = ap.parse_args()
im = Image.open(a.src).convert("RGB")
h = round(im.height * a.w / im.width)
im = im.resize((a.w, h), Image.LANCZOS)
sw, sh = round(a.w / a.px), round(h / a.px)
small = im.filter(ImageFilter.SMOOTH_MORE).resize((sw, sh), Image.BOX)
small = ImageEnhance.Contrast(small).enhance(1.06)
small = ImageEnhance.Sharpness(small).enhance(1.4)
q = small.quantize(colors=a.colors, method=Image.Quantize.MEDIANCUT, dither=Image.Dither.NONE).convert("RGB")
q.resize((a.w, h), Image.NEAREST).save(a.dst, quality=95)
print(a.dst, (sw, sh))
