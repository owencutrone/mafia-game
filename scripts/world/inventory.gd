class_name Inventory
extends RefCounted
## A light GTA-style inventory: guns and gear you carry, your car's trunk, the hideout stash, and crew loadouts.
## Pure rules, no drawing (the window is scripts/ui/inventory_panel.gd, key I or the pause menu).
## State in Game.facts.inv (JSON-safe): carry {item: n}, trunks {car_id: {item: n}}, stash {item: n}.
## Crew loadouts live on the crew member dict: members[id].gun / members[id].vest (item ids or "").
## Other systems call Inventory.add(game, "pistol") to hand the player a gun (gun range, Harbor Arms, workshop).

static var ITEMS: Dictionary = _build_items()
const BASE_ITEMS := {
	"pistol": {"name": "Pistol", "size": 1, "kind": "gun", "edge": 0.5, "desc": "Reliable. Fits in a coat."},
	"revolver": {"name": "Revolver", "size": 1, "kind": "gun", "edge": 0.6, "desc": "Six shots, no jams, loud."},
	"shotgun": {"name": "Shotgun", "size": 2, "kind": "gun", "edge": 0.8, "desc": "Doors and arguments both open."},
	"tommy": {"name": "Tommy gun", "size": 2, "kind": "gun", "edge": 1.0, "desc": "Subtle as a brass band."},
	"medkit": {"name": "Medkit", "size": 1, "kind": "aid", "edge": 0.0, "desc": "Press M in a fight or a heist: patches you up: 2 HP in a street fight, 1 HP in a heist."},
	"vest": {"name": "Spare Kevlar vest", "size": 2, "kind": "vest", "edge": 0.5, "desc": "Give it to a man you'd like to keep."},
}

const _EDGE := {"pistol": 0.5, "revolver": 0.6, "smg": 0.9, "shotgun": 0.8, "rifle": 1.0, "sniper": 0.7, "lmg": 1.1, "launcher": 1.2}

## Base items plus every firearm and body armor in Arms (so new guns are carriable, giftable and sellable with no extra code).
static func _build_items() -> Dictionary:
	var d: Dictionary = BASE_ITEMS.duplicate(true)
	for id in Arms.WEAPONS:
		var w: Dictionary = Arms.WEAPONS[id]
		if d.has(id) or not _EDGE.has(w["class"]) or int(w.price) <= 0:
			continue
		d[id] = {"name": w.name, "size": maxi(int(w.size), 1), "kind": "gun", "edge": _EDGE[w["class"]], "desc": "%s. %s." % [str(w["class"]).capitalize(), "Quiet" if int(w.noise) <= 1 else "Loud"]}
	for id in ["heavy_vest", "riot_gear"]:
		var a: Dictionary = Arms.ARMOR[id]
		d[id] = {"name": a.name, "size": 3, "kind": "vest", "edge": 0.5 + 0.2 * float(a.rating), "desc": "Stops what a pistol throws. Heavy."}
	return d
const CARRY_CAP := 4     # slots on you
const STASH_CAP := 30    # slots in the hideout
const ON_FOOT_TRUNK := 4 # lent or story cars with no stats

## where: "city" (you and your car), "hideout" (you, car and stash), "inside" (just you).
const PLACES := {"city": ["carry", "trunk"], "hideout": ["carry", "trunk", "stash"], "inside": ["carry"]}


static func inv(game: Node) -> Dictionary:
	if not game.facts.has("inv"):
		game.facts.inv = {"carry": {}, "trunks": {}, "stash": {}}
	return game.facts.inv


static func _bag(game: Node, loc: String) -> Dictionary:
	var v: Dictionary = inv(game)
	match loc:
		"carry": return v.carry
		"stash": return v.stash
	var k: String = game.vehicle if game.vehicle != "" else "none"
	if not v.trunks.has(k):
		v.trunks[k] = {}
	return v.trunks[k]


static func has_trunk(game: Node) -> bool:
	return game.vehicle != ""


static func cap(game: Node, loc: String) -> int:
	match loc:
		"carry": return CARRY_CAP
		"stash": return STASH_CAP
	return int(Cars.CARS[game.vehicle].trunk) if Cars.CARS.has(game.vehicle) else ON_FOOT_TRUNK


static func count(game: Node, loc: String, id: String) -> int:
	return int(_bag(game, loc).get(id, 0))


static func used(game: Node, loc: String) -> int:
	var n := 0
	for id in _bag(game, loc):
		n += int(_bag(game, loc)[id]) * int(ITEMS[id].size)
	return n


static func items_in(game: Node, loc: String) -> Array:
	var out: Array = []
	for id in ITEMS:
		if count(game, loc, id) > 0:
			out.append(id)
	return out


static func guns_in(game: Node, loc: String) -> int:
	var n := 0
	for id in items_in(game, loc):
		if ITEMS[id].kind == "gun":
			n += count(game, loc, id)
	return n


## The best gun on you, as an Arms id (the one a street fight or raid puts in your hand). "pistol" when you carry none.
static func best_gun(game: Node) -> String:
	return str(Arms.ALIAS.get(PlayerGear.weapon(game), PlayerGear.weapon(game))) # ranked by firepower (PlayerGear), not by how loud it is


## Hand the player an item: pockets first, then the hideout stash. Returns where it went ("" = nowhere).
static func add(game: Node, id: String, n: int = 1) -> String:
	for loc in ["carry", "stash"]:
		if used(game, loc) + n * int(ITEMS[id].size) <= cap(game, loc):
			_bag(game, loc)[id] = count(game, loc, id) + n
			return loc
	return ""


static func _take(game: Node, loc: String, id: String) -> bool:
	var b: Dictionary = _bag(game, loc)
	if int(b.get(id, 0)) <= 0:
		return false
	b[id] = int(b[id]) - 1
	if int(b[id]) <= 0:
		b.erase(id)
	return true


static func _put(game: Node, loc: String, id: String) -> void:
	_bag(game, loc)[id] = count(game, loc, id) + 1


## Move one item between places you can reach from where you stand.
static func move(game: Node, where: String, id: String, from: String, to: String) -> String:
	var reach: Array = PLACES[where]
	if not from in reach or not to in reach:
		return "Too far away. Do it at the car or the hideout."
	if to == "trunk" and not has_trunk(game):
		return "You have no car."
	if count(game, from, id) <= 0:
		return ""
	if used(game, to) + int(ITEMS[id].size) > cap(game, to):
		return "No room in the %s." % to
	_take(game, from, id)
	_put(game, to, id)
	return "%s: %s to the %s." % [ITEMS[id].name, "from the " + from, to]


# ---------- crew loadouts ----------

static func loadout(game: Node, crew_id: String) -> Dictionary:
	var m: Dictionary = game.crew.get_member(crew_id)
	return {"gun": str(m.get("gun", "")), "vest": str(m.get("vest", ""))}


## Give a gun or vest from your pockets (or the stash at the hideout). Swaps out what he had.
static func give(game: Node, where: String, crew_id: String, id: String, from: String) -> String:
	if not game.crew.members.has(crew_id) or not from in PLACES[where] or from == "trunk" and false:
		return "Not here."
	if count(game, from, id) <= 0:
		return ""
	var slot: String = ITEMS[id].kind
	var m: Dictionary = game.crew.members[crew_id]
	var old: String = str(m.get(slot, ""))
	_take(game, from, id)
	if old != "":
		_put(game, from, old)
	m[slot] = id
	var nm := str(game.person_name(crew_id)).get_slice(" ", 0)
	return "%s takes the %s. He nods once." % [nm, str(ITEMS[id].name).to_lower()]


## Take a gun or vest back into your pockets (or the stash if you are full).
static func take_back(game: Node, crew_id: String, slot: String) -> String:
	var m: Dictionary = game.crew.members.get(crew_id, {})
	var id := str(m.get(slot, ""))
	if id == "":
		return ""
	var loc := add(game, id)
	if loc == "":
		return "No room on you or in the stash."
	m[slot] = ""
	return "You take the %s back." % str(ITEMS[id].name).to_lower()


## Skill edge from what a crewman carries (Crew.job_skill adds it; lowers the Low/Medium/High job words).
static func edge(m: Dictionary) -> float:
	var e := 0.0
	for slot in ["gun", "vest"]:
		var id := str(m.get(slot, ""))
		if ITEMS.has(id):
			e += float(ITEMS[id].edge)
	return e


# ---------- the law ----------

## Heat that matters for stops: your hideout heat plus how loud the car is.
static func _heat(game: Node) -> float:
	var h: float = float(game.facts.get("biz", {}).get("heat", 0.0))
	if Cars.CARS.has(game.vehicle):
		h += float(Cars.CARS[game.vehicle].heat) * 10.0
	return h


## Words only: how bad a traffic stop would go for you today.
static func stop_risk(game: Node) -> String:
	if guns_in(game, "trunk") + guns_in(game, "carry") == 0:
		return "None"
	var h := _heat(game)
	return "Low" if h < 15.0 else ("Medium" if h < 40.0 else ("High" if h < 70.0 else "Very high"))


## Once a day: a stop can find guns in the trunk (likely) or on you (rare). Returns a line or "".
static func end_day(game: Node, rng: RandomNumberGenerator) -> String:
	var h := _heat(game)
	var msg := ""
	if guns_in(game, "trunk") > 0 and rng.randf() < clampf(h / 120.0, 0.0, 0.6):
		var b: Dictionary = _bag(game, "trunk")
		for id in b.keys():
			if ITEMS[id].kind == "gun":
				b.erase(id)
		if game.facts.has("biz"):
			game.facts.biz.heat = float(game.facts.biz.heat) + 4.0
		msg = "Traffic stop. The cop popped your trunk and found the guns. They're gone, and your heat is up."
	elif guns_in(game, "carry") > 0 and rng.randf() < clampf(h / 400.0, 0.0, 0.2):
		var c: Dictionary = _bag(game, "carry")
		for id in c.keys():
			if ITEMS[id].kind == "gun":
				c.erase(id)
		msg = "A beat cop patted you down on the street. The gun is gone."
	return msg
