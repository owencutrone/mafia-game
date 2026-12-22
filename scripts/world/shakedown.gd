class_name Shakedown
extends RefCounted
## Part 2: the shop pressure ladder, territory tags, weekly tribute to the family, crew specialists.
## State in biz.shake = {shops: {"H:0": {p, mood}}, tribute_missed}. Pure rules, JSON-safe.
## Ladder: 0 Ignored, 1 Ask, 2 Insist, 3 Squeeze. Higher = more cash, more anger, more cop tips.

const LEVELS := ["Left alone", "Ask nicely", "Insist", "Squeeze"]
const PAY := [0, 20, 45, 90]       # per shop per week
const ANGER := [-15, 5, 15, 30]    # mood change per week at each level
const SHOPS := ["Marisol's Bakery", "Gus's Barber Shop", "The Lucky Noodle", "Dr. Pham's Dental", "Eddie's Tires", "Sunny Laundromat",
	"Hot Dog Heaven", "Vinny's Shoe Repair", "Blue Parrot Bar", "Kowalczyk Hardware", "Pet Palace", "Mama Rosa's Deli"]
const SPECIALISTS := ["driver", "safecracker", "lookout", "accountant", "arsonist", "medic", "wheelman"]
const SPEC_TIPS := {"lookout": "Fewer break-ins and shakedown tips", "accountant": "Sergeant's envelope costs 25% less",
	"driver": "Deliveries lose less to ambush", "safecracker": "Can open locked stashes", "arsonist": "Burns rival stock",
	"medic": "Hurt crew heal faster", "wheelman": "Lowers chase risk"}
## District tags favour goods: matching tag = price x1.2 (shakedown cash x1.5 for nightlife)
const TAGS := {"D": ["nightlife"], "M": ["nightlife"], "H": ["dockside"], "E": ["industrial", "dockside"], "J": ["residential"],
	"F": ["dockside"], "Y": ["nightlife"], "X": ["residential"], "U": ["nightlife"], "S": ["residential"], "R": ["industrial"],
	"O": ["residential"], "C": ["nightlife"], "B": ["residential"], "Q": ["residential"], "N": ["residential"], "L": ["residential"], "W": ["dockside", "industrial"]}
const TAG_GOODS := {"nightlife": ["powder", "pills", "booze"], "dockside": ["stereos", "guns", "cigarettes"],
	"residential": ["weed", "fakes", "cigarettes"], "industrial": ["guns", "stereos"]}
const TRIBUTE := 600
const TRIBUTE_UNTIL_DISTRICTS := 3


static func tags(d: String) -> Array:
	return TAGS.get(d, [])


static func tag_mult(d: String, g: String) -> float:
	for t in tags(d):
		if g in TAG_GOODS.get(t, []):
			return 1.2
	return 1.0


static func specialist_of(id: String) -> String:
	return SPECIALISTS[(absi(id.hash()) / 7) % SPECIALISTS.size()]


static func has_spec(game: Node, spec: String) -> bool:
	if game.crew == null:
		return false
	for id in game.crew.alive_ids():
		if specialist_of(str(id)) == spec:
			return true
	return false


static func state(b: Dictionary) -> Dictionary:
	if not b.has("shake"):
		b.shake = {"shops": {}, "tribute_missed": 0, "last_income": 0}
	return b.shake


static func shop_name(d: String, i: int) -> String:
	return SHOPS[(d.unicode_at(0) * 3 + i * 5) % SHOPS.size()]


## "H:0".."H:2". Each district has 3 shops.
static func keys(d: String) -> Array:
	return [d + ":0", d + ":1", d + ":2"]


static func shop(b: Dictionary, key: String) -> Dictionary:
	var s := state(b)
	if not s.shops.has(key):
		s.shops[key] = {"p": 0, "mood": 20}
	return s.shops[key]


## Who may be pressured: neutral turf or yours. A rival's turf is theirs.
static func blocked_by(b: Dictionary, game: Node, d: String) -> String:
	var o := Turf.owner(b, d)
	if o != "" and o != "you" and game.FACTIONS.has(o):
		return game.FACTIONS[o].name
	return ""


static func press(b: Dictionary, game: Node, key: String, how: String) -> String:
	var d := key.get_slice(":", 0)
	var sh := shop(b, key)
	var nm := shop_name(d, int(key.get_slice(":", 1)))
	var by := blocked_by(b, game, d)
	if by != "":
		return "%s is %s's. Leaning on their shops starts a fight you didn't plan." % [nm, by]
	match how:
		"up":
			if int(sh.p) >= 3:
				return "%s is already squeezed as hard as it goes." % nm
			sh.p = int(sh.p) + 1
			sh.mood = int(sh.mood) + 10
			return "%s: %s. The owner nods and doesn't look you in the eye." % [nm, LEVELS[int(sh.p)]]
		"down":
			sh.p = maxi(0, int(sh.p) - 1)
			sh.mood = maxi(0, int(sh.mood) - 20)
			return "You ease off %s. Hearts and minds." % nm
		"gift":
			if game.money < 300:
				return "A fruit basket costs $300."
			game._cash(-300, "Fruit basket for " + nm)
			sh.mood = maxi(0, int(sh.mood) - 30)
			return "You send %s a fruit basket. The owner's wife cries a little." % nm
	return ""


static func weekly_income(b: Dictionary, d: String) -> int:
	var n := 0
	for k in keys(d):
		n += PAY[int(shop(b, k).p)]
	if "nightlife" in tags(d):
		n = roundi(n * 1.5)
	return roundi(n * House.shop_mult(b))


## Called once a week from Business.week. Returns news lines.
static func week(b: Dictionary, game: Node, rng: RandomNumberGenerator) -> Array:
	var out: Array = []
	var s := state(b)
	var total := 0
	var tips := 0
	for d in City.DISTRICTS:
		if blocked_by(b, game, d) != "":
			continue
		var any := false
		for k in keys(d):
			if s.shops.has(k) and int(s.shops[k].p) > 0:
				any = true
		if not any:
			continue
		total += weekly_income(b, d)
		for k in keys(d):
			var sh := shop(b, k)
			sh.mood = clampi(int(sh.mood) + ANGER[int(sh.p)], 0, 100)
			if int(sh.p) >= 2 and int(sh.mood) >= 85 and rng.randf() < 0.5:
				tips += 1
				sh.p = 1
				sh.mood = 50
				out.append("%s pulled the shutters and called the cops. Pressure back to a polite ask." % shop_name(d, int(k.get_slice(":", 1))))
	for k in s.shops:
		if not k.begins_with("") or blocked_by(b, game, k.get_slice(":", 0)) != "":
			continue
		if int(s.shops[k].p) == 0:
			s.shops[k].mood = clampi(int(s.shops[k].mood) + ANGER[0], 0, 100)
	if total > 0:
		game._cash(total, "Shop collections")
		out.append("Collections from the shops: $%s." % Retro.fmt(int(total)))
	s.last_income = total
	if tips > 0:
		b.heat = float(b.heat) + 6.0 * tips
		out.append("%d shop%s went to the cops. Heat up." % [tips, "" if tips == 1 else "s"])
	out.append_array(_tribute(b, game))
	return out


## Until you own 3 districts, the family still expects an envelope. Missing it is a story, not game over.
static func _tribute(b: Dictionary, game: Node) -> Array:
	var s := state(b)
	if Turf.yours(b).size() >= TRIBUTE_UNTIL_DISTRICTS or int(b.get("day", 0)) < 14:
		return []   # two weeks' grace so a new outfit can find its feet
	if game.money >= TRIBUTE:
		game._cash(-TRIBUTE, "Envelope for the family")
		s.tribute_missed = 0
		return ["You sent $%s to the old family. Sal says you're a good kid." % Retro.fmt(int(TRIBUTE))]
	s.tribute_missed = int(s.tribute_missed) + 1
	Turf._change(b, "romano", -8)
	var lines := ["You missed the family's envelope (%d in a row)." % int(s.tribute_missed)]
	lines.append(["A cousin stops by for a coffee. He stays an hour. He doesn't drink the coffee.",
		"Sal's voice on the phone is friendly. That's worse.", "A made man smiles at you across the street. Pay up."][mini(int(s.tribute_missed), 3) - 1])
	return lines
