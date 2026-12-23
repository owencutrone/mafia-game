class_name WorldScenes
extends RefCounted
## Live street scenes the player stumbles into while roaming: a gang robbing a store, a mugging, a car chase, a wedding...
## One scene at a time sits on a road tile near you with a pulsing marker (optional: you can ignore it, even from a car).
## Walk or stop within TRIGGER tiles and the choice card opens (never mid-drive: city.gd checks can_interrupt()).
## Choices use the Director card keys (cash resp heat rep frep {faction:n} job odds/win/lose). "$owner" / "$rival" in frep
## are replaced by the district's gang and another gang. Drawing: scripts/view/scene_draw.gd. Test: tests/test_world_scenes.gd.

const TRIGGER := 3.2 # tiles
const TTL := 170.0 # seconds a scene waits for you
const SPAWN_MIN := 40.0
const SPAWN_MAX := 85.0
const COOLDOWN_DAYS := 1 # same scene id waits this long
const MIN_TILES := 5.0
const MAX_TILES := 10.0

## kind = what scene_draw paints. hours [from,to). dist = district letters only (empty: anywhere).
## Choice: label, text + Director keys; "odds" gambles ({win, lose}).
const SCENES := [
	{"id": "store_robbery", "kind": "robbery", "hours": [17, 28], "dist": "", "title": "Store robbery",
		"text": "Masks and a duffel burst out of the corner store, a clerk yelling behind them. Those are $rival colours, on $owner turf.",
		"choices": [
			{"label": "Stop them", "odds": 0.55, "win": {"cash": 150, "resp": 4, "rep": 3, "frep": {"$rival": -4, "$owner": 3}, "text": "You clip the first one and the rest drop the bag. The clerk presses a roll of bills on you."},
				"lose": {"cash": -60, "resp": -1, "heat": 4, "frep": {"$rival": -2}, "text": "Somebody clubs you with a duffel. They scatter laughing, and the sirens come late."}},
			{"label": "Join in", "cash": 320, "resp": -2, "heat": 12, "rep": -3, "frep": {"$rival": 4, "$owner": -5}, "text": "You grab the register. $rival nods like you were always on the crew. The owners will remember."},
			{"label": "Let it go", "rep": -1, "text": "You look at your shoes. Three blocks later, the sirens."}]},
	{"id": "car_chase", "kind": "chase", "hours": [0, 24], "dist": "", "title": "Car chase",
		"text": "Two cars tear down the street, a $rival sedan ahead and a black coupe riding its bumper. They are gone before you can read plates.",
		"choices": [
			{"label": "Fling a crate into the road", "odds": 0.5, "win": {"cash": 100, "resp": 3, "frep": {"$rival": -3}, "text": "The sedan clips it and spins out. The coupe's driver tosses you a roll as thanks."},
				"lose": {"cash": -40, "heat": 5, "text": "You miss. A cop car three seconds behind them writes you down."}},
			{"label": "Take bets on who wins", "odds": 0.5, "win": {"cash": 80, "text": "You picked the coupe. A fine sunny profit."}, "lose": {"cash": -50, "text": "You picked the sedan. The sedan hit a hydrant."}},
			{"label": "Watch them go", "text": "Tire smoke and a dog barking. Nothing else."}]},
	{"id": "mugging", "kind": "mugging", "hours": [19, 28], "dist": "", "title": "A mugging",
		"text": "In the mouth of an alley a thug has a man against the wall, knife out. The man sees you over the thug's shoulder.",
		"choices": [
			{"label": "Step in", "odds": 0.6, "win": {"cash": 60, "resp": 4, "rep": 3, "text": "The thug takes one look at your face and runs. The man thanks you with his whole wallet, then half of it."},
				"lose": {"cash": -30, "resp": 0, "text": "The knife finds your jacket, not you. Both of them run. Your wallet goes with one."}},
			{"label": "Shout for the cops", "heat": 2, "rep": 1, "resp": 1, "text": "The thug bolts. The man waves, shaky. Somewhere a cop car wakes up."},
			{"label": "Cross the street", "resp": -1, "rep": -2, "text": "You hear it behind you. You keep walking."}]},
	{"id": "drive_by", "kind": "drive_by", "hours": [20, 28], "dist": "", "title": "Drive-by",
		"text": "A car slows at the curb, a window rolls down, and a $rival crew opens up on a doorway. You are nearer than you would like.",
		"choices": [
			{"label": "Drop behind a car", "text": "Glass rains. Nobody you know gets hit. You breathe for a long time.", "rep": 1},
			{"label": "Fire back", "odds": 0.4, "win": {"cash": 80, "resp": 6, "heat": 8, "frep": {"$rival": -6, "$owner": 4}, "text": "You catch a tire and the car fishtails into a pole. The doorway crowd stares at you like you are somebody."},
				"lose": {"cash": -80, "resp": 1, "heat": 10, "frep": {"$rival": -3}, "text": "They answer harder. You get away, mostly. Your coat has two new holes."}},
			{"label": "Drag out the wounded", "resp": 3, "rep": 4, "cash": -20, "frep": {"$owner": 4}, "text": "You haul a kid out of the doorway and flag a cab. His mother finds out your name by morning."}]},
	{"id": "hostage", "kind": "standoff", "hours": [0, 24], "dist": "", "title": "Standoff",
		"text": "Cops have the bank door boxed in. A man inside has a teller in front of him and a gun, and he keeps looking at the crowd. At you.",
		"choices": [
			{"label": "Talk him out", "odds": 0.45, "win": {"cash": 200, "resp": 6, "rep": 4, "text": "You say his name, which you somehow know. He puts the gun down. Applause. A reward envelope."},
				"lose": {"cash": 0, "resp": -2, "heat": 6, "text": "He panics and fires at the ceiling. The cops take your name in a very unfriendly way."}},
			{"label": "Slip away", "text": "It is not your story. You don't want to be in the paper."},
			{"label": "Sell water to the crowd", "cash": 45, "resp": -1, "text": "Hot day, big crowd. You are the only vendor with imagination."}]},
	{"id": "street_fight", "kind": "fight", "hours": [10, 28], "dist": "", "title": "Street fight",
		"text": "Two men circle each other in a ring of shouting onlookers. Money changes hands behind you.",
		"choices": [
			{"label": "Break it up", "odds": 0.5, "win": {"resp": 3, "rep": 2, "text": "You step between them and talk. Both of them are embarrassed. Peace in time for lunch."},
				"lose": {"cash": -20, "resp": 0, "text": "You eat an elbow meant for someone else. The fight resumes without you."}},
			{"label": "Bet $40 on the big one", "odds": 0.5, "win": {"cash": 40, "text": "The big one goes down in the third. Wait, he was the other. You win anyway."}, "lose": {"cash": -40, "text": "The big one lost to a baker. Of course."}},
			{"label": "Move on", "text": "You step around the crowd."}]},
	{"id": "crash", "kind": "crash", "hours": [0, 24], "dist": "", "title": "Crashed car",
		"text": "A sedan is folded around a lamp post, smoke from the hood. A driver is pinned, calling out. Nobody else has stopped.",
		"choices": [
			{"label": "Pull them out", "odds": 0.7, "win": {"cash": 120, "resp": 5, "rep": 4, "text": "You haul the driver clear a minute before the engine catches. The driver presses a roll into your hand."},
				"lose": {"cash": -25, "resp": 2, "rep": 1, "text": "You get them out, but your hands pay for it. A pharmacist stitches you for free."}},
			{"label": "Loot the glovebox", "odds": 0.5, "win": {"cash": 220, "resp": -3, "rep": -3, "text": "Cash, watch, keys. The driver's stare follows you."},
				"lose": {"cash": 0, "resp": -3, "rep": -4, "heat": 6, "text": "A siren turns the corner and a witness points at you."}},
			{"label": "Call it in and go", "rep": 1, "text": "You call 911 from the corner and keep walking."}]},
	{"id": "runaway_truck", "kind": "truck", "hours": [6, 20], "dist": "", "title": "Runaway truck",
		"text": "A delivery truck rolls backward down the slope, horn blaring, straight at a stroller and a newsstand.",
		"choices": [
			{"label": "Throw yourself at the brake pedal", "odds": 0.5, "win": {"cash": 140, "resp": 7, "rep": 5, "text": "You dive in and stomp the pedal. The truck stops an arm's length from the stroller. The newsstand owner kisses both your cheeks."},
				"lose": {"cash": -90, "resp": 1, "rep": 1, "text": "The truck takes the newsstand. The stroller is fine. You owe the owner something for the headline."}},
			{"label": "Grab the stroller", "resp": 3, "rep": 3, "text": "A mother, a baby and a newsstand owner who loses a week of magazines. Fair trade."},
			{"label": "Film it", "text": "It makes the evening news, with no credit to you."}]},
	{"id": "police_raid", "kind": "raid", "hours": [4, 24], "dist": "", "title": "Police raid",
		"text": "Cops pour out of three vans at a rowhouse. A back door slams. A man bolts down the alley toward you.",
		"choices": [
			{"label": "Hide him", "odds": 0.55, "win": {"cash": 180, "resp": 4, "heat": 3, "frep": {"$owner": 4}, "text": "You push him in your trunk. The cops go past. His crew remembers it."},
				"lose": {"cash": -50, "resp": -1, "heat": 9, "text": "A rookie spots his shoes. Everyone goes in for questions, and you for longer."}},
			{"label": "Tip off the cops", "cash": 100, "resp": -2, "rep": -3, "frep": {"$owner": -5}, "text": "A cop shakes your hand. The neighbourhood will not."},
			{"label": "Stay out of it", "text": "You find something fascinating in a shop window."}]},
	{"id": "ride_request", "kind": "ride", "hours": [6, 28], "dist": "", "title": "A hand in the air",
		"text": "A stranger in a hurry waves you down, a hand over a bag. \"Please, anywhere across town. I'll pay.\"",
		"choices": [
			{"label": "Give them a ride", "job": "fare", "text": "\"Thank you, thank you.\" They buckle in and start talking."},
			{"label": "Not today", "text": "They find a cab. Somebody always does."}]},
	{"id": "wedding", "kind": "wedding", "hours": [10, 19], "dist": "", "title": "Wedding procession",
		"text": "A wedding party marches through the street: horns, a violin, a bride on somebody's shoulders. A groom you vaguely know hollers your name.",
		"choices": [
			{"label": "Join the dance", "cash": -20, "resp": 3, "rep": 4, "text": "You dance once with the bride's grandmother. It is a triumph. Somebody refills your glass."},
			{"label": "Slip the groom an envelope", "cash": -100, "resp": 4, "rep": 3, "frep": {"$owner": 3}, "text": "He tucks it into his sash and kisses you on both cheeks. Weddings are good for friends."},
			{"label": "Wave and keep going", "text": "You tip your hat. The violin does not miss a note."}]},
	{"id": "parade", "kind": "parade", "hours": [10, 18], "dist": "", "title": "Street parade",
		"text": "A marching band, paper dragons and a float of waving saints. The whole block is out, pockets and all.",
		"choices": [
			{"label": "Toss in some cash", "cash": -30, "resp": 2, "rep": 3, "frep": {"$owner": 2}, "text": "A kid in a cape cheers. The band drops a verse for you."},
			{"label": "Work the crowd's pockets", "odds": 0.55, "win": {"cash": 140, "resp": -1, "rep": -1, "text": "A float of saints and the best haul you have ever lifted."}, "lose": {"cash": -10, "resp": -2, "rep": -3, "heat": 7, "text": "A man catches your wrist. The crowd turns, slowly, together."}},
			{"label": "Just enjoy it", "rep": 1, "resp": 1, "text": "You watch a whole dragon go by. It is nice to be a person."}]},
]

var active := {} ## the live scene: {def, tile, pos, age, ttl, choices}
var cooldown := 25.0
var _seen := {} # id -> day last shown
var played := 0


static func by_id(id: String) -> Dictionary:
	for s: Dictionary in SCENES:
		if s.id == id:
			return s
	return {}


static func _in_hours(h: float, w: Array) -> bool:
	return h >= float(w[0]) and h < float(w[1]) or (float(w[1]) > 24.0 and h < float(w[1]) - 24.0)


## Scenes that fit the hour, the district letter and the cooldown.
func pool(game: Node, dkey: String) -> Array:
	var out: Array = []
	for s: Dictionary in SCENES:
		if not _in_hours(game.hour(), s.hours):
			continue
		var d := str(s.dist)
		if d != "" and not dkey in d:
			continue
		if game.day - int(_seen.get(s.id, -99)) < COOLDOWN_DAYS:
			continue
		out.append(s)
	return out


func is_active() -> bool:
	return not active.is_empty()


## Choices with $owner/$rival filled in and gambles thrown (so the card is plain Director data).
static func card_choices(def: Dictionary, owner: String, rival: String, rng: RandomNumberGenerator) -> Array:
	var cs: Array = (def.choices as Array).duplicate(true)
	cs = StreetEvents._settle(cs, rng)
	for c: Dictionary in cs:
		if c.has("frep"):
			var f := {}
			for k in c.frep:
				var key: String = str(k).replace("$owner", owner).replace("$rival", rival)
				if key != "":
					f[key] = int(c.frep[k])
			c["frep"] = f
	return cs


static func fill(text: String, owner: String, rival: String, game: Node) -> String:
	var names: Dictionary = game.FACTIONS
	var on: String = str(names.get(owner, {}).get("name", "the neighbourhood")) if owner != "" else "no one's"
	var rn: String = str(names.get(rival, {}).get("name", "a rival crew"))
	return text.replace("$owner", on).replace("$rival", rn)


## Try to put a scene near the player. `road(tile)->bool` says where scenes may stand. Returns true when one spawned.
func spawn(game: Node, city: City, from: Vector2i, rng: RandomNumberGenerator, road: Callable) -> bool:
	if is_active() or game.facts.has("event_card"):
		return false
	var d: Dictionary = city.district_at(from)
	var dkey := city.district_key(Vector2i(from.x / City.BLOCK, from.y / City.BLOCK))
	var p := pool(game, dkey)
	if p.is_empty():
		return false
	var spot := Vector2i(-1, -1)
	for i in 40:
		var a := rng.randf() * TAU
		var r := rng.randf_range(MIN_TILES, MAX_TILES)
		var t := from + Vector2i((Vector2.from_angle(a) * r).round())
		if road.call(t):
			spot = t
			break
	if spot.x < 0:
		return false
	var def: Dictionary = p[rng.randi() % p.size()]
	active = {"def": def, "tile": spot, "age": 0.0, "ttl": TTL, "owner": str(d.get("faction", "")), "dkey": dkey,
		"rival": _rival(game, str(d.get("faction", "")), rng)}
	_seen[def.id] = game.day
	return true


static func _rival(game: Node, owner: String, rng: RandomNumberGenerator) -> String:
	var ks: Array = []
	for k in game.reps:
		if str(k) != owner and str(k) != "romano" and str(k) != "santoro":
			ks.append(str(k))
	ks.sort()
	return ks[rng.randi() % ks.size()] if not ks.is_empty() else ""


## Per frame: age the scene; returns "open" when the player is close and free to stop for it.
func tick(delta: float, player_tile: Vector2i, can_stop: bool) -> String:
	if not is_active():
		return ""
	active.age = float(active.age) + delta
	if float(active.age) > float(active.ttl):
		active = {}
		return "gone"
	if can_stop and Vector2(player_tile).distance_to(Vector2(active.tile)) <= TRIGGER:
		return "open"
	return ""


## Open the active scene as the Director event card. Clears the live scene. Returns false if a card is already open.
func open_card(game: Node, rng: RandomNumberGenerator) -> bool:
	if not is_active() or game.facts.has("event_card"):
		return false
	var def: Dictionary = active.def
	var ow: String = active.owner
	var rv: String = active.rival
	game.facts["gig_dist"] = str(active.dkey)
	game.facts["event_card"] = {"id": "scene_" + str(def.id), "title": def.title, "text": fill(str(def.text), ow, rv, game),
		"tone": "trouble" if def.kind in ["robbery", "drive_by", "standoff", "raid"] else "calm", "rep": 0,
		"choices": card_choices(def, ow, rv, rng).map(func(c: Dictionary) -> Dictionary:
			var o := c.duplicate(true)
			o["text"] = fill(str(o.get("text", "")), ow, rv, game)
			return o)}
	active = {}
	played += 1
	return true
