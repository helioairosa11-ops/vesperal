"""Troca uma animação de um chefe por uma folha do Gemini com 2 linhas de quadros que formam UMA animação seguida.
Tira o verde, junta as linhas numa tira só, chama replace_anim.py e reescala as fases (wind/act/rec) ao novo nº de quadros.
Uso: python3 tools/boss_anim.py <chave> <animação> <folha.png> <quadros_por_linha> [--rows 2] [--h ALTURA_DE_PE] [--phases 0,5,8,12] [--fps F]
--h: altura de pé do chefe na folha (por omissão, a do 1.º quadro)."""
import sys, json, subprocess, os
import numpy as np
from PIL import Image

args = [a for a in sys.argv[1:] if not a.startswith('--')]
opt = {sys.argv[i][2:]: sys.argv[i + 1] for i in range(1, len(sys.argv) - 1) if sys.argv[i].startswith('--')}
key, an, sheet, per = args[0], args[1], args[2], int(args[3])
rows = int(opt.get('rows', 2))
tmp = f'/tmp/boss_anim_{os.getpid()}'
subprocess.run(['python3', 'tools/key_sheet.py', sheet, tmp, str(rows)], check=True, stdout=subprocess.DEVNULL)
strips = [Image.open(f'{tmp}_r{i}.png').convert('RGBA') for i in range(rows)]
# alinha as linhas pelo fundo (os pés) e põe-nas lado a lado
def bottom(im):
    a = np.array(im)[..., 3] > 40
    return np.nonzero(a.any(1))[0].max() + 1
bots = [bottom(s) for s in strips]
top_room = max(b for b in bots)
W = sum(s.width for s in strips) + 40 * rows
H = max(top_room + (s.height - b) for s, b in zip(strips, bots))
out = Image.new('RGBA', (W, H), (0, 0, 0, 0)); x = 0
for s, b in zip(strips, bots):
    out.alpha_composite(s, (x, top_room - b)); x += s.width + 40
out.save(f'{tmp}_all.png')
n = per * rows
if 'skip' in opt:   # tira quadros que saíram mal (ex.: --skip 5,9)
    sys.path.insert(0, 'tools')
    from build_enemy import split
    sk = {int(v) for v in opt['skip'].split(',')}
    fr = [f for i, f in enumerate(split(f'{tmp}_all.png', n)) if i not in sk]
    base = max(bo for _, _, bo in fr)
    W2 = sum(c.shape[1] + 40 for c, _, _ in fr); H2 = int(max(c.shape[0] + (base - bo) for c, _, bo in fr)) + 2
    o2 = Image.new('RGBA', (W2, H2), (0, 0, 0, 0)); x = 0
    for c, _, bo in fr:
        o2.alpha_composite(Image.fromarray(c), (x, int(base - bo))); x += c.shape[1] + 40
    o2.save(f'{tmp}_all.png'); n = len(fr)
h = opt.get('h')
if not h:
    sys.path.insert(0, 'tools')
    from build_enemy import split
    h = str(split(f'{tmp}_all.png', n)[0][0].shape[0])
d = json.load(open('data/sprites.json'))
old = d[key]['anims'].get(an, {})
n_old = len(old.get('frames', [])) or n
ph_old = old.get('phases')
cmd = ['python3', 'tools/replace_anim.py', key, an, f'{tmp}_all.png', str(n), '--h', h]
for k in ('first', 'take'):
    if k in opt:
        cmd += ['--' + k, opt[k]]
if 'take' in opt:
    n = int(opt['take'])
subprocess.run(cmd, check=True)
d = json.load(open('data/sprites.json'))
A = d[key]['anims'][an]
if 'phases' in opt:
    q = [int(v) for v in opt['phases'].split(',')]
    A['phases'] = {'wind': [q[0], q[1]], 'act': [q[1], q[2]], 'rec': [q[2], q[3]]}
elif ph_old:
    sc = n / n_old
    A['phases'] = {k: [int(round(v[0] * sc)), int(round(v[1] * sc))] for k, v in ph_old.items()}
if 'fps' in opt:
    A['fps'] = float(opt['fps'])
json.dump(d, open('data/sprites.json', 'w'), separators=(',', ':'))
print(key, an, n, 'quadros; fases', A.get('phases'))
