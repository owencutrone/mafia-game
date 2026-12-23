class_name MapTravel
## Logic behind the business city map (M): which places are pinned, what a trip costs in game time, the
## street event that can happen on the way, and the phone dispatch ("send a manager") unlocked by owning 2+ clubs.
## The overlay itself is scripts/ui/map_screen.gd; the trip is played by City.map_travel.

const HOURS_PER_TILE := 0.011 # a 60-tile cross-town drive is about 40 minutes
const MIN_HOURS := 0.08
const DISPATCH_FEE := 150
const DISPATCH_HOURS := 2.0
const EVENT_CHANCE := 0.3

## Street events on the way: [text, cash, extra hours]. Small and harmless, flavour with a little teeth.
const EVENTS := [
	["A delivery van blocks the lane. You sit and fume.", 0, 0.25],
	["A cop waves you into a checkpoint. He lets you go after a long look.", 0, 0.2],
	["A kid washes your windshield at the lights. You tip him $10.", -10, 0.0],
	["The lights are out at one crossing. Everybody drives like a lunatic, you included.", 0, 0.1],
	["A parking warden tickets a car you swear you were not in. $40.", -40, 0.0],
	["A fare-dodger throws a twenty at you through the window and runs. Fine by you.", 20, 0.0],
	["Street parade. You take the back way and get there late.", 0, 0.3],
	["A guy sells you a 'genuine' watch at a red light for $25.", -25, 0.0],
]


## Pins for the map: {id (the place whose door you drive to), name, tile, kind: home|owned|buy|rival|place, price,
## ref: [type, key] for a club/site/front pin, off: pin offset in tiles so stacked pins do not overlap}.
## Clubs sit on their own place; warehouse/hideout sites and fronts have no place of their own, so each
## is anchored to a known place (sites in their district) and you walk straight into it on arrival.
static func pins(game: Node, city: City) -> Array:
	var out: Array = []
	var b: Dictionary = game.facts.get("biz", {})
	var claimed := {} # place id -> ref taken by a club pin
	var known: Array = []
	for id in city.places:
		var p: Dictionary = city.places[id]
		if game.knows_district(city.district_key(Vector2i(p.rect.position) / City.BLOCK)):
			known.append(id)
	known.sort()
	if not b.is_empty():
		for cid in Nightclub.CLUBS:
			var pl: String = Nightclub.CLUBS[cid].place
			var c: Dictionary = Nightclub.club(b, cid)
			if c.get("owner", "") == "you":
				claimed[pl] = ["owned", 0, ["club", cid]]
			else:
				claimed[pl] = ["rival" if c.get("owner", "") == "rival" else "buy", Nightclub.price_of(b, cid), ["club", cid]]
	for id in known:
		var p: Dictionary = city.places[id]
		var kind := "place"
		var price := 0
		var ref: Array = []
		if id == "home":
			kind = "home"
		elif claimed.has(id):
			kind = claimed[id][0]
			price = claimed[id][1]
			ref = claimed[id][2]
		out.append({"id": id, "name": p.name, "tile": Vector2i(p.door), "kind": kind, "price": price, "ref": ref, "off": Vector2.ZERO})
	if b.is_empty() or known.is_empty():
		return out
	var n := 0
	for sid in Sites.SITES:
		out.append(_prop_pin(game, city, b, known, "site", sid, Sites.SITES[sid].name, str(Sites.SITES[sid].district), sid in Sites.owned(b), int(Sites.SITES[sid].price), n))
		n += 1
	for fid in Fronts.FRONTS:
		var mine: bool = Fronts.st(b).fronts.has(fid)
		var nm: String = str(Fronts.st(b).fronts[fid].name) if mine else str(Fronts.FRONTS[fid].name)
		out.append(_prop_pin(game, city, b, known, "front", fid, nm, "", mine, Fronts.front_price(b, fid), n))
		n += 1
	return out


static func _prop_pin(game: Node, city: City, b: Dictionary, known: Array, type: String, key: String, nm: String, district: String, mine: bool, price: int, n: int) -> Dictionary:
	var cands: Array = []
	for id in known:
		if id != "home" and (district == "" or city.district_key(Vector2i(city.places[id].rect.position) / City.BLOCK) == district):
			cands.append(id)
	if cands.is_empty():
		cands = ["home"]
	var anchor: String = cands[(hash(key) & 0x7fffffff) % cands.size()]
	var a: Dictionary = city.places[anchor]
	var ang := float(n) * 2.4
	return {"id": anchor, "name": nm, "tile": Vector2i(a.door), "kind": "owned" if mine else "buy", "price": price,
		"ref": [type, key], "off": Vector2(cos(ang), sin(ang)) * 2.2}


## Can the player buy this pin from the card? Respects the story gating of the business tabs.
static func can_buy(game: Node, pin: Dictionary) -> bool:
	var b: Dictionary = game.facts.get("biz", {})
	if b.is_empty() or pin.kind != "buy" and pin.kind != "rival" or pin.ref.is_empty():
		return false
	var tab: String = {"club": "nightlife", "site": "home", "front": "fronts"}[pin.ref[0]]
	return BusinessPanel.tab_unlocked(tab, b, game.day)


static func buy(game: Node, pin: Dictionary, rng: RandomNumberGenerator) -> String:
	var b: Dictionary = game.facts.get("biz", {})
	if not can_buy(game, pin):
		return "Not for sale to you yet."
	match pin.ref[0]:
		"club":
			return Nightclub.buy(b, game, pin.ref[1])
		"site":
			return Sites.buy(b, game, pin.ref[1])
		_:
			return Fronts.buy(b, game, pin.ref[1], rng)


## Where arriving drops you: the interior of an owned site/front, else the place menu.
static func interior_for(pin_ref: Array) -> String:
	if pin_ref.size() == 2 and pin_ref[0] in ["site", "front"]:
		return "%s_%s" % [pin_ref[0], pin_ref[1]]
	return ""


## Time for the drive: {ok, tiles, hours}. ok is false when no road leads there.
static func estimate(city: City, from: Vector2i, pid: String) -> Dictionary:
	if not city.places.has(pid):
		return {"ok": false, "tiles": 0, "hours": 0.0}
	var door: Vector2i = city.places[pid].door
	if from == door:
		return {"ok": true, "tiles": 0, "hours": 0.0}
	var route: Array = city.road_path(from, door)
	if route.is_empty():
		return {"ok": false, "tiles": 0, "hours": 0.0}
	return {"ok": true, "tiles": route.size(), "hours": maxf(MIN_HOURS, route.size() * HOURS_PER_TILE)}


## Maybe an event on the trip. Applies cash to the game and returns {text, hours} (hours = delay), or {} for a clear run.
static func street_event(game: Node, rng: RandomNumberGenerator) -> Dictionary:
	if rng.randf() >= EVENT_CHANCE:
		return {}
	var e: Array = EVENTS[rng.randi() % EVENTS.size()]
	var cash := int(e[1])
	if cash < 0 and game.money < -cash:
		cash = 0
	if cash != 0:
		game._cash(cash, "Street")
	return {"text": e[0], "hours": float(e[2])}


## The trip's clock, in hours, including any delay.
static func total_hours(est: Dictionary, ev: Dictionary) -> float:
	return float(est.hours) + float(ev.get("hours", 0.0))


## Empire size: owned clubs + sites + fronts.
static func empire(game: Node) -> int:
	var b: Dictionary = game.facts.get("biz", {})
	if b.is_empty():
		return 0
	return Nightclub.mine(b).size() + Sites.owned(b).size() + Fronts.owned(b).size()


## Manager tier grows with the empire: 0 locked (under 2), 1 (2+), 2 (4+: cheaper, quicker, twice the effect), 3 (6+: also "visit all").
static func tier(game: Node) -> int:
	var e := empire(game)
	return 0 if e < 2 else (1 if e < 4 else (2 if e < 6 else 3))


static func dispatch_unlocked(game: Node) -> bool:
	return tier(game) >= 1


static func fee(game: Node) -> int:
	return [0, DISPATCH_FEE, 100, 60][tier(game)]


static func dispatch_hours(game: Node) -> float:
	return [0.0, DISPATCH_HOURS, 1.0, 0.5][tier(game)]


static func tier_name(game: Node) -> String:
	return ["No manager", "Manager", "Senior manager", "Regional boss"][tier(game)]


## Send your manager to an owned property instead of going: a fee and some game hours, you stay put.
## Club: settles complaints, lifts buzz. Site: lowers heat. Front: lowers audit scrutiny. Tier 2+ doubles it.
static func dispatch(game: Node, ref: Array) -> String:
	var b: Dictionary = game.facts.get("biz", {})
	if not dispatch_unlocked(game):
		return "Own two properties (clubs, sites or fronts) before a manager is worth hiring."
	if ref.size() != 2:
		return "Pick one of your properties."
	var mult := 2.0 if tier(game) >= 2 else 1.0
	var fee_i := fee(game)
	var what := ""
	match ref[0]:
		"club":
			if not ref[1] in Nightclub.mine(b):
				return "You can only send a manager to a property you own."
			what = Nightclub.CLUBS[ref[1]].name
		"site":
			if not ref[1] in Sites.owned(b):
				return "You can only send a manager to a property you own."
			what = Sites.SITES[ref[1]].name
		"front":
			if not Fronts.st(b).fronts.has(ref[1]):
				return "You can only send a manager to a property you own."
			what = str(Fronts.st(b).fronts[ref[1]].name)
		_:
			return "You can only send a manager to a property you own."
	if game.money < fee_i:
		return "The manager wants $%s for the run." % Retro.fmt(fee_i)
	game._cash(-fee_i, "Manager run")
	game.pass_time(dispatch_hours(game))
	var result := ""
	match ref[0]:
		"club":
			var c: Dictionary = Nightclub.club(b, ref[1])
			c.complaints = 0
			c.buzz = minf(100.0, float(c.buzz) + 3.0 * mult)
			Nightclub.log_line(b, "Day %d: your manager checked in at %s." % [game.day, what])
			result = "squared the complaints and the buzz ticked up"
		"site":
			b.heat = maxf(0.0, float(b.heat) - 6.0 * mult)
			result = "tidied up and the heat dropped"
		"front":
			Fronts.add_scrutiny(b, -3.0 * mult)
			result = "fixed the books and the auditors lost interest"
	game.changed.emit()
	return "Your manager visited %s, %s. $%s." % [what, result, Retro.fmt(fee_i)]


## Tier 3: one call, every property.
static func dispatch_all(game: Node, pins: Array) -> String:
	if tier(game) < 3:
		return "Regional boss rank needs six properties."
	var n := 0
	var total := 0
	for p in pins:
		if p.kind == "owned" and not p.ref.is_empty():
			var f := fee(game)
			if game.money < f:
				break
			dispatch(game, p.ref)
			n += 1
			total += f
	return "Your people made %d visits for $%s." % [n, Retro.fmt(total)]
