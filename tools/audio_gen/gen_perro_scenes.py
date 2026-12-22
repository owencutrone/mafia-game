"""Santo Perro scene beds (synthesized, CC0): five mood loops that sit under cutscenes by location, plus story sfx.
Run: python3 tools/audio_gen/gen_perro_scenes.py   (needs numpy + ffmpeg). Writes music/bed_{warm,tense,club,sacred,sport}.ogg and sfx/{clippers,church_bell,crowd_cheer,heartbeat,sizzle,monitor_beep}.ogg. New files only."""
import numpy as np
import gen_mafia_audio as g
from gen_mafia_audio import *  # noqa

R = np.random.default_rng(2005)
g.rng = R
def nz(n): return R.standard_normal(n)
def mk(L): return np.zeros(int((L + 3) * SR))
def fin(buf, name, L, rv=(1.2, 0.2)): out = reverb(buf, *rv); save(out, name, loop_tail=len(out) - int(L * SR))


def warm():  # the Terrace, Mama Edie's, the barbershop: slow warm electric piano, C major, gentle bass
    beat = 0.75; bars = 8; L = bars * 4 * beat; buf = mk(L)
    prog = [(48, (64, 67, 71)), (45, (64, 69, 72)), (41, (65, 69, 72)), (43, (62, 67, 71))]
    for bar in range(bars):
        b0 = bar * 4 * beat; r, ch = prog[bar % 4]
        add(buf, bass(r - 12, beat * 1.8, 0.4), b0); add(buf, bass(r - 12, beat * 1.8, 0.3), b0 + 2 * beat)
        for i, n in enumerate(ch): add(buf, epiano(n, beat * 3, 0.14), b0 + i * beat * 0.5)
        if bar % 2: add(buf, epiano(ch[2] + 5, beat * 2, 0.1), b0 + 3 * beat)
    fin(buf, "music/bed_warm.ogg", L)


def tense():  # warehouses, cisterns, garage roofs: low drone, tritone pulse, sparse ticks
    L = 16.0; buf = mk(L); t = tt(L + 3)
    buf += (np.sin(2 * np.pi * 55 * t) * 0.18 + np.sin(2 * np.pi * 58.3 * t) * 0.12) * (0.7 + 0.3 * np.sin(2 * np.pi * t / 8))
    for k in range(16): add(buf, bass(33 if k % 4 else 39, 0.6, 0.3), k * 1.0)
    for at in (1.5, 5.0, 9.5, 13.0): add(buf, bell(81, 3.0, 0.05), at)
    for at in np.arange(0, L, 0.5): add(buf, hat(False, 0.05), at)
    fin(buf, "music/bed_tense.ogg", L, (1.6, 0.3))


def club():  # nightclubs and the Strip: muffled four on the floor with a bass line, as heard through a wall
    bpm = 118; beat = 60 / bpm; bars = 8; L = bars * 4 * beat; buf = mk(L)
    for bar in range(bars):
        b0 = bar * 4 * beat; r = (36, 36, 39, 34)[bar % 4]
        for k in range(4): add(buf, kick(0.9), b0 + k * beat)
        for s in range(8): add(buf, hat(s % 2 == 1, 0.12), b0 + s * beat / 2)
        for s in (1, 3, 5, 7): add(buf, bass(r, beat * 0.4, 0.5), b0 + s * beat / 2)
        add(buf, snare(0.4), b0 + beat); add(buf, snare(0.4), b0 + 3 * beat)
        if bar >= 4:
            for n in (r + 36, r + 39, r + 43): add(buf, clav(n, 0.2, 0.07), b0 + 1.5 * beat)
    buf = filt(buf, 0, 2200)  # through the wall
    fin(buf, "music/bed_club.ogg", L, (0.9, 0.2))


def sacred():  # funeral home, church, chapel: slow organ with a far bell
    beat = 1.2; bars = 4; L = bars * 4 * beat; buf = mk(L)
    for bar in range(bars):
        b0 = bar * 4 * beat; ch = ((45, 52, 57, 64), (41, 48, 57, 60), (43, 50, 55, 62), (45, 52, 57, 64))[bar]
        for n in ch: add(buf, organ(n, 4 * beat, 0.08), b0)
    add(buf, bell(57, 5.0, 0.12), 0); add(buf, bell(52, 5.0, 0.1), 8 * beat)
    fin(buf, "music/bed_sacred.ogg", L, (2.0, 0.35))


def sport():  # stadium and locker room: marching drums, brass, crowd wash
    bpm = 112; beat = 60 / bpm; bars = 8; L = bars * 4 * beat; buf = mk(L)
    for bar in range(bars):
        b0 = bar * 4 * beat
        for k in (0, 1, 2, 3): add(buf, kick(0.6) if k % 2 == 0 else snare(0.5), b0 + k * beat)
        for s in range(8): add(buf, hat(False, 0.1), b0 + s * beat / 2)
        n = (60, 60, 62, 64)[bar % 4]
        add(buf, brass(n, beat * 0.5, 0.1), b0); add(buf, brass(n + 7, beat * 1.5, 0.1), b0 + beat * 1.5)
    crowd = filt(nz(len(buf)), 300, 2500) * (0.04 + 0.02 * np.sin(2 * np.pi * np.arange(len(buf)) / SR / 4))
    fin(buf + crowd, "music/bed_sport.ogg", L, (1.0, 0.2))


def clippers():  # barber clippers: buzzing hum for 2.5 s
    t = tt(2.5); x = (np.sign(np.sin(2 * np.pi * 110 * t)) * 0.08 + np.sin(2 * np.pi * 220 * t) * 0.06 + filt(nz(len(t)), 2000, 6000) * 0.05)
    x *= (1 + 0.3 * np.sin(2 * np.pi * 7 * t)) * np.clip(t / 0.1, 0, 1) * np.clip((2.5 - t) / 0.2, 0, 1); save(x, "sfx/clippers.ogg")


def church_bell():
    buf = np.zeros(int(6 * SR))
    for i, at in enumerate((0, 1.6, 3.2)): add(buf, bell(55, 3.0, 0.4), at)
    save(reverb(buf, 1.5, 0.3), "sfx/church_bell.ogg")


def crowd_cheer():
    t = tt(3.0); env = np.clip(t / 0.4, 0, 1) * np.exp(-np.clip(t - 1.2, 0, None) / 0.8)
    x = filt(nz(len(t)), 400, 3000) * env * 0.3
    for at in R.uniform(0.2, 1.8, 14): add(x, filt(nz(int(0.03 * SR)), 1500, 5000) * 0.5, at)  # claps
    save(x, "sfx/crowd_cheer.ogg")


def heartbeat():
    buf = np.zeros(int(3.2 * SR))
    for at in (0, 0.55, 1.4, 1.95, 2.8): add(buf, kick(0.7 if at in (0, 1.4, 2.8) else 0.4), at)
    save(filt(buf, 0, 220), "sfx/heartbeat.ogg")


def sizzle():
    t = tt(3.0); x = filt(nz(len(t)), 3000, 11000) * (0.15 + 0.1 * np.sin(2 * np.pi * t * 1.3)) * np.clip(t / 0.3, 0, 1) * np.clip((3 - t) / 0.5, 0, 1)
    for at in R.uniform(0, 2.8, 40): add(x, filt(nz(int(0.01 * SR)), 2000, 9000) * 0.8, at)
    save(x, "sfx/sizzle.ogg")


def monitor_beep():
    t = tt(0.12); b = np.sin(2 * np.pi * 1000 * t) * np.clip((0.12 - t) / 0.02, 0, 1) * 0.5
    buf = np.zeros(int(2.4 * SR))
    for at in (0, 1.2): add(buf, b, at)
    save(buf, "sfx/monitor_beep.ogg")


if __name__ == "__main__":
    for f in (warm, tense, club, sacred, sport, clippers, church_bell, crowd_cheer, heartbeat, sizzle, monitor_beep): f()
