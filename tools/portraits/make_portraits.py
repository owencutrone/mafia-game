#!/usr/bin/env python3
"""Generate Retro 70s head-and-shoulders portraits (SVG) for every cast id and expression.
Usage: python3 tools/portraits/make_portraits.py   then   node tools/portraits/render.js
Add a character: add an entry to CAST. Fields: skin, hair (color), style, face (facial hair), outfit, accent, extras."""
import os, colorsys

BG = "#3b2417"; INK = "#2a1d14"
SKIN = {"dark": "#7a4a2e", "light": "#f1c9a5", "tan": "#d9a273", "olive": "#c68e5f", "brown": "#a8693f", "pale": "#f4d6bf"}

def dk(h, f=0.7):
    h = h.lstrip("#"); r, g, b = (int(h[i:i+2], 16) for i in (0, 2, 4))
    return "#%02x%02x%02x" % (int(r*f), int(g*f), int(b*f))

# style: hair style; face: none|stache|goatee|beard|stubble; hat: none|fedora|cap|flat|scarf; extras list
CAST = {
 "player":  dict(skin="tan", hair="#2a1d14", style="short", face="none", outfit="#264653", accent="#e76f51", collar="open", extras=[]),
 "sal":     dict(skin="light", hair="#cfcfcf", style="slick", face="stache", outfit="#1f1f2b", accent="#e76f51", collar="tie", extras=["cigar","pinstripe"], brow=1, hat="fedora"),
 "tony":    dict(skin="light", hair="#2a1d14", style="slick", face="stubble", outfit="#2f3e46", accent="#e9c46a", collar="tie", extras=["scar","pinstripe"]),
 "donna":   dict(skin="light", hair="#4a2511", style="long", face="none", outfit="#8c2f39", accent="#e9c46a", collar="blouse", extras=["lips", "earring"]),
 "vince":   dict(skin="light", hair="#5a3a1f", style="messy", face="none", outfit="#2a9d8f", accent="#f4a261", collar="open", extras=[]),
 "paulie":  dict(skin="light", hair="#999999", style="bald", face="stache", outfit="#6b705c", accent="#e9c46a", collar="open", extras=[], bags=1),
 "lucia":   dict(skin="pale", hair="#e8e8e8", style="bun", face="none", outfit="#7a4e7a", accent="#f4a261", collar="blouse", extras=["glasses"]),
 "dom":     dict(skin="light", hair="#9a9a9a", style="short", face="none", outfit="#15151c", accent="#f5f5f0", collar="priest", extras=["glasses"]),
 "ray":   dict(skin="light", hair="#7a4a22", style="short", face="stache", outfit="#8a7f6a", accent="#e9c46a", collar="tie", extras=["donut"], hat="none"),
 "gabriel": dict(skin="olive", hair="#cfcfcf", style="slick", face="stache", outfit="#f4ead0", accent="#e9c46a", collar="open", extras=["chain","guayabera"], hat="none"),
 "dooho":   dict(skin="pale", hair="#1c1c1c", style="side", face="none", outfit="#2b2d42", accent="#e76f51", collar="tie", extras=["glasses"], eye="almond"),
 "rosa":    dict(skin="brown", hair="#1c1c1c", style="long", face="none", outfit="#e76f51", accent="#e9c46a", collar="blouse", extras=["lips", "hoops", "flower"]),
 "earl":    dict(skin="tan", hair="#7a4a22", style="short", face="beard", outfit="#a63d2f", accent="#d9d4c0", collar="open", extras=[], hat="cap"),
 "rayven":  dict(skin="olive", hair="#1c1c1c", style="short", face="goatee", outfit="#efe3c2", accent="#c9a45a", collar="open", extras=["mic","barong"], hat="none", eye="almond"),
 "tal":     dict(skin="pale", hair="#bdbdbd", style="side", face="none", outfit="#3d405b", accent="#cfd8dc", collar="tie", extras=["glasses","tea"], brow=1),
 "minjun":  dict(skin="pale", hair="#1c1c1c", style="short", face="none", outfit="#3a3f47", accent="#2a9d8f", collar="tie", extras=[], eye="almond", brow=1),
 "sujin":   dict(skin="pale", hair="#1c1c1c", style="long", face="none", outfit="#8a8f98", accent="#2a9d8f", collar="blouse", extras=[], eye="almond"),
 "danny":   dict(skin="pale", hair="#6a4a2a", style="messy", face="none", outfit="#4a5a3a", accent="#e9c46a", collar="open", extras=["earring"], eye="almond"),
 "hector":  dict(skin="brown", hair="#2a1d14", style="short", face="stache", outfit="#9a8f6a", accent="#f4a261", collar="open", extras=[], hat="flat", hatc="#c9a86a"),
 "carmen":  dict(skin="olive", hair="#1c1c1c", style="bun", face="none", outfit="#2f6a4f", accent="#e76f51", collar="blouse", extras=["lips"]),
 "lalo":    dict(skin="brown", hair="#1c1c1c", style="bald", face="stubble", outfit="#f1ede4", accent="#e9c46a", collar="open", extras=["chain"]),
 "nicky":   dict(skin="tan", hair="#2a1d14", style="slick", face="stache", outfit="#a07a3a", accent="#e9c46a", collar="tie", extras=["pinstripe"], hat="fedora", hatc="#6b4f2a"),
 "gino":    dict(skin="tan", hair="#5a5a5a", style="bald", face="stache", outfit="#f1ede4", accent="#c0392b", collar="open", extras=["apron"], hat="none"),
 "park":    dict(skin="pale", hair="#9a9a9a", style="side", face="none", outfit="#e9e2cf", accent="#2a9d8f", collar="tie", extras=["glasses"], eye="almond"),
 "walter":  dict(skin="dark", hair="#9a9a9a", style="short", face="beard", outfit="#2e3a5a", accent="#e9c46a", collar="tie", extras=["glasses","watch"], hat="fedora", hatc="#5b4a3a"),
 "frankie": dict(skin="light", hair="#2a1d14", style="slick", face="stubble", outfit="#3a3a40", accent="#e9c46a", collar="tie", extras=[], brow=1),
 "gigi":    dict(skin="light", hair="#3a2314", style="long", face="none", outfit="#c06a8a", accent="#f4d6bf", collar="blouse", extras=["lips"]),
 "sammy":   dict(skin="light", hair="#b5b5b5", style="short", face="stache", outfit="#5a4a3a", accent="#d9c89a", collar="open", extras=[], bags=1),
 "soyeon":  dict(skin="pale", hair="#1c1c1c", style="long", face="none", outfit="#3a2a3a", accent="#e9c46a", collar="blouse", extras=["lips","earring"], eye="almond"),
 "hyuk":    dict(skin="pale", hair="#1c1c1c", style="messy", face="none", outfit="#8a6e4a", accent="#f4ead0", collar="tie", extras=["glasses"], eye="almond"),
 "rafa":    dict(skin="olive", hair="#1c1c1c", style="short", face="goatee", outfit="#7a3a22", accent="#e9c46a", collar="open", extras=["scar"], brow=1),
 "lupe":    dict(skin="olive", hair="#a8a8a8", style="bun", face="none", outfit="#5a3a5a", accent="#e9c46a", collar="blouse", extras=["earring"]),
 "chuy":    dict(skin="olive", hair="#1c1c1c", style="short", face="none", outfit="#c9a86a", accent="#2a9d8f", collar="open", extras=[], hat="cap"),
 "dee":     dict(skin="dark", hair="#1c1c1c", style="short", face="stubble", outfit="#2e3a5a", accent="#e9c46a", collar="open", extras=[], brow=1),
 "marcus":  dict(skin="dark", hair="#1c1c1c", style="short", face="goatee", outfit="#4a3a2a", accent="#e9c46a", collar="tie", extras=["earring"]),
 "oksana":  dict(skin="pale", hair="#c9a24a", style="long", face="none", outfit="#4a5a3a", accent="#e9c46a", collar="open", extras=["scar"], brow=1),
 "billy":   dict(skin="light", hair="#8a5a2a", style="messy", face="stubble", outfit="#9a8a4a", accent="#a63d2f", collar="open", extras=[], hat="cap"),
 "ana":     dict(skin="tan", hair="#2a1d14", style="long", face="none", outfit="#b0303a", accent="#e9c46a", collar="blouse", extras=["lips","hoops"]),
 "grunt_1": dict(skin="tan", hair="#1c1c1c", style="short", face="none", outfit="#444444", accent="#bbbbbb", collar="open", extras=[], hat="flat"),
 "grunt_2": dict(skin="brown", hair="#1c1c1c", style="bald", face="stubble", outfit="#5c3d2e", accent="#e9c46a", collar="open", extras=[]),
 "grunt_3": dict(skin="light", hair="#a0522d", style="messy", face="none", outfit="#3a5a40", accent="#e9c46a", collar="open", extras=[], hat="cap"),
 "grunt_4": dict(skin="olive", hair="#2a1d14", style="slick", face="goatee", outfit="#1d3557", accent="#e76f51", collar="tie", extras=["glasses"]),
}

def face_svg(c, ex):
    s = SKIN[c["skin"]]; sd = dk(s, .82); hair = c["hair"]; o = []
    st = c["style"]; hat = c.get("hat", "none")
    # long hair back layer
    if st == "long": o.append(f'<path d="M72 120 Q60 60 128 52 Q196 60 184 120 L190 205 L66 205Z" fill="{hair}"/>')
    # shoulders / outfit (with 70s darker side offset)
    out = c["outfit"]
    o.append(f'<path d="M30 256 Q36 188 98 178 L158 178 Q220 188 226 256Z" fill="{dk(out,.55)}" transform="translate(0,7)"/>')
    o.append(f'<path d="M30 256 Q36 188 98 178 L158 178 Q220 188 226 256Z" fill="{out}"/>')
    col = c["collar"]
    o.append(f'<rect x="108" y="150" width="40" height="34" fill="{sd}"/>')  # neck
    if col == "tie":
        o.append(f'<path d="M98 178 L128 214 L112 190Z M158 178 L128 214 L144 190Z" fill="#f2efe4"/>')
        o.append(f'<path d="M123 190 L133 190 L137 250 L128 258 L119 250Z" fill="{c["accent"]}"/>')
    elif col == "open":
        o.append(f'<path d="M100 178 L128 216 L156 178 L146 176 L128 198 L110 176Z" fill="{dk(out,.8)}"/><path d="M110 178 L128 204 L146 178Z" fill="{s}"/>')
    elif col == "blouse":
        o.append(f'<path d="M104 178 Q128 206 152 178Z" fill="{sd}"/><path d="M96 180 L128 212 L160 180 L152 176 L128 198 L104 176Z" fill="{c["accent"]}"/>')
    elif col == "priest":
        o.append(f'<rect x="120" y="176" width="16" height="12" fill="#f5f5f0"/>')
    X = c.get("extras", [])
    if "apron" in X: o.append('<path d="M70 256 L84 196 L172 196 L186 256Z" fill="#c0392b" opacity=".9"/><path d="M84 196 L100 184 M172 196 L156 184" stroke="#c0392b" stroke-width="5"/>')
    if "watch" in X: o.append('<path d="M150 200 Q170 230 182 256" stroke="#e9c46a" stroke-width="3" fill="none"/><circle cx="182" cy="236" r="5" fill="#e9c46a"/>')
    if "pinstripe" in X: o.append(''.join(f'<path d="M{x} 182 L{x-8+ (x-128)//4} 256" stroke="#fff" stroke-opacity=".22" stroke-width="2"/>' for x in range(52,210,16)))
    if "guayabera" in X: o.append('<path d="M92 190 V256 M164 190 V256" stroke="#d9c89a" stroke-width="3"/><path d="M82 220 h18 M156 220 h18" stroke="#d9c89a" stroke-width="3"/>')
    if "barong" in X: o.append('<path d="M128 200 V256 M100 192 V256 M156 192 V256" stroke="#b08d4a" stroke-width="3" opacity=".6"/>')
    # ears
    o.append(f'<circle cx="82" cy="118" r="11" fill="{sd}"/><circle cx="174" cy="118" r="11" fill="{sd}"/>')
    # head
    o.append(f'<ellipse cx="128" cy="112" rx="48" ry="56" fill="{s}" stroke="{dk(s,.45)}" stroke-width="5"/>')
    # pixel-art shading: shadow side (right), jaw, cheek light, blush
    o.append(f'<path d="M150 58 Q180 90 172 128 Q160 164 128 168 Q150 140 150 58Z" fill="{dk(s,.8)}" opacity=".85"/>')
    o.append(f'<path d="M92 140 Q128 176 164 140 Q150 172 128 172 Q106 172 92 140Z" fill="{dk(s,.78)}" opacity=".7"/>')
    o.append(f'<ellipse cx="104" cy="132" rx="10" ry="6" fill="#ff8a7a" opacity=".28"/><ellipse cx="152" cy="132" rx="10" ry="6" fill="#ff8a7a" opacity=".22"/>')
    o.append(f'<path d="M92 84 Q104 70 120 74" stroke="#fff" stroke-opacity=".25" stroke-width="6" fill="none" stroke-linecap="round"/>')
    # hair front
    if st == "short": o.append(f'<path d="M80 108 Q76 56 128 54 Q180 56 176 108 Q168 84 128 80 Q88 84 80 108Z" fill="{hair}"/>')
    elif st == "slick": o.append(f'<path d="M80 104 Q78 52 128 52 Q178 52 176 104 Q160 74 128 76 Q96 74 80 104Z" fill="{hair}"/><path d="M96 70 Q128 58 160 70" stroke="{dk(hair,.6)}" stroke-width="3" fill="none"/>')
    elif st == "messy": o.append(f'<path d="M78 110 Q70 62 100 52 Q116 40 132 50 Q160 42 178 70 Q184 92 176 110 Q170 82 148 84 L132 72 L112 86 Q92 82 78 110Z" fill="{hair}"/>')
    elif st == "side": o.append(f'<path d="M80 108 Q74 54 128 52 Q182 54 176 108 Q172 82 150 76 Q110 74 92 94Z" fill="{hair}"/>')
    elif st == "long": o.append(f'<path d="M78 112 Q70 56 128 52 Q186 56 178 112 Q170 78 128 74 Q88 78 78 112Z" fill="{hair}"/>')
    elif st == "bun": o.append(f'<circle cx="128" cy="44" r="18" fill="{hair}"/><path d="M80 108 Q76 56 128 54 Q180 56 176 108 Q168 80 128 78 Q88 80 80 108Z" fill="{hair}"/>')
    elif st == "bald": o.append(f'<path d="M80 112 Q78 98 86 92 Q84 106 82 112Z M176 112 Q178 98 170 92 Q172 106 174 112Z" fill="{hair}"/>')
    if st != 'bald': o.append(f'<path d="M92 74 Q112 58 138 62" stroke="#fff" stroke-opacity=".22" stroke-width="7" fill="none" stroke-linecap="round"/>')
    # hats
    if hat == "cap": o.append(f'<path d="M78 92 Q80 42 128 42 Q176 42 178 92Z" fill="{c["accent"] if c["outfit"]!=c["accent"] else "#888"}"/><path d="M74 90 L178 90 Q200 90 206 100 L100 100Z" fill="{dk(c["accent"],.7)}"/>')
    if hat == "flat": o.append(f'<path d="M76 90 Q80 54 128 52 Q180 54 180 90 Q130 80 76 90Z" fill="#3b3b3b"/><path d="M78 88 Q140 74 190 92 L182 98 Q130 86 78 96Z" fill="#2a2a2a"/>')
    if hat == "fedora": o.append(f'<ellipse cx="128" cy="78" rx="72" ry="13" fill="#15151c"/><path d="M88 78 Q88 36 128 36 Q168 36 168 78Z" fill="#1f1f2b"/><rect x="88" y="62" width="80" height="9" fill="#e76f51"/>')
    # eyes
    return "".join(o)

def feat_svg(c, ex):
    s = SKIN[c["skin"]]; sd = dk(s, .75); hair = c["hair"]; o = []; X = c.get("extras", [])
    bw = 3 + c.get("brow", 0) * 2
    if c.get("bags"): o.append(f'<path d="M96 124 Q106 130 116 124 M140 124 Q150 130 160 124" stroke="{sd}" stroke-width="3" fill="none"/>')
    # eyes
    for cx in (106, 150):
        ry = 4 if ex=="angry" else 6
        if c.get("eye")=="almond": ry = 3 if ex=="angry" else 3.6
        o.append(f'<ellipse cx="{cx}" cy="110" rx="7.5" ry="{ry}" fill="#f8f4ea"/><circle cx="{cx}" cy="110.5" r="{min(3.4,ry-0.4)}" fill="{INK}"/>')
    brow_col = dk(hair, .75) if hair not in ("#cfcfcf", "#e8e8e8", "#bdbdbd", "#999999", "#9a9a9a") else "#777"
    if ex == "angry":
        o.append(f'<path d="M94 98 L118 106 M162 98 L138 106" stroke="{brow_col}" stroke-width="{bw+2}" stroke-linecap="round"/>')
    elif ex == "happy":
        o.append(f'<path d="M94 98 Q106 92 118 98 M138 98 Q150 92 162 98" stroke="{brow_col}" stroke-width="{bw}" fill="none" stroke-linecap="round"/>')
        o.append(f'<path d="M96 108 Q106 100 116 108 M140 108 Q150 100 160 108" stroke="{INK}" stroke-width="3" fill="none"/>')
    else:
        o.append(f'<path d="M94 99 L118 99 M138 99 L162 99" stroke="{brow_col}" stroke-width="{bw}" stroke-linecap="round"/>')
    # nose
    o.append(f'<path d="M128 112 Q120 134 128 138 Q134 138 134 134" stroke="{sd}" stroke-width="3" fill="none" stroke-linecap="round"/>')
    # facial hair
    f = c["face"]; fh = hair if hair not in ("#e8e8e8",) else "#bbb"
    mouthy = 152
    if f == "stubble": o.append(f'<path d="M84 126 Q90 168 128 172 Q166 168 172 126 Q150 156 128 156 Q106 156 84 126Z" fill="{INK}" opacity=".22"/>')
    if f == "beard": o.append(f'<path d="M80 118 Q82 176 128 180 Q174 176 176 118 Q158 150 128 150 Q98 150 80 118Z" fill="{fh}"/>')
    if f == "goatee": o.append(f'<path d="M116 158 Q128 180 140 158 Q128 164 116 158Z" fill="{fh}"/>')
    if f in ("stache",): o.append(f'<path d="M104 146 Q116 138 128 146 Q140 138 152 146 Q142 156 128 150 Q114 156 104 146Z" fill="{fh}"/>')
    # mouth
    if ex == "happy": o.append(f'<path d="M110 154 Q128 172 146 154 Q128 160 110 154Z" fill="#7a2a22"/><path d="M115 156 Q128 164 141 156Z" fill="#f8f4ea"/>')
    elif ex == "angry": o.append(f'<path d="M112 164 Q128 154 144 164" stroke="#7a2a22" stroke-width="4" fill="none" stroke-linecap="round"/>')
    else: o.append(f'<path d="M114 158 Q128 162 142 158" stroke="#7a2a22" stroke-width="4" fill="none" stroke-linecap="round"/>')
    # extras
    if "lips" in X: o.append(f'<path d="M110 156 Q128 150 146 156 Q128 170 110 156Z" fill="#b0283a"/>')
    if "glasses" in X: o.append(f'<rect x="90" y="100" width="32" height="22" rx="6" fill="none" stroke="{INK}" stroke-width="3.5"/><rect x="134" y="100" width="32" height="22" rx="6" fill="none" stroke="{INK}" stroke-width="3.5"/><path d="M122 108 H134" stroke="{INK}" stroke-width="3"/>')
    if "scar" in X: o.append(f'<path d="M150 90 L162 128" stroke="#a44" stroke-width="3" opacity=".7"/>')
    if "earring" in X: o.append(f'<circle cx="82" cy="132" r="4" fill="#e9c46a"/>')
    if "hoops" in X: o.append(f'<circle cx="80" cy="134" r="8" fill="none" stroke="#e9c46a" stroke-width="3"/><circle cx="176" cy="134" r="8" fill="none" stroke="#e9c46a" stroke-width="3"/>')
    if "chain" in X: o.append(f'<path d="M104 182 Q128 214 152 182" stroke="#e9c46a" stroke-width="5" fill="none"/>')
    if "cigar" in X: o.append(f'<rect x="132" y="152" width="46" height="8" rx="3" fill="#8b5a2b"/><rect x="170" y="152" width="8" height="8" rx="2" fill="#e76f51"/>')
    if "flower" in X: o.append('<circle cx="170" cy="70" r="9" fill="#f4f0e0"/><circle cx="170" cy="70" r="4" fill="#e9c46a"/><circle cx="160" cy="76" r="7" fill="#e76f51"/>')
    if "tea" in X: o.append('<rect x="190" y="206" width="22" height="30" rx="4" fill="#c97a2b" opacity=".85"/><path d="M212 214 q10 4 0 14" stroke="#cfd8dc" stroke-width="3" fill="none"/>')
    if "mic" in X: o.append(f'<circle cx="212" cy="214" r="14" fill="#555"/><rect x="204" y="226" width="16" height="34" fill="#888"/>')
    if "donut" in X: o.append(f'<circle cx="200" cy="222" r="13" fill="#d99a5b"/><circle cx="200" cy="222" r="4.5" fill="{BG}"/>')
    return "".join(o)

def svg(cid, ex):
    c = CAST[cid]
    body = face_svg(c, ex) + feat_svg(c, ex)
    return (f'<svg xmlns="http://www.w3.org/2000/svg" viewBox="32 0 192 256" width="192" height="256">'
            f'{body}</svg>')

if __name__ == "__main__":
    out = os.path.join(os.path.dirname(__file__), "..", "..", "assets", "portraits")
    os.makedirs(out, exist_ok=True)
    for cid in CAST:
        for ex in ("neutral", "happy", "angry"):
            open(os.path.join(out, f"{cid}_{ex}.svg"), "w").write(svg(cid, ex))
    print(len(CAST) * 3, "svgs")
