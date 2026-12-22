class_name Looks
extends RefCounted
## Shared character look data, mirrored from tools/portraits/make_portraits.py CAST.
## Portraits and pixel sprites both read this idea: keep the two in sync (add new candidates here AND in CAST).

const SKIN := {"dark": "#7a4a2e", "light": "#f1c9a5", "tan": "#d9a273", "olive": "#c68e5f", "brown": "#a8693f", "pale": "#f4d6bf", "deep": "#5e3a22"}

static var CAST := {
	"player": {"skin": "tan", "hair": "#2a1d14", "style": "short", "face": "none", "outfit": "#264653", "accent": "#e76f51", "collar": "open", "extras": [], "hat": "none"},
	"sal": {"skin": "light", "hair": "#cfcfcf", "style": "slick", "face": "stache", "outfit": "#1f1f2b", "accent": "#e76f51", "collar": "tie", "extras": ["cigar", "pinstripe"], "hat": "fedora"},
	"tony": {"skin": "light", "hair": "#2a1d14", "style": "slick", "face": "stubble", "outfit": "#2f3e46", "accent": "#e9c46a", "collar": "tie", "extras": ["scar", "pinstripe"], "hat": "none"},
	"donna": {"skin": "light", "hair": "#4a2511", "style": "long", "face": "none", "outfit": "#8c2f39", "accent": "#e9c46a", "collar": "blouse", "extras": ["lips", "earring"], "hat": "none"},
	"vince": {"skin": "light", "hair": "#5a3a1f", "style": "messy", "face": "none", "outfit": "#2a9d8f", "accent": "#f4a261", "collar": "open", "extras": [], "hat": "none"},
	"paulie": {"skin": "light", "hair": "#999999", "style": "bald", "face": "stache", "outfit": "#6b705c", "accent": "#e9c46a", "collar": "open", "extras": [], "hat": "none"},
	"lucia": {"skin": "pale", "hair": "#e8e8e8", "style": "bun", "face": "none", "outfit": "#7a4e7a", "accent": "#f4a261", "collar": "blouse", "extras": ["glasses"], "hat": "none"},
	"dom": {"skin": "light", "hair": "#9a9a9a", "style": "short", "face": "none", "outfit": "#15151c", "accent": "#f5f5f0", "collar": "priest", "extras": ["glasses"], "hat": "none"},
	"ray": {"skin": "light", "hair": "#7a4a22", "style": "short", "face": "stache", "outfit": "#8a7f6a", "accent": "#e9c46a", "collar": "tie", "extras": ["donut"], "hat": "none"},
	"gabriel": {"skin": "olive", "hair": "#cfcfcf", "style": "slick", "face": "stache", "outfit": "#f4ead0", "accent": "#e9c46a", "collar": "open", "extras": ["chain", "guayabera"], "hat": "none"},
	"dooho": {"skin": "pale", "hair": "#1c1c1c", "style": "side", "face": "none", "outfit": "#2b2d42", "accent": "#e76f51", "collar": "tie", "extras": ["glasses"], "hat": "none"},
	"rosa": {"skin": "brown", "hair": "#1c1c1c", "style": "long", "face": "none", "outfit": "#e76f51", "accent": "#e9c46a", "collar": "blouse", "extras": ["lips", "hoops", "flower"], "hat": "none"},
	"earl": {"skin": "tan", "hair": "#7a4a22", "style": "short", "face": "beard", "outfit": "#a63d2f", "accent": "#d9d4c0", "collar": "open", "extras": [], "hat": "cap"},
	"rayven": {"skin": "olive", "hair": "#1c1c1c", "style": "short", "face": "goatee", "outfit": "#efe3c2", "accent": "#c9a45a", "collar": "open", "extras": ["mic", "barong"], "hat": "none"},
	"tal": {"skin": "pale", "hair": "#bdbdbd", "style": "side", "face": "none", "outfit": "#3d405b", "accent": "#cfd8dc", "collar": "tie", "extras": ["glasses", "tea"], "hat": "none"},
	"minjun": {"skin": "pale", "hair": "#1c1c1c", "style": "short", "face": "none", "outfit": "#3a3f47", "accent": "#2a9d8f", "collar": "tie", "extras": [], "hat": "none"},
	"sujin": {"skin": "pale", "hair": "#1c1c1c", "style": "long", "face": "none", "outfit": "#8a8f98", "accent": "#2a9d8f", "collar": "blouse", "extras": [], "hat": "none"},
	"danny": {"skin": "pale", "hair": "#6a4a2a", "style": "messy", "face": "none", "outfit": "#4a5a3a", "accent": "#e9c46a", "collar": "open", "extras": ["earring"], "hat": "none"},
	"hector": {"skin": "brown", "hair": "#2a1d14", "style": "short", "face": "stache", "outfit": "#9a8f6a", "accent": "#f4a261", "collar": "open", "extras": [], "hat": "flat", "hatc": "#c9a86a"},
	"carmen": {"skin": "olive", "hair": "#1c1c1c", "style": "bun", "face": "none", "outfit": "#2f6a4f", "accent": "#e76f51", "collar": "blouse", "extras": ["lips"], "hat": "none"},
	"lalo": {"skin": "brown", "hair": "#1c1c1c", "style": "bald", "face": "stubble", "outfit": "#f1ede4", "accent": "#e9c46a", "collar": "open", "extras": ["chain"], "hat": "none"},
	"sarge": {"skin": "light", "hair": "#9a9a9a", "style": "short", "face": "stache", "outfit": "#5a6a3a", "accent": "#c9a45a", "collar": "open", "extras": ["scar"], "hat": "cap", "hatc": "#3e4a2a"},
	"nicky": {"skin": "tan", "hair": "#2a1d14", "style": "slick", "face": "stache", "outfit": "#a07a3a", "accent": "#e9c46a", "collar": "tie", "extras": ["pinstripe"], "hat": "fedora", "hatc": "#6b4f2a"},
	"gino": {"skin": "tan", "hair": "#5a5a5a", "style": "bald", "face": "stache", "outfit": "#f1ede4", "accent": "#c0392b", "collar": "open", "extras": ["apron"], "hat": "none"},
	"park": {"skin": "pale", "hair": "#1c1c1c", "style": "side", "face": "none", "outfit": "#e9e2cf", "accent": "#2a9d8f", "collar": "tie", "extras": ["glasses"], "hat": "none"},
	"sascha": {"skin": "light", "hair": "#2a2a38", "style": "messy", "face": "none", "outfit": "#3a4a6a", "accent": "#e9c46a", "collar": "open", "extras": ["glasses", "loupe"], "hat": "none"},
	"dkim": {"skin": "pale", "hair": "#6a1b9a", "style": "slick", "face": "none", "outfit": "#e9c46a", "accent": "#c1121f", "collar": "open", "extras": ["chain", "shades_up"], "hat": "none"},
	"walter": {"skin": "dark", "hair": "#9a9a9a", "style": "short", "face": "beard", "outfit": "#2e3a5a", "accent": "#e9c46a", "collar": "tie", "extras": ["glasses", "watch"], "hat": "fedora", "hatc": "#5b4a3a"},
	"grunt_1": {"skin": "tan", "hair": "#1c1c1c", "style": "short", "face": "none", "outfit": "#444444", "accent": "#bbbbbb", "collar": "open", "extras": [], "hat": "flat"},
	"grunt_2": {"skin": "brown", "hair": "#1c1c1c", "style": "bald", "face": "stubble", "outfit": "#5c3d2e", "accent": "#e9c46a", "collar": "open", "extras": [], "hat": "none"},
	"grunt_3": {"skin": "light", "hair": "#a0522d", "style": "messy", "face": "none", "outfit": "#3a5a40", "accent": "#e9c46a", "collar": "open", "extras": [], "hat": "cap"},
	"grunt_4": {"skin": "olive", "hair": "#2a1d14", "style": "slick", "face": "goatee", "outfit": "#1d3557", "accent": "#e76f51", "collar": "tie", "extras": ["glasses"], "hat": "none"},
	"dario": {"skin": "tan", "hair": "#3a2314", "style": "messy", "face": "none", "outfit": "#c0392b", "accent": "#f4ead5", "collar": "open", "extras": ["earring"], "hat": "none"},
	"bruno": {"skin": "light", "hair": "#2a1d14", "style": "slick", "face": "stubble", "outfit": "#3a3a40", "accent": "#e9c46a", "collar": "tie", "extras": [], "hat": "none"},
	"gigi": {"skin": "light", "hair": "#3a2314", "style": "long", "face": "none", "outfit": "#c06a8a", "accent": "#f4d6bf", "collar": "blouse", "extras": ["lips"], "hat": "none"},
	"sammy": {"skin": "light", "hair": "#b5b5b5", "style": "short", "face": "stache", "outfit": "#5a4a3a", "accent": "#d9c89a", "collar": "open", "extras": [], "hat": "none"},
	"soyeon": {"skin": "pale", "hair": "#1c1c1c", "style": "long", "face": "none", "outfit": "#3a2a3a", "accent": "#e9c46a", "collar": "blouse", "extras": ["lips", "earring"], "hat": "none"},
	"hyuk": {"skin": "pale", "hair": "#1c1c1c", "style": "messy", "face": "none", "outfit": "#8a6e4a", "accent": "#f4ead0", "collar": "tie", "extras": ["glasses"], "hat": "none"},
	"rafa": {"skin": "olive", "hair": "#1c1c1c", "style": "short", "face": "goatee", "outfit": "#7a3a22", "accent": "#e9c46a", "collar": "open", "extras": ["scar"], "hat": "none"},
	"lupe": {"skin": "olive", "hair": "#a8a8a8", "style": "bun", "face": "none", "outfit": "#5a3a5a", "accent": "#e9c46a", "collar": "blouse", "extras": ["earring"], "hat": "none"},
	"chuy": {"skin": "olive", "hair": "#1c1c1c", "style": "short", "face": "none", "outfit": "#c9a86a", "accent": "#2a9d8f", "collar": "open", "extras": [], "hat": "cap"},
	"dee": {"skin": "dark", "hair": "#1c1c1c", "style": "short", "face": "stubble", "outfit": "#2e3a5a", "accent": "#e9c46a", "collar": "open", "extras": [], "hat": "none"},
	"marcus": {"skin": "dark", "hair": "#1c1c1c", "style": "short", "face": "goatee", "outfit": "#4a3a2a", "accent": "#e9c46a", "collar": "tie", "extras": ["earring"], "hat": "none"},
	"oksana": {"skin": "pale", "hair": "#c9a24a", "style": "long", "face": "none", "outfit": "#4a5a3a", "accent": "#e9c46a", "collar": "open", "extras": ["scar"], "hat": "none"},
	"billy": {"skin": "light", "hair": "#8a5a2a", "style": "messy", "face": "stubble", "outfit": "#9a8a4a", "accent": "#a63d2f", "collar": "open", "extras": [], "hat": "cap"},
	"ana": {"skin": "tan", "hair": "#2a1d14", "style": "long", "face": "none", "outfit": "#b0303a", "accent": "#e9c46a", "collar": "blouse", "extras": ["lips", "hoops"], "hat": "none"},
	"hotdog": {"skin": "light", "hair": "#7a4a22", "style": "short", "face": "stache", "outfit": "#f1ede4", "accent": "#c0392b", "collar": "open", "extras": ["apron"], "hat": "paper", "hatc": "#f4f0e4"},
	"preacher": {"skin": "dark", "hair": "#1c1c1c", "style": "short", "face": "stubble", "outfit": "#f4f0e4", "accent": "#15151c", "collar": "tie", "extras": ["book"], "hat": "none"},
	"boxer": {"skin": "brown", "hair": "#9a9a9a", "style": "short", "face": "none", "outfit": "#4a5a6a", "accent": "#e9c46a", "collar": "open", "extras": ["towel", "scar"], "hat": "none"},
	"neighbor": {"skin": "olive", "hair": "#d8d8d8", "style": "bun", "face": "none", "outfit": "#d98aa0", "accent": "#f4ead0", "collar": "blouse", "extras": ["glasses", "binoculars"], "hat": "none"},
	"bookie": {"skin": "light", "hair": "#6b4a2a", "style": "messy", "face": "none", "outfit": "#8a7a4a", "accent": "#f4ead0", "collar": "tie", "extras": ["pencil"], "hat": "none"},
	"busker": {"skin": "pale", "hair": "#1c1c1c", "style": "messy", "face": "none", "outfit": "#5a4a6a", "accent": "#e9c46a", "collar": "open", "extras": ["guitar"], "hat": "beanie", "hatc": "#b0453a"},
	"cabbie": {"skin": "light", "hair": "#8a8a8a", "style": "short", "face": "stubble", "outfit": "#7a6a3a", "accent": "#e9c46a", "collar": "open", "extras": [], "hat": "flatcap", "hatc": "#6a6258"},
	"beatcop": {"skin": "light", "hair": "#5a3a1f", "style": "short", "face": "stache", "outfit": "#2f3e66", "accent": "#e9c46a", "collar": "tie", "extras": ["donut", "badge"], "hat": "copcap", "hatc": "#22303a"},
	"florist": {"skin": "olive", "hair": "#3a2314", "style": "bun", "face": "none", "outfit": "#4a8a5a", "accent": "#e76f51", "collar": "blouse", "extras": ["lips", "flowers"], "hat": "wide", "hatc": "#d4b06a"},
	"shoeshine": {"skin": "dark", "hair": "#9a9a9a", "style": "short", "face": "stache", "outfit": "#3a3a4a", "accent": "#c0392b", "collar": "bowtie", "extras": [], "hat": "none"},
	"newsie": {"skin": "light", "hair": "#7a4a22", "style": "messy", "face": "none", "outfit": "#8a7a5a", "accent": "#e9c46a", "collar": "open", "extras": ["papers"], "hat": "flatcap", "hatc": "#6a6258", "kid": true},
	"fishmonger": {"skin": "tan", "hair": "#d0d0d0", "style": "bald", "face": "beard", "outfit": "#e6a23a", "accent": "#2a6a8a", "collar": "open", "extras": ["apron"], "hat": "none"},
	"pigeon_lady": {"skin": "pale", "hair": "#e8e8e8", "style": "bun", "face": "none", "outfit": "#8a7a6a", "accent": "#d9c89a", "collar": "blouse", "extras": ["crumbs"], "hat": "none"},
	"lemonade": {"skin": "tan", "hair": "#3a2314", "style": "messy", "face": "none", "outfit": "#e9d44a", "accent": "#e76f51", "collar": "open", "extras": [], "hat": "none", "kid": true},
	"mechanic": {"skin": "olive", "hair": "#1c1c1c", "style": "short", "face": "stache", "outfit": "#3a5a8a", "accent": "#e9c46a", "collar": "open", "extras": ["grease"], "hat": "none"},
	"barmaid": {"skin": "light", "hair": "#a0522d", "style": "long", "face": "none", "outfit": "#6a3a3a", "accent": "#e9c46a", "collar": "blouse", "extras": ["lips", "rag"], "hat": "none"},
	"pawnbroker": {"skin": "pale", "hair": "#bdbdbd", "style": "side", "face": "none", "outfit": "#4a4a3a", "accent": "#d9c89a", "collar": "tie", "extras": ["glasses", "loupe"], "hat": "none"},
	"courier": {"skin": "dark", "hair": "#1c1c1c", "style": "short", "face": "none", "outfit": "#c8f03a", "accent": "#e76f51", "collar": "open", "extras": ["lips"], "hat": "helmet", "hatc": "#f0f0f0"},
	"grandpa_chess": {"skin": "pale", "hair": "#e0e0e0", "style": "bald", "face": "beard", "outfit": "#5a4a3a", "accent": "#d9c89a", "collar": "tie", "extras": ["glasses"], "hat": "furhat", "hatc": "#7a5a3a"},
	"tourist": {"skin": "light", "hair": "#c9a24a", "style": "short", "face": "none", "outfit": "#2a9d8f", "accent": "#e76f51", "collar": "open", "extras": ["hawaiian", "sunburn"], "hat": "none"},
	"han": {"skin": "pale", "hair": "#1c1c1c", "style": "bun", "face": "none", "outfit": "#1c1c1c", "accent": "#f4f0e4", "collar": "blouse", "extras": ["lips"], "hat": "none"},
	"joon": {"skin": "pale", "hair": "#1c1c1c", "style": "messy", "face": "none", "outfit": "#e9e2cf", "accent": "#e76f51", "collar": "tie", "extras": ["mic"], "hat": "none"},
	"mateo": {"skin": "olive", "hair": "#1c1c1c", "style": "short", "face": "none", "outfit": "#c9a86a", "accent": "#9acd32", "collar": "open", "extras": [], "hat": "cap", "hatc": "#9acd32"},
	"ernesto": {"skin": "brown", "hair": "#a8a8a8", "style": "short", "face": "stache", "outfit": "#f1ede4", "accent": "#c0392b", "collar": "open", "extras": ["apron"], "hat": "none"},
	"denise": {"skin": "dark", "hair": "#1c1c1c", "style": "messy", "face": "none", "outfit": "#5a2a3a", "accent": "#e9c46a", "collar": "blouse", "extras": ["lips", "glasses"], "hat": "none"}
}


## Santo Perro cast (campaign "perro"). Kept apart from CAST so the Made Man voice test stays green until Perro voices are wired in.
const PERRO_CAST := {
	"shawn": {"skin": "brown", "hair": "#1a1410", "style": "short", "face": "none", "outfit": "#4a5560", "accent": "#101014", "collar": "open", "extras": ["tee", "scar"], "hat": "none"},
	"edie": {"skin": "dark", "hair": "#cfcfcf", "style": "bun", "face": "none", "outfit": "#7a4a6a", "accent": "#f4ead0", "collar": "blouse", "extras": ["glasses", "dress"], "hat": "none"},
	"lisa": {"skin": "brown", "hair": "#2a1d14", "style": "bun", "face": "none", "outfit": "#8fa6b8", "accent": "#e8e8e8", "collar": "blouse", "extras": ["lanyard"], "hat": "none"},
	"marcus_jr": {"skin": "brown", "hair": "#1a1410", "style": "short", "face": "none", "outfit": "#c0392b", "accent": "#f4d94a", "collar": "open", "extras": ["toy"], "hat": "none", "kid": true},
	"tre": {"skin": "dark", "hair": "#1a1410", "style": "messy", "face": "none", "outfit": "#f0b429", "accent": "#e9c46a", "collar": "open", "extras": ["chain", "straps", "motion"], "hat": "none"},
	"moss": {"skin": "deep", "hair": "#9a9a9a", "style": "short", "face": "beard", "outfit": "#f1f1f1", "accent": "#c9c9c0", "collar": "open", "extras": ["glasses", "smock"], "hat": "none"},
	"dice": {"skin": "brown", "hair": "#1a1410", "style": "short", "face": "goatee", "outfit": "#5a4a3a", "accent": "#e9c46a", "collar": "open", "extras": ["earring"], "hat": "flatcap", "hatc": "#3a3028"},
	"kee": {"skin": "deep", "hair": "#1a1410", "style": "long", "face": "none", "outfit": "#2a2a2a", "accent": "#e9c46a", "collar": "open", "extras": ["lips", "glasses", "ledger"], "hat": "none"},
	"rayray": {"skin": "deep", "hair": "#d8d8d8", "style": "short", "face": "beard", "outfit": "#6a6a6a", "accent": "#d9c89a", "collar": "open", "extras": ["crow"], "hat": "flatcap", "hatc": "#4a4a4a"},
	"pudge": {"skin": "brown", "hair": "#2a1d14", "style": "short", "face": "stubble", "outfit": "#a09a8a", "accent": "#c0392b", "collar": "open", "extras": ["grease", "photo"], "hat": "none", "wide": 1.1},
	"aunt_dee": {"skin": "dark", "hair": "#1a1410", "style": "long", "face": "none", "outfit": "#c06a8a", "accent": "#e9c46a", "collar": "blouse", "extras": ["lips", "hoops"], "hat": "none"},
	"fish": {"skin": "light", "hair": "#cfcfcf", "style": "short", "face": "beard", "outfit": "#6a7a4a", "accent": "#c9a45a", "collar": "open", "extras": ["waders", "gun", "crow"], "hat": "wide", "hatc": "#8a9a5a"},
	"dbo": {"skin": "dark", "hair": "#1a1410", "style": "short", "face": "none", "outfit": "#0e9aa7", "accent": "#f28c28", "collar": "open", "extras": ["jersey", "ledger"], "hat": "none"},
	"gianni": {"skin": "light", "hair": "#2a1d14", "style": "slick", "face": "none", "outfit": "#f4f4f4", "accent": "#ffffff", "collar": "tie", "extras": ["sq", "ring"], "hat": "none"},
	"aurelio": {"skin": "light", "hair": "#d8d8d8", "style": "side", "face": "none", "outfit": "#2a2a30", "accent": "#c0c0c8", "collar": "tie", "extras": ["chair", "cane", "pinstripe"], "hat": "none"},
	"sally": {"skin": "light", "hair": "#2a2a2a", "style": "slick", "face": "stubble", "outfit": "#4a4a4a", "accent": "#e9c46a", "collar": "tie", "extras": ["pinstripe"], "hat": "none"},
	"elena": {"skin": "olive", "hair": "#cfd2d6", "style": "bun", "face": "none", "outfit": "#6a6a74", "accent": "#e8e8e8", "collar": "blouse", "extras": ["watch"], "hat": "none"},
	"gordo": {"skin": "olive", "hair": "#1c1c1c", "style": "slick", "face": "stache", "outfit": "#2a1a3a", "accent": "#e9c46a", "collar": "tie", "extras": ["napkin", "plate", "cigar"], "hat": "none", "wide": 1.22},
	"tito": {"skin": "olive", "hair": "#1c1c1c", "style": "short", "face": "stubble", "outfit": "#8a8a6a", "accent": "#e9c46a", "collar": "open", "extras": ["scar"], "hat": "none"},
	"copper": {"skin": "dark", "hair": "#cfcfcf", "style": "short", "face": "goatee", "outfit": "#2e8b57", "accent": "#e9c46a", "collar": "open", "extras": ["mink", "gold", "glasses", "cane"], "hat": "fedora", "hatc": "#1e6b45"},
	"jazz": {"skin": "brown", "hair": "#1a1410", "style": "long", "face": "none", "outfit": "#1e6b45", "accent": "#e9c46a", "collar": "blouse", "extras": ["lips", "hoops", "gold"], "hat": "none"},
	"soup": {"skin": "dark", "hair": "#1a1410", "style": "bald", "face": "none", "outfit": "#e8e0d0", "accent": "#2e8b57", "collar": "open", "extras": ["apron"], "hat": "none", "wide": 1.25},
	"finn": {"skin": "light", "hair": "#9a9a9a", "style": "messy", "face": "stubble", "outfit": "#2a4a7a", "accent": "#f5f5f0", "collar": "priest", "extras": ["glass"], "hat": "none", "wide": 1.06},
	"nellie": {"skin": "light", "hair": "#a0522d", "style": "long", "face": "none", "outfit": "#3a6aa0", "accent": "#f4ead0", "collar": "blouse", "extras": ["lips"], "hat": "none"},
	"henry": {"skin": "light", "hair": "#7a4a22", "style": "short", "face": "none", "outfit": "#4a5a6a", "accent": "#e9c46a", "collar": "open", "extras": [], "hat": "flatcap", "hatc": "#3a4450"},
	"vaughn": {"skin": "light", "hair": "#5a3a1f", "style": "messy", "face": "stubble", "outfit": "#7a6a5a", "accent": "#8a6a4a", "collar": "tie", "extras": ["coffee"], "hat": "none"},
	"klein": {"skin": "light", "hair": "#6a5a3a", "style": "side", "face": "none", "outfit": "#8a6a3a", "accent": "#e9c46a", "collar": "tie", "extras": ["glasses", "pencil"], "hat": "none"},
	"chef_bruno": {"skin": "light", "hair": "#2a1d14", "style": "short", "face": "stache", "outfit": "#f1f1f1", "accent": "#c0392b", "collar": "open", "extras": ["apron"], "hat": "paper"}
}


static func has(id: String) -> bool:
	return CAST.has(id) or PERRO_CAST.has(id)


## Look entry for an id from either table (empty if unknown).
static func entry(id: String) -> Dictionary:
	if CAST.has(id): return CAST[id]
	return PERRO_CAST.get(id, {})
