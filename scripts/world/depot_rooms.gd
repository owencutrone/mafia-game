class_name DepotRooms
extends RefCounted
## The walk-in room for one of your depots (Game.location "depot_<i>"). Bigger depots give bigger floors;
## every hand on the payroll is on the floor (up to MAX_VISIBLE), foremen in orange vests, the manager in white
## by the office. Rules: warehouses.gd. Built on the fly, so no Interiors.ROOMS entry is needed.

const MAX_VISIBLE := 70
const VEST := "e0731c"
const SHIRTS := ["4a6a8a", "8a5a3a", "5a7a5a", "7a4a5a", "6a6a72", "a08a4a"]
const SKINS := ["e8c4a0", "c8946a", "a86f4a", "f0d0b0", "8a5a3a"]


static func room(i: int, game: Node) -> Dictionary:
	var b: Dictionary = game.facts.biz
	var d: Dictionary = Warehouses.depots(b)[i]
	var info: Dictionary = Warehouses.DEPOTS[i]
	var w: int = mini(30, 18 + i * 2)
	var h: int = 13
	var furn: Array = [[Rect2i(1, 1, 3, 1), "desk_office"], [Rect2i(w - 4, 1, 3, 1), "counter"]]
	var x: int = 6
	while x < w - 6:
		furn.append([Rect2i(x, 1, 2, 1), "shelf"])
		x += 4
	var cx: int = 2
	while cx < w - 6:
		furn.append([Rect2i(cx, 5, 2, 2), "container" if (cx / 4) % 2 == 0 else "pallet"])
		cx += 5
	furn.append([Rect2i(w - 6, h - 4, 4, 2), "truck"])
	var blocked: Dictionary = {}
	for f: Array in furn:
		var r: Rect2i = f[0]
		for yy in range(r.position.y, r.end.y):
			for xx in range(r.position.x, r.end.x):
				blocked[Vector2i(xx, yy)] = true
	var spawn: Vector2i = Vector2i(w / 2, h - 2)
	var exit: Vector2i = Vector2i(w / 2, h - 1)
	var spots: Array = []
	for yy in range(2, h - 2):
		for xx in range(1, w - 1):
			var t := Vector2i(xx, yy)
			if blocked.has(t) or (yy == 5 or yy == 6) and false:
				continue
			if t.distance_to(Vector2(spawn)) < 2.0 or (xx + yy * 2) % 2 != 0:
				continue
			spots.append(t)
	var extras: Array = []
	var open: bool = d["shift"] != "idle"
	var n: int = mini(int(d["hands"]), MAX_VISIBLE) if open else 0
	var rng := RandomNumberGenerator.new()
	rng.seed = 700 + i
	for k in n:
		if spots.is_empty():
			break
		var t: Vector2i = spots.pop_at(rng.randi() % spots.size())
		extras.append([t, SHIRTS[rng.randi() % SHIRTS.size()], SKINS[rng.randi() % SKINS.size()]])
	if open:
		for k in mini(int(d["foremen"]), 8):
			if spots.is_empty():
				break
			var t2: Vector2i = spots.pop_at(rng.randi() % spots.size())
			extras.append([t2, VEST, SKINS[rng.randi() % SKINS.size()]])
		if bool(d["manager"]):
			extras.append([Vector2i(4, 2), "f1ede4", "e8c4a0"])
	return {
		"art": "biz", "name": "%s (yours, %d staff)" % [info["name"], Warehouses.slots_used(d)],
		"place": Warehouses.PLACES[i], "size": Vector2i(w, h), "exit": exit, "spawn": spawn,
		"floor": "7a7468", "checker": false, "kind": "concrete", "wall": "5a554c",
		"wall_props": [[2, "vent"], [6, "sign"], [w / 2, "clock"], [w - 6, "sconce"]],
		"lights": [[Vector2i(w / 4, 4), 6, "ffe0a0"], [Vector2i(w * 3 / 4, 4), 6, "ffe0a0"]],
		"furniture": furn, "people": {}, "extras": extras,
	}
