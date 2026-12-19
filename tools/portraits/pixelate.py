#!/usr/bin/env python3
"""Pixel-art busts (96x128, 3:4, transparent bg): downscale hi-res renders, limit palette, dark pixel outline.
Writes <id>_<mood>.png and <id>.png (= neutral, the path ui/portrait.gd loads). Also a preview sheet.
Run after: python3 make_portraits.py && node render.js. Usage: python3 pixelate.py [sheet.png]"""
import os, sys, glob, shutil
from PIL import Image, ImageDraw
d = os.path.join(os.path.dirname(__file__), "..", "..", "assets", "portraits")
W, H = 96, 128; tiles = {}
for f in sorted(glob.glob(os.path.join(d, "*_hi.png"))):
    im = Image.open(f).convert("RGBA").resize((W, H), Image.BOX)
    a = im.getchannel("A").point(lambda v: 255 if v > 110 else 0)
    q = im.convert("RGB").quantize(colors=30, method=Image.Quantize.MEDIANCUT, dither=Image.Dither.NONE).convert("RGB")
    px, ap = q.load(), a.load(); out = Image.new("RGBA", (W, H), (0, 0, 0, 0)); o = out.load()
    for y in range(H):
        for x in range(W):
            if ap[x, y]: o[x, y] = px[x, y] + (255,)
    for y in range(H):  # 1px dark outline around the silhouette
        for x in range(W):
            if not ap[x, y] and any(0 <= x+dx < W and 0 <= y+dy < H and ap[x+dx, y+dy] for dx, dy in ((1,0),(-1,0),(0,1),(0,-1))):
                o[x, y] = (30, 18, 12, 255)
    name = os.path.basename(f)[:-7]; out.save(os.path.join(d, name + ".png")); os.remove(f); tiles[name] = out
for name, im in tiles.items():
    if name.endswith("_neutral"): im.save(os.path.join(d, name[:-8] + ".png"))
ids = sorted({n.rsplit("_", 1)[0] for n in tiles}); S = 2; cols = 6
sheet = Image.new("RGB", (cols * (W*S+6) + 6, ((len(ids)*3 + cols - 1)//cols) * (H*S+20) + 6), "#3b2417"); dr = ImageDraw.Draw(sheet); k = 0
for cid in ids:
    for mood in ("neutral", "happy", "angry"):
        x = 6 + (k % cols) * (W*S+6); y = 6 + (k // cols) * (H*S+20)
        im = tiles[f"{cid}_{mood}"].resize((W*S, H*S), Image.NEAREST); sheet.paste(im, (x, y), im); dr.text((x, y+H*S+4), f"{cid}_{mood}", fill="#e9c46a"); k += 1
sheet.save(sys.argv[1] if len(sys.argv) > 1 else "/tmp/sheet_px.png")
