"""Tira o fundo verde de uma folha do Gemini e parte-a em linhas (uma tira PNG por linha).
Uso: python3 tools/key_sheet.py folha.png saida_prefixo nlinhas"""
import sys
import numpy as np
from PIL import Image
from scipy import ndimage as ndi

src, pre, nr = sys.argv[1], sys.argv[2], int(sys.argv[3])
a = np.array(Image.open(src).convert('RGBA')).astype(int)
r, g, b = a[..., 0], a[..., 1], a[..., 2]
green = (g > 90) & (g > r * 1.35) & (g > b * 1.35)
# meio-verde nas bordas: tira o verde (despill) e baixa a opacidade
edge = (~green) & (g > np.maximum(r, b) + 10)
a[..., 3] = np.where(green, 0, 255)
a[..., 1] = np.where(edge, np.maximum(r, b), g)
# limpa salpicos soltos
on = a[..., 3] > 0
lab, n = ndi.label(on, structure=np.ones((3, 3)))
if n:
    sz = ndi.sum(np.ones(on.shape), lab, range(1, n + 1))
    for i, s in enumerate(sz, 1):
        if s < 30:
            a[lab == i, 3] = 0
a = a.astype(np.uint8)
row = (a[..., 3] > 0).sum(1).astype(float)
H = a.shape[0]
cuts = [0]
for j in range(1, nr):
    c = j * H / nr; w = int(H / nr * 0.35)
    lo, hi = int(c - w), int(c + w)
    cuts.append(lo + int(np.argmin(row[lo:hi])))
cuts.append(H)
for i in range(nr):
    Image.fromarray(a[cuts[i]:cuts[i + 1]]).save(f'{pre}_r{i}.png')
print(cuts)
