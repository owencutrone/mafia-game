"""Batch 2 of mafia-game audio (synthesized, CC0): night/dawn ambience, gunshots, hits, alarm,
heist music stems, cash/payday and business UI sounds. Run: python3 tools/audio_gen/gen_mafia_audio2.py
Writes only NEW files, so batch 1 files are not re-encoded."""
import os, subprocess, numpy as np
import gen_mafia_audio as g
from gen_mafia_audio import *  # noqa

rng2 = np.random.default_rng(1970)
g.rng = rng2


def nz(n): return rng2.standard_normal(n)


# ---------- ambience: night and dawn (16 s loops) ----------
def amb_night():
    b = g._canvas(); g._bed(b, 50, 300, 0.25, 0.3)
    for at in (0.5, 5.5, 10.5): g._cricket(b, at, 4.0, 0.035, 3900)
    for at in (3.0, 12.0): g._whoosh(b, at, 2.5, 200, 1200, 0.07)
    t = tt(4.0); f = 620 + 220 * np.sin(2 * np.pi * 0.45 * t)
    add(b, np.sin(2 * np.pi * np.cumsum(f) / SR) * np.sin(np.pi * t / 4) ** 2 * 0.02, 7.0)
    g._bark(b, 9.5, 0.07, 330)
    g._loop(b, "night", 1.2, 0.2)


def amb_dawn():
    b = g._canvas(); g._bed(b, 60, 350, 0.15, 0.2)
    for at, f in ((1.0, 3200), (2.4, 3700), (4.1, 3000), (6.0, 3500), (8.5, 3300), (10.2, 3900), (12.0, 3100), (14.0, 3600)):
        for k in range(2 + int(at) % 3):
            t = tt(0.09); add(b, np.sin(2 * np.pi * (f + 300 * k) * t) * np.exp(-t / 0.035) * 0.05, at + k * 0.12)
    g._whoosh(b, 5.0, 3.0, 250, 1400, 0.08)
    g._loop(b, "dawn", 1.0, 0.15)


# ---------- guns ----------
def shot(crack=1.0, boom=1.0, d=0.5, lo=70, tail=0.35):
    n = int(d * SR); t = np.arange(n) / SR
    c = filt(nz(n), 1200, 12000) * np.exp(-t / (0.006 * crack + 0.002)) * 1.0
    th = np.sin(2 * np.pi * np.cumsum(lo * (1 + 2.5 * np.exp(-t / 0.03))) / SR) * np.exp(-t / (0.09 * boom))
    body = filt(nz(n), 150, 2500) * np.exp(-t / (0.04 * boom)) * 0.7
    return c + th * 0.9 + body


def gun(name, **kw):
    for i in range(2):
        x = shot(**kw); out = reverb(np.concatenate([x, np.zeros(int(0.1 * SR))]), kw.get("tail", 0.35) * 2, 0.3)
        g.save(out, f"sfx/{name}_{i}.ogg")


def guns():
    gun("gun_pistol", crack=1.0, boom=0.8, d=0.35, lo=90)
    gun("gun_revolver", crack=1.2, boom=1.3, d=0.5, lo=70)
    gun("gun_shotgun", crack=2.0, boom=2.2, d=0.7, lo=55)
    gun("gun_rifle", crack=1.6, boom=1.5, d=0.6, lo=60, tail=0.6)
    for i in range(2):  # tommy gun: burst of 9 rattling shots
        buf = np.zeros(int(1.6 * SR))
        for k in range(9): add(buf, shot(1.0, 0.6, 0.2, 95 + (k % 3) * 8) * (0.9 - 0.03 * k), k * 0.075 + rng2.uniform(0, 0.006))
        g.save(reverb(buf, 0.8, 0.25), f"sfx/gun_tommy_{i}.ogg")


# ---------- hits, falls, alarm ----------
def hits():
    for i in range(2):
        n = int(0.3 * SR); t = np.arange(n) / SR
        x = np.sin(2 * np.pi * (110 + 30 * i) * t) * np.exp(-t / 0.07) + filt(nz(n), 300, 3000) * np.exp(-t / 0.03) * 0.8
        g.save(x * 0.8, f"sfx/hit_{i}.ogg")
    n = int(0.25 * SR); t = np.arange(n) / SR
    g.save((filt(nz(n), 500, 5000) * np.exp(-t / 0.02) + np.sin(2 * np.pi * 140 * t) * np.exp(-t / 0.05)) * 0.8, "sfx/hit_punch.ogg")
    b = np.zeros(int(1.2 * SR))  # body fall: thump, cloth, thump
    add(b, np.sin(2 * np.pi * np.cumsum(70 * (1 + np.exp(-tt(0.3) / 0.05))) / SR) * np.exp(-tt(0.3) / 0.08) * 0.9, 0.05)
    add(b, filt(nz(int(0.5 * SR)), 200, 2500) * np.sin(np.pi * tt(0.5) / 0.5) * 0.25, 0.0)
    add(b, np.sin(2 * np.pi * 55 * tt(0.4)) * np.exp(-tt(0.4) / 0.1) * 0.8, 0.4)
    g.save(reverb(b, 0.5, 0.2), "sfx/body_fall.ogg")
    d = 4.0; t = tt(d)  # alarm: two-tone wail, loops seamlessly (4 s = 2 cycles)
    f = 780 + 220 * np.sign(np.sin(2 * np.pi * 1.0 * t))
    s = np.sin(2 * np.pi * np.cumsum(f) / SR) + 0.4 * np.sin(4 * np.pi * np.cumsum(f) / SR)
    g.save(filt(s, 300, 4000) * 0.5, "sfx/alarm.ogg")


# ---------- heist music: 3 synced stems, quiet / medium / loud ----------
def heist():
    bpm = 120; beat = 60 / bpm; bars = 8; L = bars * 4 * beat
    line = [38, 38, 41, 38, 45, 38, 44, 41]
    stems = [np.zeros(int((L + 1.2) * SR)) for _ in range(3)]
    for bar in range(bars):
        b0 = bar * 4 * beat
        for i in range(8):
            add(stems[0], bass(line[i] + (1 if bar % 4 == 3 else 0), beat / 2 * 0.85, 0.4), b0 + i * beat / 2)
        for s in range(16):
            if s % 2 == 0: add(stems[0], hat(False, 0.07), b0 + s * beat / 4)
        for n in ((62, 65, 68), (62, 65, 69))[bar % 2]: add(stems[0], epiano(n, 1.6, 0.05), b0)
        for s in (3, 6, 10, 14):
            for n in (62, 65, 68): add(stems[1], clav(n + 12, 0.12, 0.08), b0 + s * beat / 4)
        for k in range(4): add(stems[1], kick(0.7), b0 + k * beat)
        for s in range(16): add(stems[1], hat(False, 0.1), b0 + s * beat / 4 + (0.004 if s % 2 else 0)) if s % 2 else None
        for k in (1, 3): add(stems[2], snare(0.55), b0 + k * beat)
        for n in (50, 57, 62, 65): add(stems[2], brass(n, beat * 1.5, 0.07, 0.01), b0 + (0 if bar % 2 == 0 else 2.5 * beat))
        for s in range(16): add(stems[2], hat(s % 4 == 3, 0.12), b0 + s * beat / 4)
    for i, st in enumerate(stems):
        out = reverb(st, 0.6, 0.1); g.save(out, f"music/heist_{i}.ogg", loop_tail=len(out) - int(L * SR))


# ---------- cash and business ----------
def money():
    b = np.zeros(int(2.0 * SR))  # cash count: fast riffle ticks that speed up
    at = 0.0
    for k in range(34):
        add(b, filt(nz(int(0.03 * SR)), 2500, 9000) * np.exp(-tt(0.03) / 0.008) * 0.5, at); at += 0.09 - 0.0015 * k
    g.save(b, "sfx/cash_count.ogg")
    b = np.zeros(int(2.0 * SR))  # payday: drawer thunk, ding, coin shower
    add(b, kick(0.7), 0.0); add(b, filt(nz(int(0.15 * SR)), 800, 4000) * np.exp(-tt(0.15) / 0.04) * 0.4, 0.02)
    add(b, bell(84, 1.2, 0.18), 0.12)
    for k in range(14): add(b, bell(rng2.integers(88, 100), 0.15, 0.06), 0.35 + k * 0.05 + rng2.uniform(0, 0.03))
    for k, m in enumerate((55, 59, 62, 67)): add(b, epiano(m, 0.8, 0.2), 0.5 + k * 0.1)
    g.save(reverb(b, 0.6, 0.15), "sfx/payday.ogg")
    b = np.zeros(int(0.5 * SR))  # buy: coin + low confirm
    add(b, bell(91, 0.25, 0.2), 0.0); add(b, clav(48, 0.15, 0.4), 0.05)
    g.save(b, "sfx/ui_buy.ogg")
    b = np.zeros(int(0.6 * SR))  # sell: rising two coins
    add(b, bell(86, 0.25, 0.2), 0.0); add(b, bell(93, 0.3, 0.2), 0.1); add(b, clav(55, 0.15, 0.3), 0.02)
    g.save(b, "sfx/ui_sell.ogg")
    b = np.zeros(int(1.8 * SR))  # bad batch: sour falling wobble + low thud
    t = tt(1.4); f = 330 * np.exp(-t / 0.9) * (1 + 0.03 * np.sin(2 * np.pi * 7 * t))
    s = sum(np.sin(2 * np.pi * np.cumsum(f * r) / SR) / k for k, r in ((1, 1), (2, 1.5), (3, 1.06)))
    add(b, filt(s, 80, 1500) * np.clip(t / 0.03, 0, 1) * np.clip((1.4 - t) / 0.3, 0, 1) * 0.35, 0.0)
    add(b, kick(0.8), 1.0)
    g.save(reverb(b, 0.7, 0.2), "sfx/bad_batch.ogg")


if __name__ == "__main__":
    amb_night(); amb_dawn(); guns(); hits(); heist(); money()
    os.makedirs(g.PREVIEW, exist_ok=True)
    R = g.ROOT; names = ["sfx/gun_pistol_0", "sfx/gun_revolver_0", "sfx/gun_shotgun_0", "sfx/gun_tommy_0", "sfx/gun_rifle_0",
                         "sfx/hit_0", "sfx/hit_punch", "sfx/body_fall", "sfx/cash_count", "sfx/payday", "sfx/ui_buy", "sfx/ui_sell", "sfx/bad_batch"]
    gap = os.path.join(g.PREVIEW, "gap.wav")
    subprocess.run(["ffmpeg", "-y", "-loglevel", "error", "-f", "lavfi", "-i", "anullsrc=r=44100:cl=mono", "-t", "0.6", gap], check=True)
    with open(os.path.join(g.PREVIEW, "l2.txt"), "w") as fh:
        for n in names: fh.write(f"file '{os.path.abspath(os.path.join(R, n + '.ogg'))}'\nfile '{gap}'\n")
        fh.write(f"file '{os.path.abspath(os.path.join(R, 'sfx/alarm.ogg'))}'\n")
    subprocess.run(["ffmpeg", "-y", "-loglevel", "error", "-f", "concat", "-safe", "0", "-i", os.path.join(g.PREVIEW, "l2.txt"), "-ar", "44100", "-b:a", "96k", f"{g.PREVIEW}/mafia_batch2_sounds_reel.mp3"], check=True)
    # heist ramp: 8s each of stem0, stem0+1, stem0+1+2
    ins = []
    for i in range(3):
        ins += ["-t", "10", "-i", os.path.join(R, f"music/heist_{i}.ogg")]
    subprocess.run(["ffmpeg", "-y", "-loglevel", "error"] + ins + ["-filter_complex",
        "[0]atrim=0:8,asetpts=N/SR/TB[a];[0][1]amix=2:normalize=0,atrim=0:8,asetpts=N/SR/TB[b];[0][1][2]amix=3:normalize=0,atrim=0:8,asetpts=N/SR/TB[c];[a][b][c]concat=n=3:v=0:a=1",
        "-b:a", "96k", f"{g.PREVIEW}/mafia_heist_ramp.mp3"], check=True)
    for a in ("night", "dawn"):
        subprocess.run(["ffmpeg", "-y", "-loglevel", "error", "-i", os.path.join(R, "ambience", a + ".ogg"), "-b:a", "96k", f"{g.PREVIEW}/mafia_amb_{a}.mp3"], check=True)
    print("done")
