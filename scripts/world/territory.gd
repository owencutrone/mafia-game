class_name Territory
extends RefCounted
## Territory data for the map overlay and fog of war (design: part-two-management.md sections 5 and 6).
## Pure data, no drawing. Defaults come from the district layout; the game can override them in Game.facts:
##   facts.territory = {district_key: {control: {gang: 0..100}, heat: 0..100}}
##   facts.disputes  = [{a: gang, b: gang, district: key, stage: 0 tension | 1 skirmish | 2 war, cause: String}]
##   facts.rumored   = [district_key, ...]   (extra districts that are rumored)
## Knowledge: 0 unknown, 1 rumored (name only), 2 known (owner, control, heat, disputes).

## Gangs that clash when both hold real control of one district.
const RIVALS := [["romano", "hernandez"], ["kim", "hernandez"], ["romano", "ocampo"], ["pastel", "dixon"], ["santos", "jackson"]]
const DISPUTE_THRESHOLD := 25
const STAGE_NAMES := ["Tension", "Skirmish", "War"]


static func are_rivals(a: String, b: String) -> bool:
	for r in RIVALS:
		if (r[0] == a and r[1] == b) or (r[0] == b and r[1] == a):
			return true
	return false


## district key -> neighbor district keys (sharing a block edge).
static func neighbors(city: City) -> Dictionary:
	var out := {}
	for by in City.BH:
		for bx in City.BW:
			var k := city.district_key(Vector2i(bx, by))
			if not out.has(k):
				out[k] = []
			for d in [Vector2i.RIGHT, Vector2i.DOWN, Vector2i.LEFT, Vector2i.UP]:
				var n: Vector2i = Vector2i(bx, by) + d
				if n.x < 0 or n.y < 0 or n.x >= City.BW or n.y >= City.BH:
					continue
				var nk := city.district_key(n)
				if nk != k and not nk in out[k]:
					out[k].append(nk)
	return out


## Everything the overlay needs, keyed by district key.
static func snapshot(city: City) -> Dictionary:
	var nb := neighbors(city)
	var over: Dictionary = Game.facts.get("territory", {})
	var explicit: Array = Game.facts.get("disputes", [])
	var rumored: Array = Game.facts.get("rumored", [])
	var info := {}
	for k in nb:
		var d: Dictionary = City.DISTRICTS[k]
		var owner: String = d.faction
		var control := {}
		if owner != "":
			control[owner] = 70
		info[k] = {"key": k, "name": d.name, "owner": owner, "control": control, "heat": 10 if owner == "" else 0,
			"knowledge": 0, "disputes": []}
	# Part 2: real turf ownership and hold from Turf (scripts/world/turf.gd) replace the defaults
	if Game.facts.has("biz"):
		var ts: Dictionary = Turf.state(Game.facts.biz).get("districts", {})
		for k in ts:
			if info.has(k):
				var o: String = ts[k].get("owner", "")
				info[k].owner = o
				info[k].control = {o: int(ts[k].get("hold", 60))} if o != "" else {}
	# neighbors' gangs bleed into the border districts a little, so rival borders become contested
	for k in nb:
		for n in nb[k]:
			var g: String = info[n].owner
			if g != "" and g != info[k].owner:
				info[k].control[g] = maxi(info[k].control.get(g, 0), 14 + (14 if info[k].owner != "" and are_rivals(info[k].owner, g) else 0))
	for k in over:
		if not info.has(k):
			continue
		if over[k].has("control"):
			info[k].control = (over[k].control as Dictionary).duplicate()
		if over[k].has("heat"):
			info[k].heat = int(over[k].heat)
		if info[k].control.size() > 0:
			var best := 0
			for g in info[k].control:
				if info[k].control[g] > best:
					best = info[k].control[g]
					info[k].owner = g
	# knowledge: known, else rumored if next to a known district or listed, else unknown
	for k in info:
		if Game.knows_district(k):
			info[k].knowledge = 2
	for k in info:
		if info[k].knowledge < 2:
			for n in nb[k]:
				if info[n].knowledge == 2:
					info[k].knowledge = 1
			if k in rumored:
				info[k].knowledge = maxi(1, info[k].knowledge)
	# disputes: explicit ones win, then derived tension where rivals overlap
	for dsp in explicit:
		if info.has(dsp.get("district", "")):
			info[dsp.district].disputes.append(dsp)
	for k in info:
		if info[k].disputes.size() > 0:
			continue
		var gs: Array = []
		for g in info[k].control:
			if info[k].control[g] >= DISPUTE_THRESHOLD:
				gs.append(g)
		for i in gs.size():
			for j in range(i + 1, gs.size()):
				if are_rivals(gs[i], gs[j]):
					info[k].disputes.append({"a": gs[i], "b": gs[j], "district": k, "stage": 0, "cause": "Overlapping turf"})
	return info


static func gang_color(g: String) -> Color:
	if g == "you":
		return Color("f4ead5")
	return Color(Game.FACTIONS[g].color) if Game.FACTIONS.has(g) else Color("8a8a8a")


static func gang_name(g: String) -> String:
	if g == "you":
		return "You"
	return Game.FACTIONS[g].name if Game.FACTIONS.has(g) else g.capitalize()
