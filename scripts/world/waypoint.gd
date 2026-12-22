class_name Waypoint
extends RefCounted
## GTA-style objective and waypoint logic (no drawing). Two targets exist on the city map:
##  * the JOB target: where Game.job says to go (place, and a street person if one is named)
##  * a CUSTOM waypoint the player sets (click on the map with Ctrl, right-click the minimap,
##    the place pop-up, or the phone's Jobs app). It lives in Game.facts.waypoint = {x, y, name}.
## Drawing lives in scripts/view/waypoint_layer.gd (map), waypoint_arrows.gd (screen edge) and minimap.gd.

const MIN_PER_TILE := 1.8 # Game.pass_time(0.03) per tile driven
const M_PER_TILE := 8.0
const JOB_COL := Color("ffd24a")
const MY_COL := Color("4aa8ff")

static var _city: City


## One shared City for code that has no scene handy (the phone).
static func shared_city() -> City:
	if _city == null:
		_city = City.new()
	return _city


## The campaign changed, and places with it.
static func forget_city() -> void:
	_city = null


# ---------- custom waypoint ----------
static func custom() -> Dictionary:
	var w: Dictionary = Game.facts.get("waypoint", {})
	if w.is_empty():
		return {}
	return {"tile": Vector2i(int(w.x), int(w.y)), "name": str(w.get("name", "Waypoint"))}


static func set_custom(tile: Vector2i, wname: String) -> void:
	Game.facts["waypoint"] = {"x": tile.x, "y": tile.y, "name": wname}
	Game.changed.emit()


static func clear_custom() -> void:
	if Game.facts.erase("waypoint"):
		Game.changed.emit()


## Turn a click on the map into a waypoint: a building snaps to its door and takes its name.
static func click_target(c: City, t: Vector2i) -> Dictionary:
	var pid := c.place_at(t)
	if pid != "":
		return {"tile": c.places[pid].door, "name": c.places[pid].name}
	var key := c.district_key(Vector2i(clampi(t.x / City.BLOCK, 0, City.BW - 1), clampi(t.y / City.BLOCK, 0, City.BH - 1)))
	var nm: String = City.DISTRICTS[key].name if Game.knows_district(key) else "Unknown ground"
	return {"tile": t, "name": nm}


# ---------- targets ----------
## A target: {id, kind, name, marker (tile units, where the beacon stands), dest (a road tile to drive to), color, area}.
## area is the district centre when the player has not found that part of town yet (fog of war).
static func targets(c: City, nbrs: Dictionary) -> Array:
	var out: Array = []
	var j := job_target(c)
	if not j.is_empty():
		out.append(j)
	var w := custom()
	if not w.is_empty():
		var t: Vector2i = w.tile
		out.append({"id": "wp", "kind": "wp", "name": w.name, "marker": Vector2(t) + Vector2(0.5, 0.5), "dest": snap_road(c, t), "color": MY_COL})
	for t in out:
		var tile := Vector2i(t.marker)
		var key := c.district_key(Vector2i(clampi(tile.x / City.BLOCK, 0, City.BW - 1), clampi(tile.y / City.BLOCK, 0, City.BH - 1)))
		t["known"] = Game.knowledge(key, nbrs) == 2 or _famous_at(c, t.dest)
		t["area"] = c.district_centers().get(key, Vector2(tile))
	return out


## Famous places (the casino) can be routed to even in a part of town you haven't found yet.
static func _famous_at(c: City, dest: Vector2i) -> bool:
	for id in LandmarkPins.FAMOUS:
		if c.places.has(id) and c.places[id].door == dest:
			return true
	return false


static func job_target(c: City) -> Dictionary:
	var place: String = Game.job.get("place", "")
	var person: String = Game.job.get("person", "")
	if place == "" or not c.places.has(place):
		return {}
	var pl: Dictionary = c.places[place]
	var marker := Vector2(pl.rect.get_center())
	var dest: Vector2i = pl.door
	var nm: String = pl.name
	if person != "" and City.STREET_PEOPLE.has(person) and Game.people.has(person) and Game.people[person].alive and not Missions.away(person):
		var st: Vector2i = City.STREET_PEOPLE[person]
		marker = Vector2(st) + Vector2(0.5, 0.5)
		dest = st + Vector2i.UP if c.is_road(st + Vector2i.UP) else st + Vector2i.DOWN
		nm = Game.person_name(person)
	return {"id": "job", "kind": "job", "name": nm, "place": place, "person": person, "marker": marker, "dest": dest, "color": JOB_COL}


static func snap_road(c: City, t: Vector2i) -> Vector2i:
	if c.is_road(t):
		return t
	for r in range(1, 6):
		for dy in range(-r, r + 1):
			for dx in range(-r, r + 1):
				if maxi(absi(dx), absi(dy)) == r and c.is_road(t + Vector2i(dx, dy)):
					return t + Vector2i(dx, dy)
	return t


# ---------- numbers ----------
static func route(c: City, from: Vector2i, to: Vector2i) -> Array:
	return c.road_path(snap_road(c, from), to)


static func fmt_dist(tiles: float) -> String:
	var m := tiles * M_PER_TILE
	return "%d m" % int(round(m / 10.0) * 10.0) if m < 1000.0 else "%.1f km" % (m / 1000.0)


static func fmt_eta(route_len: int) -> String:
	var mins := int(round(route_len * MIN_PER_TILE))
	if mins < 1:
		return "here"
	return "%d min" % mins if mins < 60 else "%dh %02dm" % [mins / 60, mins % 60]


## "340 m · ~9 min" (the route length when known, else the straight line).
static func how_far(c: City, from: Vector2i, t: Dictionary) -> String:
	if t.known:
		var r := route(c, from, t.dest)
		if r.is_empty():
			return fmt_dist(Vector2(from).distance_to(Vector2(t.dest))) + " (no road)"
		return "%s · ~%s" % [fmt_dist(r.size()), fmt_eta(r.size())]
	return "%s away" % fmt_dist(Vector2(from).distance_to(t.area))


# ---------- HUD text ----------
## {job: "...", wp: "..."} for the job card on the city map. Empty strings hide the line.
static func city_lines(c: City, nbrs: Dictionary, from: Vector2i) -> Dictionary:
	var out := {"job": "", "wp": ""}
	for t in targets(c, nbrs):
		if t.kind == "job":
			var person := str(Game.job.get("person", ""))
			var who := "" if person == "" else ", talk to %s" % Game.person_name(person)
			if t.known and from == t.dest:
				out.job = "▶ You're here: %s" % (("talk to " + Game.person_name(person)) if person != "" else t.name)
			elif t.known:
				out.job = "▶ GO to %s%s  ·  %s" % [t.name, who, how_far(c, from, t)]
			else:
				out.job = "▶ GO to %s%s  ·  somewhere in the unknown part of town, %s" % [t.name, who, how_far(c, from, t)]
		else:
			out.wp = "◆ Waypoint: %s  ·  %s" % [t.name, how_far(c, from, t)]
	return out


## Same card inside a building: the person to talk to, or the way out.
static func room_lines(room: Dictionary, player_px: Vector2, person_px: Callable) -> Dictionary:
	var out := {"job": "", "wp": ""}
	var place: String = Game.job.get("place", "")
	if place == "":
		return out
	var person: String = Game.job.get("person", "")
	if place == room.get("place", ""):
		if person != "" and room.people.has(person):
			var d: float = player_px.distance_to(person_px.call(person)) / 48.0
			out.job = "▶ Talk to %s  ·  %s" % [Game.person_name(person), "right next to you, press E" if d < 2.2 else "%d steps away" % int(round(d))]
		elif person != "":
			out.job = "▶ %s isn't here right now. Check back later, or look around town." % Game.person_name(person)
		else:
			out.job = "▶ This is the place: %s" % Game.job.get("title", "")
	else:
		out.job = "▶ Head out the door, then go to %s" % Game.place_name(place)
	return out
