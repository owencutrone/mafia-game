#!/usr/bin/env python3
"""Business Empire audio (synthesized, CC0). numpy + ffmpeg only. New files only.
Run from tools/audio_gen: python3 gen_business_audio.py
Writes music/biz_0..3 (growth tiers: trailer lo-fi -> empire swagger), ambience/{warehouse,office,staff_chatter},
sfx/{coin_drop,coin_stack,till_ding,stage_up,hire_bell,fire_thud,dice_roll,jackpot_bells,coin_payout,forklift_beep,printer,phone_ring_office}."""
import numpy as np
import gen_mafia_audio as g
from gen_mafia_audio import *  # noqa

R = np.random.default_rng(1971); g.rng = R
def nz(n): return R.standard_normal(n)
def buf(L): return np.zeros(int(L * SR))
def tone(f, d, a=0.3): t = tt(d); return np.sin(2 * np.pi * f * t) * np.exp(-t / (d / 3)) * np.clip(t / 0.003, 0, 1) * a
def metal(f, d=0.5, a=0.3):
    t = tt(d); return sum(np.sin(2 * np.pi * f * r * t) / (i + 1) for i, r in enumerate((1, 2.76, 5.4, 8.9))) * np.exp(-t / (d / 5)) * a
def crackle(L, a=0.04):
    x = np.zeros(int(L * SR))
    for i in R.integers(0, len(x) - 60, int(L * 18)): x[i:i + 30] += R.standard_normal(30) * a * R.uniform(0.3, 1)
    return x

# ---------- music: 4 tiers, 8 bars each, loops ----------
CH = [(57, 60, 64, 67), (53, 57, 60, 64), (50, 53, 57, 60), (52, 56, 59, 62)]  # Am7 Fmaj7 Dm7 E7
def tier(n, bpm, name):
    beat = 60 / bpm; bar = 4 * beat; L = bar * 8 + 1.5; b = buf(L)
    for i in range(8):
        ch = CH[i % 4]; at = i * bar
        if n == 0:  # trailer: dusty keys, no drums but a soft pulse, vinyl crackle
            for j, m in enumerate(ch): add(b, epiano(m + 12, 2.4, 0.16), at + j * 0.03)
            add(b, bass(ch[0] - 24, bar * 0.9, 0.3), at)
            for k in (0, 2.5): add(b, kick(0.25), at + k * beat)
        elif n == 1:  # hustle: head-nod boom bap, clav
            for k in range(8): add(b, hat(False, 0.1), at + k * beat / 2 + (beat / 7 if k % 2 else 0))
            for k in (0, 2.5): add(b, kick(0.5), at + k * beat)
            for k in (1, 3): add(b, snare(0.3), at + k * beat)
            for j, m in enumerate(ch): add(b, clav(m + 12, 0.3, 0.14), at + j * beat / 2)
            for k in (0, 1.5, 2, 3): add(b, bass(ch[0] - 24, beat * 0.5, 0.35), at + k * beat)
        elif n == 2:  # distributor: brass stabs over a driving groove
            for k in range(8): add(b, hat(k % 4 == 3, 0.12), at + k * beat / 2)
            for k in range(4): add(b, kick(0.55), at + k * beat)
            for k in (1, 3): add(b, snare(0.4), at + k * beat)
            for k in (0, 1.5, 2.5): [add(b, brass(m + 12, beat * 0.4, 0.12), at + k * beat) for m in ch[:3]]
            for k in range(8): add(b, bass(ch[0] - 24 + (7 if k % 4 == 3 else 0), beat * 0.4, 0.38), at + k * beat / 2)
        else:  # empire: swagger, full band, lead line and bells
            for k in range(16): add(b, hat(k % 4 == 3, 0.13), at + k * beat / 4)
            for k in range(4): add(b, kick(0.65), at + k * beat)
            for k in (1, 3): add(b, snare(0.5), at + k * beat)
            for k in (0, 0.75, 1.5, 2.5, 3.25): [add(b, brass(m + 12, beat * 0.5, 0.14), at + k * beat) for m in ch]
            for k in range(8): add(b, bass(ch[0] - 24 + (12 if k % 4 == 3 else 0), beat * 0.4, 0.42), at + k * beat / 2)
            for j, m in enumerate((ch[3], ch[2], ch[1], ch[3])): add(b, lead(m + 24, beat * 0.9, 0.16), at + j * beat)
            if i % 4 == 0: add(b, bell(ch[0] + 24, 3, 0.15), at)
    if n == 0: b += crackle(L)
    b = reverb(b, 0.8, 0.12)
    save(b, f"music/biz_{n}.ogg", loop_tail=int(1.5 * SR))

# ---------- ambience loops (8 s) ----------
AL = 8
def loopfade(x):
    f = SR // 2; x = x.copy(); w = np.linspace(0, 1, f); x[:f] = x[:f] * w + x[-f:] * (1 - w); return x[:-f]
def amb(name, x): save(loopfade(x), f"ambience/{name}.ogg"); 
def murmur(c, amp, seed):
    r = np.random.default_rng(seed); x = np.zeros(int(AL * SR))
    for _ in range(c):  # little "syllable" babble bursts: staff chatter
        at = r.uniform(0, AL - 1); d = r.uniform(0.3, 0.9); f0 = r.uniform(110, 240); t = tt(d)
        v = sum(np.sin(2 * np.pi * f0 * k * t * (1 + 0.04 * np.sin(2 * np.pi * r.uniform(3, 6) * t))) / k for k in range(1, 6))
        syl = 0.5 + 0.5 * np.sin(2 * np.pi * r.uniform(3.5, 6) * t) ** 2
        x[int(at * SR):int(at * SR) + len(t)] += filt(v, 200, 2500) * syl * np.hanning(len(t)) * amp
    return x
def warehouse():
    n = int(AL * SR); t = np.arange(n) / SR
    x = filt(nz(n), 0, 120) * 0.5 + np.sin(2 * np.pi * 60 * t) * 0.08 + filt(nz(n), 1500, 4000) * 0.02
    for at in R.uniform(0.5, AL - 1, 3): add(x, metal(R.uniform(300, 700), 0.8, 0.06), at)           # distant clank
    for at in (2.0, 5.2): [add(x, tone(2400, 0.12, 0.05), at + k * 0.3) for k in range(3)]            # forklift beeps
    x += murmur(4, 0.03, 5)
    amb("warehouse", reverb(x, 1.5, 0.25)[:n])
def office():
    n = int(AL * SR); t = np.arange(n) / SR
    x = np.sin(2 * np.pi * 120 * t) * 0.03 + filt(nz(n), 0, 300) * 0.15 + murmur(5, 0.04, 9)
    for at in R.uniform(0.3, AL - 0.5, 14): add(x, filt(nz(int(0.02 * SR)), 2000, 6000) * 0.12, at)    # keyboard ticks
    for at in (3.1,): add(x, tone(1500, 0.5, 0.05), at)
    amb("office", x)
def staff_chatter(): amb("staff_chatter", murmur(14, 0.09, 21) + filt(nz(int(AL * SR)), 0, 400) * 0.03)

# ---------- sfx ----------
def coin_drop(): b = buf(0.7); [add(b, metal(f, 0.25, 0.25), at) for f, at in ((4200, 0), (3500, 0.09), (4800, 0.17), (3900, 0.3))]; save(reverb(b, 0.2, 0.1), "sfx/coin_drop.ogg")
def coin_stack(): b = buf(0.5); [add(b, metal(R.uniform(3000, 5000), 0.12, 0.2), k * 0.04) for k in range(7)]; save(b, "sfx/coin_stack.ogg")
def till_ding(): b = buf(0.9); add(b, filt(nz(int(0.1 * SR)), 800, 5000) * 0.5, 0); add(b, bell(1568, 0.8, 0.3)[:int(0.8 * SR)], 0.08); save(b, "sfx/till_ding.ogg")
def stage_up(): b = buf(1.8); [add(b, brass(m, 0.45, 0.2), i * 0.14) for i, m in enumerate((60, 64, 67, 72))]; add(b, brass(72, 0.9, 0.25), 0.6); [add(b, bell(m, 1.0, 0.15), 0.6) for m in (84, 91)]; save(reverb(b, 1.0, 0.18), "sfx/stage_up.ogg")
def hire_bell(): b = buf(0.8); add(b, bell(1175, 0.7, 0.3)[:int(0.7 * SR)], 0); add(b, bell(1568, 0.6, 0.2)[:int(0.6 * SR)], 0.12); save(b, "sfx/hire_bell.ogg")
def fire_thud(): b = buf(0.7); add(b, tone(95, 0.3, 0.7), 0); add(b, filt(nz(int(0.2 * SR)), 100, 900) * 0.4, 0); add(b, tone(190, 0.2, 0.3), 0.18); save(b, "sfx/fire_thud.ogg")
def dice_roll(): b = buf(0.9); [add(b, filt(nz(int(0.03 * SR)), 1200, 5000) * 0.5 * (1 - k / 11), k * 0.07 + (0.02 * k * k / 11)) for k in range(11)]; add(b, tone(400, 0.1, 0.2), 0.75); save(b, "sfx/dice_roll.ogg")
def jackpot_bells(): b = buf(2.2); [add(b, bell(m, 1.2, 0.2)[:int(1.2 * SR)], i * 0.11) for i, m in enumerate((72, 76, 79, 84, 79, 84, 88))]; [add(b, metal(R.uniform(3500, 5500), 0.12, 0.18), 0.9 + k * 0.035) for k in range(25)]; save(reverb(b, 0.8, 0.15), "sfx/jackpot_bells.ogg")
def coin_payout(): b = buf(1.5); [add(b, metal(R.uniform(3200, 5200), 0.14, 0.2), k * 0.045 + R.uniform(0, 0.01)) for k in range(30)]; add(b, filt(nz(int(1.4 * SR)), 2000, 7000) * 0.04, 0); save(b, "sfx/coin_payout.ogg")
def forklift_beep(): b = buf(1.0); [add(b, tone(2400, 0.14, 0.3), k * 0.4) for k in range(3)]; save(b, "sfx/forklift_beep.ogg")
def printer(): b = buf(1.0); [add(b, filt(nz(int(0.04 * SR)), 800, 4000) * 0.3, 0.05 + k * 0.045) for k in range(18)]; save(b, "sfx/printer.ogg")
def phone_ring_office(): b = buf(1.6); [add(b, tone(f, 0.08, 0.2), at) for at in (0, 0.12, 0.24, 0.36, 0.9, 1.02, 1.14, 1.26) for f in (1400, 1700)]; save(b, "sfx/phone_ring_office.ogg")

if __name__ == "__main__":
    for n, bpm in enumerate((72, 86, 98, 106)): tier(n, bpm, n)
    for f in (warehouse, office, staff_chatter, coin_drop, coin_stack, till_ding, stage_up, hire_bell, fire_thud, dice_roll,
              jackpot_bells, coin_payout, forklift_beep, printer, phone_ring_office): f()
