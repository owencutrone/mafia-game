class_name TurfLife
extends RefCounted
## Gang turf alive on the open map. Pure logic over what already exists: Turf (owners, feelings, protection),
## RivalWar.grudge (retaliation heat) and TrafficAI gang cars. The view draws colors, graffiti and lookouts from
## owners(); city.gd feeds car_wants() to the gang-car spawner and barks lookout reactions from react().
## Moods by how a gang feels about you (Turf.feeling): "friend" >= 30, "neutral", "hostile" <= -40.

const FRIEND_AT := 30
const HOSTILE_AT := -40
const MAX_CARS := 4
const GRUDGE_CARS_AT := 25   # RivalWar grudge that sends their cars after you anywhere
const LOOKOUT_RANGE := 150.0
const BARK_COOLDOWN := 25.0


## District key -> gang id that owns it right now ("you", a gang, or ""). Follows Turf once the business exists.
static func owners() -> Dictionary:
	var out := {}
	for k in City.DISTRICTS:
		out[k] = str(City.DISTRICTS[k].faction)
	var b: Dictionary = Game.facts.get("biz", {})
	if not b.is_empty():
		var ts: Dictionary = Turf.state(b).districts
		for k in ts:
			if out.has(k):
				out[k] = str(ts[k].get("owner", ""))
	return out


static func feeling(gang: String) -> int:
	if gang == "" or gang == "you" or gang == Game.gang:
		return 100
	var b: Dictionary = Game.facts.get("biz", {})
	return Turf.feeling(b, gang) if not b.is_empty() else int(Game.reps.get(gang, 0))


static func mood(gang: String) -> String:
	var f := feeling(gang)
	return "friend" if f >= FRIEND_AT else ("hostile" if f <= HOSTILE_AT else "neutral")


## Colour a district's walls and tags wear (you = cream, nobody = none).
static func tag_color(gang: String) -> Color:
	return Territory.gang_color(gang)


static func is_gang(g: String) -> bool:
	return g != "" and g != "you" and Game.FACTIONS.has(g)


## Gang cars that should be roaming, given the district you are in: [{gang, color}], at most MAX_CARS.
## Existing war vans count, the owner of hostile turf you are standing in sends cars, and a gang with a real
## grudge against you (RivalWar.grudge, set whenever you wrong them) sends cars anywhere until it cools.
static func car_wants(vans: Array, here: String) -> Array:
	var out: Array = []
	for v in vans:
		out.append({"gang": str(v.gang), "color": Color(str(v.color))})
	var b: Dictionary = Game.facts.get("biz", {})
	var own: String = str(owners().get(here, ""))
	if is_gang(own) and mood(own) == "hostile":
		var n := 2 if feeling(own) <= -70 else 1
		for i in n:
			out.append({"gang": own, "color": tag_color(own)})
	if not b.is_empty():
		for g in Game.FACTIONS:
			if g == Game.gang or g == own:
				continue
			var gr := RivalWar.grudge(b, g)
			if gr >= GRUDGE_CARS_AT and mood(g) == "hostile":
				for i in (2 if gr >= 60 else 1):
					out.append({"gang": g, "color": tag_color(g)})
	return out.slice(0, MAX_CARS)


## A lookout's reaction when you pass: {mood, line}. "" line = nothing to say.
static func react(gang: String, rng: RandomNumberGenerator) -> Dictionary:
	var m := mood(gang)
	var gname: String = str(Game.FACTIONS[gang].name) if Game.FACTIONS.has(gang) else gang
	var pool: Array
	match m:
		"friend": pool = ["A %s lookout tips his hat to you.", "A %s kid on the corner waves you through.", "%s boys on the stoop nod: you're welcome here."]
		"hostile": pool = ["A %s lookout spots you and reaches for his phone.", "%s lookouts go quiet. Somebody whistles. You're not welcome here.", "A %s lookout flashes a hand sign at a passing car."]
		_: pool = ["A %s lookout watches you go by.", "%s boys eye you from the corner."]
	return {"mood": m, "line": (pool[rng.randi() % pool.size()] as String) % gname}


## Shops in a district you hold pay protection weekly (Turf.TRIBUTE per district). Line for their door, "" elsewhere.
static func protection_line(dk: String) -> String:
	var b: Dictionary = Game.facts.get("biz", {})
	if b.is_empty() or str(owners().get(dk, "")) != "you":
		return ""
	return "Pays you protection: $%s a week, with the rest of this district." % Retro.fmt(Turf.TRIBUTE)


## Where the two lookouts of a district block stand (world px), fixed per block so they don't jump around.
static func lookout_spots(bx: int, by: int) -> Array:
	var o := Vector2(bx * City.BLOCK + City.RDW, by * City.BLOCK + City.RDW) * 48.0
	var span := (City.BLOCK - City.RDW) * 48.0
	var flip := (bx * 3 + by) % 2 == 0
	return [o + Vector2(10, 14) if flip else o + Vector2(span - 10, 14), o + Vector2(span - 10, span - 10) if flip else o + Vector2(10, span - 10)]
