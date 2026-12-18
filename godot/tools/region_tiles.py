"""Blocos do mapa com material próprio por bioma (pedido do Hélio: "cada área tem de ser diferente").
Pinta de novo art/rooms/<sala>_tiles.png a partir da folha de materiais gerada na Gemini
(tools/art_src/biome_blocks_gemini.png, na raiz do repositório): 9 painéis, um por região.
- corpo dos blocos: textura do painel em espelho (sem costuras), alinhada ao mundo, à escala da pixel art do jogo;
- superfície (blocos com ar por cima): a faixa de topo do painel (relva, velas, ossos, cornijas...);
- lados e tetos expostos: sombra e contorno escuro; paredes rachadas (C) com fendas; paredes falsas (F) iguais às outras.
- brilho igualado ao dos tiles antigos de cada sala (a luz do jogo continua a mandar).
Uso (na pasta godot/): python3 tools/region_tiles.py [sala ...]   — sem argumentos, todas as salas.
Os tiles antigos ficam no histórico do git."""
import json, sys, os
import numpy as np
from PIL import Image

SRC = os.path.join(os.path.dirname(__file__), "..", "..", "tools", "art_src", "biome_blocks_gemini.png")
TS = 50                      # píxeis por tile nas imagens das salas
SCALE = 0.62                 # painel da Gemini -> escala da pixel art do jogo
PIX = 2.5                    # tamanho do píxel de arte nos tiles (0/1 = sem pixelizar)
X = [(13, 330), (353, 670), (693, 1010)]
Y = [(30, 330), (368, 670), (700, 1010)]
# região -> (painel, fração da faixa de topo)
REG = {"r1": (0, 0.20), "sanct": (1, 0.27), "r2": (2, 0.10), "r3": (3, 0.16), "r4": (4, 0.30),
       "r5": (5, 0.20), "r6": (6, 0.13), "r7": (7, 0.11), "crypt": (8, 0.22)}
SOLID = set("#CFX")

_cache = {}
def seamless(a, horiz, vert, m=0.18):
    h, w = a.shape[:2]
    wx = np.ones(w, np.float32); wy = np.ones(h, np.float32)
    if horiz:
        d = np.minimum(np.arange(w), w - 1 - np.arange(w)) / (w * m)
        wx = np.clip(d, 0, 1)
    if vert:
        d = np.minimum(np.arange(h), h - 1 - np.arange(h)) / (h * m)
        wy = np.clip(d, 0, 1)
    wgt = (wy[:, None] * wx[None, :])[..., None]
    b = np.roll(a, (h // 2 if vert else 0, w // 2 if horiz else 0), (0, 1))
    return a * wgt + b * (1 - wgt)

def panel(reg):
    if reg in _cache: return _cache[reg]
    i, topf = REG.get(reg, REG["r1"])
    im = Image.open(SRC).convert("RGB")
    p = im.crop((X[i % 3][0], Y[i // 3][0], X[i % 3][1], Y[i // 3][1]))
    p = p.resize((round(p.width * SCALE), round(p.height * SCALE)), Image.BOX)
    a = np.array(p).astype(np.float32)
    th = int(a.shape[0] * topf)
    top = a[:th]
    body = a[th:]
    # repetição sem costuras: perto das bordas mistura-se com uma cópia deslocada meia volta
    body = seamless(body, True, True)
    top = seamless(top, True, False)
    _cache[reg] = (top, body)
    return _cache[reg]

def tiled(tex, w, h, ox=0, oy=0):
    th, tw = tex.shape[:2]
    ys = (np.arange(h) + oy) % th
    xs = (np.arange(w) + ox) % tw
    return tex[ys][:, xs]

def lum(a): return (a[..., 0] * 0.3 + a[..., 1] * 0.59 + a[..., 2] * 0.11)

def render(room_id, rd):
    reg = rd.get("region", "r1")
    grid = rd["map"]
    H, Wt = len(grid), len(grid[0])
    W, Hp = Wt * TS, H * TS
    top, body = panel(reg)
    gx = int(rd.get("x", 0)) * 1000; gy = int(rd.get("y", 0)) * 1000   # alinhado ao mundo (salas vizinhas continuam)
    rgb = tiled(body, W, Hp, gx, gy).copy()
    mask = np.zeros((Hp, W), bool)
    def solid(tx, ty):
        if ty < 0 or ty >= H or tx < 0 or tx >= Wt: return True
        return grid[ty][tx] in SOLID
    for ty in range(H):
        for tx in range(Wt):
            if grid[ty][tx] in SOLID:
                mask[ty * TS:(ty + 1) * TS, tx * TS:(tx + 1) * TS] = True
    tband = tiled(top, W, top.shape[0], gx, 0)
    shade = np.ones((Hp, W), np.float32)
    outline = np.zeros((Hp, W), bool)
    for ty in range(H):
        for tx in range(Wt):
            if grid[ty][tx] not in SOLID: continue
            x0, y0 = tx * TS, ty * TS
            if not solid(tx, ty - 1):                          # superfície
                hh = min(tband.shape[0], TS * 2)
                for k in range(hh):
                    yy = y0 + k
                    if yy < Hp and mask[yy, x0]:
                        rgb[yy, x0:x0 + TS] = tband[k, x0:x0 + TS]
                outline[y0:y0 + 2, x0:x0 + TS] = True
            if not solid(tx, ty + 1):                          # teto exposto
                for k in range(14):
                    shade[y0 + TS - 1 - k, x0:x0 + TS] *= 0.45 + 0.55 * k / 14
                outline[y0 + TS - 2:y0 + TS, x0:x0 + TS] = True
            for side, dx in ((0, -1), (1, 1)):                 # lados expostos
                if not solid(tx + dx, ty):
                    for k in range(10):
                        xx = x0 + (k if side == 0 else TS - 1 - k)
                        shade[y0:y0 + TS, xx] *= 0.55 + 0.45 * k / 10
                    xs = slice(x0, x0 + 2) if side == 0 else slice(x0 + TS - 2, x0 + TS)
                    outline[y0:y0 + TS, xs] = True
            if grid[ty][tx] == "C":                            # parede rachada: fendas
                rng = np.random.default_rng(tx * 31 + ty)
                for _ in range(3):
                    cx, cy = x0 + rng.integers(8, TS - 8), y0 + 2
                    for s in range(TS - 4):
                        cx = int(np.clip(cx + rng.integers(-1, 2), x0 + 2, x0 + TS - 3))
                        rgb[cy + s, cx:cx + 2] *= 0.25
    # oclusão: blocos fundos (longe do ar) um pouco mais escuros, para ler volume
    rgb *= shade[..., None]
    rgb[outline] *= 0.35
    return rgb, mask

def main():
    rooms = json.load(open("data/rooms.json"))
    names = sys.argv[1:] or list(rooms)
    for rid in names:
        path = f"art/rooms/{rid}_tiles.png"
        if not os.path.exists(path): continue
        old = np.array(Image.open(path).convert("RGBA")).astype(np.float32)
        rgb, mask = render(rid, rooms[rid])
        if rgb.shape[:2] != old.shape[:2]:
            # algumas salas grandes guardam os tiles a outra escala: pinta a 50 px e ajusta ao tamanho antigo
            sz = (old.shape[1], old.shape[0])
            rgb = np.array(Image.fromarray(np.clip(rgb, 0, 255).astype(np.uint8)).resize(sz, Image.NEAREST)).astype(np.float32)
            mask = np.array(Image.fromarray(mask.astype(np.uint8) * 255).resize(sz, Image.NEAREST)) > 127
        # brilho igual ao dos tiles antigos desta sala
        om = (old[..., 3] > 200) & mask
        if om.sum() > 100:
            k = lum(old[om][:, :3]).mean() / max(1.0, lum(rgb[om]).mean())
            rgb *= np.clip(k * 1.2, 0.55, 1.7)   # um pouco mais claro que antes, para o material se ler na penumbra
        out = np.zeros_like(old)
        out[..., :3] = np.clip(rgb, 0, 255)
        out[..., 3] = np.where(mask, 255, 0)
        # mantém o que não é bloco (decorações pintadas fora dos blocos: relva, gelo, neve por cima)
        keep = ~mask & (old[..., 3] > 0)
        near = np.zeros_like(mask)
        for k in range(1, 6):
            near[:-k] |= mask[k:]          # 5 px logo acima de um bloco: era o rebordo antigo, sai
        green = (old[..., 1] > old[..., 0] + 12) & (old[..., 1] > old[..., 2] + 8)   # erva fica (tufos dos Jardins)
        keep &= ~(near & ~green)
        out[keep] = old[keep]
        img = Image.fromarray(out.astype(np.uint8), "RGBA")
        # um pouco mais pixel art (pedido do Hélio: "só um pouco"): 1 píxel de arte = PIX píxeis da imagem,
        # a mesma grelha da protagonista (2,5 px da imagem = 1 unidade de jogo), com menos cores
        if PIX > 1.0:
            small = (max(1, round(img.width / PIX)), max(1, round(img.height / PIX)))
            img = img.resize(small, Image.BOX).resize(img.size, Image.NEAREST)
        q = img.convert("RGB").quantize(colors=48, method=Image.Quantize.MEDIANCUT, dither=Image.Dither.NONE).convert("RGB")
        al = img.split()[3].point(lambda v: 255 if v > 127 else 0)
        img = Image.merge("RGBA", (*q.split(), al))
        img.save(path)
        print(rid, rooms[rid].get("region"))

if __name__ == "__main__":
    main()
