"""Tira a espada dos quadros da protagonista (hero2 e hero2_espada) para as outras armas se desenharem por cima.

Cada quadro traz pts.grip = [x, y, ângulo°, frente] (unidades do mundo). A lâmina é uma faixa estreita que parte do punho
nesse ângulo: os píxeis da faixa saem; onde a faixa passa por cima do corpo (há corpo dos dois lados), o buraco é tapado
com a cor dos lados. Escreve <folha>_bare.png com a mesma disposição (a meta é a mesma).
"""
import json, math, sys
import numpy as np
from PIL import Image

ROOT = sys.argv[1] if len(sys.argv) > 1 else "godot"
meta = json.load(open(f"{ROOT}/data/sprites.json"))

def process(name):
    M = meta[name]; S = M["scale"]
    im = np.array(Image.open(f"{ROOT}/art/sprites/{name}.png").convert("RGBA")).astype(np.int32)
    out = im.copy()
    done = set(); angs = {}
    for f in M["frames"]:
        key = (f["x"], f["y"])
        if key in done:
            continue
        done.add(key)
        g = (f.get("pts") or {}).get("grip")
        if not g:
            continue
        x0, y0, w, h = f["x"], f["y"], f["w"], f["h"]
        gx = (g[0] - f["ox"]) * S; gy = (g[1] - f["oy"]) * S
        sub = im[y0:y0 + h, x0:x0 + w]
        # direção real da lâmina: o raio a partir do punho com mais píxeis de aço (claros e pouco saturados)
        def steel(p):
            if p[3] < 200: return False
            mx, mn = max(p[:3]), min(p[:3])
            return mx > 110 and (mx - mn) < 0.28 * mx
        best = (0, math.radians(g[2]))
        for deg in range(0, 360, 3):
            aa = math.radians(deg); c = 0
            for t in range(5, 70, 2):
                px = int(gx + math.cos(aa) * t); py = int(gy + math.sin(aa) * t)
                if 0 <= px < w and 0 <= py < h and steel(sub[py, px]): c += 1
            if c > best[0]: best = (c, aa)
        a = best[1]
        if best[0] >= 4:
            angs[key] = round(math.degrees(a), 1)
        d = np.array([math.cos(a), math.sin(a)]); n = np.array([-d[1], d[0]])
        # comprimento da lâmina: anda pela linha até haver 4 píxeis seguidos vazios
        L = 0; empty = 0; t = 3.0
        while t < 90:
            px = int(round(gx + d[0] * t)); py = int(round(gy + d[1] * t))
            if not (0 <= px < w and 0 <= py < h) or sub[py, px, 3] < 40:
                empty += 1
                if empty >= 4:
                    break
            else:
                empty = 0; L = t
            t += 1.0
        if L < 8 or best[0] < 4:
            continue
        hw = 5.0               # meia largura da lâmina com o contorno (em píxeis da folha)
        ys, xs = np.mgrid[0:h, 0:w]
        rx = xs + 0.5 - gx; ry = ys + 0.5 - gy
        along = rx * d[0] + ry * d[1]; perp = rx * n[0] + ry * n[1]
        band = (along > 4.0) & (along < L + 2.5) & (np.abs(perp) <= hw)
        hd = (f.get("pts") or {}).get("head")
        if hd:   # nunca mexe na cara: a lâmina que passa à frente da cabeça fica escondida pela arma nova
            hx = (hd[0] - f["ox"]) * S; hy = (hd[1] - f["oy"]) * S
            band &= ((xs + 0.5 - hx) ** 2 + (ys + 0.5 - hy) ** 2) > (11.0 * S / 3.1) ** 2
        res = out[y0:y0 + h, x0:x0 + w]
        for yy, xx in zip(*np.nonzero(band)):
            # lados da faixa à mesma altura da lâmina
            pa = along[yy, xx]; base = np.array([gx, gy]) + d * pa
            sides = {}
            for sg in (-1, 1):
                q = base + n * sg * (hw + 2.0)
                qx, qy = int(q[0]), int(q[1])
                if 0 <= qx < w and 0 <= qy < h and sub[qy, qx, 3] > 200:
                    sides[sg] = sub[qy, qx]
            if len(sides) == 2:
                # tapa com o lado mais perto (sem misturar cores: nada de borrões)
                res[yy, xx] = sides[-1 if perp[yy, xx] < 0 else 1]
                res[yy, xx, 3] = 255
            else:
                res[yy, xx] = (0, 0, 0, 0)
        # restos finos do contorno: píxeis soltos perto da linha com poucos vizinhos
        ext = (along > 2.0) & (along < L + 8) & (np.abs(perp) <= hw + 3)
        for _ in range(2):
            a_ = res[:, :, 3] > 40
            nb = np.zeros_like(a_, dtype=np.int32)
            for dy in (-1, 0, 1):
                for dx in (-1, 0, 1):
                    if dx or dy:
                        nb += np.roll(np.roll(a_, dy, 0), dx, 1)
            kill = ext & a_ & (nb <= 3)
            res[kill] = 0

    # ângulo real da lâmina por quadro (pts.wang, graus): é por aí que as outras armas se desenham
    for f in M["frames"]:
        k2 = (f["x"], f["y"])
        if k2 in angs and f.get("pts"):
            f["pts"]["wang"] = angs[k2]
    Image.fromarray(out.astype(np.uint8), "RGBA").save(f"{ROOT}/art/sprites/{name}_bare.png")

for nm in ("hero2", "hero2_espada"):
    process(nm)
    meta[nm + "_bare"] = meta[nm]
json.dump(meta, open(f"{ROOT}/data/sprites.json", "w"), separators=(",", ":"))
print("ok")
