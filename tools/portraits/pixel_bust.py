#!/usr/bin/env python3
"""Hand-pixeled busts (48x64 grid, drawn directly in pixels, then 2x -> 96x128 PNG).
Style: asymmetric face, hue-shifted 4-step skin ramp, warm rim light on the right, dark outline on the outside only.
Cast data comes from make_portraits.py (CAST). Writes assets/portraits/<id>_<mood>.png and <id>.png (neutral).
Usage: python3 tools/portraits/pixel_bust.py [sheet.png]   (needs Pillow)"""
import os, sys, random, glob
from PIL import Image, ImageDraw
HERE = os.path.dirname(os.path.abspath(__file__))
src = open(os.path.join(HERE, "make_portraits.py")).read()
ns = {}
exec(src[:src.index("def face_svg")], ns)
CAST, SKIN = ns["CAST"], ns["SKIN"]
OUT = os.path.join(HERE, "..", "..", "assets", "portraits")
W, H = 48, 64
OUTLINE = "#1e120c"; RIM = "#ffb35a"

def rgb(h):
    h = h.lstrip("#")
    if len(h) == 3: h = "".join(ch * 2 for ch in h)
    return tuple(int(h[i:i+2], 16) for i in (0, 2, 4))
def hx(t): return "#%02x%02x%02x" % tuple(max(0, min(255, int(v))) for v in t)
def mix(a, b, t): a, b = rgb(a), rgb(b); return hx(tuple(a[i] + (b[i] - a[i]) * t for i in range(3)))
def ramp(c):  # shadow cooler/purple, light warmer/yellow
    return [mix(mix(c, "#000000", .25), "#5a3a6a", .35), mix(c, "#5a3a6a", .18), c, mix(c, "#ffe0a0", .38)]

class Cv:
    def __init__(s): s.p = {}
    def px(s, x, y, c):
        if 0 <= x < W and 0 <= y < H: s.p[(x, y)] = c
    def r(s, x, y, w, h, c):
        for j in range(h):
            for i in range(w): s.px(x + i, y + j, c)
    def has(s, x, y): return (x, y) in s.p

def head_halfwidth(y, c):
    """Half-width of the head at row y (head spans y 10..40)."""
    narrow = 1 if c["skin"] and c.get("fem") else 0
    t = (y - 10) / 30.0
    if t < 0: return 0
    prof = [8, 10, 11, 11.5, 11.5, 11.5, 11, 11, 10.5, 10, 9.5, 8.5, 7.5, 6]  # by t in 14 steps
    k = min(13, int(t * 14))
    return prof[k] - narrow * 1.2

def draw(cid, c, mood):
    cv = Cv(); rnd = random.Random(hash(cid) & 0xffff)
    sk = ramp(SKIN[c["skin"]]); hair = c["hair"]; hr = ramp(hair); out = c["outfit"]; orr = ramp(out)
    ex = c.get("extras", []); st = c["style"]; face = c.get("face", "none"); hat = c.get("hat", "none") or "none"
    kid = c.get("kid"); fem = st in ("long", "bun") and face == "none" and (c["collar"] == "blouse" or "lips" in ex)
    c = dict(c, fem=fem)
    dy = 6 if kid else 0  # kids sit lower/smaller
    # --- hair back layer (long)
    if st == "long":
        for y in range(12, 52):
            hw = 14 if y < 44 else 13
            for x in range(24 - hw, 24 + hw):
                cv.px(x, y, hr[1] if x > 24 else hr[0])
    # --- shoulders / suit
    for y in range(45 + dy, 64):
        t = (y - 45 - dy)
        hw = min(21, 12 + t * 1.4)
        for x in range(int(24 - hw), int(24 + hw) + 1):
            cv.px(x, y, orr[0] if x < 15 else orr[1] if x < 19 else orr[3] if x > 39 else orr[2])
    if "pinstripe" in ex:
        for x in range(8, 41, 4):
            for y in range(48 + dy, 64): cv.px(x, y, mix(out, "#cfcfe0", .35)) if cv.has(x, y) else None
    # --- neck
    cv.r(20, 38 + dy, 9, 10, sk[0]); cv.r(20, 38 + dy, 3, 9, mix(sk[0], "#000", .2))
    # --- collar / shirt
    col = c["collar"]; acc = c["accent"]
    if col == "tie":
        for i in range(8): cv.r(24 - 2 - i // 2 * 0 - (8 - i) // 2, 46 + dy + i, ((8 - i) // 2) * 2 + 4 - 0, 1, "#f4ead0") if False else None
        cv.r(19, 46 + dy, 10, 3, "#f4ead0"); cv.r(20, 49 + dy, 8, 2, "#f4ead0"); cv.r(21, 51 + dy, 6, 2, "#f4ead0")
        cv.r(23, 47 + dy, 3, 2, acc); cv.r(23, 49 + dy, 3, 12, acc); cv.r(24, 49 + dy, 1, 12, mix(acc, "#fff", .3)); cv.r(23, 59 + dy, 3, 1, mix(acc, "#000", .3))
    elif col == "open":
        cv.r(19, 46 + dy, 10, 2, sk[1]); cv.r(20, 48 + dy, 8, 2, sk[1]); cv.r(21, 50 + dy, 6, 2, sk[0]); cv.r(18, 45 + dy, 2, 3, orr[1]); cv.r(28, 45 + dy, 2, 3, orr[3])
        if "chain" in ex: cv.r(21, 48 + dy, 6, 1, "#e9c46a"); cv.r(23, 49 + dy, 2, 1, "#e9c46a")
    elif col == "blouse":
        cv.r(19, 46 + dy, 10, 3, sk[1]); cv.r(21, 49 + dy, 6, 2, sk[0]); cv.r(17, 45 + dy, 4, 5, acc); cv.r(27, 45 + dy, 4, 5, mix(acc, "#fff", .25))
    elif col == "bowtie":
        cv.r(19, 46 + dy, 10, 4, "#f4ead0"); cv.r(20, 46 + dy, 3, 3, "#c0392b"); cv.r(26, 46 + dy, 3, 3, "#c0392b"); cv.r(23, 47 + dy, 2, 2, "#8a2a20")
    elif col == "priest":
        cv.r(19, 46 + dy, 10, 5, "#15151c"); cv.r(22, 46 + dy, 4, 2, "#f5f5f0")
    if "apron" in ex: cv.r(14, 52 + dy, 20, 12, acc); cv.r(14, 52 + dy, 20, 1, mix(acc, "#fff", .3))
    if "badge" in ex: cv.r(30, 52 + dy, 3, 3, "#e9c46a")
    if "hawaiian" in ex:
        for i in range(10): cv.px(10 + rnd.randrange(28), 50 + dy + rnd.randrange(14), "#f4ead0")
    # --- head
    top = 10 + dy
    for y in range(top, 41 + dy):
        hw = head_halfwidth(y - dy, c)
        if kid: hw *= .88
        for x in range(int(round(24 - hw)), int(round(24 + hw))):
            cv.px(x, y, sk[2])
    ys = range(top, 41 + dy)
    # shading: left shadow band, right light, under-hair shadow, jaw shadow
    for y in ys:
        xs = [x for (x, yy) in cv.p if yy == y and cv.p[(x, yy)] == sk[2]]
        if not xs: continue
        x0, x1 = min(xs), max(xs)
        for x in xs:
            if x - x0 < 3: cv.px(x, y, sk[1])
            if x - x0 < 1: cv.px(x, y, sk[0])
            if x1 - x < 3: cv.px(x, y, sk[3])
        if y > 36 + dy:
            for x in xs: cv.px(x, y, sk[1] if x > 24 else sk[0])
    ex_y = 22 + dy
    # ears
    cv.r(12, ex_y, 2, 5, sk[1]); cv.r(34, ex_y, 2, 5, sk[2]); cv.px(12, ex_y + 1, sk[0])
    if "earring" in ex: cv.px(34, ex_y + 5, "#e9c46a"); cv.px(34, ex_y + 6, "#e9c46a")
    if "hoops" in ex: cv.r(34, ex_y + 5, 1, 3, "#e9c46a"); cv.r(12, ex_y + 5, 1, 3, "#e9c46a")
    # nose
    cv.r(23, ex_y + 3, 2, 6, sk[3]); cv.r(22, ex_y + 8, 4, 2, sk[0]); cv.r(24, ex_y + 9, 1, 1, sk[0]); cv.px(21, ex_y + 5, sk[1])
    if c.get("sunburn") or "sunburn" in ex:
        cv.r(15, ex_y + 5, 4, 3, "#e0705a"); cv.r(29, ex_y + 5, 4, 3, "#e0705a"); cv.r(22, ex_y + 3, 4, 3, "#e0705a")
    if mood == "happy": cv.r(16, ex_y + 6, 3, 2, mix(sk[2], "#ff6a6a", .35)); cv.r(30, ex_y + 6, 3, 2, mix(sk[2], "#ff6a6a", .35))
    # eyes (asymmetric: right eye one px higher, slightly bigger)
    almond = c.get("eye") == "almond"
    def eye(x, y, big):
        wh = "#f6ecd8"
        if mood == "happy" and not "glasses" in ex and False: pass
        if almond:
            cv.r(x, y + 1, 5, 2, wh); cv.r(x + 1, y, 3, 1, wh) if mood != "angry" else None
        else:
            cv.r(x, y, 5, 3, wh) if big else cv.r(x, y, 4, 3, wh)
        px_ = x + (2 if mood != "angry" else 1) + (0 if big else 0)
        cv.r(px_, y + (1 if almond else 0), 2, 2 if not almond else 2, "#1c1410"); cv.px(px_, y + (1 if almond else 0), "#3a2a22")
        cv.r(x, y - 1 if not almond else y, 5 if big else 4, 1, sk[0]) if not almond else None  # lid shadow
        if mood == "happy":  # smiling eyes: lower lid pushes up
            cv.r(x, y + (2 if not almond else 2), 5, 1, sk[1])
    eye(16, ex_y, False); eye(27, ex_y - 1, True)
    if c.get("bags"): cv.r(16, ex_y + 3, 4, 1, sk[0]); cv.r(27, ex_y + 2, 5, 1, sk[0])
    # brows
    bc = hr[0] if hair not in ("#cfcfcf", "#e8e8e8", "#e0e0e0", "#d8d8d8", "#bdbdbd", "#d0d0d0") else "#8a8a90"
    thick = 2 if c.get("brow") else 1
    if mood == "angry":
        for i in range(5): cv.r(15 + i, ex_y - 3 + i // 2 + (0), 1, thick, bc)
        for i in range(5): cv.r(27 + i, ex_y - 5 + (4 - i) // 2, 1, thick, bc)
    elif mood == "happy":
        cv.r(15, ex_y - 3, 2, thick, bc); cv.r(17, ex_y - 4, 3, thick, bc); cv.r(27, ex_y - 5, 3, thick, bc); cv.r(30, ex_y - 4, 2, thick, bc)
    else:
        cv.r(15, ex_y - 3, 5, thick, bc); cv.r(27, ex_y - 4, 5, thick, bc); cv.px(31, ex_y - 3, bc)
    if "scar" in ex:
        for i in range(7): cv.px(30 + i // 3, ex_y - 3 + i, "#d98a7a")
    # glasses
    if "glasses" in ex:
        fc = "#2a2020"
        for x0 in (15, 26):
            cv.r(x0, ex_y - 1, 7, 1, fc); cv.r(x0, ex_y + 4, 7, 1, fc); cv.r(x0, ex_y - 1, 1, 6, fc); cv.r(x0 + 6, ex_y - 1, 1, 6, fc)
        cv.r(22, ex_y, 4, 1, fc); cv.px(16, ex_y, "#cfe8f0"); cv.px(27, ex_y, "#cfe8f0")
    # mouth
    my = 33 + dy
    lipc = "#b0404a" if "lips" in ex else mix(sk[0], "#6a2a2a", .6)
    if mood == "neutral":
        cv.r(20, my, 8, 1, lipc); cv.r(21, my + 1, 6, 1, mix(lipc, sk[2], .5) if "lips" not in ex else "#c8505a"); cv.px(19, my - (0), sk[1])
    elif mood == "happy":
        cv.r(19, my - 1, 1, 1, lipc); cv.r(29, my - 2, 1, 1, lipc); cv.r(20, my, 9, 1, "#f6ecd8" if "lips" not in ex else "#f6ecd8"); cv.r(21, my + 1, 7, 1, lipc); cv.r(20, my - 1, 1, 1, lipc); cv.r(28, my - 1, 1, 1, lipc)
    else:
        cv.r(20, my + 1, 8, 1, lipc); cv.r(19, my + 2, 1, 1, lipc); cv.r(28, my + 2, 1, 1, lipc); cv.r(21, my, 6, 1, mix(lipc, "#000", .4))
    if "cigar" in ex: cv.r(26, my + 1, 8, 2, "#8a5a2a"); cv.r(33, my + 1, 2, 2, "#e76f51")
    # facial hair
    fh = hr[1]
    if face in ("stache", "goatee"):
        cv.r(18, my - 3, 12, 2, fh); cv.r(17, my - 2, 2, 3, fh); cv.r(29, my - 2, 2, 3, fh); cv.r(19, my - 3, 5, 1, hr[0])
    if face == "goatee": cv.r(21, my + 2, 6, 4, fh)
    if face == "beard":
        for y in range(my - 4, 41 + dy):
            for x in range(14, 34):
                if cv.has(x, y) and (y > my - 1 or x < 18 or x > 30) and cv.p[(x, y)] in sk: cv.px(x, y, fh)
        cv.r(18, my - 3, 12, 2, fh); cv.r(20, my, 8, 1, lipc)
    if face == "stubble":
        for _ in range(55):
            x, y = 14 + rnd.randrange(20), my - 3 + rnd.randrange(9 + dy)
            if cv.has(x, y) and cv.p[(x, y)] in sk and not (20 <= x <= 28 and y == my): cv.px(x, y, mix(sk[0], hair, .5))
    # hair top
    hy = top
    if st == "bald":
        cv.r(13, hy + 11, 2, 7, hr[1]); cv.r(34, hy + 11, 2, 7, hr[2]); 
        cv.r(20, hy + 1, 5, 1, sk[3]); cv.r(22, hy + 2, 3, 1, sk[3])  # shine
    else:
        base_w = {"short": 1, "slick": 0, "messy": 0, "bun": 1, "side": 0, "long": 0}[st]
        for y in range(hy - 2, hy + 8):
            hw = head_halfwidth(max(y, top) - dy, c) + 1.2
            for x in range(int(round(24 - hw)), int(round(24 + hw))):
                if y < hy + 2 or (y < hy + 5 and (x < 17 or x > 31)) or (y < hy + 8 and (x < 14 or x > 33)):
                    cv.px(x, y, hr[2] if x > 24 else hr[1])
        # highlight and part
        cv.r(26, hy - 1, 6, 1, hr[3]); cv.r(28, hy, 4, 1, hr[3])
        if st == "side": cv.r(18, hy + 2, 12, 1, hr[0]); cv.r(14, hy + 3, 12, 2, hr[1]); cv.px(18, hy + 3, hr[0])
        if st == "slick":
            for y in range(hy + 1, hy + 5): cv.r(15, y, 18, 1, hr[1] if y % 2 else hr[2])
            cv.r(22, hy, 8, 1, hr[3])
        if st == "messy":
            for _ in range(9): cv.px(13 + rnd.randrange(22), hy - 3 + rnd.randrange(4), hr[rnd.randrange(1, 4)])
            cv.r(14, hy + 3, 20, 2, hr[1]); cv.r(20, hy + 4, 3, 3, hr[2]); cv.r(30, hy + 3, 3, 3, hr[1])
        if st == "bun":
            cv.r(20, hy - 8, 8, 7, hr[2]); cv.r(21, hy - 9, 6, 1, hr[2]); cv.r(24, hy - 8, 3, 3, hr[3]); cv.r(20, hy - 3, 8, 1, hr[0])
        if st == "long":
            cv.r(11, hy + 6, 3, 28, hr[1]); cv.r(34, hy + 6, 3, 28, hr[2])
            cv.r(14, hy + 2, 8, 7, hr[1]); cv.r(22, hy + 3, 12, 4, hr[2])
    if "flower" in ex: cv.r(13, hy + 5, 3, 3, "#f4f0e4"); cv.px(14, hy + 6, "#e9c46a")
    # hat
    hc = c.get("hatc")
    if hat not in ("none",):
        defs = {"fedora": "#2a2530", "cap": c.get("accent", "#a63d2f"), "flat": "#c9a86a", "flatcap": "#6a5a3a", "beanie": "#7a3a3a", "copcap": "#1f2a4a", "helmet": "#e8e8e0", "wide": "#d8c080", "paper": "#f4f0e4", "furhat": "#5a4030"}
        hcc = hc or defs.get(hat, "#3a3030"); hrp = ramp(hcc)
        if hat in ("fedora", "wide"):
            ww = 20 if hat == "fedora" else 23
            cv.r(24 - ww, hy + 3, ww * 2, 3, hrp[1]); cv.r(24 - ww + 1, hy + 2, ww * 2 - 2, 1, hrp[2]); cv.r(24 + 2, hy + 3, ww - 2, 1, hrp[3])
            cv.r(12, hy - 8, 24, 10, hrp[2]); cv.r(12, hy - 8, 5, 10, hrp[0]); cv.r(30, hy - 8, 6, 10, hrp[3]); cv.r(14, hy - 9, 20, 1, hrp[3]); cv.r(22, hy - 8, 4, 2, hrp[0])
            cv.r(12, hy - 1, 24, 2, c["accent"]); cv.r(12, hy - 1, 24, 1, mix(c["accent"], "#fff", .25))
        elif hat in ("cap", "flatcap", "flat", "copcap", "beanie", "helmet", "paper"):
            cv.r(13, hy - 4, 22, 8, hrp[2]); cv.r(13, hy - 4, 5, 8, hrp[0]); cv.r(30, hy - 4, 5, 8, hrp[3]); cv.r(15, hy - 5, 18, 1, hrp[3])
            if hat in ("cap", "copcap", "helmet"): cv.r(14, hy + 3, 22, 2, hrp[1]); cv.r(24, hy + 4, 14, 2, hrp[0])
            if hat == "copcap": cv.r(22, hy - 2, 4, 3, "#e9c46a")
            if hat == "beanie": cv.r(13, hy + 2, 22, 3, hrp[1])
            if hat == "flatcap" or hat == "flat": cv.r(11, hy + 2, 26, 3, hrp[1]); cv.r(22, hy - 6, 16, 2, hrp[3])
        elif hat == "furhat":
            cv.r(11, hy - 6, 26, 10, hrp[2]); cv.r(11, hy - 6, 5, 10, hrp[0]); cv.r(32, hy - 6, 5, 10, hrp[3])
    # --- outline + rim light
    pts = set(cv.p.keys()); outl = {}
    for (x, y) in pts:
        for dx, dy_ in ((1, 0), (-1, 0), (0, 1), (0, -1)):
            q = (x + dx, y + dy_)
            if q not in pts and 0 <= q[0] < W and 0 <= q[1] < H: outl[q] = OUTLINE
    # rim: right edge pixel of each row on silhouette, warm tone
    rows = {}
    for (x, y) in pts: rows[y] = max(rows.get(y, -1), x)
    for y, x in rows.items():
        if y < 60: cv.p[(x, y)] = mix(cv.p[(x, y)], RIM, .65); 
        if (x - 1, y) in cv.p and y < 56: cv.p[(x - 1, y)] = mix(cv.p[(x - 1, y)], RIM, .22)
    cv.p.update(outl)
    im = Image.new("RGBA", (W, H), (0, 0, 0, 0)); pxl = im.load()
    for (x, y), col in cv.p.items(): pxl[x, y] = rgb(col) + (255,)
    # bottom edge shouldn't carry an outline
    for x in range(W): 
        if pxl[x, H - 1][:3] == rgb(OUTLINE): pxl[x, H - 1] = (0, 0, 0, 0)
    return im.resize((96, 128), Image.NEAREST)

def main():
    ids = sorted(CAST); sheet_ims = []
    for cid in ids:
        for mood in ("neutral", "happy", "angry"):
            im = draw(cid, CAST[cid], mood)
            im.save(os.path.join(OUT, f"{cid}_{mood}.png"))
            if mood == "neutral": im.save(os.path.join(OUT, f"{cid}.png"))
            sheet_ims.append((cid, mood, im))
    if len(sys.argv) > 1:
        cols = 9; S = 1; rows = (len(sheet_ims) + cols - 1) // cols
        sh = Image.new("RGB", (cols * 100 + 4, rows * 132 + 4), "#2a1d14"); d = ImageDraw.Draw(sh)
        for k, (cid, mood, im) in enumerate(sheet_ims):
            x, y = 4 + (k % cols) * 100, 4 + (k // cols) * 132; sh.paste(im, (x, y), im)
        sh.save(sys.argv[1])
    print(len(ids), "characters")
if __name__ == "__main__": main()
