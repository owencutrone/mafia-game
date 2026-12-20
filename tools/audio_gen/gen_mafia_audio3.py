"""Batch 3 (synthesized, CC0): hideout, casino, poker tells, fast-travel bus. New files only.
Run: python3 tools/audio_gen/gen_mafia_audio3.py"""
import os, subprocess, numpy as np
import gen_mafia_audio as g
from gen_mafia_audio import *  # noqa

R3 = np.random.default_rng(3030)
g.rng = R3


def nz(n): return R3.standard_normal(n)
def S(x, name): g.save(np.asarray(x), name)


class Sig(np.ndarray):
    """Array whose + pads to the longer length."""
    def __add__(a, b):
        b = np.asarray(b); a0 = np.asarray(a); n = max(len(a0), len(b)); o = np.zeros(n); o[:len(a0)] += a0; o[:len(b)] += b; return o.view(Sig)
    __radd__ = __add__

def tick(f=2500, hi=9000, d=0.03, a=0.5, dec=0.008): n = int(d * SR); return (filt(nz(n), f, hi) * np.exp(-np.arange(n) / SR / dec) * a).view(Sig)
def thunk(f=90, d=0.25, a=0.8): t = tt(d); return ((np.sin(2 * np.pi * f * (1 + 0.8 * np.exp(-t / 0.02)) * t) * np.exp(-t / 0.07) + filt(nz(len(t)), 150, 1500) * np.exp(-t / 0.02) * 0.4) * a).view(Sig)


# ---------- hideout ----------
def hideout():
    n = int(8 * SR); t = tt(8)  # grow light: 100 Hz mains-style buzz, loops in 8 s
    x = np.sin(2 * np.pi * 100 * t) + 0.5 * np.sin(2 * np.pi * 200 * t) + 0.25 * np.sin(2 * np.pi * 300 * t) + filt(nz(n), 2000, 6000) * 0.02
    S(filt(x, 60, 3000) * 0.4, "ambience/grow_light.ogg")
    b = np.zeros(int(1.0 * SR))  # flicker: stuttering buzz
    for at, d in ((0.0, 0.05), (0.12, 0.03), (0.25, 0.08), (0.45, 0.02)): add(b, np.sin(2 * np.pi * 100 * tt(d)) * 0.6 + tick(1000, 5000, d, 0.4), at)
    S(b, "sfx/light_flicker.ogg")
    d = 1.6; w = filt(nz(int(d * SR)), 1500, 7000) * np.sin(np.pi * tt(d) / d) ** 0.7  # watering
    w *= 0.6 + 0.4 * np.sin(2 * np.pi * tt(d) * 14)
    S(w * 0.5, "sfx/water_plants.ogg")
    b = np.zeros(int(1.2 * SR))  # scissors: 3 snips
    for k in range(3):
        add(b, tick(3000, 11000, 0.04, 0.6, 0.012) + np.sin(2 * np.pi * 4200 * tt(0.04)) * np.exp(-tt(0.04) / 0.01) * 0.2, 0.05 + k * 0.28)
        add(b, tick(2000, 8000, 0.04, 0.35, 0.01), 0.12 + k * 0.28)
    S(b, "sfx/scissors.ogg")
    n = int(0.9 * SR); tp = filt(nz(n), 1200, 9000) * (1 + 0.5 * np.sign(np.sin(2 * np.pi * 70 * tt(0.9)))) * np.clip((0.9 - tt(0.9)) / 0.1, 0, 1)
    S(tp * 0.4, "sfx/box_tape.ogg")
    b = np.zeros(int(1.4 * SR))  # crate stacking: three heavy wood thunks
    for k, at in enumerate((0.0, 0.5, 1.0)): add(b, thunk(110 - 10 * k, 0.3, 0.9) + tick(500, 3000, 0.05, 0.4), at)
    S(reverb(b, 0.5, 0.15), "sfx/crate_stack.ogg")
    b = np.zeros(int(3.0 * SR))  # van loading: sliding door, thumps, door slam
    add(b, filt(nz(int(0.7 * SR)), 300, 3000) * np.sin(np.pi * tt(0.7) / 0.7) * 0.3, 0.0)
    for at in (0.9, 1.4, 1.9): add(b, thunk(80, 0.3, 0.9), at)
    add(b, thunk(60, 0.4, 1.0) + tick(300, 4000, 0.1, 0.7, 0.03), 2.4)
    S(reverb(b, 0.6, 0.15), "sfx/van_load.ogg")
    d = 5.0; t = tt(d)  # van driving off: engine idle -> rev -> fade
    f = 45 + 70 * np.clip((t - 0.5) / 2.5, 0, 1)
    ph = 2 * np.pi * np.cumsum(f) / SR
    eng = (np.sin(ph) + 0.6 * np.sin(2 * ph) + 0.4 * np.sin(3 * ph) + 0.25 * np.sign(np.sin(ph * 0.5))) * 0.4
    eng = filt(eng, 40, 900) * np.clip(1 - np.clip((t - 2.5) / 2.5, 0, 1), 0, 1)
    S(eng * np.clip(t / 0.3, 0, 1), "sfx/van_drive_off.ogg")


# ---------- casino ----------
def casino():
    b = np.zeros(int(2.2 * SR))  # slot machine: whirring ticks, then 3 stops
    at = 0.0
    for k in range(40): add(b, tick(1500, 6000, 0.03, 0.35), at); at += 0.04 + 0.0015 * k
    for k, at2 in enumerate((1.5, 1.75, 2.0)): add(b, thunk(180, 0.1, 0.5) + tick(2000, 8000, 0.03, 0.5), at2)
    S(b, "sfx/slots_spin.ogg")
    b = np.zeros(int(2.4 * SR))  # slots win: rising arpeggio + coin cascade
    for k, m in enumerate((72, 76, 79, 84, 88)): add(b, epiano(m, 0.5, 0.3), k * 0.08)
    for k in range(25): add(b, bell(R3.integers(88, 100), 0.12, 0.05), 0.5 + k * 0.05 + R3.uniform(0, 0.03))
    S(reverb(b, 0.6, 0.15), "sfx/slots_win.ogg")
    b = np.zeros(int(4.0 * SR)); t = tt(4.0)  # roulette: wheel whirr + ball clatter slowing down
    add(b, filt(nz(len(t)), 300, 1500) * 0.1 * np.exp(-t / 3), 0)
    at = 0.2; gap = 0.03
    while at < 3.6: add(b, tick(2500, 9000, 0.03, 0.5) + np.sin(2 * np.pi * 1800 * tt(0.03)) * np.exp(-tt(0.03) / 0.01) * 0.2, at); gap *= 1.12; at += gap
    S(reverb(b, 0.4, 0.1), "sfx/roulette.ogg")
    b = np.zeros(int(0.7 * SR))  # chips
    for at in (0.0, 0.07, 0.15, 0.2, 0.31): add(b, np.sin(2 * np.pi * R3.uniform(1800, 2600) * tt(0.04)) * np.exp(-tt(0.04) / 0.01) * 0.4 + tick(3000, 9000, 0.03, 0.4), at)
    S(b, "sfx/chips.ogg")
    b = np.zeros(int(0.9 * SR))  # card shuffle + deal flick
    for k in range(18): add(b, tick(2000, 8000, 0.03, 0.25, 0.01), k * 0.025 + R3.uniform(0, 0.01))
    S(b, "sfx/cards_shuffle.ogg")
    S(filt(nz(int(0.12 * SR)), 1500, 7000) * np.exp(-tt(0.12) / 0.02) * 0.6, "sfx/card_deal.ogg")
    n = int(12 * SR)  # casino crowd murmur loop
    b = np.zeros(n + 2 * SR)
    for k in range(18):
        d = R3.uniform(1.5, 3); at = R3.uniform(0, 11)
        syl = np.clip(np.sin(2 * np.pi * R3.uniform(3, 5) * tt(d) + R3.uniform(0, 6)), 0, 1)
        add(b, filt(nz(int(d * SR)), 200, 1800) * syl * np.sin(np.pi * tt(d) / d) * 0.25, at)
    b[:n] += filt(nz(n), 60, 400) * 0.15
    for at in (2.5, 6.0, 9.5): add(b, bell(R3.integers(90, 98), 0.1, 0.03), at)
    out = reverb(b, 1.0, 0.2); g.save(out, "ambience/casino.ogg", loop_tail=len(out) - n)
    b = np.zeros(int(4.0 * SR))  # big win: brass fanfare + coin shower
    for k, m in enumerate((60, 64, 67, 72, 76, 79)): add(b, brass(m, 0.5 if k < 5 else 1.8, 0.15, 0.02), k * 0.14)
    for m in (48, 55): add(b, brass(m, 3.0, 0.1, 0.1), 0.8)
    for k in range(50): add(b, bell(R3.integers(86, 102), 0.15, 0.05), 0.8 + k * 0.045 + R3.uniform(0, 0.03))
    S(reverb(b, 0.9, 0.2), "sfx/casino_big_win.ogg")


# ---------- poker tells ----------
def poker():
    n = int(0.5 * SR); t = tt(0.5)  # nervous inhale
    S(filt(nz(n), 600, 3500) * np.sin(np.pi * t / 0.5) ** 2 * 0.35, "sfx/tell_breath.ogg")
    b = np.zeros(int(0.8 * SR))  # finger tap
    for at in (0.0, 0.15, 0.3, 0.45): add(b, thunk(220, 0.08, 0.5) + tick(1000, 4000, 0.02, 0.2), at)
    S(b, "sfx/tell_tap.ogg")
    t = tt(0.9)  # subtle cue: soft two-note rise (not a bell/ring)
    S(np.concatenate([lead(55, 0.3, 0.25), lead(62, 0.5, 0.25)]), "sfx/tell_cue.ogg")
    S(thunk(130, 0.12, 0.5) + tick(800, 4000, 0.03, 0.3), "sfx/poker_knock.ogg")


# ---------- fast-travel bus ----------
def bus():
    d = 6.0; t = tt(d)
    f = 40 + 3 * np.sin(2 * np.pi * 7 * t); ph = 2 * np.pi * np.cumsum(f) / SR
    eng = filt((np.sin(ph) + 0.6 * np.sin(2 * ph) + 0.4 * np.sin(3 * ph) + 0.3 * np.sin(5 * ph)), 40, 600) * 0.5
    b = np.zeros(int(d * SR))
    b += eng * np.clip((t - 1.0) / 0.5, 0, 1) * np.clip((d - t) / 1.5, 0, 1)
    add(b, filt(nz(int(0.8 * SR)), 2500, 9000) * np.sin(np.pi * tt(0.8) / 0.8) ** 0.5 * 0.3, 0.0)   # door hiss
    add(b, filt(nz(int(1.0 * SR)), 2500, 9000) * np.exp(-tt(1.0) / 0.3) * 0.3, d - 1.0)              # brake hiss
    add(b, thunk(70, 0.2, 0.5), 0.9)
    S(reverb(b, 0.5, 0.12), "sfx/bus_travel.ogg")


if __name__ == "__main__":
    hideout(); casino(); poker(); bus()
    os.makedirs(g.PREVIEW, exist_ok=True)
    names = ["light_flicker", "water_plants", "scissors", "box_tape", "crate_stack", "van_load", "van_drive_off", "slots_spin", "slots_win",
             "roulette", "chips", "cards_shuffle", "card_deal", "casino_big_win", "tell_breath", "tell_tap", "tell_cue", "poker_knock", "bus_travel"]
    gap = os.path.join(g.PREVIEW, "gap.wav")
    subprocess.run(["ffmpeg", "-y", "-loglevel", "error", "-f", "lavfi", "-i", "anullsrc=r=44100:cl=mono", "-t", "0.6", gap], check=True)
    with open(os.path.join(g.PREVIEW, "l3.txt"), "w") as fh:
        for n in names: fh.write(f"file '{os.path.abspath(os.path.join(g.ROOT, 'sfx', n + '.ogg'))}'\nfile '{gap}'\n")
    subprocess.run(["ffmpeg", "-y", "-loglevel", "error", "-f", "concat", "-safe", "0", "-i", os.path.join(g.PREVIEW, "l3.txt"), "-ar", "44100", "-b:a", "96k", f"{g.PREVIEW}/mafia_batch3_reel.mp3"], check=True)
    print("done")
