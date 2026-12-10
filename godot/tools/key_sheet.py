"""Tira o fundo verde de uma folha do Gemini e parte-a em linhas (uma tira PNG por linha).
Uso: python3 tools/key_sheet.py folha.png saida_prefixo nlinhas"""
import sys
import numpy as np
from PIL import Image
from scipy import ndimage as ndi

src, pre, nr = sys.argv[1], sys.argv[2], int(sys.argv[3])
a = np.array(Image.open(src).convert('RGBA')).astype(float)
rgb = a[..., :3]
# cor do fundo: mediana dos cantos
H0, W0 = rgb.shape[:2]
cn = np.concatenate([rgb[:8, :8].reshape(-1, 3), rgb[:8, -8:].reshape(-1, 3), rgb[-8:, :8].reshape(-1, 3), rgb[-8:, -8:].reshape(-1, 3)])
B = np.median(cn, 0)
# quanto "verde a mais" tem o píxel: o fundo tem o máximo; fogo, fumo e brilhos ficam meio transparentes
d = rgb[..., 1] - np.maximum(rgb[..., 0], rgb[..., 2])
dB = B[1] - max(B[0], B[2])
al = np.clip(1.0 - (d - 8.0) / (dB * 0.55), 0.0, 1.0) ** 1.4
al[d <= 8] = 1.0
# tira a mistura com o fundo: F = (P - (1-a) B) / a
F = (rgb - (1.0 - al[..., None]) * B) / np.maximum(al[..., None], 1e-3)
F = np.clip(F, 0, 255)
# o verde que sobra (bordas) passa a cinzento
g = F[..., 1]; m = np.maximum(F[..., 0], F[..., 2])
F[..., 1] = np.where(g > m, m + (g - m) * 0.15, g)
# bordas meio transparentes (fogo, brilho): ficam da cor quente do centro, sem tom verde
semi = al < 0.95
F[..., 1] = np.where(semi, np.minimum(F[..., 1], np.maximum(F[..., 0] * 0.72, (F[..., 0] + F[..., 2]) * 0.5)), F[..., 1])
# e sem tom magenta (o verde tirado a mais nos cinzentos do fumo)
F[..., 1] = np.where(semi, np.maximum(F[..., 1], np.minimum(F[..., 0], F[..., 2]) * 0.97), F[..., 1])
a = np.dstack([F, al * 255.0])
a[al < 0.04, 3] = 0
# limpa salpicos soltos
on = a[..., 3] > 40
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
