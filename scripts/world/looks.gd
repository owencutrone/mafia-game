class_name Looks
extends RefCounted
## Shared character look data, mirrored from tools/portraits/make_portraits.py CAST.
## Portraits and pixel sprites both read this idea: keep the two in sync (add new candidates here AND in CAST).

const SKIN := {"dark": "#7a4a2e", "light": "#f1c9a5", "tan": "#d9a273", "olive": "#c68e5f", "brown": "#a8693f", "pale": "#f4d6bf"}

const CAST := {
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
	"nicky": {"skin": "tan", "hair": "#2a1d14", "style": "slick", "face": "stache", "outfit": "#a07a3a", "accent": "#e9c46a", "collar": "tie", "extras": ["pinstripe"], "hat": "fedora", "hatc": "#6b4f2a"},
	"gino": {"skin": "tan", "hair": "#5a5a5a", "style": "bald", "face": "stache", "outfit": "#f1ede4", "accent": "#c0392b", "collar": "open", "extras": ["apron"], "hat": "none"},
	"park": {"skin": "pale", "hair": "#9a9a9a", "style": "side", "face": "none", "outfit": "#e9e2cf", "accent": "#2a9d8f", "collar": "tie", "extras": ["glasses"], "hat": "none"},
	"walter": {"skin": "dark", "hair": "#9a9a9a", "style": "short", "face": "beard", "outfit": "#2e3a5a", "accent": "#e9c46a", "collar": "tie", "extras": ["glasses", "watch"], "hat": "fedora", "hatc": "#5b4a3a"},
	"grunt_1": {"skin": "tan", "hair": "#1c1c1c", "style": "short", "face": "none", "outfit": "#444444", "accent": "#bbbbbb", "collar": "open", "extras": [], "hat": "flat"},
	"grunt_2": {"skin": "brown", "hair": "#1c1c1c", "style": "bald", "face": "stubble", "outfit": "#5c3d2e", "accent": "#e9c46a", "collar": "open", "extras": [], "hat": "none"},
	"grunt_3": {"skin": "light", "hair": "#a0522d", "style": "messy", "face": "none", "outfit": "#3a5a40", "accent": "#e9c46a", "collar": "open", "extras": [], "hat": "cap"},
	"grunt_4": {"skin": "olive", "hair": "#2a1d14", "style": "slick", "face": "goatee", "outfit": "#1d3557", "accent": "#e76f51", "collar": "tie", "extras": ["glasses"], "hat": "none"},
	"han": {"skin": "pale", "hair": "#1c1c1c", "style": "bun", "face": "none", "outfit": "#1c1c1c", "accent": "#f4f0e4", "collar": "blouse", "extras": ["lips"], "hat": "none"},
	"joon": {"skin": "pale", "hair": "#1c1c1c", "style": "messy", "face": "none", "outfit": "#e9e2cf", "accent": "#e76f51", "collar": "tie", "extras": ["mic"], "hat": "none"},
	"mateo": {"skin": "olive", "hair": "#1c1c1c", "style": "short", "face": "none", "outfit": "#c9a86a", "accent": "#9acd32", "collar": "open", "extras": [], "hat": "cap", "hatc": "#9acd32"},
	"ernesto": {"skin": "brown", "hair": "#a8a8a8", "style": "short", "face": "stache", "outfit": "#f1ede4", "accent": "#c0392b", "collar": "open", "extras": ["apron"], "hat": "none"},
	"denise": {"skin": "dark", "hair": "#1c1c1c", "style": "messy", "face": "none", "outfit": "#5a2a3a", "accent": "#e9c46a", "collar": "blouse", "extras": ["lips", "glasses"], "hat": "none"}
}


static func has(id: String) -> bool:
	return CAST.has(id)
