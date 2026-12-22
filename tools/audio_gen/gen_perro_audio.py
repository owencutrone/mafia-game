"""Santo Perro audio (synthesized, CC0): five car-radio loops, the Feast song and Mama Edie's piano motif. New files only.
Run: python3 tools/audio_gen/gen_perro_audio.py   (needs numpy + ffmpeg; same helpers as gen_mafia_audio.py)
Writes assets/audio/music/radio_{wave,calle,reef,reverend,static}.ogg, feast_song.ogg, edie_motif.ogg (the motif plays once, not looped)."""
import numpy as np
import gen_mafia_audio as g
from gen_mafia_audio import *  # noqa

R = np.random.default_rng(2004)
g.rng = R
def nz(n): return R.standard_normal(n)


def wave():  # 98.3 The Wave: 80s synth, A minor, gated pad, arpeggio bass, big snare
    bpm = 108; beat = 60 / bpm; bars = 8; L = bars * 4 * beat; buf = np.zeros(int((L + 2) * SR))
    prog = [(45, (57, 60, 64)), (41, (53, 57, 60)), (48, (60, 64, 67)), (43, (55, 59, 62))]
    for bar in range(bars):
        b0 = bar * 4 * beat; r, ch = prog[bar % 4]
        for i in range(8): add(buf, bass(r + (12 if i % 4 == 2 else 0), beat / 2 * 0.8, 0.45), b0 + i * beat / 2)
        for n in ch: add(buf, organ(n, 4 * beat, 0.05), b0)
        for k in range(4): add(buf, kick(0.8), b0 + k * beat)
        for k in (1, 3): add(buf, snare(0.5), b0 + k * beat)
        for s in range(8): add(buf, hat(s == 7, 0.12), b0 + s * beat / 2)
        if bar >= 2:
            for i, n in enumerate((81, 79, 76, 79)): add(buf, lead(n, beat * 0.9, 0.12), b0 + i * beat)
    out = reverb(buf, 0.9, 0.15); save(out, "music/radio_wave.ogg", loop_tail=len(out) - int(L * SR))


def calle():  # 103.5 La Calle: dembow, trap hats, minor chord stabs, brass
    bpm = 96; beat = 60 / bpm; bars = 8; L = bars * 4 * beat; buf = np.zeros(int((L + 2) * SR))
    for bar in range(bars):
        b0 = bar * 4 * beat; r = (38, 38, 41, 43)[bar % 4]
        for k in range(4): add(buf, kick(0.7), b0 + k * beat)
        for s in (3, 6, 11, 14): add(buf, snare(0.4), b0 + s * beat / 4)
        for s in range(16): add(buf, hat(False, 0.13 if s % 2 == 0 else 0.07), b0 + s * beat / 4)
        for s in (0, 6, 10): add(buf, bass(r, beat * 0.5, 0.55), b0 + s * beat / 4)
        for s in (2, 8, 14):
            for n in (r + 24, r + 27, r + 31): add(buf, clav(n, 0.16, 0.07), b0 + s * beat / 4)
        if bar % 4 == 3: add(buf, brass(r + 31, beat * 1.5, 0.08), b0 + 2 * beat)
    out = reverb(buf, 0.7, 0.12); save(out, "music/radio_calle.ogg", loop_tail=len(out) - int(L * SR))


def reef():  # 105.7 The Reef: sports radio, arena stomp-stomp-clap, brass fanfare, crowd wash
    bpm = 120; beat = 60 / bpm; bars = 4; L = bars * 4 * beat; buf = np.zeros(int((L + 2) * SR))
    for bar in range(bars):
        b0 = bar * 4 * beat
        for k in (0, 1): add(buf, kick(0.9), b0 + k * beat)
        add(buf, snare(0.7), b0 + 2 * beat)
        for n in ((55, 62, 67) if bar % 2 == 0 else (53, 60, 65)): add(buf, brass(n, beat * 1.6, 0.1), b0 + 2.5 * beat)
    crowd = filt(nz(len(buf)), 300, 2500) * (0.05 + 0.03 * np.sin(2 * np.pi * np.arange(len(buf)) / SR / 3))
    out = reverb(buf + crowd, 1.1, 0.2); save(out, "music/radio_reef.ogg", loop_tail=len(out) - int(L * SR))


def reverend():  # THE REVEREND: slow organ, a bell toll
    bpm = 52; beat = 60 / bpm; bars = 4; L = bars * 4 * beat; buf = np.zeros(int((L + 3) * SR))
    for bar in range(bars):
        b0 = bar * 4 * beat; ch = ((45, 52, 57, 60), (43, 50, 55, 59))[bar % 2]
        for n in ch: add(buf, organ(n, 4 * beat, 0.09), b0)
    for at in (0, 2 * beat * 4): add(buf, bell(57, 4.0, 0.18), at)
    out = reverb(buf, 1.8, 0.3); save(out, "music/radio_reverend.ogg", loop_tail=len(out) - int(L * SR))


def static():  # the nameless station: hiss, crackle, a pen on paper, one very low tone
    L = 12.0; n = int(L * SR); t = tt(L)
    x = filt(nz(n), 1500, 9000) * (0.12 + 0.08 * np.sin(2 * np.pi * t / 4)) + np.sin(2 * np.pi * 55 * t) * 0.03
    for at in np.sort(R.uniform(0, L - 0.1, 70)): add(x, filt(nz(int(0.02 * SR)), 2000, 12000) * R.uniform(0.2, 0.6), at)
    for at in np.arange(1.0, L - 1.0, 3.0):  # a pen: short dry scratches
        for k in range(6): add(x, filt(nz(int(0.05 * SR)), 3000, 8000) * np.linspace(0.3, 0, int(0.05 * SR)), at + k * 0.07)
    save(x, "music/radio_static.ogg")


def edie_motif():  # one sad piano phrase, only ever heard when Mama Edie is on screen (C major, slow, ends unresolved)
    beat = 0.8; buf = np.zeros(int(14 * SR))
    phrase = [(0, 64, 1), (1, 67, 1), (2, 69, 2), (4, 67, 1), (5, 64, 1), (6, 62, 2), (8, 60, 1), (9, 62, 1), (10, 64, 3), (13.5, 62, 2)]
    for s, m, d in phrase:
        add(buf, epiano(m, d * beat * 1.8, 0.28) + epiano(m - 12, d * beat * 1.8, 0.1), s * beat)
    out = reverb(buf, 2.0, 0.35); save(out, "music/edie_motif.ogg")


def feast():  # The Feast of Santo Perro: brass, hand percussion, a chanted two-note hook, major, loopable
    bpm = 124; beat = 60 / bpm; bars = 12; L = bars * 4 * beat; buf = np.zeros(int((L + 2) * SR))
    prog = [(48, (60, 64, 67)), (53, (60, 65, 69)), (55, (62, 67, 71)), (48, (60, 64, 67))]
    for bar in range(bars):
        b0 = bar * 4 * beat; r, ch = prog[bar % 4]
        for s in (0, 6, 8, 12): add(buf, bass(r, beat * 0.4, 0.5), b0 + s * beat / 4)
        for k in range(4): add(buf, kick(0.6), b0 + k * beat)
        for s in range(16): add(buf, hat(s % 4 == 2, 0.11 if s % 2 == 0 else 0.06), b0 + s * beat / 4)
        for s in (4, 12): add(buf, snare(0.4), b0 + s * beat / 4)
        for s in (2, 6, 10, 14):
            for n in ch: add(buf, clav(n, 0.15, 0.07), b0 + s * beat / 4)
        if bar >= 4:  # the hook: SAN-to PE-rro
            for i, (n, d) in enumerate(((72, 0.5), (72, 0.5), (74, 1), (72, 1), (69, 1))): add(buf, brass(n + (bar // 8) * 0, d * beat * 0.9, 0.1), b0 + (i * 0.8) * beat)
    out = reverb(buf, 0.8, 0.15); save(out, "music/feast_song.ogg", loop_tail=len(out) - int(L * SR))


if __name__ == "__main__":
    for f in (wave, calle, reef, reverend, static, edie_motif, feast): f()
