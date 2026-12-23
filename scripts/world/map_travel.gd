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


## Pins for the map: {id, name, tile (door), kind: home|owned|buy|rival|place, price}. Only places in districts you know.
static func pins(game: Node, city: City) -> Array:
	var out: Array = []
	var owned := {}
	var buy := {}
	var b: Dictionary = game.facts.get("biz", {})
	if not b.is_empty():
		for cid in Nightclub.mine(b):
			owned[Nightclub.CLUBS[cid].place] = cid
		for cid in Nightclub.CLUBS:
			if owned.has(Nightclub.CLUBS[cid].place):
				continue
			var c: Dictionary = Nightclub.club(b, cid)
			buy[Nightclub.CLUBS[cid].place] = ["rival" if c.get("owner", "") == "rival" else "buy", Nightclub.price_of(b, cid)]
	for id in city.places:
		var p: Dictionary = city.places[id]
		var dk := city.district_key(Vector2i(p.rect.position) / City.BLOCK)
		if not game.knows_district(dk):
			continue
		var kind := "place"
		var price := 0
		if id == "home":
			kind = "home"
		elif owned.has(id):
			kind = "owned"
		elif buy.has(id):
			kind = buy[id][0]
			price = buy[id][1]
		out.append({"id": id, "name": p.name, "tile": Vector2i(p.door), "kind": kind, "price": price, "club": owned.get(id, "")})
	return out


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


static func dispatch_unlocked(game: Node) -> bool:
	var b: Dictionary = game.facts.get("biz", {})
	return not b.is_empty() and Nightclub.mine(b).size() >= 2


## Send your manager to an owned club instead of going: costs a fee and 2 game hours, you stay put.
## He settles complaints and lifts the buzz. Returns the message.
static func dispatch(game: Node, pid: String) -> String:
	var b: Dictionary = game.facts.get("biz", {})
	if not dispatch_unlocked(game):
		return "You need two clubs before a manager is worth hiring."
	var cid := ""
	for id in Nightclub.mine(b):
		if Nightclub.CLUBS[id].place == pid:
			cid = id
	if cid == "":
		return "You can only send a manager to a club you own."
	if game.money < DISPATCH_FEE:
		return "The manager wants $%s for the run." % Retro.fmt(DISPATCH_FEE)
	var c: Dictionary = Nightclub.club(b, cid)
	game._cash(-DISPATCH_FEE, "Manager run")
	game.pass_time(DISPATCH_HOURS)
	c.complaints = 0
	c.buzz = minf(100.0, float(c.buzz) + 3.0)
	Nightclub.log_line(b, "Day %d: your manager checked in at %s." % [game.day, Nightclub.CLUBS[cid].name])
	game.changed.emit()
	return "Your manager checked the books at %s, squared the complaints and the buzz ticked up. $%s." % [Nightclub.CLUBS[cid].name, Retro.fmt(DISPATCH_FEE)]
