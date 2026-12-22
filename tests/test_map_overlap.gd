extends Node
## No building may sit on a road, park, water, forest or another building, and winding streets keep a yard clear.
## Run as a Driver autoload like test_traffic.gd.
var ok := true
var fails := 0

func check(c: bool, what: String) -> void:
	if not c:
		ok = false
		fails += 1
		if fails < 25:
			print("FAIL: ", what)

func _ready() -> void:
	await get_tree().process_frame
	var city := City.new()
	var owner := {}
	var okay := [City.LOT, City.FIELD]
	for b in city.buildings:
		var r: Rect2i = b.rect
		var nm: String = b.place if b.place != "" else "%s house at %s" % [b.style, r.position]
		for y in range(r.position.y, r.end.y):
			for x in range(r.position.x, r.end.x):
				var t: int = city.tiles[y][x]
				check(t in okay, "%s sits on tile type %d at %d,%d" % [nm, t, x, y])
				var p := Vector2i(x, y)
				check(not owner.has(p), "%s overlaps %s at %d,%d" % [nm, owner.get(p, ""), x, y])
				owner[p] = nm
	# winding streets: the drawn road (half width 19px + curb) stays 0.5 tile from every building
	for cv in city.curves:
		for q in cv.pts:
			for b in city.buildings:
				var r: Rect2i = b.rect
				var rf := Rect2(Vector2(r.position), Vector2(r.size))
				if not rf.grow(1.0).has_point(q):
					continue
				var d := Vector2(clampf(q.x, rf.position.x, rf.end.x), clampf(q.y, rf.position.y, rf.end.y)).distance_to(q)
				check(d >= 0.5, "street passes %.2f tiles from %s" % [d, b.place])
	check(city.curves.size() > 20, "winding streets exist")
	print("MAP OVERLAP TEST ", "PASS" if ok else "FAIL (%d)" % fails)
	get_tree().quit()
