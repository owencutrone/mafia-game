"""Driving batch (synthesized, CC0): engine loop and smashable street props. New files only.
Run: python3 tools/audio_gen/gen_driving_audio.py (from tools/audio_gen)"""
import numpy as np
import gen_mafia_audio as g
from gen_mafia_audio import SR, tt, filt, save

R = np.random.default_rng(4040)
g.rng = R
def nz(n): return R.standard_normal(n)

# Engine: 2 s loop, every partial is a whole number of cycles of 50 Hz so it loops seamlessly.
t = tt(2.0)
x = sum(np.sin(2 * np.pi * 50 * k * t + k) * a for k, a in ((1, 1.0), (2, 0.8), (3, 0.5), (4, 0.4), (6, 0.25), (8, 0.15)))
x *= 0.75 + 0.25 * np.sin(2 * np.pi * 25 * t)  # cylinder rumble
x += filt(nz(len(t)), 100, 900) * 0.08
save(filt(x, 40, 2500) * 0.5, "sfx/engine_loop.ogg")

def hit(f, d, a, hi=3000, ring=0.0):
    t = tt(d)
    y = filt(nz(len(t)), 150, hi) * np.exp(-t / 0.02) * 0.7 + np.sin(2 * np.pi * f * t) * np.exp(-t / 0.06) * 0.5
    if ring: y += np.sin(2 * np.pi * f * 2.76 * t) * np.exp(-t / ring) * 0.3
    return y * a
save(hit(260, 0.25, 0.8, 2500), "sfx/prop_cone.ogg")
save(hit(420, 0.6, 0.9, 6000, 0.3), "sfx/prop_bin.ogg")

b = np.zeros(int(0.45 * SR)); a1 = hit(180, 0.4, 0.8, 4000); a2 = hit(240, 0.3, 0.5, 2500); o = int(0.07 * SR)
b[:len(a1)] += a1; b[o:o + len(a2)] += a2
save(b, "sfx/prop_fence.ogg")