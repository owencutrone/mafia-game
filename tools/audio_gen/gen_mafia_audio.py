"""Generates all mafia-game audio from code (no samples: our own, CC0, safe to ship).
Run: python3 tools/audio_gen/gen_mafia_audio.py   (needs numpy + ffmpeg)
Writes small mono OGGs into assets/audio/music and assets/audio/sfx. Previews: PREVIEW_DIR.
"""
import os, subprocess, numpy as np

SR = 44100
ROOT = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "..", "assets", "audio")
PREVIEW = os.environ.get("PREVIEW_DIR", "/tmp/mafia_previews")
rng = np.random.default_rng(70)


def hz(m): return 440.0 * 2 ** ((m - 69) / 12)
def tt(d): return np.arange(int(d * SR)) / SR


def env(n, a, d):
    e = np.exp(-(np.arange(n) / SR) / d)
    na = max(1, int(a * SR)); e[:na] *= np.linspace(0, 1, na)
    return e


def filt(x, lo=0, hi=SR / 2):
    X = np.fft.rfft(x); f = np.fft.rfftfreq(len(x), 1 / SR); g = np.ones_like(f)
    if lo > 0: g *= 1 / (1 + (lo / np.maximum(f, 1)) ** 4)
    if hi < SR / 2: g *= 1 / (1 + (f / hi) ** 4)
    return np.fft.irfft(X * g, len(x))


def noise(n): return rng.standard_normal(n)


def add(buf, sig, at):
    i = int(at * SR); j = min(len(buf), i + len(sig))
    if 0 <= i < len(buf): buf[i:j] += sig[: j - i]


def reverb(x, length=1.2, mix=0.2):
    n = int(length * SR)
    ir = filt(noise(n) * np.exp(-np.arange(n) / SR / (length / 5)), 250, 5000)
    ir /= np.sqrt(np.sum(ir ** 2))
    m = len(x) + n
    wet = np.fft.irfft(np.fft.rfft(x, m) * np.fft.rfft(ir, m), m)
    dry = np.zeros(m); dry[: len(x)] = x
    return dry * (1 - mix) + wet * mix * 3


# ---------- instruments ----------
def epiano(m, d=0.9, amp=0.3):
    t = tt(d); f = hz(m)
    mod = np.sin(2 * np.pi * f * t) * 1.6 * np.exp(-t / 0.35)
    body = np.sin(2 * np.pi * f * t + mod) * np.exp(-t / 0.7)
    tine = np.sin(2 * np.pi * f * 14 * t) * np.exp(-t / 0.02) * 0.25
    e = np.clip((d - t) / 0.08, 0, 1) * np.clip(t / 0.003, 0, 1)
    return (body + tine) * e * amp


def bass(m, d=0.3, amp=0.5):
    t = tt(d); f = hz(m)
    x = sum(np.sin(2 * np.pi * f * k * t) / k for k in range(1, 8))
    x = filt(x, 0, 500 + 1500 * np.exp(-t.mean() * 0))
    return x * env(len(t), 0.004, d / 2.5) * amp * np.clip((d - t) / 0.03, 0, 1)


def clav(m, d=0.14, amp=0.25):
    t = tt(d); f = hz(m)
    x = sum(np.sin(2 * np.pi * f * k * t) / k ** 0.7 for k in range(1, 12))
    return filt(x, 400, 5000) * env(len(t), 0.001, 0.04) * amp


def kick(amp=0.8):
    t = tt(0.3); f = 50 + 110 * np.exp(-t / 0.025)
    return np.sin(2 * np.pi * np.cumsum(f) / SR) * env(len(t), 0.001, 0.09) * amp


def snare(amp=0.5):
    t = tt(0.22)
    return (filt(noise(len(t)), 1500, 9000) * env(len(t), 0.001, 0.05) + 0.5 * np.sin(2 * np.pi * 190 * t) * env(len(t), 0.001, 0.04)) * amp


def hat(open_=False, amp=0.18):
    d = 0.2 if open_ else 0.05
    return filt(noise(int(d * SR)), 7000) * env(int(d * SR), 0.0005, d / 3) * amp


def brass(m, d=0.5, amp=0.3, att=0.04):
    t = tt(d); f = hz(m) * (1 + 0.004 * np.sin(2 * np.pi * 5.5 * t))
    ph = 2 * np.pi * np.cumsum(f) / SR
    x = sum(np.sin(k * ph) / k for k in range(1, 14))
    x = filt(x, 120, 2500)
    return x * np.clip(t / att, 0, 1) * np.clip((d - t) / 0.12, 0, 1) * amp


def lead(m, d, amp=0.22):
    t = tt(d); f = hz(m) * (1 + 0.008 * np.sin(2 * np.pi * 5.2 * t) * np.clip(t / 0.3, 0, 1))
    ph = 2 * np.pi * np.cumsum(f) / SR
    x = np.sin(ph) + 0.3 * np.sin(2 * ph) + 0.1 * np.sin(3 * ph)
    return x * np.clip(t / 0.03, 0, 1) * np.clip((d - t) / 0.1, 0, 1) * amp


def bell(m, d=2.5, amp=0.3):
    t = tt(d); f = hz(m)
    x = sum(a * np.sin(2 * np.pi * f * r * t) * np.exp(-t / dd) for r, a, dd in [(1, 1, d / 2), (2.76, .5, d / 4), (5.4, .25, d / 8), (8.9, .1, d / 12)])
    return x * amp


def organ(m, d, amp=0.2):
    t = tt(d); f = hz(m)
    x = sum(np.sin(2 * np.pi * f * k * t) / k for k in (1, 2, 3, 4, 6))
    return x * np.clip(t / 0.05, 0, 1) * np.clip((d - t) / 0.3, 0, 1) * amp


# ---------- output ----------
def save(x, path, loop_tail=0):
    if loop_tail:  # fold the reverb tail back onto the start so the loop is seamless
        n = len(x) - loop_tail
        x = x[:n] + np.pad(x[n:], (0, max(0, n - loop_tail)))[:n] if loop_tail <= n else x[:n]
    pk = np.max(np.abs(x)) or 1
    x = np.tanh(x / pk * 1.3) * 0.85
    pcm = (x * 32767).astype("<i2").tobytes()
    out = os.path.join(ROOT, path)
    os.makedirs(os.path.dirname(out), exist_ok=True)
    subprocess.run(["ffmpeg", "-y", "-loglevel", "error", "-f", "s16le", "-ar", str(SR), "-ac", "1", "-i", "-", "-c:a", "libvorbis", "-q:a", "3", out], input=pcm, check=True)
    return x


def variants(name, fn, n=3):
    for i in range(n):
        save(fn(i), f"sfx/{name}_{i}.ogg")


# ---------- music ----------
def swing(step, beat, s=0.18):  # step = 16th index; delay odd 16ths
    return step * beat / 4 + (s * beat / 4 if step % 2 else 0)


def title():
    bpm = 96; beat = 60 / bpm; bars = 8
    L = bars * 4 * beat; buf = np.zeros(int((L + 2) * SR))
    chords = [[50, 53, 57, 60, 64], [50, 53, 57, 60, 64], [43, 59, 62, 65, 69], [46, 62, 65, 68, 72]]  # Dm9 Dm9 G9 Bb9
    roots = [38, 38, 31, 34]
    for bar in range(bars):
        c = chords[bar % 4]; r = roots[bar % 4]; b0 = bar * 4 * beat
        # bass line (funk 16ths)
        for s, o in [(0, 0), (3, 12), (6, 0), (8, 0), (10, 7), (12, 0), (14, 10)]:
            add(buf, bass(r + o, 0.22), b0 + swing(s, beat))
        # comping chops
        for s in (2, 5, 8, 11, 14):
            for n in c: add(buf, epiano(n + (12 if s == 5 else 0), 0.35, 0.08), b0 + swing(s, beat))
        # drums
        for s in (0, 7, 10): add(buf, kick(), b0 + swing(s, beat))
        for s in (4, 12): add(buf, snare(), b0 + swing(s, beat))
        for s in range(16): add(buf, hat(s == 14, 0.15 if s % 4 == 0 else 0.09), b0 + swing(s, beat))
    # melody on bars 4-7 (D minor pentatonic, lazy)
    mel = [(0, 69, 3), (4, 72, 2), (6, 74, 4), (12, 72, 2), (16, 69, 3), (20, 67, 2), (22, 65, 6), (30, 62, 2)]
    for i, (s, m, d) in enumerate(mel):
        add(buf, lead(m + 12 if i > 3 else m, d * beat / 2, 0.2), 16 * beat + s * beat / 2)
    # slow brass swell on last two bars
    for n in (50, 57, 62): add(buf, brass(n, 6 * beat, 0.05, 1.5), 24 * beat)
    out = reverb(buf, 1.0, 0.15)
    save(out, "music/title.ogg", loop_tail=len(out) - int(L * SR))
    return out


def chase():
    bpm = 144; beat = 60 / bpm; bars = 8
    L = bars * 4 * beat; buf = np.zeros(int((L + 1.5) * SR))
    line = [38, 38, 41, 38, 43, 38, 44, 43]  # tense minor with b5-ish chromatic
    for bar in range(bars):
        b0 = bar * 4 * beat
        for i in range(8):
            add(buf, bass(line[i] + (0 if bar < 6 else 1), beat / 2 * 0.9, 0.5), b0 + i * beat / 2)
        for k in range(4): add(buf, kick(0.9), b0 + k * beat)
        for k in (1, 3): add(buf, snare(0.55), b0 + k * beat)
        for s in range(16): add(buf, hat(False, 0.16 if s % 2 == 0 else 0.1), b0 + s * beat / 4)
        for s in (3, 6, 11, 14):  # stabs
            for n in ((62, 65, 68) if bar % 2 == 0 else (61, 65, 68)): add(buf, clav(n + 12, 0.12, 0.09), b0 + s * beat / 4)
        if bar >= 4:  # rising siren-like tension
            t = tt(4 * beat); f = hz(74) * (1 + 0.25 * (bar - 4) / 4) * (1 + 0.06 * np.sign(np.sin(2 * np.pi * 1.2 * t)))
            add(buf, np.sin(2 * np.pi * np.cumsum(f) / SR) * 0.035, b0)
    out = reverb(buf, 0.6, 0.1)
    save(out, "music/chase.ogg", loop_tail=len(out) - int(L * SR))
    return out


def city_ambient():
    L = 32.0; n = int(L * SR); buf = np.zeros(n + 3 * SR)
    hum = filt(noise(n), 40, 220) * 0.9  # low city rumble
    t = tt(L)
    hum *= 0.7 + 0.3 * np.sin(2 * np.pi * t / L * 2)
    buf[:n] += hum
    for at in (3, 11, 19, 27):  # traffic swooshes
        d = 3.0; tr = filt(noise(int(d * SR)), 300, 1800) * np.sin(np.pi * tt(d) / d) ** 2 * 0.35
        add(buf, tr, at + rng.uniform(-1, 1))
    for at, d in ((7.5, 1.1), (22.0, 0.9)):  # far-off taxi horn
        tt_ = tt(d); h = (np.sin(2 * np.pi * 392 * tt_) + np.sin(2 * np.pi * 494 * tt_)) * 0.5
        add(buf, filt(h, 300, 1500) * np.clip(tt_ / 0.03, 0, 1) * np.clip((d - tt_) / 0.1, 0, 1) * 0.06, at)
    for at in (15.0,):  # distant siren
        d = 3.5; tt_ = tt(d); f = 700 + 250 * np.sin(2 * np.pi * 0.6 * tt_)
        add(buf, np.sin(2 * np.pi * np.cumsum(f) / SR) * np.sin(np.pi * tt_ / d) ** 2 * 0.025, at)
    for at, m in ((0, 50), (8, 53), (16, 48), (24, 55)):  # warm sleepy pad
        d = 9.0; add(buf, (epiano(m, 5, 0.09) + epiano(m + 7, 5, 0.06)), at)
    out = reverb(buf, 1.6, 0.25)
    save(out, "music/city_ambient.ogg", loop_tail=len(out) - int(L * SR))
    return out


# ---------- sfx ----------
def sfx():
    variants("ui_click", lambda i: clav(60 + 2 * i + 12, 0.1, 0.5))
    variants("ui_hover", lambda i: clav(79 + i, 0.05, 0.2))
    save(np.concatenate([epiano(67, 0.12, 0.4) + 0, epiano(74, 0.25, 0.4)]), "sfx/ui_open.ogg")
    save(np.concatenate([epiano(74, 0.1, 0.4), epiano(67, 0.22, 0.4)]), "sfx/ui_close.ogg")
    # pop-up alert (phone-call / news flash)
    b = np.zeros(int(0.8 * SR))
    for k, m in enumerate((72, 72, 76)): add(b, bell(m, 0.6, 0.3), k * 0.13)
    save(b, "sfx/popup.ogg")
    # job success: brass + epiano major sting
    b = np.zeros(int(1.8 * SR))
    for k, m in enumerate((62, 66, 69, 74)): add(b, epiano(m, 0.5, 0.35), k * 0.09)
    for m in (50, 57, 62, 66): add(b, brass(m, 1.1, 0.12), 0.3)
    add(b, bass(38, 0.8, 0.6), 0.3); add(b, bell(86, 1.2, 0.12), 0.4)
    save(reverb(b, 0.8, 0.2), "sfx/job_success.ogg")
    # job fail: falling minor, low brass
    b = np.zeros(int(2.2 * SR))
    for k, m in enumerate((69, 65, 62, 57)): add(b, epiano(m, 0.6, 0.35), k * 0.18)
    for m in (38, 45, 50, 53): add(b, brass(m, 1.4, 0.13, 0.15), 0.7)
    add(b, kick(0.9), 0.7)
    save(reverb(b, 1.0, 0.25), "sfx/job_fail.ogg")
    # chase cue: sharp tense sting
    b = np.zeros(int(1.6 * SR))
    for k in range(4): add(b, kick(0.8), k * 0.2)
    for m in (62, 68): add(b, brass(m, 1.0, 0.12, 0.01), 0.6)
    for k, m in enumerate((74, 73, 74, 73)): add(b, clav(m + 12, 0.15, 0.25), 0.05 + k * 0.2)
    save(reverb(b, 0.6, 0.15), "sfx/chase_cue.ogg")
    # letter-home: paper rustle + pen scratch + soft piano
    b = np.zeros(int(3.0 * SR))
    add(b, filt(noise(int(0.5 * SR)), 2500, 9000) * np.sin(np.pi * tt(0.5) / 0.5) ** 2 * 0.15, 0.0)
    for k in range(7): add(b, filt(noise(int(0.09 * SR)), 3000, 8000) * np.sin(np.pi * tt(0.09) / 0.09) * 0.12, 0.7 + k * 0.17)
    for k, m in enumerate((62, 65, 69, 67)): add(b, epiano(m, 1.0, 0.18), 0.6 + k * 0.5)
    save(reverb(b, 1.2, 0.25), "sfx/letter_home.ogg")
    # letter stamp / seal / send
    b = np.zeros(int(0.8 * SR)); add(b, kick(0.8), 0); add(b, filt(noise(int(0.1 * SR)), 500, 3000) * env(int(0.1 * SR), 0.001, 0.03) * 0.5, 0)
    save(b, "sfx/letter_seal.ogg")
    # funeral: tolling bell + organ minor chord
    b = np.zeros(int(7 * SR))
    for k in range(3): add(b, bell(50, 2.8, 0.45), k * 2.0)
    for m in (50, 53, 57): add(b, organ(m, 6.0, 0.12), 0.3)
    save(reverb(b, 2.0, 0.35), "sfx/funeral.ogg")
    # funeral soft bell only (for UI beats)
    save(bell(50, 2.5, 0.5), "sfx/funeral_bell.ogg")
    # phone ringtone for in-game calls: classic double-ring, deliberately unlike any ambience
    r = np.zeros(int(3.2 * SR))
    for st in (0.0, 1.6):
        for k in range(2):
            d = 0.4; t = tt(d); a = (np.sin(2 * np.pi * 440 * t) + np.sin(2 * np.pi * 480 * t)) * (0.6 + 0.4 * np.sign(np.sin(2 * np.pi * 22 * t)))
            add(r, a * np.clip(t / 0.01, 0, 1) * np.clip((d - t) / 0.02, 0, 1) * 0.4, st + k * 0.5)
    save(r, "sfx/phone_ring.ogg")
    # money / pay-the-family
    b = np.zeros(int(0.7 * SR))
    for k, m in enumerate((84, 88, 91)): add(b, bell(m, 0.4, 0.25), k * 0.07)
    save(b, "sfx/cash.ogg")



# ---------- district ambience (16 s loops, quiet, mono) ----------
AL = 16.0


def _canvas(): return np.zeros(int((AL + 2) * SR))


def _loop(buf, name, rev=0.8, mix=0.12):
    out = reverb(buf, rev, mix) if rev else buf
    save(out, f"ambience/{name}.ogg", loop_tail=len(out) - int(AL * SR))


def _bed(buf, lo, hi, amp, wob=0.0):
    n = int(AL * SR); x = filt(noise(n), lo, hi) * amp
    if wob: x *= 1 + wob * np.sin(2 * np.pi * tt(AL) / AL * 3)
    buf[:n] += x


def _whoosh(buf, at, d, lo, hi, amp):
    n = int(d * SR); add(buf, filt(noise(n), lo, hi) * np.sin(np.pi * np.arange(n) / n) ** 2 * amp, at)


def _horn(buf, at, d=0.5, f1=392, f2=494, amp=0.07):
    t = tt(d); h = (np.sin(2 * np.pi * f1 * t) + np.sin(2 * np.pi * f2 * t)) * 0.5
    add(buf, filt(h, 300, 1500) * np.clip(t / 0.02, 0, 1) * np.clip((d - t) / 0.06, 0, 1) * amp, at)


def _murmur(buf, at, d, amp):
    n = int(d * SR); t = tt(d)
    syl = np.clip(np.sin(2 * np.pi * rng.uniform(3, 5) * t + rng.uniform(0, 6)), 0, 1)
    v = filt(noise(n), 250, 1400) * syl * np.sin(np.pi * t / d) * amp
    add(buf, v, at)


def _bark(buf, at, amp=0.18, f0=420):
    d = 0.22; t = tt(d); f = f0 * (1 - 0.35 * t / d)
    ph = 2 * np.pi * np.cumsum(f) / SR
    x = sum(np.sin(k * ph) / k for k in range(1, 12))
    x = filt(x, 200, 1800) * 0.7 + filt(noise(len(t)), 600, 2500) * 0.25
    add(buf, x * np.clip(t / 0.01, 0, 1) * np.exp(-t / 0.09) * amp, at)


def _cricket(buf, at, d, amp=0.03, f=4300):
    t = tt(d); pulse = (np.sin(2 * np.pi * 28 * t) > 0.2).astype(float)
    add(buf, np.sin(2 * np.pi * f * t) * pulse * np.sin(np.pi * t / d) * amp, at)


def _gull(buf, at, amp=0.06):
    d = 0.7; t = tt(d); f = 1500 + 700 * np.sin(np.pi * t / d) - 300 * t / d + 60 * np.sin(2 * np.pi * 18 * t)
    ph = 2 * np.pi * np.cumsum(f) / SR
    add(buf, (np.sin(ph) + 0.3 * np.sin(2 * ph)) * np.sin(np.pi * t / d) ** 1.5 * amp, at)


def _clank(buf, at, amp=0.12):
    d = 0.5; t = tt(d); f = rng.uniform(300, 700)
    x = sum(np.sin(2 * np.pi * f * r * t) * np.exp(-t / (0.12 / r)) for r in (1, 2.4, 4.1, 6.3))
    add(buf, x * amp * 0.4, at)


def ambience():
    # downtown: dense traffic bed, horns, crowd murmur
    b = _canvas(); _bed(b, 60, 400, 0.5, 0.2)
    for at in np.arange(0.5, 15, 1.7): _whoosh(b, at, 2.2, 250, 1600, 0.12)
    for at, f in ((3.0, 392), (9.4, 330), (12.0, 440)): _horn(b, at, 0.35, f, f * 1.25)
    for at in np.arange(1, 15, 3): _murmur(b, at, 2.0, 0.18)
    _loop(b, "downtown")
    # harbor: water, gulls, foghorn, creaking ropes
    b = _canvas(); _bed(b, 100, 900, 0.18, 0.5)
    for at in np.arange(0, 16, 2.6): _whoosh(b, at, 2.4, 150, 700, 0.12)
    for at in (2.0, 6.3, 6.9, 12.5): _gull(b, at)
    t = tt(3.2); fh = np.sin(2 * np.pi * 98 * t) + 0.5 * np.sin(2 * np.pi * 196 * t) + 0.3 * np.sin(2 * np.pi * 147 * t)
    add(b, filt(fh, 60, 600) * np.sin(np.pi * t / 3.2) ** 1.5 * 0.10, 8.5)
    _loop(b, "harbor", 1.2, 0.2)
    # industrial: machine hum, clanks, distant train rumble
    b = _canvas(); n = int(AL * SR); tr = tt(AL)
    b[:n] += (np.sin(2 * np.pi * 60 * tr) + 0.5 * np.sin(2 * np.pi * 120 * tr)) * 0.1 + filt(noise(n), 40, 250) * 0.4
    for at in (1.0, 2.2, 5.5, 9.0, 9.7, 13.0): _clank(b, at)
    _whoosh(b, 10, 4.0, 40, 220, 0.5)
    _loop(b, "industrial", 1.0, 0.18)
    # suburbs: birds-ish quiet, dogs, mower hum, crickets
    b = _canvas(); _bed(b, 80, 500, 0.06)
    for at in (2.0, 2.45, 2.9, 9.0, 9.4): _bark(b, at, 0.2, 380 if at < 5 else 480)
    for at in (5.0, 12.5): _cricket(b, at, 2.5)
    for at, f in ((4.0, 3100), (7.2, 3500), (13.8, 2900)):
        for k in range(3): add(b, lead(0, 0.01, 0) if False else np.sin(2 * np.pi * (f + 400 * k) * tt(0.08)) * np.exp(-tt(0.08) / 0.03) * 0.04, at + k * 0.11)
    _loop(b, "suburbs", 1.0, 0.15)
    # rough: low hum, distant siren, shouts, glass clink
    b = _canvas(); _bed(b, 50, 300, 0.3, 0.3)
    t = tt(4.0); f = 650 + 250 * np.sin(2 * np.pi * 0.5 * t)
    add(b, np.sin(2 * np.pi * np.cumsum(f) / SR) * np.sin(np.pi * t / 4.0) ** 2 * 0.03, 5.0)
    for at in (2.0, 10.5): _murmur(b, at, 1.2, 0.3)
    _bark(b, 12.0, 0.12, 300)
    _loop(b, "rough", 0.9, 0.15)
    # boonies: wind, crickets, owl, far dog
    b = _canvas(); _bed(b, 80, 700, 0.2, 0.6)
    for at in (0.5, 6.0, 11.0): _cricket(b, at, 4.0, 0.04)
    for at in (3.0, 3.7): add(b, lead(60 if at < 3.5 else 56, 0.45, 0.12), at)
    _bark(b, 13.0, 0.08, 350); _bark(b, 13.4, 0.08, 350)
    _loop(b, "boonies", 1.4, 0.2)
    # street (shop districts): light traffic, chatter, shop bell, footsteps
    b = _canvas(); _bed(b, 60, 450, 0.3, 0.2)
    for at in (1.0, 8.0): _whoosh(b, at, 2.5, 250, 1500, 0.1)
    for at in (3.0, 7.0, 12.0): _murmur(b, at, 2.2, 0.2)
    _horn(b, 10.2, 0.3, 330, 415, 0.05)
    _loop(b, "street")


def railyard():
    """Train yard: diesel idle, a freight train clacking past, brake hiss, distant horn and bell."""
    b = _canvas(); n = int(AL * SR); tr = tt(AL)
    b[:n] += (np.sin(2 * np.pi * 48 * tr) + 0.4 * np.sin(2 * np.pi * 96 * tr)) * 0.07 + filt(noise(n), 30, 200) * 0.35
    # a freight train passes: wheel clacks speed up, peak, then fade
    for k, at in enumerate(np.arange(2.0, 11.0, 0.32 - 0.0)):
        amp = 0.10 * np.sin(np.pi * (at - 2.0) / 9.0) ** 1.2
        _clank(b, float(at), amp)
        _clank(b, float(at) + 0.11, amp * 0.7)
    _whoosh(b, 3.0, 7.0, 60, 400, 0.35)
    for at in (12.5, 14.6): _whoosh(b, at, 1.6, 2500, 6000, 0.10)   # air brakes hiss
    _horn(b, 1.0, 1.4, 196, 247, 0.07)
    _horn(b, 13.0, 0.6, 196, 247, 0.05)
    for at in np.arange(12.0, 16.0, 0.55): add(b, bell(84, 0.5, 0.05), float(at))  # crossing bell
    _loop(b, "railyard", 1.2, 0.2)


def previews():
    os.makedirs(PREVIEW, exist_ok=True)
    for f, src in (("title", "music/title.ogg"), ("city_ambient", "music/city_ambient.ogg"), ("chase", "music/chase.ogg")):
        subprocess.run(["ffmpeg", "-y", "-loglevel", "error", "-stream_loop", "1", "-i", os.path.join(ROOT, src), "-b:a", "96k", f"{PREVIEW}/mafia_{f}.mp3"], check=True)
    for a in ("downtown", "harbor", "industrial", "suburbs", "rough", "boonies", "street"):
        subprocess.run(["ffmpeg", "-y", "-loglevel", "error", "-i", os.path.join(ROOT, "ambience", a + ".ogg"), "-t", "8", f"{PREVIEW}/amb_{a}.wav"], check=True)
    with open(os.path.join(PREVIEW, "a.txt"), "w") as fh:
        for a in ("downtown", "harbor", "industrial", "suburbs", "rough", "boonies", "street"): fh.write(f"file '{PREVIEW}/amb_{a}.wav'\n")
    subprocess.run(["ffmpeg", "-y", "-loglevel", "error", "-f", "concat", "-safe", "0", "-i", os.path.join(PREVIEW, "a.txt"), "-ar", "44100", "-b:a", "96k", f"{PREVIEW}/mafia_district_ambience.mp3"], check=True)
    names = ["ui_click_0", "ui_open", "popup", "job_success", "job_fail", "chase_cue", "letter_home", "letter_seal", "funeral", "cash"]
    lst = os.path.join(PREVIEW, "l.txt")
    with open(lst, "w") as fh:
        for n in names:
            fh.write(f"file '{os.path.abspath(os.path.join(ROOT, 'sfx', n + '.ogg'))}'\n")
            fh.write(f"file '{os.path.abspath(os.path.join(PREVIEW, 'gap.wav'))}'\n")
    subprocess.run(["ffmpeg", "-y", "-loglevel", "error", "-f", "lavfi", "-i", "anullsrc=r=44100:cl=mono", "-t", "0.6", f"{PREVIEW}/gap.wav"], check=True)
    subprocess.run(["ffmpeg", "-y", "-loglevel", "error", "-f", "concat", "-safe", "0", "-i", lst, "-ar", "44100", "-ac", "1", "-b:a", "96k", f"{PREVIEW}/mafia_sounds_reel.mp3"], check=True)


if __name__ == "__main__":
    import sys
    if sys.argv[1:] == ["railyard"]:
        railyard(); print("done"); sys.exit(0)
    sfx(); title(); chase(); city_ambient(); ambience(); previews()
    print("done")
