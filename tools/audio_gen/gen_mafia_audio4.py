"""Batch 4 (synthesized, CC0): shops, doors, phone, sirens, street moments, gigs, rivals, supplies, raids, stairs.
New files only. Run: python3 tools/audio_gen/gen_mafia_audio4.py"""
import numpy as np
import gen_mafia_audio as g
from gen_mafia_audio import SR, tt, filt, add, reverb, hz

R = np.random.default_rng(4040)
g.rng = R
class Sig(np.ndarray):
    """Array whose + pads to the longer length."""
    def __add__(a, b):
        b = np.asarray(b); a0 = np.asarray(a); n = max(len(a0), len(b)); o = np.zeros(n); o[:len(a0)] += a0; o[:len(b)] += b; return o.view(Sig)
    __radd__ = __add__
def sg(f):
    return lambda *a, **k: np.asarray(f(*a, **k)).view(Sig)
def nz(n): return R.standard_normal(n)
def S(x, name): g.save(np.asarray(x), "sfx/" + name + ".ogg")
def pad(d): return np.zeros(int(d * SR))
@sg
def tick(f=2500, hi=9000, d=0.03, a=0.5, dec=0.008):
    n = int(d * SR); return filt(nz(n), f, hi) * np.exp(-np.arange(n) / SR / dec) * a
@sg
def thunk(f=90, d=0.25, a=0.8):
    t = tt(d); return (np.sin(2 * np.pi * f * (1 + 0.8 * np.exp(-t / 0.02)) * t) * np.exp(-t / 0.07) + filt(nz(len(t)), 150, 1500) * np.exp(-t / 0.02) * 0.4) * a
@sg
def bell(m, d=0.8, a=0.4):
    t = tt(d); f = hz(m); return sum(np.sin(2 * np.pi * f * k * t) * np.exp(-t / (0.3 / k)) * w for k, w in ((1, 1), (2.76, 0.5), (5.4, 0.25))) * a
@sg
def beep(m, d=0.08, a=0.4):
    t = tt(d); return np.sin(2 * np.pi * hz(m) * t) * np.clip(t / 0.005, 0, 1) * np.clip((d - t) / 0.01, 0, 1) * a

# ---- shops, doors, money, property
S(reverb(bell(88, 0.7, 0.3) + np.pad(bell(93, 0.9, 0.25), (int(0.12 * SR), 0)), 0.5, 0.15), "shop_bell")
b = pad(0.5); add(b, thunk(70, 0.2, 0.7) + tick(400, 3000, 0.06, 0.5), 0.0); add(b, tick(1500, 6000, 0.04, 0.4), 0.07); S(reverb(b, 0.4, 0.12), "door_open")
b = pad(0.45); add(b, thunk(55, 0.3, 0.9) + tick(300, 2500, 0.08, 0.6, 0.02), 0.0); S(reverb(b, 0.4, 0.12), "door_close")
b = pad(1.2); add(b, tick(2500, 9000, 0.05, 0.6), 0.0); add(b, tick(3000, 10000, 0.04, 0.5), 0.1)
add(b, bell(96, 1.0, 0.45) + bell(103, 1.0, 0.25), 0.28); S(b, "cash_register")
b = pad(1.0)
for k in range(5): add(b, (tick(2500, 9000, 0.05, 0.4, 0.015) + beep(96 + k % 3 * 4, 0.12, 0.25) * np.exp(-tt(0.12) / 0.04)), 0.0 + k * 0.09)
S(reverb(b, 0.4, 0.1), "keys_jingle")
b = pad(0.4); add(b, thunk(120, 0.1, 0.5) + tick(2000, 7000, 0.02, 0.6, 0.004), 0.0); add(b, tick(3000, 9000, 0.02, 0.5, 0.004), 0.12); S(b, "lock_click")

# ---- phone
S(beep(88, 0.07, 0.35) + np.pad(beep(95, 0.09, 0.3), (int(0.05 * SR), 0)), "phone_unlock")
S(beep(100, 0.04, 0.3) + tick(3000, 9000, 0.02, 0.2, 0.004), "phone_tap")
S(beep(95, 0.06, 0.3) + np.pad(beep(88, 0.08, 0.25), (int(0.05 * SR), 0)), "phone_lock")

# ---- police
d = 4.0; t = tt(d); f = 700 + 450 * (0.5 + 0.5 * np.sin(2 * np.pi * t / 1.0 - np.pi / 2)) ** 1.0
ph = 2 * np.pi * np.cumsum(f) / SR; x = filt(np.sign(np.sin(ph)) * 0.5 + np.sin(ph), 300, 4500) * np.clip(t / 0.2, 0, 1) * np.clip((d - t) / 0.4, 0, 1)
S(reverb(x * 0.5, 0.6, 0.15), "siren")
d = 2.5; t = tt(d); sw = 0.5 - 0.5 * np.cos(2 * np.pi * t / 1.0); f = 650 + 500 * sw
ph = 2 * np.pi * np.cumsum(f) / SR; x = filt(np.sin(ph) + 0.4 * np.sin(2 * ph), 300, 4000)
dop = np.where(t < d / 2, 1.0, 1.0)  # pass-by: swell and fade, pitch falls through the middle
f2 = f * (1.15 - 0.3 * np.clip(t / d, 0, 1)); ph2 = 2 * np.pi * np.cumsum(f2) / SR
S(filt(np.sin(ph2) + 0.4 * np.sin(2 * ph2), 300, 4000) * np.sin(np.pi * t / d) ** 2 * 0.5, "siren_pass")
b = pad(0.7); add(b, beep(96, 0.1, 0.5) * 0 + filt(nz(int(0.1 * SR)), 800, 3000) * 0.3 + np.sin(2 * np.pi * 1200 * tt(0.1)) * 0.3, 0.0); add(b, np.sin(2 * np.pi * 1600 * tt(0.1)) * 0.3, 0.14); S(b, "siren_chirp")
# battering ram on a door (raid)
b = pad(1.4)
for at in (0.0, 0.55): add(b, thunk(50, 0.5, 1.0) + tick(300, 3000, 0.12, 0.8, 0.04), at)
add(b, tick(1500, 6000, 0.3, 0.5, 0.1), 1.0); S(reverb(b, 0.6, 0.2), "door_ram")

# ---- street moments
b = pad(1.6); add(b, filt(nz(int(0.4 * SR)), 300, 4000) * np.exp(-tt(0.4) / 0.08) * 1.0 + thunk(60, 0.4, 0.8), 0.0)
for k in range(5): add(b, tick(2500, 9000, 0.04, 0.4, 0.01), 0.05 + k * 0.05 + R.random() * 0.05)
add(b, tick(1200, 5000, 0.3, 0.2, 0.1), 0.35); S(reverb(b, 0.5, 0.12), "fender_crash")
@sg
def horn(m, d=0.5):
    t = tt(d); return filt(np.sign(np.sin(2 * np.pi * hz(m) * t)) * 0.4 + np.sin(2 * np.pi * hz(m + 4) * t) * 0.3, 200, 3000) * np.clip(t / 0.02, 0, 1) * np.clip((d - t) / 0.05, 0, 1)
S(horn(58, 0.35) + np.pad(horn(58, 0.6), (int(0.5 * SR), 0)), "car_horn")
b = pad(2.4); add(b, thunk(80, 0.3, 0.6), 0.0)
t = tt(1.6); ratch = (np.sign(np.sin(2 * np.pi * 14 * t)) > 0) * filt(nz(len(t)), 800, 5000) * 0.5 * np.clip((1.6 - t) / 0.2, 0, 1)
add(b, ratch + np.sin(2 * np.pi * 70 * t) * 0.15, 0.4); add(b, thunk(60, 0.4, 0.9) + tick(500, 4000, 0.15, 0.6, 0.05), 2.0); S(reverb(b, 0.5, 0.15), "tow_winch")

# ---- gigs
b = pad(2.6)
for k in range(3): add(b, beep(81, 0.12, 0.45), k * 0.6)
add(b, beep(93, 0.5, 0.5), 1.8)
t = tt(1.0); f = 50 + 220 * np.clip(t / 0.9, 0, 1); ph = 2 * np.pi * np.cumsum(f) / SR
add(b, filt(np.sin(ph) + 0.5 * np.sin(2 * ph) + 0.3 * np.sign(np.sin(ph)), 40, 1500) * 0.5 * np.clip((1.0 - t) / 0.3, 0, 1), 1.8); S(reverb(b, 0.4, 0.1), "race_start")
b = pad(1.4)
for k in range(4): add(b, tick(2200, 7000, 0.03, 0.5, 0.008), k * 0.12)    # meter ticking up
add(b, bell(100, 0.9, 0.45), 0.55); S(b, "taxi_fare")
b = pad(0.9); add(b, bell(86, 0.6, 0.4), 0.0); add(b, bell(91, 0.7, 0.4), 0.18); S(b, "gig_done")

# ---- rivals
d = 3.2; t = tt(d); f = 42 + 10 * np.clip((t - 0.2) / 1.5, 0, 1); ph = 2 * np.pi * np.cumsum(f) / SR
eng = filt(np.sin(ph) + 0.6 * np.sin(2 * ph) + 0.4 * np.sin(3 * ph), 40, 800) * 0.5 * np.clip(t / 0.5, 0, 1) * np.clip((d - 0.3 - t) / 0.4, 0, 1)
b = eng.copy(); add(b, filt(nz(int(0.5 * SR)), 2500, 9000) * np.exp(-tt(0.5) / 0.15) * 0.25, d - 0.7); add(b, thunk(70, 0.3, 0.7), d - 0.3)
S(reverb(b, 0.5, 0.12), "van_arrive")
d = 3.5; t = tt(d); fire = filt(nz(len(t)), 300, 6000) * (0.4 + 0.6 * np.abs(np.sin(2 * np.pi * t * 7 + np.cumsum(nz(len(t))) * 0.001))) * np.clip(t / 0.3, 0, 1) * np.clip((d - t) / 1.0, 0, 1)
b = fire * 0.35; add(b, filt(nz(int(0.6 * SR)), 100, 1500) * np.exp(-tt(0.6) / 0.12) * 1.0, 0.0)
add(b, bell(70, 0.2, 0.2) * 0, 0.0)
for _ in range(14): add(b, tick(1500, 8000, 0.02, 0.5, 0.004), R.random() * 3.0)
S(reverb(b, 0.6, 0.12), "arson_fire")
b = pad(0.9); add(b, filt(nz(int(0.25 * SR)), 1500, 8000) * np.exp(-tt(0.25) / 0.06) * 0.4, 0.0); add(b, bell(84, 0.7, 0.3), 0.18); S(b, "offer_in")
S(thunk(65, 0.4, 0.9) + np.pad(thunk(55, 0.5, 1.0), (int(0.3 * SR), 0)), "ultimatum")

# ---- supplies, upgrades, raids
b = pad(1.2)
for at in (0.0, 0.3, 0.6): add(b, thunk(100, 0.25, 0.8) + tick(500, 3000, 0.05, 0.4), at)
add(b, filt(nz(int(0.3 * SR)), 1500, 8000) * np.exp(-tt(0.3) / 0.1) * 0.3, 0.85); S(reverb(b, 0.4, 0.12), "supplies_in")
b = pad(1.3)
for k in range(5): add(b, tick(1800, 7000, 0.03, 0.5, 0.01) + beep(80 + k, 0.03, 0.15) * 0, 0.0 + k * 0.1)
for k, m in enumerate((84, 88, 91, 96)): add(b, bell(m, 0.5, 0.3) * 0.6 + beep(m + 12, 0.12, 0.2), 0.55 + k * 0.1)
S(reverb(b, 0.4, 0.1), "upgrade")
b = pad(1.6)
for k in range(3): add(b, thunk(140, 0.12, 0.4) + tick(1800, 8000, 0.08, 0.6, 0.02), k * 0.18)
add(b, np.sin(2 * np.pi * 900 * tt(0.9) * (1 + 0.4 * tt(0.9))) * np.clip((0.9 - tt(0.9)) / 0.3, 0, 1) * 0.25, 0.7); S(reverb(b, 0.4, 0.1), "raid_warning")
b = pad(0.9); add(b, tick(2500, 9000, 0.05, 0.7, 0.01), 0.0); add(b, thunk(110, 0.15, 0.7) + tick(1200, 5000, 0.06, 0.8, 0.012), 0.22); S(reverb(b, 0.4, 0.12), "gun_rack")

# ---- heist stairs
b = pad(1.5)
for k in range(8): add(b, thunk(130 + 6 * (k % 2), 0.08, 0.5) + tick(600, 4000, 0.03, 0.4, 0.008), k * 0.16)
S(reverb(b, 0.5, 0.2), "stairs")
print("done")
