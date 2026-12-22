#!/usr/bin/env python3
"""Duque, the mangy stray dog of Santo Perro: six pixel poses for chapter and ending cards.
Usage: python3 tools/portraits/make_duque.py  -> assets/duque/duque_<pose>.png (64x64 art, 4x nearest = 256x256, transparent)
Poses: sit, lie, hackles, front, back, curled."""
import os
from PIL import Image, ImageDraw
FUR, FD, FL, EAR, NOSE, EYE, TAN = "#a8845a", "#7a5c3c", "#cdb088", "#5a4028", "#15110e", "#f4ead0", "#d9c29a"
OUT = (30, 18, 12, 255)

def canvas(): 
    im = Image.new("RGBA", (64, 64), (0, 0, 0, 0)); return im, ImageDraw.Draw(im)

def outline(im):
    a = im.getchannel("A"); px = im.load(); ap = a.load(); o = im.copy(); op = o.load()
    for y in range(64):
        for x in range(64):
            if not ap[x, y] and any(0 <= x+dx < 64 and 0 <= y+dy < 64 and ap[x+dx, y+dy] for dx, dy in ((1,0),(-1,0),(0,1),(0,-1))): op[x, y] = OUT
    return o

def mange(d, pts):  # a few bare, darker patches
    for x, y in pts: d.rectangle([x, y, x+1, y+1], fill=FD)

def eye(d, x, y): d.point((x, y), fill=EYE); d.point((x+1, y), fill=NOSE)

def sit():
    im, d = canvas()
    d.polygon([(40,60),(44,40),(40,30),(30,30),(26,44),(24,60)], fill=FUR)        # haunch + chest
    d.polygon([(24,60),(26,44),(30,30),(34,30),(36,60)], fill=FL)                   # chest light
    d.polygon([(40,60),(52,60),(54,54),(46,56),(42,48)], fill=FD)                   # tail on the ground
    d.rectangle([27,48,31,60], fill=FUR); d.rectangle([33,50,36,60], fill=FD)      # front legs
    d.ellipse([24,12,40,30], fill=FUR); d.polygon([(30,24),(22,24),(20,28),(26,30)], fill=TAN)  # head + muzzle
    d.point((21,26), fill=NOSE); d.rectangle([20,25,21,26], fill=NOSE)
    d.polygon([(34,13),(40,6),(42,16)], fill=EAR); d.polygon([(26,13),(24,10),(28,8),(30,13)], fill=EAR)
    d.line([(27,16),(29,17)], fill=FD)
    eye(d, 27, 20); mange(d, [(36,38),(38,46),(30,40)])
    return outline(im)

def lie():
    im, d = canvas()
    d.ellipse([10,36,48,56], fill=FUR); d.ellipse([14,44,40,56], fill=FL)          # body
    d.rectangle([40,48,56,54], fill=FD); d.polygon([(48,44),(58,50),(56,56),(46,54)], fill=FUR)  # hind leg + tail
    d.ellipse([2,38,20,54], fill=FUR); d.polygon([(2,48),(2,52),(10,54),(10,48)], fill=TAN) # head on paws
    d.rectangle([1,50,3,52], fill=NOSE); d.rectangle([4,54,16,58], fill=FL)        # paws
    d.polygon([(12,40),(18,32),(20,42)], fill=EAR)
    d.line([(7,44),(10,44)], fill=NOSE)  # closed-ish eye
    mange(d, [(28,38),(34,42),(22,40)]); d.line([(30,40),(30,52)], fill=FD)
    return outline(im)

def hackles():
    im, d = canvas()
    d.polygon([(16,32),(46,30),(50,48),(44,50),(18,48)], fill=FUR)                # body
    for i, x in enumerate(range(18, 46, 4)): d.polygon([(x,31-(i%2)*0),(x+2,22+(i%2)*3),(x+4,30)], fill=FD)  # raised spikes
    for x in (18,24,38,44): d.rectangle([x,48,x+3,60], fill=FUR if x<30 else FD)   # legs
    d.polygon([(46,32),(58,20),(60,26),(50,38)], fill=FUR)                        # tail up
    d.polygon([(8,30),(18,26),(22,40),(8,40)], fill=FUR); d.polygon([(2,36),(10,36),(10,42),(2,42)], fill=TAN)  # head low
    d.rectangle([1,36,2,37], fill=NOSE); d.line([(3,42),(8,42)], fill=EYE)         # bared teeth
    d.polygon([(14,26),(16,20),(20,28)], fill=EAR); eye(d, 9, 33)
    mange(d, [(30,40),(36,44)])
    return outline(im)

def front():
    im, d = canvas()
    d.polygon([(18,60),(20,36),(44,36),(46,60)], fill=FUR); d.polygon([(26,60),(28,40),(36,40),(38,60)], fill=FL)
    d.rectangle([20,52,26,60], fill=FD); d.rectangle([38,52,44,60], fill=FD)       # front legs
    d.ellipse([18,6,46,38], fill=FUR); d.ellipse([24,22,40,38], fill=TAN)          # head + muzzle
    d.rectangle([30,26,33,28], fill=NOSE)
    d.polygon([(18,14),(10,8),(12,26),(20,24)], fill=EAR); d.polygon([(46,14),(52,12),(54,22),(44,24)], fill=EAR)
    d.polygon([(10,8),(14,8),(12,12)], fill=OUT[:3])  # torn ear notch
    eye(d, 24, 17); eye(d, 36, 17); d.line([(28,34),(36,34)], fill=NOSE)
    d.line([(25,14),(28,13)], fill=FD); mange(d, [(40,42),(22,44)])
    return outline(im)

def back():
    im, d = canvas()
    d.polygon([(16,60),(18,30),(46,30),(48,60)], fill=FUR); d.polygon([(22,60),(24,32),(40,32),(42,60)], fill=FD)
    d.rectangle([18,54,26,60], fill=FD); d.rectangle([38,54,46,60], fill=FD)
    d.ellipse([20,6,44,32], fill=FUR)                                              # back of head
    d.polygon([(20,12),(12,8),(14,26),(22,24)], fill=EAR); d.polygon([(44,12),(52,10),(52,24),(42,24)], fill=EAR)
    d.polygon([(30,42),(34,42),(36,56),(28,56)], fill=FL); d.line([(32,42),(32,56)], fill=FD)  # tail hanging
    mange(d, [(24,36),(38,40),(28,20)])
    return outline(im)

def curled():
    im, d = canvas()
    d.ellipse([8,28,56,58], fill=FUR); d.ellipse([16,36,50,56], fill=FD); d.ellipse([20,40,44,54], fill=FUR)
    d.ellipse([10,36,28,52], fill=FUR); d.polygon([(12,44),(12,48),(18,50),(18,44)], fill=TAN) # nose tucked
    d.rectangle([11,44,12,45], fill=NOSE); d.polygon([(22,34),(28,28),(30,38)], fill=EAR)
    d.polygon([(42,52),(56,50),(54,58),(40,58)], fill=FL)                          # tail over nose
    d.line([(17,42),(20,42)], fill=NOSE); mange(d, [(36,34),(44,40)])
    return outline(im)

if __name__ == "__main__":
    out = os.path.join(os.path.dirname(__file__), "..", "..", "assets", "duque"); os.makedirs(out, exist_ok=True)
    tiles = {}
    for n, f in (("sit", sit), ("lie", lie), ("hackles", hackles), ("front", front), ("back", back), ("curled", curled)):
        im = f().resize((256, 256), Image.NEAREST); im.save(os.path.join(out, f"duque_{n}.png")); tiles[n] = im
    sheet = Image.new("RGB", (256*3, 256*2), "#3b2417")
    for i, im in enumerate(tiles.values()): sheet.paste(im, ((i%3)*256, (i//3)*256), im)
    sheet.save("/tmp/duque_sheet.png")
