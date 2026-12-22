"""Combat, driving and menu sounds (synthesized, CC0). New files only.
Run: python3 tools/audio_gen/gen_perro_sfx2.py (needs numpy + ffmpeg). Writes sfx/{reload,reload_done,dry_fire,swing,ricochet,glass_break,explosion,tire_screech,car_door,engine_start,menu_confirm,menu_back,menu_error,tab_switch,pickup}.ogg"""
import numpy as np
import gen_mafia_audio as g
from gen_mafia_audio import *  # noqa

R = np.random.default_rng(2006)
g.rng = R
def nz(n): return R.standard_normal(n)
def buf(L): return np.zeros(int(L * SR))
def click(f=2500, d=0.02, a=0.6): t = tt(d); return np.sin(2 * np.pi * f * t) * np.exp(-t / (d / 4)) * a
def tone(f, d, a=0.4): t = tt(d); return np.sin(2 * np.pi * f * t) * np.exp(-t / (d / 3)) * np.clip(t / 0.003, 0, 1) * a

def reload(): b = buf(0.7); add(b, click(1800, 0.04), 0); add(b, filt(nz(2000), 1000, 5000) * 0.2, 0.0); add(b, click(900, 0.05, 0.7), 0.35); save(b, "sfx/reload.ogg")
def reload_done(): b = buf(0.3); add(b, click(1200, 0.03, 0.8), 0); add(b, click(700, 0.06, 0.8), 0.08); save(b, "sfx/reload_done.ogg")
def dry_fire(): save(click(3000, 0.03, 0.7), "sfx/dry_fire.ogg")
def swing(): t = tt(0.25); save(filt(nz(len(t)), 600, 4000) * np.sin(np.pi * t / 0.25) ** 2 * 0.4, "sfx/swing.ogg")
def ricochet(): t = tt(0.5); f = 3000 + 1500 * np.exp(-t * 8); save(np.sin(2 * np.pi * np.cumsum(f) / SR) * np.exp(-t / 0.12) * 0.3 + filt(nz(len(t)), 3000, 9000) * np.exp(-t / 0.02) * 0.3, "sfx/ricochet.ogg")
def glass_break():
    b = buf(1.2); add(b, filt(nz(int(0.15 * SR)), 2000, 10000) * 0.7, 0)
    for at in np.sort(R.uniform(0.05, 0.9, 25)): add(b, tone(R.uniform(3000, 7000), 0.08, 0.2), at)
    save(b, "sfx/glass_break.ogg")
def explosion(): t = tt(2.0); save(filt(nz(len(t)), 0, 400) * np.exp(-t / 0.5) * 1.0 + filt(nz(len(t)), 400, 4000) * np.exp(-t / 0.12) * 0.5 + np.sin(2 * np.pi * 45 * t) * np.exp(-t / 0.6) * 0.6, "sfx/explosion.ogg")
def tire_screech(): t = tt(1.0); save((filt(nz(len(t)), 1500, 5000) * 0.3 + np.sign(np.sin(2 * np.pi * (900 + 80 * np.sin(2 * np.pi * 9 * t)) * t)) * 0.08) * np.clip(t / 0.05, 0, 1) * np.clip((1 - t) / 0.3, 0, 1), "sfx/tire_screech.ogg")
def car_door(): b = buf(0.5); add(b, filt(nz(int(0.08 * SR)), 100, 900) * 0.9, 0); add(b, tone(180, 0.2, 0.5), 0); add(b, click(1500, 0.03, 0.4), 0.02); save(reverb(b, 0.3, 0.1), "sfx/car_door.ogg")
def engine_start():
    t = tt(1.6); rpm = np.where(t < 0.9, 6 + 4 * t, 14 - 6 * np.clip(t - 0.9, 0, 1) / 1)  # crank then catch
    ph = np.cumsum(rpm * 8) / SR * 2 * np.pi; x = (np.sign(np.sin(ph)) * 0.2 + np.sin(ph * 2) * 0.2) * np.clip(t / 0.05, 0, 1) * np.clip((1.6 - t) / 0.4, 0, 1)
    save(filt(x + filt(nz(len(t)), 0, 300) * 0.1, 0, 1500), "sfx/engine_start.ogg")
def menu_confirm(): b = buf(0.3); add(b, tone(660, 0.12), 0); add(b, tone(990, 0.2), 0.08); save(b, "sfx/menu_confirm.ogg")
def menu_back(): b = buf(0.3); add(b, tone(660, 0.1), 0); add(b, tone(440, 0.18), 0.07); save(b, "sfx/menu_back.ogg")
def menu_error(): b = buf(0.35); add(b, tone(180, 0.12, 0.5), 0); add(b, tone(150, 0.18, 0.5), 0.12); save(b, "sfx/menu_error.ogg")
def tab_switch(): save(click(1400, 0.05, 0.5), "sfx/tab_switch.ogg")
def pickup(): b = buf(0.4); [add(b, tone(f, 0.1, 0.3), i * 0.06) for i, f in enumerate((784, 988, 1175))]; save(b, "sfx/pickup.ogg")

if __name__ == "__main__":
    for f in (reload, reload_done, dry_fire, swing, ricochet, glass_break, explosion, tire_screech, car_door, engine_start, menu_confirm, menu_back, menu_error, tab_switch, pickup): f()
