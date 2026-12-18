"""(níveis finais no jogo: light −9 dB, choir_hit −2 dB, aplicados com ffmpeg)
Sons dos ataques de luz (Ozias, Aldric, Custódio, Seraphine, padrões de luz): sintetizados do zero, sem amostras.
light.ogg     — rajada de luz: sopro que sobe, estalo brilhante, cauda cintilante com reverberação de catedral.
choir_hit.ogg — impacto sagrado: coro sintético curto (vogal "ah") por cima de um golpe grave.
Uso: python3 tools/sfx/gen_light_sfx.py <pasta de saída>"""
import sys, os, subprocess
import numpy as np
from scipy import signal
SR = 44100
rng = np.random.default_rng(7)

def env(n, a, d, s=0.0, r=None):
    t = np.arange(n) / SR
    e = np.minimum(t / max(a, 1e-4), 1.0) * np.exp(-np.maximum(t - a, 0) / d)
    return e * (1 - s) + s * np.minimum(t / max(a, 1e-4), 1.0)

def bp(x, lo, hi, order=2):
    b, a = signal.butter(order, [lo / (SR / 2), hi / (SR / 2)], "band")
    return signal.lfilter(b, a, x)

def reverb(x, secs=2.2, wet=0.35, bright=6000):
    n = int(secs * SR)
    ir = rng.standard_normal(n) * np.exp(-np.arange(n) / SR * (6.9 / secs))
    b, a = signal.butter(1, bright / (SR / 2))
    ir = signal.lfilter(b, a, ir); ir /= np.abs(ir).sum() ** 0.5 * 40
    y = signal.fftconvolve(x, ir)[: len(x) + n]
    out = np.zeros_like(y); out[: len(x)] += x
    return out * (1 - wet) + y * wet / max(np.abs(y).max(), 1e-6) * np.abs(x).max()

def save(x, path):
    x = x / max(np.abs(x).max(), 1e-6) * 0.89
    stereo = np.stack([x, np.roll(x, 37)], 1)
    wav = path[:-4] + ".wav"
    from scipy.io import wavfile
    wavfile.write(wav, SR, (stereo * 32767).astype(np.int16))
    subprocess.run(["ffmpeg", "-v", "error", "-y", "-i", wav, "-c:a", "libvorbis", "-q:a", "6", path], check=True)
    os.remove(wav)

def light():
    n = int(1.4 * SR); t = np.arange(n) / SR
    # 1) sopro que sobe (ruído filtrado com o centro a subir 800 → 5000 Hz em 0,18 s)
    noise = rng.standard_normal(n)
    swell = np.zeros(n)
    for i, (lo, hi) in enumerate([(600, 1400), (1400, 3000), (3000, 6500)]):
        seg = bp(noise, lo, hi)
        swell += seg * np.clip((t - i * 0.05) / 0.07, 0, 1) * np.exp(-np.maximum(t - 0.18, 0) / 0.06)
    # 2) estalo brilhante no pico (transiente curto + "tsss")
    crack = bp(rng.standard_normal(n), 4000, 12000) * env(n, 0.002, 0.04) * 1.2
    crack = np.roll(crack, int(0.17 * SR))
    # 3) cintilar: parciais inarmónicas de sino de vidro, desafinadas (coro), com tremolo rápido
    shimmer = np.zeros(n)
    for f, amp in [(1318, 1.0), (1975, 0.7), (2637, 0.55), (3520, 0.4), (4186, 0.25)]:
        for det in (-4, 0, 5):
            shimmer += amp * np.sin(2 * np.pi * (f + det) * t + rng.random() * 6)
    shimmer *= np.clip((t - 0.17) / 0.01, 0, 1) * np.exp(-np.maximum(t - 0.17, 0) / 0.45)
    shimmer *= 0.8 + 0.2 * np.sin(2 * np.pi * 13 * t)
    # 4) peso por baixo (para não soar fino): baque grave curto
    sub = np.sin(2 * np.pi * (90 * np.exp(-t * 6)) * t) * env(n, 0.003, 0.12)
    sub = np.roll(sub, int(0.17 * SR))
    x = swell * 0.5 + crack * 0.6 + shimmer * 0.09 + sub * 0.7
    return reverb(x, 2.4, 0.4)

def choir_hit():
    n = int(1.6 * SR); t = np.arange(n) / SR
    # coro: 4 vozes em dente de serra (ré menor com 9.ª), filtradas por formantes de "ah"
    voices = np.zeros(n)
    for f in [146.8, 220.0, 293.7, 349.2, 440.0]:
        for det in (-0.6, 0.0, 0.7):
            ph = 2 * np.pi * (f * (1 + det / 100)) * t + 0.4 * np.sin(2 * np.pi * 5.2 * t + rng.random() * 6)
            voices += signal.sawtooth(ph)
    form = bp(voices, 650, 1100) * 1.0 + bp(voices, 1100, 1500) * 0.5 + bp(voices, 2400, 3000) * 0.25
    form *= env(n, 0.015, 0.5)
    # golpe grave e estalo
    hit = np.sin(2 * np.pi * (70 * np.exp(-t * 4)) * t) * env(n, 0.002, 0.18)
    clk = bp(rng.standard_normal(n), 2500, 9000) * env(n, 0.001, 0.025)
    x = form * 0.05 + hit * 0.8 + clk * 0.35
    return reverb(x, 2.6, 0.45, 5000)

out = sys.argv[1] if len(sys.argv) > 1 else "."
save(light(), os.path.join(out, "light.ogg"))
save(choir_hit(), os.path.join(out, "choir_hit.ogg"))
print("ok")
