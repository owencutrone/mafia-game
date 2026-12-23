extends Node
## Two-tile winding streets, alleys and drift yards exist, and every place is still reachable by road.
var fails := 0
func check(c: bool, m: String) -> void:
	if not c:
		fails += 1
		print("FAIL ", m)
func _ready() -> void:
	var c := City.new()
	check(c.curves.size() > 10, "winding streets exist (%d)" % c.curves.size())
	var wide := 0
	var curve_tiles := 0
	var yards := 0
	var alleys := 0
	for y in range(1, c.H - 1):
		for x in range(1, c.W - 1):
			var t: int = c.tiles[y][x]
			if t == City.CURVE:
				curve_tiles += 1
				if c.tiles[y][x + 1] in [City.CURVE, City.ROAD] or c.tiles[y + 1][x] in [City.CURVE, City.ROAD] or c.tiles[y][x - 1] in [City.CURVE, City.ROAD] or c.tiles[y - 1][x] in [City.CURVE, City.ROAD]:
					wide += 1
			if t == City.DIRT and c.district_key(Vector2i(x / City.BLOCK, y / City.BLOCK)) in ["E", "R"] and c.tiles[y][x + 1] == City.DIRT and c.tiles[y + 1][x] == City.DIRT and c.tiles[y + 1][x + 1] == City.DIRT:
				yards += 1
			if t == City.ROAD and c.tiles[y][x + 1] == City.PARK and c.tiles[y][x - 1] != City.ROAD and c.tiles[y - 1][x] == City.ROAD and c.tiles[y + 1][x] == City.ROAD:
				alleys += 1
	check(curve_tiles > 200 and wide * 10 > curve_tiles * 8, "winding streets are wide (%d of %d tiles)" % [wide, curve_tiles])
	check(yards > 0, "a drift yard exists (%d)" % yards)
	check(alleys > 0, "an alley exists (%d)" % alleys)
	var home: Vector2i = c.places.home.door
	var bad := 0
	for id in c.places:
		if c.road_path(home, c.places[id].door).is_empty():
			bad += 1
			print("unreachable ", id)
	check(bad == 0, "every place reachable by road (%d not)" % bad)
	check(c.canal_blocks.size() >= 3, "the canal exists (%d blocks)" % c.canal_blocks.size())
	var water := 0
	var bridges := 0
	for y in range(1, c.H - 3):
		for x in range(1, c.W - 1):
			if c.tiles[y][x] == City.WATER:
				water += 1
			elif c.tiles[y][x] == City.ROAD and (c.tiles[y - 1][x] == City.WATER or c.tiles[y + 1][x] == City.WATER):
				bridges += 1
	check(water > 20 and bridges >= 2, "canal water %d tiles, bridge tiles %d" % [water, bridges])
	check(c.ramps.size() >= 3, "highway slip ramps exist (%d)" % c.ramps.size())
	var ow := 0
	for k in c.seg_flags:
		if c.seg_flags[k].has("oneway"):
			ow += 1
	check(ow >= 3, "downtown one-way streets (%d)" % ow)
	check(c.tunnels.size() == 1 and c.seg_flags.values().any(func(f): return f.has("tunnels")), "a tunnel exists")
	check(c.interchange.x >= 0, "highway interchange carved")
	var hits := 0
	for sx in [-1, 1]:
		for sy in [-1, 1]:
			if c.tiles[c.interchange.y + (-3 if sy < 0 else City.RDW + 2)][c.interchange.x + (City.RDW + 1 if sx > 0 else -2)] == City.ROAD:
				hits += 1
	check(hits >= 2, "interchange slip roads are road (%d of 4 checked tiles)" % hits)
	check(c.boulevards >= 2, "curved boulevards built (%d)" % c.boulevards)
	check(c.interchanges.size() >= 3, "highway interchanges (%d)" % c.interchanges.size())
	print("curve tiles ", curve_tiles, " yards ", yards, " alleys ", alleys)
	print("map variety ", "OK" if fails == 0 else "FAILED")
	get_tree().quit(fails)
