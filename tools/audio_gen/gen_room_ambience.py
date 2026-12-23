#!/usr/bin/env python3
"""Quiet looping room tones for the walk-in interiors (assets/audio/ambience/room_*.ogg).
numpy + ffmpeg only. Each loop is 8 s and cross-faded so it repeats without a click."""
import numpy as np, subprocess, sys, os
SR = 22050
N = SR * 8
rng = np.random.default_rng(7)
out = sys.argv[1] if len(sys.argv) > 1 else "assets/audio/ambience"

def noise(): return rng.standard_normal(N)
def lp(x, k):  # moving-average low-pass
    k = max(int(k), 1); c = np.cumsum(np.insert(x, 0, 0)); y = (c[k:] - c[:-k]) / k
    return np.pad(y, (k // 2, N - len(y) - k // 2))[:N] if len(y) < N else y[:N]
def bp(x, lo, hi): return lp(x, SR / hi) - lp(x, SR / lo)
def t(): return np.arange(N) / SR
def env_bursts(rate, width, seed):
    r = np.random.default_rng(seed); e = np.zeros(N)
    for _ in range(int(rate * 8)):
        i = r.integers(0, N - 1); w = int(width * SR * r.uniform(0.5, 1.5))
        e[i:i + w] += np.hanning(min(w, N - i)) * r.uniform(0.3, 1)
    return e
def loopify(x):
    f = SR // 2; x = x.copy(); w = np.linspace(0, 1, f)
    x[:f] = x[:f] * w + x[-f:] * (1 - w); return x[:-f]
def save(name, x):
    x = loopify(x); x = x / (np.max(np.abs(x)) + 1e-9) * 0.5
    pcm = (x * 32767).astype("<i2").tobytes()
    subprocess.run(["ffmpeg", "-y", "-loglevel", "error", "-f", "s16le", "-ar", str(SR), "-ac", "1", "-i", "-", "-c:a", "libvorbis", "-q:a", "3", f"{out}/room_{name}.ogg"], input=pcm, check=True)
    print("wrote", name)

tt = t()
# office / bank / hall: HVAC hum and a hush
save("hush", 0.6 * np.sin(2 * np.pi * 60 * tt) * 0.3 + 0.5 * lp(noise(), 40) + 0.15 * bp(noise(), 200, 900) * (0.6 + 0.4 * np.sin(2 * np.pi * 0.25 * tt)))
# kitchen / pizzeria / diner: sizzle and clatter
save("kitchen", 0.5 * bp(noise(), 2500, 6000) * (0.4 + env_bursts(6, 0.4, 1)) + 0.25 * lp(noise(), 30) + 0.4 * bp(noise(), 1200, 3000) * env_bursts(2.5, 0.03, 2))
# pub / club / lounge: murmur and clinks
mur = bp(noise(), 150, 700) * (0.5 + 0.5 * np.sin(2 * np.pi * 0.37 * tt + 1) ** 2)
clk = np.sin(2 * np.pi * 2900 * tt) * env_bursts(1.2, 0.02, 3) * 0.15
save("bar", 0.9 * mur + clk + 0.2 * lp(noise(), 60))
# laundromat / car wash / machine rooms: rumble and slosh
save("machines", 0.7 * lp(noise(), 25) * (0.7 + 0.3 * np.sin(2 * np.pi * 1.7 * tt)) + 0.3 * bp(noise(), 400, 2000) * (0.5 + 0.5 * np.sin(2 * np.pi * 0.5 * tt) ** 2))
# church / funeral: deep air and a faint organ drone
save("hall", 0.5 * lp(noise(), 50) + 0.25 * np.sin(2 * np.pi * 110 * tt) * (0.6 + 0.4 * np.sin(2 * np.pi * 0.12 * tt)) + 0.15 * np.sin(2 * np.pi * 165 * tt) * 0.5)
# shops: fridge hum and a distant street
save("shop", 0.3 * np.sin(2 * np.pi * 50 * tt) + 0.45 * lp(noise(), 35) + 0.15 * bp(noise(), 300, 1200) * (0.5 + 0.5 * np.sin(2 * np.pi * 0.2 * tt + 2) ** 2))
# police / gym / warehouse: fluorescent buzz and echoey room
save("buzz", 0.25 * np.sin(2 * np.pi * 120 * tt) * (0.7 + 0.3 * np.sin(2 * np.pi * 7 * tt)) + 0.4 * lp(noise(), 30) + 0.1 * bp(noise(), 1500, 4000) * env_bursts(0.8, 0.05, 5))
