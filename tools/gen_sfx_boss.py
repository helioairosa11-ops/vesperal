"""Efeitos sonoros dos chefes, sintetizados (sem amostras de terceiros, sem IA): raios de energia do Custódio,
asas da Mariposa, pancadas pesadas, madeira a estalar (Elowen) e frases de alaúde do Corvin (Karplus-Strong).
Escreve godot/audio/sfx/<nome>[_n].ogg (44,1 kHz, mono)."""
import os, subprocess, sys, tempfile, wave
import numpy as np

SR = 44100
OUT = sys.argv[1] if len(sys.argv) > 1 else "godot/audio/sfx"
rng = np.random.default_rng(1234)

def t_(d): return np.arange(int(SR * d)) / SR
def env(n, a, r, shape=2.0):
    e = np.ones(n); na = max(1, int(SR * a)); nr = max(1, int(SR * r))
    e[:na] = np.linspace(0, 1, na) ** 0.5
    if nr < n: e[-nr:] *= np.linspace(1, 0, nr) ** shape
    return e
def lp(x, fc):
    # passa-baixo de 1 polo (fc pode variar no tempo)
    fc = np.broadcast_to(np.asarray(fc, float), x.shape)
    a = np.exp(-2 * np.pi * fc / SR); y = np.zeros_like(x); s = 0.0
    for i in range(len(x)):
        s = (1 - a[i]) * x[i] + a[i] * s; y[i] = s
    return y
def hp(x, fc): return x - lp(x, fc)
def bp(x, lo, hi): return hp(lp(x, hi), lo)
def noise(d): return rng.uniform(-1, 1, int(SR * d))
def norm(x, peak=0.89):
    m = np.max(np.abs(x)) or 1; return x / m * peak
def sat(x, k=2.0): return np.tanh(x * k) / np.tanh(k)
def verb(x, mix=0.25, d=0.9):
    out = np.concatenate([x, np.zeros(int(SR * d))]); y = out.copy()
    for dl, g in ((0.031, 0.5), (0.047, 0.42), (0.071, 0.35), (0.113, 0.28), (0.167, 0.2), (0.233, 0.14)):
        k = int(SR * dl); y[k:] += out[:-k] * g * mix * 2
    return y

def save(name, x):
    x = norm(x)
    os.makedirs(OUT, exist_ok=True)
    with tempfile.NamedTemporaryFile(suffix=".wav", delete=False) as f:
        w = wave.open(f.name, "wb"); w.setnchannels(1); w.setsampwidth(2); w.setframerate(SR)
        w.writeframes((x * 32767).astype(np.int16).tobytes()); w.close()
        subprocess.run(["ffmpeg", "-v", "error", "-y", "-i", f.name, "-c:a", "libvorbis", "-q:a", "6", f"{OUT}/{name}.ogg"], check=True)
        os.unlink(f.name)
    print(name, round(len(x) / SR, 2))

# ---------------------------------------------------------------- raios (Custódio): carga, disparo e feixe
def laser_charge(seed):
    d = 0.75; t = t_(d)
    f = 180 + 1400 * (t / d) ** 2.2
    ph = 2 * np.pi * np.cumsum(f) / SR
    x = 0.6 * np.sin(ph) + 0.25 * np.sin(ph * 2.01) + 0.12 * np.sin(ph * 0.5)
    x *= 0.6 + 0.4 * np.sin(2 * np.pi * (8 + 30 * t / d) * t)     # trémulo que acelera
    sh = bp(noise(d), 2000, 9000) * (t / d) ** 3 * 0.6               # chiado de energia a crescer
    return lp(x * env(len(t), 0.05, 0.04, 1) + sh * 0.6, 6000)

def laser_fire(seed):
    d = 1.3; t = t_(d)
    r = np.random.default_rng(seed)
    f0 = 95 * (1 + 0.04 * seed)
    # núcleo grave e denso (serras desafinadas), saturado
    x = sum(((t * f0 * k * (1 + r.uniform(-0.006, 0.006))) % 1.0 - 0.5) for k in (1, 1.5, 2, 3)) * 0.4
    x = lp(x, 1800 + 2600 * np.exp(-t * 3))
    # estalo do disparo: transiente brilhante que desce
    zf = 3800 * np.exp(-t * 9) + 300
    zap = np.sin(2 * np.pi * np.cumsum(zf) / SR) * np.exp(-t * 7) * 0.9
    # crepitar elétrico
    cr = bp(noise(d), 1500, 7000) * (r.random(len(t)) < 0.02).astype(float) * 6
    cr = lp(cr, 6000) * np.exp(-t * 1.5)
    boom = np.sin(2 * np.pi * 52 * t) * np.exp(-t * 6) * 1.2
    y = sat(x * env(len(t), 0.005, 0.5) * 1.2 + zap + cr + boom, 1.6)
    return verb(lp(y, 7500), 0.3, 0.6)

def laser_beam(seed):
    d = 2.0; t = t_(d)
    f0 = 110 + 8 * np.sin(2 * np.pi * 0.7 * t)
    ph = 2 * np.pi * np.cumsum(f0) / SR
    x = np.sin(ph) + 0.6 * np.sin(ph * 2.002) + 0.4 * np.sin(ph * 3.01) + 0.3 * ((ph / (2 * np.pi) * 4) % 1 - 0.5)
    x *= 0.75 + 0.25 * np.sin(2 * np.pi * 23 * t)
    hiss = bp(noise(d), 3000, 10000) * 0.25 * (0.6 + 0.4 * np.sin(2 * np.pi * 11 * t))
    return sat((x * 0.5 + hiss) * env(len(t), 0.08, 0.4), 1.8)

# ---------------------------------------------------------------- asas (Mariposa)
def wing(seed):
    r = np.random.default_rng(seed); d = 0.42; t = t_(d)
    y = np.zeros(len(t))
    for k, (st, g) in enumerate(((0.0, 1.0), (0.17 + r.uniform(-0.02, 0.02), 0.7))):
        n = int(SR * 0.16); s = int(SR * st)
        e = np.sin(np.linspace(0, np.pi, n)) ** 1.5
        nz = lp(r.uniform(-1, 1, n), 700 + r.uniform(-100, 200)) * 2.2
        thump = np.sin(2 * np.pi * (70 + 30 * k) * np.arange(n) / SR) * np.exp(-np.arange(n) / SR * 25) * 0.6
        rustle = bp(r.uniform(-1, 1, n), 2500, 7000) * 0.12 * e
        y[s:s + n] += (nz * e + thump + rustle) * g
    return y

# ---------------------------------------------------------------- pancada pesada (chefes grandes)
def heavy(seed):
    r = np.random.default_rng(seed); d = 1.1; t = t_(d)
    sub = np.sin(2 * np.pi * (60 * np.exp(-t * 2.5) + 32) * t) * np.exp(-t * 4.5) * 1.4
    crack = lp(r.uniform(-1, 1, len(t)), 2600) * np.exp(-t * 18) * 1.1
    crunch = bp(r.uniform(-1, 1, len(t)), 300, 1800) * np.exp(-t * 6) * 0.8
    # pedrinhas a cair depois do golpe
    deb = np.zeros(len(t))
    for i in range(14):
        s = int(SR * r.uniform(0.08, 0.7)); n = int(SR * 0.025)
        if s + n < len(t):
            deb[s:s + n] += bp(r.uniform(-1, 1, n), 1500, 6000) * np.exp(-np.arange(n) / SR * 160) * r.uniform(0.15, 0.4)
    return verb(sat(sub + crack + crunch + deb, 1.5), 0.2, 0.5)

# ---------------------------------------------------------------- madeira a estalar (Elowen)
def wood(seed):
    r = np.random.default_rng(seed); d = 0.7; t = t_(d)
    y = np.zeros(len(t))
    # estalo seco + ressonância de madeira (modos inarmónicos) + rangido
    for k in range(3):
        s = int(SR * (0.0 + k * r.uniform(0.012, 0.03)))
        n = len(t) - s
        tt = np.arange(n) / SR
        click = r.uniform(-1, 1, n) * np.exp(-tt * 220)
        body = sum(np.sin(2 * np.pi * f * tt) * np.exp(-tt * dk) for f, dk in ((r.uniform(180, 260), 30), (r.uniform(420, 560), 45), (r.uniform(900, 1300), 70)))
        y[s:] += (click * 1.2 + body * 0.5) * (1.0 - 0.3 * k)
    cf = 30 + 25 * np.sin(2 * np.pi * 3 * t)
    creak = np.sign(np.sin(2 * np.pi * np.cumsum(cf) / SR)) * bp(r.uniform(-1, 1, len(t)), 400, 2000)
    creak = lp(creak, 1500) * np.clip((t - 0.08) / 0.1, 0, 1) * np.exp(-t * 4) * 0.35
    return sat(y + creak, 1.3)

# ---------------------------------------------------------------- alaúde (Corvin): Karplus-Strong
def pluck(freq, d, bright=0.5, seed=0):
    r = np.random.default_rng(seed); n = int(SR * d); N = int(SR / freq)
    buf = lp(r.uniform(-1, 1, N), 2000 + 6000 * bright); out = np.zeros(n)
    for i in range(n):
        out[i] = buf[i % N]
        buf[i % N] = 0.996 * 0.5 * (buf[i % N] + buf[(i + 1) % N])
    body = lp(out, 3500)
    return body * env(n, 0.002, 0.08, 1)

NOTE = lambda m: 440.0 * 2 ** ((m - 69) / 12)
def phrase(notes, step, tail=0.8, seed=0, strum=False):
    d = step * len(notes) + tail; y = np.zeros(int(SR * d))
    for i, m in enumerate(notes):
        ms = m if isinstance(m, (list, tuple)) else [m]
        for j, mm in enumerate(ms):
            s = int(SR * (i * step + (j * 0.012 if strum else 0)))
            p = pluck(NOTE(mm), d - i * step, 0.55, seed + i * 7 + j) * (0.9 if j == 0 else 0.6)
            y[s:s + len(p)] += p[:len(y) - s]
    return verb(y, 0.22, 0.6)

# ré menor frígio (escala do trovador): D Eb F G A Bb C
LUTE = {
    "lute_strike": [([62, 65, 69], 0.07), ([62, 63, 65, 69, 74], 0.06), ([69, 68, 65, 63, 62], 0.06)],
    "lute_strike2": [([74, 70, 69, 65], 0.05), ([57, [62, 65, 69]], 0.09), ([65, 67, 68, 70, 72, 74], 0.045)],
    "lute_spin": [([62, 63, 65, 67, 69, 70, 72, 74, 75, 74, 72, 70], 0.045)],
    "lute_dive": [([81, 77, 74, 70, 69, 65, 62, 57], 0.05), ([[62, 65, 69], [61, 64, 68], [62, 65, 70]], 0.13)],
}

if __name__ == "__main__":
    save("laser_charge", laser_charge(0)); save("laser_charge_2", laser_charge(1))
    save("laser_fire", laser_fire(0)); save("laser_fire_2", laser_fire(1)); save("laser_fire_3", laser_fire(2))
    save("laser_beam", laser_beam(0))
    for i in range(4): save("wing" if i == 0 else f"wing_{i + 1}", wing(10 + i))
    for i in range(3): save("heavy_slam" if i == 0 else f"heavy_slam_{i + 1}", heavy(20 + i))
    for i in range(4): save("wood_crack" if i == 0 else f"wood_crack_{i + 1}", wood(30 + i))
    for nm, vs in LUTE.items():
        for i, (ns, st) in enumerate(vs):
            save(nm if i == 0 else f"{nm}_{i + 1}", phrase(ns, st, 0.7, 40 + i, strum=True))
