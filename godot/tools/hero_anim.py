"""Troca uma animação da protagonista (hero2 ou hero2_espada) por quadros novos de uma tira do Gemini (fundo já tirado).
Calcula os pontos de cada quadro: cabeça, brasa do peito, punho da espada (grip) e ângulo da lâmina (wang).
Uso: python3 tools/hero_anim.py <chave> <animação> <tira.png> <nquadros> --pick 2,3,4 [--fps 14] [--loop 0|1]
     [--h ALTURA_DE_PE_NA_TIRA] [--air]   (--air: cada quadro assenta pelo próprio fundo, sem subir/descer na tira)
Depois: python3 ../tools/make_bare_hero.py . (refaz as folhas sem espada para as outras armas)."""
import sys, json, math
import numpy as np
from PIL import Image
sys.path.insert(0, 'tools')
from build_enemy import split

argv = sys.argv[1:]
opt = {}
pos = []
i = 0
while i < len(argv):
    if argv[i].startswith('--'):
        k = argv[i][2:]
        if k == 'air':
            opt[k] = True; i += 1; continue
        opt[k] = argv[i + 1]; i += 2
    else:
        pos.append(argv[i]); i += 1
key, an, strip, n = pos[0], pos[1], pos[2], int(pos[3])
d = json.load(open('data/sprites.json'))
import os
if key not in d:   # folha nova (ex.: hero2_w_malho, golpes com outra arma)
    d[key] = {'name': key, 'scale': d['hero2']['scale'], 'frames': [], 'anims': {}}
    if not os.path.exists(f'art/sprites/{key}.png'):
        Image.new('RGBA', (2048, 1), (0, 0, 0, 0)).save(f'art/sprites/{key}.png')
M = d[key]; S = M['scale']
ref = d['hero2']; rf = ref['frames'][ref['anims']['idle']['frames'][0]]
sheet = Image.open(f'art/sprites/{key}.png').convert('RGBA')
ra = np.array(Image.open('art/sprites/hero2.png'))[rf['y']:rf['y'] + rf['h'], rf['x']:rf['x'] + rf['w'], 3] > 40
yy = np.nonzero(ra)[0]
H_units = (yy.max() - yy.min() + 1) / ref['scale']      # altura de pé da protagonista (unidades do mundo)

def split2(path, k):
    """Parte a tira em k quadros: os k pedaços maiores são os corpos; o resto (armas soltas, pontas da capa)
    vai para o corpo mais perto (e não para o quadro do lado, como fazia a divisão por colunas)."""
    from scipy import ndimage as ndi
    im = np.array(Image.open(path).convert('RGBA'))
    a = im[:, :, 3] > 30
    lab, nl = ndi.label(a, structure=np.ones((3, 3)))
    sizes = ndi.sum(np.ones(lab.shape), lab, range(1, nl + 1))
    order = list(np.argsort(-sizes) + 1)
    if nl < k or sizes[order[0] - 1] > 2.2 * np.median([sizes[i - 1] for i in order[:k]]):
        return split(path, k)   # corpos colados: volta à divisão por colunas
    bodies = sorted(order[:k], key=lambda i: np.nonzero(lab == i)[1].mean())
    owner = np.zeros(lab.shape, int) - 1
    dts = []
    for f, b in enumerate(bodies):
        owner[lab == b] = f
        dts.append(ndi.distance_transform_edt(lab != b))
    for i in order[k:]:
        m = lab == i
        if sizes[i - 1] < 25:
            continue
        owner[m] = int(np.argmin([dt[m].min() for dt in dts]))
    out = []; boxes = []
    for f in range(k):
        m = owner == f; yy, xx = np.nonzero(m)
        boxes.append((m, xx.min(), xx.max() + 1, yy.min(), yy.max() + 1))
    base = float(np.median([b[4] for b in boxes]))
    for m, x0, x1, y0, y1 in boxes:
        crop = im[y0:y1, x0:x1].copy(); crop[~m[y0:y1, x0:x1], 3] = 0
        h = y1 - y0; bm = m[y1 - max(3, int(h * 0.06)):y1, x0:x1]
        out.append((crop, float(np.nonzero(bm)[1].mean()), base - y0))
    return out


fr = split2(strip, n) if opt.get('near', '1') == '1' else split(strip, n)
pick = [int(x) for x in opt['pick'].split(',')] if 'pick' in opt else list(range(n))
hstrip = float(opt['h']) if 'h' in opt else float(max(c.shape[0] for c, *_ in fr))
k = S * H_units / hstrip


def steel(a):
    rgb = a[..., :3].astype(int); mx = rgb.max(-1); mn = rgb.min(-1)
    return (a[..., 3] > 200) & (mx > 105) & (mx - mn < 0.3 * mx)


def points(a, ax, ay):
    from scipy import ndimage as ndi
    on = a[..., 3] > 100; H, W = on.shape
    ys, xs = np.nonzero(on)
    top = ys.min(); band = ys < top + max(4, H * 0.1)
    head = [(xs[band].mean() - ax) / S, (top + 8 - ay) / S]
    rgb = a[..., :3].astype(int)
    em = on & (rgb[..., 0] > 200) & (rgb[..., 1] > 110) & (rgb[..., 2] < 120) & (rgb[..., 0] - rgb[..., 2] > 100)
    pts = {'head': [round(head[0], 2), round(head[1], 2)]}
    if em.sum() > 3:
        ey, ex = np.nonzero(em)
        pts['ember'] = [round((ex.mean() - ax) / S, 2), round((ey.mean() - ay) / S, 2)]
    st = steel(a)
    lab, nl = ndi.label(st, structure=np.ones((3, 3)))
    best = None
    for li in range(1, nl + 1):
        py, px = np.nonzero(lab == li)
        if len(px) < 25:
            continue
        P = np.stack([px, py], 1).astype(float); c = P.mean(0)
        u, s_, vt = np.linalg.svd(P - c, full_matrices=False)
        dvec = vt[0]; proj = (P - c) @ dvec
        L = proj.max() - proj.min()
        thin = s_[1] / max(s_[0], 1e-6)
        if L > 22 and thin < 0.35 and (best is None or L > best[0]):
            best = (L, c, dvec, proj.min(), proj.max())
    if best:
        L, c, dvec, p0, p1 = best
        body = np.array([xs.mean(), ys.mean()])
        e0 = c + dvec * p0; e1 = c + dvec * p1
        hilt, tip = (e0, e1) if np.linalg.norm(e0 - body) < np.linalg.norm(e1 - body) else (e1, e0)
        dd = (tip - hilt) / np.linalg.norm(tip - hilt)
        g = hilt - dd * 4.0
        ang = math.degrees(math.atan2(dd[1], dd[0]))
        pts['grip'] = [round((g[0] - ax) / S, 2), round((g[1] - ay) / S, 2), round(ang, 1), 1]
        pts['wang'] = round(ang % 360, 1)
    return pts


imgs = []; frames = []
for idx in pick:
    crop, fx, bo = fr[idx]
    im = Image.fromarray(crop)
    im = im.resize((max(1, round(im.width * k)), max(1, round(im.height * k))), Image.LANCZOS)
    a = np.array(im).astype(int); a[a[..., 3] < 14, 3] = 0
    a[..., 3] = np.where(a[..., 3] > 0, np.maximum(a[..., 3], np.where(a[..., 3] > 110, 255, a[..., 3])), 0)
    g = a[..., 1]; rb = np.maximum(a[..., 0], a[..., 2]); sp = (g > rb + 12) & (a[..., 3] > 0); a[..., 1][sp] = rb[sp]
    # buracos fechados (o verde da máscara saiu com o fundo): tapa com a cor opaca mais perto
    from scipy import ndimage as ndi
    solid = a[..., 3] > 0
    holes = ndi.binary_fill_holes(solid) & ~solid
    if holes.any():
        _, (iy, ix) = ndi.distance_transform_edt(~solid, return_indices=True)
        a[holes] = a[iy[holes], ix[holes]]; a[holes, 3] = 255
    a = a.astype(np.uint8); w, h = a.shape[1], a.shape[0]
    on = a[..., 3] > 60
    if opt.get('air'):
        bot = np.nonzero(on.any(1))[0].max() + 1
        ax = np.nonzero(on)[1].mean(); ay = bot - 0.5 * S
    else:
        ax = fx * k; ay = bo * k - 0.5 * S
    frames.append({'ox': round(-ax / S, 3), 'oy': round(-ay / S, 3), 'pts': points(a, ax, ay), 'dur': None, 'w': w, 'h': h})
    imgs.append(Image.fromarray(a))

MW = max(sheet.width, 2048); x = 0; y = sheet.height + 2; rowh = 0; P = []
for im in imgs:
    if x + im.width > MW:
        x = 0; y += rowh + 2; rowh = 0
    P.append((x, y)); x += im.width + 2; rowh = max(rowh, im.height)
out = Image.new('RGBA', (MW, y + rowh), (0, 0, 0, 0)); out.paste(sheet, (0, 0))
ids = []
for (px, py), im, f in zip(P, imgs, frames):
    out.paste(im, (px, py)); f['x'] = px; f['y'] = py
    M['frames'].append(f); ids.append(len(M['frames']) - 1)
A = dict(M['anims'].get(an, {'fps': 12, 'loop': False}))
A['frames'] = ids
if 'fps' in opt: A['fps'] = float(opt['fps'])
if 'loop' in opt: A['loop'] = opt['loop'] == '1'
if 'phases' in opt:   # quadros de antecipação / golpe / recuperação: --phases 0,3,5,8
    q = [int(x) for x in opt['phases'].split(',')]
    A['phases'] = {'wind': [q[0], q[1]], 'act': [q[1], q[2]], 'rec': [q[2], q[3]]}
M['anims'][an] = A
if key + '_bare' in d:
    d[key + '_bare'] = M
out.save(f'art/sprites/{key}.png', optimize=True)
json.dump(d, open('data/sprites.json', 'w'), separators=(',', ':'))
print(key, an, len(ids), 'quadros; escala', round(k, 3), 'pts', [sorted(f['pts']) for f in frames][:2])
