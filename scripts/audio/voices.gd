class_name Voices
extends RefCounted
## Babble voices: every person gets their own text blip (Animal Crossing / Undertale style).
## One row per person id (same ids as Looks.CAST / Game.PEOPLE). tests/test_voices.gd fails if any
## person has no row, or two rows share a sound. Sounds are synthesized in code (see Babble), so no samples.
##
## Row: [hz, wave, ms, glide, jitter, vibrato, bright, air, skip, pattern, vol]
##  hz      base pitch of the blip       wave   sin soft | tri warm | sq hard | saw buzzy | pul nasal | fm bell/odd
##  ms      length of one blip           glide  semitone slide during the blip (+ up, - down: gruff or lilting)
##  jitter  random-ish pitch spread in semitones per letter (nervous = high, deadpan = 0)
##  vibrato wobble in Hz (shaky, singing)  bright 0 dull .. 1 sharp   air breath noise (whispery, hoarse)
##  skip    voice every Nth letter (slow, deliberate speakers skip more)
##  pattern semitone steps the letters cycle through = the rhythm/melody of how they talk
##  vol     loudness 0..1
const W := {"sin": 0, "tri": 1, "sq": 2, "saw": 3, "pul": 4, "fm": 5}

const DATA := {
	# Santoro family
	"sal":     [92,  "saw", 95, -3.0, 0.8, 0.0, 0.30, 0.25, 2, [0, -2, 0, -4], 0.85],      # gruff old boss: low, slow, growling
	"tony":    [122, "sq",  55, 0.0,  0.2, 0.0, 0.40, 0.00, 1, [0, 0, -1, 0],  0.70],      # dry deadpan: flat and even
	"donna":   [270, "pul", 38, 0.5,  0.4, 0.0, 0.70, 0.00, 1, [0, 3, 0, 5],    0.75],      # clipped, numbers first
	"vince":   [338, "tri", 36, 1.0,  2.6, 9.0, 0.60, 0.00, 1, [0, 4, -2, 3, 7], 0.80],    # eager, rambling, nervous
	"paulie":  [104, "tri", 70, -2.0, 1.0, 0.0, 0.35, 0.10, 1, [0, -2, -2, 0],  0.85],     # grumbler, falls at the end
	"lucia":   [218, "sin", 85, 1.5,  0.8, 5.0, 0.40, 0.00, 1, [0, 2, 4, 2],    0.85],     # warm, bossy nonna
	"dom":     [156, "tri", 80, 0.0,  0.2, 3.0, 0.25, 0.00, 2, [0, 0, 2, 0],    0.75],     # calm priest, near a chant
	"denise":  [330, "fm", 55, 0.5,  0.6, 0.0, 0.55, 0.05, 1, [0, 2, 0, -1],   0.75],
	"frankie": [150, "saw", 48, 1.5, 1.8, 3.0, 0.75, 0.05, 1, [0, 4, 7, 4, 9, 2], 0.90],  # booming storyteller, theatrical swoops
	"sarge":   [78,  "saw", 34, -1.5, 0.3, 0.0, 0.15, 0.30, 1, [0, 0, 5, 0],    0.95],  # range owner: barked, half-deaf
	"joey":    [380, "sq",  30, 0.0, 3.2, 0.0, 0.85, 0.00, 1, [0, 7, 3, 9, 5, 12], 0.60],  # hustler: rapid, high, jittery pitch
	"angie":   [88,  "pul", 90, -1.0, 0.0, 0.0, 0.20, 0.00, 3, [0, 0, 0, 12],      0.95],  # deadpan low, sudden loud
	"dice":    [196, "tri", 58, 0.5,  0.5, 2.0, 0.45, 0.00, 1, [0, 3, 0, -2, 5],  0.75],    # Kings driver: easy, rolling, a little sing-song
	"kee":     [248, "sin", 46, 0.0,  0.1, 0.0, 0.60, 0.05, 2, [0, 0, 4, 0],     0.70],    # keeps the books: even, careful, counts under her breath
	"gigi":    [412, "tri", 42, 2.0,  2.4, 6.0, 0.60, 0.00, 1, [0, 5, 2, 7, 4], 0.80],     # lovable screwup, bubbly
	"bruno":   [135, "fm",  60, 0.0,  0.4, 0.0, 0.50, 0.00, 1, [0, 2, 0, 2, -3], 0.70],
	# Kim syndicate
	"dooho":   [142, "sin", 50, 0.0,  0.0, 0.0, 0.55, 0.00, 1, [0, 0, 0, 0],    0.75],     # calm, exact: perfectly steady
	"dkim":    [302, "saw",  58, 1.5,  1.8, 3.0, 0.70, 0.00, 1, [0, 5, 3, 8, 2], 0.80],    # rich kid: loud, swoopy, delighted with himself
	"sascha":  [208, "fm",   44, 0.0,  0.2, 0.0, 0.65, 0.00, 1, [0, 0, 2, 0],    0.60],    # dry, exact collector, flat as a sleeve
	"han":     [182, "pul",  45, 0.0,  0.3, 0.0, 0.45, 0.00, 1, [0, 3, 0, 3],    0.55],     # notices everything, crisp
	"joon":    [320, "saw",  80, 2.0,  1.4, 6.0, 0.50, 0.00, 1, [0, 7, 4, 9, 5], 0.80],     # bartender who sings badly
	"minjun":  [102, "sq",  42, 0.0,  0.0, 0.0, 0.25, 0.00, 3, [0],             0.60],     # says only what is needed
	"sujin":   [276, "sin", 40, 0.0,  0.2, 0.0, 0.20, 0.45, 2, [0, 1],          0.35],     # forgettable, almost a whisper
	"danny":   [388, "sq",  32, 1.0,  2.2, 10.0, 0.65, 0.00, 1, [0, 5, 2, 7],    0.70],    # fast, scared
	"soyeon":  [340, "pul", 60, 1.0,  1.0, 4.0, 0.55, 0.00, 1, [0, 4, 7, 4],    0.80],     # wildcard, bright and bold
	"hyuk":    [252, "fm", 38, 1.5,  2.0, 0.0, 0.40, 0.00, 1, [0, 3, 1, 5],    0.65],     # charming screwup
	"park":    [166, "sin", 70, -1.0, 0.3, 0.0, 0.30, 0.10, 2, [0, -1, 0, -2],  0.70],     # polite shopkeeper
	# Hernandez cartel
	"gabriel": [128, "tri", 90, -1.0, 0.3, 4.0, 0.35, 0.00, 2, [0, 2, 0, -2],   0.85],     # smooth, generous, polite threats
	"rosa":    [375, "pul", 70, 1.5,  1.0, 0.0, 0.80, 0.00, 1, [0, 4, 7, 4, 9], 0.95],     # loud, warm, musical
	"dario":   [145, "saw", 55, -0.5, 0.8, 0.0, 0.45, 0.00, 1, [0, 2, 4, 2],    0.80],     # hockey-big cousin, friendly rumble
	"mateo":   [196, "saw", 48, 1.0,  1.5, 0.0, 0.55, 0.00, 1, [0, 3, 5, 2],    0.65],     # young nephew, eager
	"ernesto": [112, "tri", 65, 0.0,  0.6, 0.0, 0.40, 0.00, 1, [0, 2, -2, 0],   0.75],     # taquero, friendly low
	"hector":  [158, "sq",  50, 0.0,  0.5, 0.0, 0.50, 0.00, 1, [0, 0, 3, 0],    0.65],     # driver, steady cool
	"carmen":  [208, "tri", 75, 0.0,  0.3, 0.0, 0.30, 0.00, 1, [0, 2, 0],       0.70],     # medic, soothing
	"lalo":    [78,  "sin", 100, -1.0, 0.2, 0.0, 0.15, 0.15, 2, [0, -1, 0],     0.75],     # huge and gentle, slow
	"rafa":    [175, "saw", 50, -1.0, 1.0, 0.0, 0.60, 0.10, 1, [0, 3, -2, 5],   0.70],     # scarred hothead
	"lupe":    [262, "tri",  85, 0.0,  0.5, 5.0, 0.30, 0.00, 1, [0, 2, 0],       0.65],     # old aunt, quavery
	"chuy":    [300, "tri", 45, 1.0,  1.5, 0.0, 0.60, 0.00, 1, [0, 4, 2, 6],    0.70],     # cheerful runner
	# Pastel bratva, Jackson crew, Dixon, Ocampo
	"tal":     [112, "sin", 62, -1.0, 0.0, 0.0, 0.20, 0.35, 2, [0, 0, -2],      0.55],     # quiet, dry
	"oksana":  [190, "sq",  55, -1.0, 0.4, 0.0, 0.35, 0.15, 1, [0, -2, 0, 3],   0.70],     # scarred bratva enforcer
	"walter":  [84,  "sin", 105, -1.0, 0.2, 3.0, 0.20, 0.00, 2, [0, 2, 0, -2],  0.90],     # deep, warm, measured
	"dee":     [216, "pul", 50, 0.0,  0.5, 0.0, 0.45, 0.00, 1, [0, 2, 4, 2],    0.70],
	"marcus":  [146, "fm",  70, 0.0,  0.4, 2.0, 0.40, 0.00, 1, [0, 3, 0, 5],    0.75],
	"earl":    [97,  "tri", 125, -3.0, 0.6, 0.0, 0.15, 0.05, 2, [0, -2, -4],    0.85],     # slow southern drawl
	"billy":   [258, "saw", 65, 1.5,  1.8, 0.0, 0.45, 0.00, 1, [0, 3, 6, 2],    0.65],     # dixon boy, twangy
	"rayven":  [284, "fm",  75, 2.0,  1.0, 7.0, 0.70, 0.00, 1, [0, 5, 9, 12, 9, 5], 0.95], # theatrical, joyful, singing
	"ana":     [322, "sin", 60, 1.0,  0.8, 0.0, 0.50, 0.00, 1, [0, 3, 5, 3],    0.75],
	# Cops, locals, shopkeepers
	"ray":     [118, "pul", 58, 0.0,  0.4, 0.0, 0.50, 0.00, 1, [0, 1, 0, 1],    0.70],     # detective, casual
	"beatcop": [140, "sq",  62, 0.0,  0.2, 0.0, 0.55, 0.00, 2, [0, 0, 5],       0.60],     # officious
	"nicky":   [236, "pul", 36, 1.0,  1.8, 0.0, 0.65, 0.00, 1, [0, 3, 0, 3],    0.75],     # hustler, says everything twice
	"gino":    [132, "sin", 78, -0.5, 0.7, 0.0, 0.35, 0.00, 1, [0, 2, 0, 3, 0], 0.85],     # warm pizzeria owner
	"sammy":   [100, "fm", 75, -2.0, 0.6, 2.0, 0.30, 0.25, 2, [0, -1, -3],     0.70],     # old hand, tired
	"hotdog":  [330, "sq",  34, 1.0,  1.0, 0.0, 0.75, 0.00, 1, [0, 2, 4, 2],    0.65],     # cheerful, rapid
	"preacher":[134, "pul", 95, 0.5,  0.3, 4.0, 0.35, 0.00, 1, [0, 0, 3, 5, 3], 0.90],     # sermon cadence
	"boxer":   [160, "saw", 45, -1.0, 0.8, 0.0, 0.50, 0.10, 2, [0, 5, 0],       0.75],     # punchy
	"neighbor":[196, "pul",  60, 0.5,  1.4, 5.0, 0.45, 0.00, 1, [0, 3, 1, 4],    0.65],     # nosy old lady
	"bookie":  [172, "sq",  35, 0.0,  1.3, 0.0, 0.60, 0.00, 1, [0, 2, 4, 6],    0.60],     # counting odds, climbing
	"busker":  [362, "tri", 70, 0.0,  1.6, 6.0, 0.50, 0.00, 1, [0, 4, 7, 2, 5], 0.80],     # strummy, melodic
	"cabbie":  [90,  "sq",  55, -1.0, 0.8, 0.0, 0.30, 0.20, 1, [0, 0, -3, 0],   0.70],     # seen it all
	"florist": [346, "sin", 75, 1.0,  0.6, 4.0, 0.35, 0.00, 1, [0, 2, 4, 5],    0.65],
	"shoeshine":[120, "fm", 52, 0.0,  0.7, 0.0, 0.40, 0.00, 1, [0, 4, 0, 4],    0.70],     # rhythmic shine-brush beat
	"barmaid": [226, "saw", 62, 0.0,  0.5, 0.0, 0.40, 0.20, 1, [0, 2, 0, -2],   0.70],
	"courier": [292, "sq",  30, 0.5,  1.2, 0.0, 0.70, 0.00, 1, [0, 2, 1, 3],    0.55],     # always in a hurry
	"fishmonger":[106,"saw", 60, -2.0, 1.2, 0.0, 0.45, 0.20, 1, [0, -3, 2, -5], 0.80],     # gruff, shouting over the dock
	"grandpa_chess":[132, "saw",95,-1.5, 0.3, 3.0, 0.15, 0.10, 2, [0, 0, 2, 0],  0.60],     # thinks between moves
	"lemonade":[512, "sin", 38, 1.5,  1.5, 0.0, 0.70, 0.00, 1, [0, 5, 2, 7],    0.60],     # bright kid
	"mechanic":[96,  "pul", 60, 0.0,  0.5, 0.0, 0.35, 0.10, 2, [0, 0, 0, -3],   0.80],     # grease and grunts
	"newsie":  [420, "pul", 40, 2.0,  1.2, 0.0, 0.80, 0.00, 1, [0, 3, 6, 3],    0.75],     # shouts headlines
	"pawnbroker":[156, "fm", 50, -0.5, 0.2, 0.0, 0.30, 0.00, 2, [0, 1, 0, 1],    0.55],     # cool and appraising
	"pigeon_lady":[285, "saw",55, 1.5, 2.0, 7.0, 0.35, 0.00, 1, [0, 2, 4, 2, 0, 5], 0.60],  # coos, flutters
	"tourist": [270, "sq",  58, 2.0,  1.0, 0.0, 0.55, 0.00, 1, [0, 2, 4],       0.60],     # questions rising
	"stranger":[170, "fm", 55, 0.0,  0.5, 0.0, 0.25, 0.30, 2, [0, 1, -1],      0.55],     # mysterious, muffled
	"player":  [236, "tri", 52, 0.0,  0.4, 0.0, 0.45, 0.00, 1, [0, 2, 4, 2],    0.60],
	"grunt_1": [170, "tri",  60, 0.0,  0.5, 0.0, 0.35, 0.10, 1, [0, 1, 0, -1],   0.55],
	"grunt_2": [190, "fm", 45, -0.5, 0.7, 0.0, 0.50, 0.15, 1, [0, -1, 2],      0.60],
	"grunt_3": [290, "pul", 52, 1.0,  1.4, 0.0, 0.50, 0.00, 1, [0, 2, 5, 2],    0.65],
	"grunt_4": [224, "sq", 50, 0.0,  0.3, 0.0, 0.55, 0.00, 1, [0, 3, 0, 3],    0.60],
}

static func has(id: String) -> bool:
	return DATA.has(id)


## Row as a dictionary (empty if the person has no voice).
static func of(id: String) -> Dictionary:
	if not DATA.has(id):
		return {}
	var r: Array = DATA[id]
	return {"hz": float(r[0]), "wave": str(r[1]), "ms": float(r[2]), "glide": float(r[3]), "jitter": float(r[4]),
		"vib": float(r[5]), "bright": float(r[6]), "air": float(r[7]), "skip": int(r[8]), "pattern": r[9], "vol": float(r[10])}
