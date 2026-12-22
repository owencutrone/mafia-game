#!/usr/bin/env python3
"""Generate Retro 70s head-and-shoulders portraits (SVG) for every cast id and expression.
Usage: python3 tools/portraits/make_portraits.py   then   node tools/portraits/render.js
Add a character: add an entry to CAST. Fields: skin, hair (color), style, face (facial hair), outfit, accent, extras."""
import os, colorsys

BG = "#3b2417"; INK = "#2a1d14"
SKIN = {"dark": "#7a4a2e", "light": "#f1c9a5", "tan": "#d9a273", "olive": "#c68e5f", "brown": "#a8693f", "pale": "#f4d6bf", "deep": "#5e3a22"}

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
 "sascha":  dict(skin="light", hair="#2a2a38", style="messy", face="none", outfit="#3a4a6a", accent="#e9c46a", collar="open", extras=["glasses","loupe"], eye="almond"),
 "dkim":    dict(skin="pale", hair="#6a1b9a", style="slick", face="none", outfit="#e9c46a", accent="#c1121f", collar="open", extras=["chain","shades_up"], eye="almond"),
 "tal":     dict(skin="pale", hair="#bdbdbd", style="side", face="none", outfit="#3d405b", accent="#cfd8dc", collar="tie", extras=["glasses","tea"], brow=1),
 "minjun":  dict(skin="pale", hair="#1c1c1c", style="short", face="none", outfit="#3a3f47", accent="#2a9d8f", collar="tie", extras=[], eye="almond", brow=1),
 "sujin":   dict(skin="pale", hair="#1c1c1c", style="long", face="none", outfit="#8a8f98", accent="#2a9d8f", collar="blouse", extras=[], eye="almond"),
 "danny":   dict(skin="pale", hair="#6a4a2a", style="messy", face="none", outfit="#4a5a3a", accent="#e9c46a", collar="open", extras=["earring"], eye="almond"),
 "hector":  dict(skin="brown", hair="#2a1d14", style="short", face="stache", outfit="#9a8f6a", accent="#f4a261", collar="open", extras=[], hat="flat", hatc="#c9a86a"),
 "carmen":  dict(skin="olive", hair="#1c1c1c", style="bun", face="none", outfit="#2f6a4f", accent="#e76f51", collar="blouse", extras=["lips"]),
 "lalo":    dict(skin="brown", hair="#1c1c1c", style="bald", face="stubble", outfit="#f1ede4", accent="#e9c46a", collar="open", extras=["chain"]),
 "nicky":   dict(skin="tan", hair="#2a1d14", style="slick", face="stache", outfit="#a07a3a", accent="#e9c46a", collar="tie", extras=["pinstripe"], hat="fedora", hatc="#6b4f2a"),
 "gino":    dict(skin="tan", hair="#5a5a5a", style="bald", face="stache", outfit="#f1ede4", accent="#c0392b", collar="open", extras=["apron"], hat="none"),
 "park":    dict(skin="pale", hair="#1c1c1c", style="side", face="none", outfit="#e9e2cf", accent="#2a9d8f", collar="tie", extras=["glasses"], eye="almond"),
 "walter":  dict(skin="dark", hair="#9a9a9a", style="short", face="beard", outfit="#2e3a5a", accent="#e9c46a", collar="tie", extras=["glasses","watch"], hat="fedora", hatc="#5b4a3a"),
 "dario":   dict(skin="tan", hair="#3a2314", style="messy", face="none", outfit="#c0392b", accent="#f4ead5", collar="open", extras=["earring"]),
 "bruno": dict(skin="light", hair="#2a1d14", style="slick", face="stubble", outfit="#3a3a40", accent="#e9c46a", collar="tie", extras=[], brow=1),
 "sarge":   dict(skin="light", hair="#9a9a9a", style="short", face="stache", outfit="#5a6a3a", accent="#c9a45a", collar="open", extras=["scar"], hat="cap", hatc="#3e4a2a", brow=1),
 "frankie": dict(skin="light", hair="#c4c4c4", style="messy", face="stubble", outfit="#b89a6a", accent="#c0392b", collar="tie", extras=["shades_up","crow"], brow=1),
 "joey":    dict(skin="tan", hair="#1c1c1c", style="slick", face="none", outfit="#1d6fa5", accent="#e9c46a", collar="open", extras=["chain","phones"]),
 "angie":   dict(skin="light", hair="#5a3a1f", style="long", face="none", outfit="#2a2220", accent="#c0392b", collar="open", extras=["braid","grease"], brow=1),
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

# --- street people (content/street_people.json) ---
CAST.update({
 "hotdog":   dict(skin="light", hair="#7a4a22", style="short", face="stache", outfit="#f1ede4", accent="#c0392b", collar="open", extras=["apron"], hat="paper"),
 "preacher": dict(skin="dark", hair="#1c1c1c", style="short", face="stubble", outfit="#f4f0e4", accent="#15151c", collar="tie", extras=["book"], brow=1),
 "boxer":    dict(skin="brown", hair="#9a9a9a", style="short", face="none", outfit="#4a5a6a", accent="#e9c46a", collar="open", extras=["towel","scar"], brow=1),
 "neighbor": dict(skin="olive", hair="#d8d8d8", style="bun", face="none", outfit="#d98aa0", accent="#f4ead0", collar="blouse", extras=["glasses","binoculars"]),
 "bookie":   dict(skin="light", hair="#6b4a2a", style="messy", face="none", outfit="#8a7a4a", accent="#f4ead0", collar="tie", extras=["pencil"], bags=1),
 "busker":   dict(skin="pale", hair="#1c1c1c", style="messy", face="none", outfit="#5a4a6a", accent="#e9c46a", collar="open", extras=["guitar"], hat="beanie", eye="almond"),
 "cabbie":   dict(skin="light", hair="#8a8a8a", style="short", face="stubble", outfit="#7a6a3a", accent="#e9c46a", collar="open", extras=[], hat="flatcap", bags=1),
 "beatcop":  dict(skin="light", hair="#5a3a1f", style="short", face="stache", outfit="#2f3e66", accent="#e9c46a", collar="tie", extras=["donut","badge"], hat="copcap"),
 "florist":  dict(skin="olive", hair="#3a2314", style="bun", face="none", outfit="#4a8a5a", accent="#e76f51", collar="blouse", extras=["lips","flowers"], hat="wide"),
 "shoeshine":dict(skin="dark", hair="#9a9a9a", style="short", face="stache", outfit="#3a3a4a", accent="#c0392b", collar="bowtie", extras=[]),
 "newsie":   dict(skin="light", hair="#7a4a22", style="messy", face="none", outfit="#8a7a5a", accent="#e9c46a", collar="open", extras=["papers"], hat="flatcap", kid=1),
 "fishmonger":dict(skin="tan", hair="#d0d0d0", style="bald", face="beard", outfit="#e6a23a", accent="#2a6a8a", collar="open", extras=["apron"], brow=1),
 "pigeon_lady":dict(skin="pale", hair="#e8e8e8", style="bun", face="none", outfit="#8a7a6a", accent="#d9c89a", collar="blouse", extras=["crumbs"]),
 "lemonade": dict(skin="tan", hair="#3a2314", style="messy", face="none", outfit="#e9d44a", accent="#e76f51", collar="open", extras=[], kid=1),
 "mechanic": dict(skin="olive", hair="#1c1c1c", style="short", face="stache", outfit="#3a5a8a", accent="#e9c46a", collar="open", extras=["grease"]),
 "barmaid":  dict(skin="light", hair="#a0522d", style="long", face="none", outfit="#6a3a3a", accent="#e9c46a", collar="blouse", extras=["lips","rag"]),
 "pawnbroker":dict(skin="pale", hair="#bdbdbd", style="side", face="none", outfit="#4a4a3a", accent="#d9c89a", collar="tie", extras=["glasses","loupe"]),
 "courier":  dict(skin="dark", hair="#1c1c1c", style="short", face="none", outfit="#c8f03a", accent="#e76f51", collar="open", extras=["lips"], hat="helmet"),
 "grandpa_chess":dict(skin="pale", hair="#e0e0e0", style="bald", face="beard", outfit="#5a4a3a", accent="#d9c89a", collar="tie", extras=["glasses"], hat="furhat"),
 "tourist":  dict(skin="light", hair="#c9a24a", style="short", face="none", outfit="#2a9d8f", accent="#e76f51", collar="open", extras=["hawaiian","sunburn"]),
})

# --- missing named cast (Han, Joon, Mateo, Ernesto, Denise) ---
CAST.update({
 "han":     dict(skin="pale", hair="#1c1c1c", style="bun", face="none", outfit="#1c1c1c", accent="#f4f0e4", collar="blouse", extras=["lips"], eye="almond"),
 "joon":    dict(skin="pale", hair="#1c1c1c", style="messy", face="none", outfit="#e9e2cf", accent="#e76f51", collar="tie", extras=["mic"], eye="almond"),
 "mateo":   dict(skin="olive", hair="#1c1c1c", style="short", face="none", outfit="#c9a86a", accent="#9acd32", collar="open", extras=[], hat="cap"),
 "ernesto": dict(skin="brown", hair="#a8a8a8", style="short", face="stache", outfit="#f1ede4", accent="#c0392b", collar="open", extras=["apron"], bags=1),
 "denise":  dict(skin="dark", hair="#1c1c1c", style="messy", face="none", outfit="#5a2a3a", accent="#e9c46a", collar="blouse", extras=["lips","glasses"], brow=1),
})

# --- Santo Perro cast (campaign "perro"); notes from owen-gdd-docs.md "visual design notes" ---
CAST.update({
 # Chapter 1. Shawn never changes clothes: broken-zip windbreaker, black tee, jeans. Scar through left eyebrow.
 "shawn":    dict(skin="brown", hair="#1a1410", style="short", face="none", outfit="#4a5560", accent="#101014", collar="open", extras=["tee","scar"], brow=1),
 "edie":     dict(skin="dark", hair="#cfcfcf", style="bun", face="none", outfit="#7a4a6a", accent="#f4ead0", collar="blouse", extras=["glasses","dress"]),
 "lisa":     dict(skin="brown", hair="#2a1d14", style="bun", face="none", outfit="#8fa6b8", accent="#e8e8e8", collar="blouse", extras=["lanyard"], bags=1),
 "marcus_jr":dict(skin="brown", hair="#1a1410", style="short", face="none", outfit="#c0392b", accent="#f4d94a", collar="open", extras=["toy"], kid=True),
 "tre":      dict(skin="dark", hair="#1a1410", style="messy", face="none", outfit="#f0b429", accent="#e9c46a", collar="open", extras=["chain","straps","motion"]),
 "moss":     dict(skin="deep", hair="#9a9a9a", style="short", face="beard", outfit="#f1f1f1", accent="#c9c9c0", collar="open", extras=["glasses","smock"], brow=1),
 "dice":     dict(skin="brown", hair="#1a1410", style="short", face="goatee", outfit="#5a4a3a", accent="#e9c46a", collar="open", extras=["earring"], hat="flatcap", hatc="#3a3028"),
 "kee":      dict(skin="deep", hair="#1a1410", style="long", face="none", outfit="#2a2a2a", accent="#e9c46a", collar="open", extras=["lips","glasses","ledger"], brow=1),
 "rayray":   dict(skin="deep", hair="#d8d8d8", style="short", face="beard", outfit="#6a6a6a", accent="#d9c89a", collar="open", extras=["crow"], hat="flatcap", hatc="#4a4a4a", bags=1),
 "pudge":    dict(skin="brown", hair="#2a1d14", style="short", face="stubble", outfit="#a09a8a", accent="#c0392b", collar="open", extras=["grease","photo"], wide=1.1),
 "aunt_dee": dict(skin="dark", hair="#1a1410", style="long", face="none", outfit="#c06a8a", accent="#e9c46a", collar="blouse", extras=["lips","hoops"]),
 "fish":     dict(skin="light", hair="#cfcfcf", style="short", face="beard", outfit="#6a7a4a", accent="#c9a45a", collar="open", extras=["waders","gun","crow"], hat="wide", hatc="#8a9a5a", bags=1),
 # Rest of the core cast.
 "dbo":      dict(skin="dark", hair="#1a1410", style="short", face="none", outfit="#0e9aa7", accent="#f28c28", collar="open", extras=["jersey","ledger"]),
 "gianni":   dict(skin="light", hair="#2a1d14", style="slick", face="none", outfit="#f4f4f4", accent="#ffffff", collar="tie", extras=["sq","ring"]),
 "aurelio":  dict(skin="light", hair="#d8d8d8", style="side", face="none", outfit="#2a2a30", accent="#c0c0c8", collar="tie", extras=["chair","cane","pinstripe"], bags=1),
 "sally":    dict(skin="light", hair="#2a2a2a", style="slick", face="stubble", outfit="#4a4a4a", accent="#e9c46a", collar="tie", extras=["pinstripe"], brow=1),
 "elena":    dict(skin="olive", hair="#cfd2d6", style="bun", face="none", outfit="#6a6a74", accent="#e8e8e8", collar="blouse", extras=["watch"]),
 "gordo":    dict(skin="olive", hair="#1c1c1c", style="slick", face="stache", outfit="#2a1a3a", accent="#e9c46a", collar="tie", extras=["napkin","plate","cigar"], wide=1.22),
 "tito":     dict(skin="olive", hair="#1c1c1c", style="short", face="stubble", outfit="#8a8a6a", accent="#e9c46a", collar="open", extras=["scar"], brow=1),
 "copper":   dict(skin="dark", hair="#cfcfcf", style="short", face="goatee", outfit="#2e8b57", accent="#e9c46a", collar="open", extras=["mink","gold","glasses","cane"], hat="fedora", hatc="#1e6b45"),
 "jazz":     dict(skin="brown", hair="#1a1410", style="long", face="none", outfit="#1e6b45", accent="#e9c46a", collar="blouse", extras=["lips","hoops","gold"]),
 "soup":     dict(skin="dark", hair="#1a1410", style="bald", face="none", outfit="#e8e0d0", accent="#2e8b57", collar="open", extras=["apron"], wide=1.25),
 "finn":     dict(skin="light", hair="#9a9a9a", style="messy", face="stubble", outfit="#2a4a7a", accent="#f5f5f0", collar="priest", extras=["glass"], bags=1, wide=1.06),
 "nellie":   dict(skin="light", hair="#a0522d", style="long", face="none", outfit="#3a6aa0", accent="#f4ead0", collar="blouse", extras=["lips"]),
 "henry":    dict(skin="light", hair="#7a4a22", style="short", face="none", outfit="#4a5a6a", accent="#e9c46a", collar="open", extras=[], hat="flatcap", hatc="#3a4450"),
 "vaughn":   dict(skin="light", hair="#5a3a1f", style="messy", face="stubble", outfit="#7a6a5a", accent="#8a6a4a", collar="tie", extras=["coffee"], bags=1),
 "klein":    dict(skin="light", hair="#6a5a3a", style="side", face="none", outfit="#8a6a3a", accent="#e9c46a", collar="tie", extras=["glasses","pencil"]),
 "chef_bruno":dict(skin="light", hair="#2a1d14", style="short", face="stache", outfit="#f1f1f1", accent="#c0392b", collar="open", extras=["apron"], hat="paper"),
})

def face_svg(c, ex):
    s = SKIN[c["skin"]]; sd = dk(s, .82); hair = c["hair"]; o = []
    st = c["style"]; hat = c.get("hat", "none")
    X0 = c.get("extras", [])
    if "chair" in X0: o.append('<path d="M40 256 L44 40 Q128 14 212 40 L216 256Z" fill="#5a1f24"/><path d="M52 60 Q128 36 204 60" stroke="#8a3a3a" stroke-width="6" fill="none"/><circle cx="60" cy="90" r="4" fill="#e9c46a"/><circle cx="196" cy="90" r="4" fill="#e9c46a"/>')
    if "hood" in X0: o.append('<path d="M60 200 Q56 150 100 140 L156 140 Q200 150 196 200Z" fill="#3a3a44"/>')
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
    elif col == "bowtie":
        o.append('<path d="M98 178 L128 214 L112 190Z M158 178 L128 214 L144 190Z" fill="#f2efe4"/><path d="M112 184 L128 192 L112 200Z M144 184 L128 192 L144 200Z" fill="#c0392b"/>')
    elif col == "priest":
        o.append(f'<rect x="120" y="176" width="16" height="12" fill="#f5f5f0"/>')
    X = c.get("extras", [])
    if "apron" in X: o.append('<path d="M70 256 L84 196 L172 196 L186 256Z" fill="#c0392b" opacity=".9"/><path d="M84 196 L100 184 M172 196 L156 184" stroke="#c0392b" stroke-width="5"/>')
    if "watch" in X: o.append('<path d="M150 200 Q170 230 182 256" stroke="#e9c46a" stroke-width="3" fill="none"/><circle cx="182" cy="236" r="5" fill="#e9c46a"/>')
    if "hawaiian" in X: o.append(''.join(f'<circle cx="{x}" cy="{y}" r="5" fill="#f4d94a"/>' for x,y in ((60,214),(90,236),(70,248),(170,216),(196,238),(150,244),(210,252))))
    if "grease" in X: o.append('<path d="M70 216 l14 -8 M170 230 l20 6" stroke="#15151c" stroke-width="5" opacity=".6"/>')
    if "towel" in X: o.append('<path d="M52 196 Q96 186 118 196 L124 256 L58 256Z" fill="#e9e2cf"/>')
    if "papers" in X: o.append('<path d="M150 214 L210 206 L218 256 L156 256Z" fill="#e6e0cc"/><path d="M162 224 h40 M164 236 h40" stroke="#555" stroke-width="3"/>')
    if "guitar" in X: o.append('<path d="M168 256 L220 196" stroke="#6a4a2a" stroke-width="9"/><ellipse cx="170" cy="240" rx="26" ry="20" fill="#c98a3a"/>')
    if "flowers" in X: o.append(''.join(f'<circle cx="{x}" cy="{y}" r="9" fill="{c}"/>' for x,y,c in ((70,240,"#e76f51"),(94,228,"#f4d94a"),(176,230,"#d9558a"),(200,244,"#fff"))))
    if "book" in X: o.append('<rect x="170" y="212" width="40" height="30" rx="3" fill="#2a1d14"/><rect x="176" y="218" width="28" height="4" fill="#e9c46a"/>')
    if "binoculars" in X: o.append('<path d="M100 178 Q128 236 156 178" stroke="#2a1d14" stroke-width="3" fill="none"/><rect x="112" y="214" width="14" height="18" rx="4" fill="#2a1d14"/><rect x="130" y="214" width="14" height="18" rx="4" fill="#2a1d14"/>')
    if "crumbs" in X: o.append(''.join(f'<circle cx="{x}" cy="{y}" r="3" fill="#e0c07a"/>' for x,y in ((70,224),(96,244),(150,232),(180,248),(120,238),(200,226))))
    if "badge" in X: o.append('<path d="M158 204 l8 -2 l4 8 l-10 6z" fill="#e9c46a"/>')
    if "rag" in X: o.append('<path d="M60 196 Q70 190 92 200 L84 240 L58 232Z" fill="#d8d0c0"/>')
    if "tee" in X: o.append('<path d="M110 178 L128 208 L146 178Z" fill="#101014"/><path d="M98 180 L100 256 M158 180 L156 256" stroke="#00000055" stroke-width="3"/><path d="M128 208 L130 256" stroke="#9a9a9a" stroke-width="2" stroke-dasharray="4 3"/>')
    if "jersey" in X: o.append('<path d="M34 244 L222 244 L226 256 L30 256Z" fill="#f28c28"/><path d="M42 214 Q60 196 98 184 M214 214 Q196 196 158 184" stroke="#f28c28" stroke-width="7" fill="none"/><text x="128" y="236" font-family="Impact,Arial Black,sans-serif" font-size="30" font-weight="900" fill="#f28c28" text-anchor="middle" stroke="#fff" stroke-width="1.5">88</text>' + ''.join(f'<rect x="{x}" y="{y}" width="5" height="5" fill="{cc}" transform="rotate({r} {x} {y})"/>' for x,y,cc,r in ((70,60,"#f28c28",20),(190,52,"#fff",-15),(60,150,"#fff",35),(200,160,"#f28c28",10))))
    if "smock" in X: o.append('<path d="M96 180 L128 232 L160 180 L152 176 L128 214 L104 176Z" fill="#dcdcd4"/><path d="M128 214 V256" stroke="#cfcfc4" stroke-width="3"/><path d="M60 214 h26 M170 214 h26" stroke="#cfcfc4" stroke-width="3"/>')
    if "mink" in X: o.append('<path d="M30 256 Q34 186 96 176 Q128 196 160 176 Q222 186 226 256 L204 256 Q196 206 160 196 L96 196 Q60 206 52 256Z" fill="#6a4a30"/>' + ''.join(f'<circle cx="{x}" cy="{y}" r="9" fill="#7d5a3c"/>' for x,y in ((60,214),(84,196),(172,196),(196,214),(48,240),(208,240))))
    if "gold" in X: o.append('<path d="M100 186 Q128 224 156 186" stroke="#e9c46a" stroke-width="5" fill="none"/><circle cx="128" cy="222" r="7" fill="#e9c46a"/><circle cx="214" cy="236" r="6" fill="#e9c46a"/>')
    if "napkin" in X: o.append('<path d="M104 180 L152 180 L146 214 L110 214Z" fill="#fdfdf6"/><path d="M110 192 H146 M112 202 H144" stroke="#d8d8cc" stroke-width="2"/>')
    if "plate" in X: o.append('<ellipse cx="190" cy="236" rx="30" ry="12" fill="#f4f0e4" stroke="#bbb" stroke-width="2"/><circle cx="184" cy="232" r="7" fill="#c0392b"/><circle cx="198" cy="234" r="6" fill="#d9a23a"/><path d="M148 214 L176 232 M152 210 L156 216" stroke="#cfd8dc" stroke-width="3"/>')
    if "glass" in X: o.append('<path d="M176 204 L204 204 L200 242 L180 242Z" fill="#fff" fill-opacity=".35" stroke="#cfd8dc" stroke-width="3"/><path d="M178 222 L202 222 L200 242 L180 242Z" fill="#c9852a"/>')
    if "coffee" in X: o.append('<path d="M176 210 L204 210 L200 246 L180 246Z" fill="#f4f0e4" stroke="#bbb" stroke-width="2"/><rect x="176" y="204" width="28" height="8" fill="#2a1d14"/><path d="M204 218 q12 4 0 14" stroke="#f4f0e4" stroke-width="4" fill="none"/>')
    if "cane" in X: o.append('<path d="M206 256 L200 196 Q200 186 212 190" stroke="#3a2a1a" stroke-width="7" fill="none" stroke-linecap="round"/><circle cx="212" cy="190" r="5" fill="#e9c46a"/>')
    if "photo" in X: o.append('<rect x="170" y="206" width="36" height="42" fill="#f4f0e4" transform="rotate(8 188 226)"/><rect x="175" y="211" width="26" height="26" fill="#6a7a8a" transform="rotate(8 188 226)"/>')
    if "ledger" in X: o.append('<rect x="172" y="212" width="34" height="42" rx="3" fill="#15151c" stroke="#e9c46a" stroke-width="2" transform="rotate(-6 188 232)"/><path d="M178 222 h22" stroke="#e9c46a" stroke-width="3"/>')
    if "gun" in X: o.append('<path d="M166 232 L214 220 L218 232 L186 246Z" fill="#2a2a30"/><path d="M186 246 L180 262" stroke="#5a3a1f" stroke-width="10"/>')
    if "waders" in X: o.append('<path d="M96 178 L100 256 M160 178 L156 256" stroke="#6a7a4a" stroke-width="12"/><rect x="92" y="236" width="14" height="10" fill="#c9a45a"/><rect x="150" y="236" width="14" height="10" fill="#c9a45a"/>')
    if "toy" in X: o.append('<path d="M168 238 L214 238 L210 224 L190 218 L176 226Z" fill="#c0392b"/><circle cx="182" cy="242" r="8" fill="#15151c"/><circle cx="204" cy="242" r="8" fill="#15151c"/>')
    if "lanyard" in X: o.append('<path d="M104 178 L124 222 M152 178 L132 222" stroke="#c0392b" stroke-width="4"/><rect x="118" y="222" width="20" height="26" rx="3" fill="#f4f0e4" stroke="#8a8a8a" stroke-width="2"/>')
    if "straps" in X: o.append('<path d="M92 190 L84 256 M164 190 L172 256" stroke="#2a2a2a" stroke-width="12"/>')
    if "motion" in X: o.append('<path d="M34 90 L56 96 M28 120 L52 122 M34 152 L56 146 M222 90 L200 96 M228 120 L204 122 M222 152 L200 146" stroke="#fff" stroke-opacity=".55" stroke-width="5" stroke-linecap="round"/><path d="M60 40 l8 14 M196 40 l-8 14" stroke="#e9c46a" stroke-width="4" stroke-linecap="round"/>')
    if "sq" in X: o.append('<path d="M150 200 L168 198 L166 214 L152 214Z" fill="#fff"/>')
    if "ring" in X: o.append('<circle cx="200" cy="244" r="6" fill="none" stroke="#e9c46a" stroke-width="3"/>')
    if "dress" in X: o.append('<path d="M96 178 Q128 200 160 178" stroke="#e9c46a" stroke-width="3" fill="none"/><circle cx="128" cy="204" r="5" fill="#f4ead0"/>')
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
    if hat == "paper": o.append('<path d="M92 76 L98 46 L158 46 L164 76Z" fill="#f4f0e4"/><rect x="92" y="70" width="72" height="8" fill="#c0392b"/>')
    if hat == "beanie": o.append('<path d="M78 90 Q80 40 128 40 Q176 40 178 90Z" fill="#b0453a"/><rect x="76" y="82" width="104" height="12" rx="4" fill="#8a3028"/><circle cx="128" cy="38" r="7" fill="#b0453a"/>')
    if hat == "flatcap": o.append('<path d="M80 88 Q84 52 130 50 Q178 52 178 88Z" fill="#6a6258"/><path d="M80 86 Q130 72 192 90 L184 96 Q130 84 80 94Z" fill="#4a443c"/>')
    if hat == "copcap": o.append('<path d="M84 84 Q86 46 128 46 Q170 46 172 84Z" fill="#22303a"/><rect x="80" y="78" width="96" height="10" rx="3" fill="#15151c"/><circle cx="128" cy="66" r="6" fill="#e9c46a"/>')
    if hat == "wide": o.append('<ellipse cx="128" cy="76" rx="84" ry="16" fill="#e0c07a"/><path d="M92 78 Q92 40 128 40 Q164 40 164 78Z" fill="#d4b06a"/><rect x="92" y="64" width="72" height="9" fill="#e76f51"/>')
    if hat == "helmet": o.append('<path d="M78 94 Q76 40 128 40 Q180 40 178 94 Q150 80 128 80 Q106 80 78 94Z" fill="#f0f0f0"/><path d="M110 44 V70 M146 44 V70" stroke="#2a9d8f" stroke-width="6"/>')
    if hat == "furhat": o.append('<path d="M76 90 Q76 38 128 38 Q180 38 180 90Q128 78 76 90Z" fill="#7a5a3a"/><rect x="74" y="82" width="108" height="14" rx="6" fill="#5a4028"/>')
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
    if "sunburn" in X: o.append('<ellipse cx="104" cy="130" rx="14" ry="9" fill="#e0453a" opacity=".45"/><ellipse cx="152" cy="130" rx="14" ry="9" fill="#e0453a" opacity=".45"/><ellipse cx="128" cy="124" rx="9" ry="6" fill="#e0453a" opacity=".5"/>')
    if "loupe" in X: o.append('<circle cx="150" cy="86" r="9" fill="none" stroke="#e9c46a" stroke-width="4"/>')
    if "pencil" in X: o.append('<path d="M168 100 L186 94" stroke="#e9c46a" stroke-width="5" stroke-linecap="round"/>')
    if "scar" in X: o.append(f'<path d="M150 90 L162 128" stroke="#a44" stroke-width="3" opacity=".7"/>')
    if "earring" in X: o.append(f'<circle cx="82" cy="132" r="4" fill="#e9c46a"/>')
    if "hoops" in X: o.append(f'<circle cx="80" cy="134" r="8" fill="none" stroke="#e9c46a" stroke-width="3"/><circle cx="176" cy="134" r="8" fill="none" stroke="#e9c46a" stroke-width="3"/>')
    if "shades_up" in X: o.append(f'<rect x="92" y="62" width="30" height="14" rx="5" fill="#15151c"/><rect x="134" y="62" width="30" height="14" rx="5" fill="#15151c"/><path d="M122 68 H134" stroke="#15151c" stroke-width="4"/>')
    if "crow" in X: o.append('<path d="M84 110 L94 114 M172 110 L162 114" stroke="#a97c5c" stroke-width="3" opacity=".6"/>')
    if "phones" in X: o.append('<rect x="38" y="206" width="22" height="36" rx="4" fill="#15151c" stroke="#9ad" stroke-width="2"/><rect x="196" y="206" width="22" height="36" rx="4" fill="#15151c" stroke="#e9c46a" stroke-width="2"/>')
    if "braid" in X: o.append('<path d="M82 120 Q66 170 80 214" stroke="#5a3a1f" stroke-width="16" fill="none" stroke-linecap="round"/><path d="M76 150 H90 M72 180 H86" stroke="#2a1d14" stroke-width="3"/>')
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
    if c.get("wide"): body = f'<g transform="translate(128 0) scale({c["wide"]} 1) translate(-128 0)">{body}</g>'
    if c.get("kid"): body = f'<g transform="translate(128 256) scale(.78) translate(-128 -256)">{body}</g>'
    return (f'<svg xmlns="http://www.w3.org/2000/svg" viewBox="32 0 192 256" width="192" height="256">'
            f'{body}</svg>')

if __name__ == "__main__":
    out = os.path.join(os.path.dirname(__file__), "..", "..", "assets", "portraits")
    os.makedirs(out, exist_ok=True)
    for cid in CAST:
        for ex in ("neutral", "happy", "angry"):
            open(os.path.join(out, f"{cid}_{ex}.svg"), "w").write(svg(cid, ex))
    print(len(CAST) * 3, "svgs")
