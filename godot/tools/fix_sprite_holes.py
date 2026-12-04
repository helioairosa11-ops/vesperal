"""Tapa os buracos da arte dos sprites (furos transparentes dentro do corpo, restos do recorte do fundo)
e apaga os píxeis soltos à volta. Os furos pequenos levam a cor do píxel opaco mais próximo.
Uso: python3 tools/fix_sprite_holes.py en_b_caedmon [outra_folha ...]   (corre na pasta godot/)"""
import json, sys
import numpy as np
from PIL import Image
from scipy import ndimage as nd

HOLE_MAX = 60    # furos até este tamanho (px da folha) são tapados; maiores são vãos de verdade (entre braço e corpo)
SPECK_MAX = 8    # ilhas opacas até este tamanho são lixo

data = json.load(open("data/sprites.json"))
for name in sys.argv[1:]:
    path = f"art/sprites/{name}.png"
    a = np.array(Image.open(path).convert("RGBA"))
    filled = specks = 0
    for r in data[name]["frames"]:
        if not r or r.get("w") is None:
            continue
        y0, x0 = r["y"], r["x"]
        reg = a[y0:y0 + r["h"], x0:x0 + r["w"]]
        op = reg[..., 3] > 128
        # 1) píxeis soltos
        lab, n = nd.label(op, structure=np.ones((3, 3)))
        if n:
            sz = nd.sum(op, lab, range(1, n + 1))
            kill = np.isin(lab, np.where(np.array(sz) <= SPECK_MAX)[0] + 1)
            reg[kill] = 0; op &= ~kill; specks += int(kill.sum())
        # 2) furos fechados e pequenos
        holes = nd.binary_fill_holes(op) & ~op
        lab, n = nd.label(holes)
        if n:
            sz = nd.sum(holes, lab, range(1, n + 1))
            fill = np.isin(lab, np.where(np.array(sz) <= HOLE_MAX)[0] + 1)
            _, (iy, ix) = nd.distance_transform_edt(~op, return_indices=True)
            reg[fill, :3] = reg[iy[fill], ix[fill], :3]
            reg[fill, 3] = 255
            filled += int(fill.sum())
        # 3) frestas pequenas abertas para fora (rachas no contorno da armadura/capa)
        closed = nd.binary_closing(op, structure=np.ones((3, 3)), iterations=2)
        add = closed & ~op
        lab, n = nd.label(add)
        if n:
            sz = nd.sum(add, lab, range(1, n + 1))
            fill = np.isin(lab, np.where(np.array(sz) <= 25)[0] + 1)
            _, (iy, ix) = nd.distance_transform_edt(~op, return_indices=True)
            reg[fill, :3] = reg[iy[fill], ix[fill], :3]; reg[fill, 3] = 255
            filled += int(fill.sum()); op |= fill
        # semi-transparência dentro do corpo vira opaca (sem "véu" na textura)
        reg[(reg[..., 3] > 128), 3] = 255
    Image.fromarray(a, "RGBA").save(path)
    print(name, "furos tapados:", filled, "px soltos removidos:", specks)
