"""Monta a folha de sprites de um inimigo a partir de tiras novas (fundo já tirado, uma tira por animação).
Uso: python3 tools/build_enemy.py <chave> <spec.json>
spec: {"anims": {"idle": ["tira.png", nquadros], "move": [...], "atk_swing": [...], ...},
       "ref": "idle"}   (a animação cuja altura de pé serve de medida; por omissão "idle")
Mantém a altura no mundo do quadro parado antigo, os nomes, fases e fps das animações antigas.
Hurt e stagger, se não vierem na spec, usam quadros do parado. A morte é gerada depois (death_dissolve.py)."""
import json, sys
import numpy as np
from PIL import Image
from scipy import ndimage as ndi


def split(path, k):
    im = np.array(Image.open(path).convert('RGBA'))
    lab, nl = ndi.label(im[:, :, 3] > 30, structure=np.ones((3, 3)))
    if nl:
        sizes = ndi.sum(np.ones(lab.shape), lab, range(1, nl + 1))
        for i, s in enumerate(sizes, 1):
            if s < 25:
                im[lab == i, 3] = 0
    a = im[:, :, 3] > 30
    W = a.shape[1]; col = a.sum(0).astype(float)
    cuts = [0]
    for j in range(1, k):
        c = j * W / k; w = int(W / k * 0.38); lo, hi = int(c - w), int(c + w)
        cuts.append(lo + int(np.argmin(col[lo:hi] + np.abs(np.arange(lo, hi) - c) * 0.02)))
    cuts.append(W)
    lab, nl = ndi.label(a, structure=np.ones((3, 3)))
    owner = np.full(a.shape, -1)
    fidx = np.searchsorted(cuts[1:-1], np.arange(W), side='right')
    for i in range(1, nl + 1):
        m = lab == i; yy, xx = np.nonzero(m); fr = fidx[xx]
        if xx.max() - xx.min() < 1.25 * W / k:
            owner[m] = np.bincount(fr, minlength=k).argmax()
        else:
            owner[m] = fr
    out = []; boxes = []
    for f in range(k):
        m = owner == f; yy, xx = np.nonzero(m)
        boxes.append((m, xx.min(), xx.max() + 1, yy.min(), yy.max() + 1))
    # linha do chão da tira: mediana dos fundos (quem salta fica no ar, o pó por baixo não empurra)
    base = float(np.median([b[4] for b in boxes]))
    for m, x0, x1, y0, y1 in boxes:
        crop = im[y0:y1, x0:x1].copy(); crop[~m[y0:y1, x0:x1], 3] = 0
        h = y1 - y0; bm = m[y1 - max(3, int(h * 0.06)):y1, x0:x1]
        out.append((crop, float(np.nonzero(bm)[1].mean()), base - y0))
    return out


def pts_for(a, ax, ay, S):
    on = a[..., 3] > 100; H, W = on.shape
    pts = {}
    ys, xs = np.nonzero(on)
    if len(ys):
        top = ys.min(); band = ys < top + max(4, H * 0.12)
        ex = xs[band].max() - (xs[band].max() - xs[band].min()) * 0.25
        pts['eye'] = [round((ex - ax) / S, 2), round((top + H * 0.08 - ay) / S, 2)]
        # ponta: o píxel mais à frente (direita) e mais longe do centro
        far = xs.argmax()
        pts['tip'] = [round((xs[far] - ax) / S, 2), round((ys[far] - ay) / S, 2)]
    return pts


def run(key, spec):
    d = json.load(open('data/sprites.json'))
    old = d[key]; S0 = old['scale']; A0 = old['anims']
    # altura de pé antiga (unidades do mundo)
    f0 = old['frames'][A0['idle']['frames'][0]]
    sh0 = np.array(Image.open(f'art/sprites/{key}.png').convert('RGBA'))
    a0 = sh0[f0['y']:f0['y'] + f0['h'], f0['x']:f0['x'] + f0['w'], 3] > 40
    yy = np.nonzero(a0)[0]
    H_units = spec.get('height') or (yy.max() - yy.min() + 1) / f0.get('s', S0)
    ref = spec.get('ref', 'idle')
    def seg(v):
        # [tira, n] | [tira, n, [quadros escolhidos]] | lista de segmentos destes
        if isinstance(v[0], list):
            return [c for x in v for c in seg(x)]
        fr = split(v[0], v[1])
        return [fr[i] for i in v[2]] if len(v) > 2 else fr
    strips = {an: seg(v) for an, v in spec['anims'].items()}
    # altura de pé de cada tira: mediana das alturas dos quadros (ou "h" dado na spec)
    def href(an, fr):
        m = spec.get('h', {}).get(an)
        if isinstance(m, (int, float)): return float(m)
        if m == 'last': return float(fr[-1][0].shape[0])
        if m == 'first': return float(fr[0][0].shape[0])
        if isinstance(m, str) and m.startswith('w:'):   # escala pela largura, como a da animação indicada
            o = m[2:]; wr = np.median([c.shape[1] for c, *_ in strips[o]]) / np.median([c.shape[1] for c, *_ in fr])
            return float(np.median([c.shape[0] for c, *_ in strips[o]])) / wr
        return float(np.median([c.shape[0] for c, *_ in fr]))
    hmed = {an: href(an, fr) for an, fr in strips.items()}
    S = max(4.0, f0.get('s', S0))           # píxeis por unidade: nunca menos detalhe do que a folha antiga
    T = S * H_units
    frames = []; imgs = []; anim_idx = {}
    for an, fr in strips.items():
        k = T / hmed[an] * spec.get('scale', {}).get(an, 1.0)
        idx = []
        for crop, fx, bo in fr:
            im = Image.fromarray(crop)
            im = im.resize((max(1, round(im.width * k)), max(1, round(im.height * k))), Image.LANCZOS)
            a = np.array(im).astype(int); a[a[..., 3] < 40, 3] = 0
            g = a[..., 1]; rb = np.maximum(a[..., 0], a[..., 2]); sp = (g > rb + 12) & (a[..., 3] > 0); a[..., 1][sp] = rb[sp]
            a = a.astype(np.uint8); w, h = a.shape[1], a.shape[0]
            ax = fx * k; ay = (bo * k if spec.get('baseline') else h) - 0.5 * S
            frames.append({'ox': round(-ax / S, 3), 'oy': round(-ay / S, 3), 'pts': pts_for(a, ax, ay, S), 'dur': None, 'w': w, 'h': h, 's': round(S, 4)})
            imgs.append(Image.fromarray(a)); idx.append(len(frames) - 1)
        anim_idx[an] = idx
    MW = 2048; x = y = rowh = 0; pos = []
    for im in imgs:
        if x + im.width > MW:
            x = 0; y += rowh + 2; rowh = 0
        pos.append((x, y)); x += im.width + 2; rowh = max(rowh, im.height)
    sheet = Image.new('RGBA', (MW, y + rowh), (0, 0, 0, 0))
    for (px, py), im, fr in zip(pos, imgs, frames):
        sheet.paste(im, (px, py)); fr['x'] = px; fr['y'] = py
    anims = {}
    for an, A in A0.items():
        if an in anim_idx:
            n = dict(A); n['frames'] = anim_idx[an]
            if A.get('phases'):
                # fases proporcionais ao novo número de quadros
                k0 = len(A['frames']); k1 = len(anim_idx[an])
                n['phases'] = {p: [round(v[0] * k1 / k0), max(round(v[0] * k1 / k0) + 1, round(v[1] * k1 / k0))] for p, v in A['phases'].items()}
            anims[an] = n
        elif an in ('hurt', 'stagger', 'death', 'perch', 'rise', 'dormant'):
            n = dict(A); n['frames'] = anim_idx['idle'][:max(1, min(len(A['frames']), len(anim_idx['idle'])))]; anims[an] = n
        else:
            print('aviso: animação antiga sem tira nova:', an); n = dict(A); n['frames'] = anim_idx['idle'][:1]; anims[an] = n
    for an, idx in anim_idx.items():
        if an not in anims:   # animação nova
            anims[an] = {'frames': idx, 'fps': spec.get('fps', {}).get(an, 8.0), 'loop': an in ('idle', 'move', 'stagger', 'broken'),
                         'phases': spec.get('phases', {}).get(an)}
    for an, f in spec.get('fps', {}).items():
        if an in anims: anims[an]['fps'] = f
    for an, ph in spec.get('phases', {}).items():
        if an in anims and ph: anims[an]['phases'] = ph
    d[key] = {'name': old.get('name', key), 'scale': round(S, 4), 'anims': anims, 'frames': frames}
    sheet.save(f'art/sprites/{key}.png', optimize=True)
    json.dump(d, open('data/sprites.json', 'w'), separators=(',', ':'))
    print(key, 'altura', round(H_units, 1), 'un.; quadros', len(frames), 'folha', sheet.size, {a: len(v['frames']) for a, v in anims.items()})


if __name__ == '__main__':
    run(sys.argv[1], json.load(open(sys.argv[2])))
