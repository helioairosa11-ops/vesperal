"""Pontas das chamas de cada quadro dos chefes com fogo (pts "fl" em data/sprites.json, unidades do mundo relativas à âncora).
O jogo solta faúlhas a partir delas e o shader faz as chamas tremer."""
import json, sys
import numpy as np
from PIL import Image

ROOT = sys.argv[1] if len(sys.argv) > 1 else "godot"
SHEETS = ["en_b_aldric", "en_b_seraphine", "en_b_automato", "en_b_coveiro_p2", "en_b_hilde", "en_b_vael"]
meta = json.load(open(f"{ROOT}/data/sprites.json"))

def flame(a):
    r, g, b, al = a[..., 0], a[..., 1], a[..., 2], a[..., 3]
    mx = a[..., :3].max(-1); mn = a[..., :3].min(-1); sat = (mx - mn) / np.maximum(mx, 1e-3)
    return (al > 0.5) & (sat > 0.3) & (r > 0.6) & (b < g) & (r - b > 0.2)

for nm in SHEETS:
    M = meta[nm]; S = M["scale"]
    im = np.array(Image.open(f"{ROOT}/art/sprites/{nm}.png").convert("RGBA")).astype(float) / 255
    tot = 0
    for f in M["frames"]:
        sub = im[f["y"]:f["y"] + f["h"], f["x"]:f["x"] + f["w"]]
        m = flame(sub)
        tip = m & ~np.roll(m, 1, 0)          # píxel de chama sem chama por cima: ponta
        ys, xs = np.nonzero(tip)
        pts = []
        if len(xs):
            rng = np.random.default_rng(f["x"] * 7 + f["y"])
            idx = rng.permutation(len(xs))[:14]
            pts = [[round(xs[i] / S + f["ox"], 1), round(ys[i] / S + f["oy"], 1)] for i in idx]
        f.setdefault("pts", {})
        if f["pts"] is None: f["pts"] = {}
        f["pts"]["fl"] = pts; tot += len(pts)
    print(nm, tot)
json.dump(meta, open(f"{ROOT}/data/sprites.json", "w"), separators=(",", ":"))
