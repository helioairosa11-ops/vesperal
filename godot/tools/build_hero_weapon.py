"""Monta a folha de golpes de uma arma da protagonista (hero2_w_<arma>) a partir de folhas da Gemini.
Uso: python3 tools/build_hero_weapon.py <arma> <spec.json>
spec: {"sheets": [{"file": "folha.png", "rows": 3, "ref_row": 0,
                   "anims": [[linha, nquadros, "l1", [quadros escolhidos] (opcional)], ...]}, ...],
       "phases": {"l1": {"wind": [0, 2], "act": [2, 4], "rec": [4, 6]}}, "fps": {...}}
Cada folha passa por key_sheet (fundo verde fora) e é partida em linhas. A escala de cada folha
iguala a altura de pé (mediana da linha ref_row) à altura do quadro parado da hero2, e os pés
ficam na linha do chão da tira. Sem fases dadas: antecipação 35 %, golpe 30 %, recuperação o resto."""
import json, os, subprocess, sys, tempfile
import numpy as np
from PIL import Image
sys.path.insert(0, 'tools')
from build_enemy import split, pts_for

wid, spec = sys.argv[1], json.load(open(sys.argv[2]))
key = 'hero2_w_' + wid
d = json.load(open('data/sprites.json'))
base = d['hero2']; S = base['scale']
f0 = base['frames'][base['anims']['idle']['frames'][0]]
sh0 = np.array(Image.open('art/sprites/hero2.png').convert('RGBA'))
yy = np.nonzero(sh0[f0['y']:f0['y'] + f0['h'], f0['x']:f0['x'] + f0['w'], 3] > 40)[0]
H_units = (yy.max() - yy.min() + 1) / f0.get('s', S)
S = max(S, 4.0)
tmp = tempfile.mkdtemp()
frames, imgs, anim_idx = [], [], {}
for si, sd in enumerate(spec['sheets']):
    pre = os.path.join(tmp, f's{si}')
    subprocess.run([sys.executable, 'tools/key_sheet.py', sd['file'], pre, str(sd['rows'])], check=True, capture_output=True)
    rows = sorted(f for f in os.listdir(tmp) if f.startswith(f's{si}') and f.endswith('.png'))
    for rf in rows:  # linhas com menos quadros não ocupam a largura toda: cortar ao que tem desenho
        p = os.path.join(tmp, rf); ri = Image.open(p); bb = ri.getchannel('A').getbbox()
        if bb:
            ri.crop((max(0, bb[0] - 6), 0, min(ri.width, bb[2] + 6), ri.height)).save(p)
    rowfr = {}
    for r, n, *_ in sd['anims']:
        rowfr.setdefault(r, n)
    cut = {r: split(os.path.join(tmp, rows[r]), n) for r, n in rowfr.items()}
    ref = cut[sd.get('ref_row', 0)]
    hmed = float(np.percentile([c.shape[0] for c, *_ in ref], 25))  # quartil baixo: poses de pé sem a arma acima da cabeça
    k = S * H_units / hmed * sd.get('scale', 1.0)
    for r, n, name, *sel in sd['anims']:
        fr = cut[r]
        if sel:
            fr = [fr[i] for i in sel[0]]
        idx = []
        for crop, fx, bo in fr:
            im = Image.fromarray(crop)
            im = im.resize((max(1, round(im.width * k)), max(1, round(im.height * k))), Image.LANCZOS)
            a = np.array(im).astype(int); a[a[..., 3] < 12, 3] = 0
            g = a[..., 1]; rb = np.maximum(a[..., 0], a[..., 2]); sp = (g > rb + 12) & (a[..., 3] > 0); a[..., 1][sp] = rb[sp]
            a = a.astype(np.uint8); w, h = a.shape[1], a.shape[0]
            ax = fx * k; ay = bo * k - 0.5 * S
            frames.append({'ox': round(-ax / S, 3), 'oy': round(-ay / S, 3), 'pts': pts_for(a, ax, ay, S), 'dur': None, 'w': w, 'h': h, 's': round(S, 4)})
            imgs.append(Image.fromarray(a)); idx.append(len(frames) - 1)
        anim_idx[name] = idx
MW = 2048; x = y = rowh = 0; pos = []
for im in imgs:
    if x + im.width > MW:
        x = 0; y += rowh + 2; rowh = 0
    pos.append((x, y)); x += im.width + 2; rowh = max(rowh, im.height)
sheet = Image.new('RGBA', (MW, y + rowh), (0, 0, 0, 0))
for (px, py), im, fr in zip(pos, imgs, frames):
    sheet.paste(im, (px, py)); fr['x'] = px; fr['y'] = py
anims = {}
for an, idx in anim_idx.items():
    n = len(idx)
    ph = spec.get('phases', {}).get(an)
    if ph is None and an not in ('guard',):
        w1 = max(1, round(n * 0.35)); a1 = max(w1 + 1, round(n * 0.65))
        ph = {'wind': [0, w1], 'act': [w1, a1], 'rec': [a1, n]}
    anims[an] = {'frames': idx, 'fps': spec.get('fps', {}).get(an, 16.0), 'loop': an == 'guard', 'phases': ph}
d[key] = {'name': key, 'scale': round(S, 4), 'anims': anims, 'frames': frames}
sheet.save(f'art/sprites/{key}.png', optimize=True)
json.dump(d, open('data/sprites.json', 'w'), separators=(',', ':'))
print(key, 'altura', round(H_units, 1), 'un.; quadros', len(frames), 'folha', sheet.size, {a: len(v['frames']) for a, v in anims.items()})
