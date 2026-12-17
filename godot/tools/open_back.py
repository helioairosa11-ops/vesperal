"""Abre a parede do fundo de uma sala para o céu: tudo acima de 'keep' (fração da altura) fica transparente,
com uma transição suave. Uso: python3 tools/open_back.py <sala> <keep>"""
import sys
import numpy as np
from PIL import Image
room, keep = sys.argv[1], float(sys.argv[2])
im = np.array(Image.open(f"art/rooms/{room}_back.png").convert("RGBA")).astype(np.float32)
h = im.shape[0]
y0 = int(h * keep); band = int(h * 0.14)
ys = np.arange(h, dtype=np.float32)
a = np.clip((ys - (y0 - band)) / band, 0, 1) ** 2
im[:, :, 3] *= a[:, None]
Image.fromarray(im.astype(np.uint8)).save(f"art/rooms/{room}_back_open.png")
