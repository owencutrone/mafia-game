extends Node
## Cops stay on roads, peds walk to destinations, street moments never repeat back to back.
var ok := true

func check(c: bool, what: String) -> void:
	if not c:
		ok = false
		print("FAIL: ", what)

func _ready() -> void:
	await get_tree().process_frame
	var city := City.new()
	var view: Node2D = load("res://scripts/view/city_view.gd").new()
	view.city = city
	var segs: Array = view._road_segments()
	var tr := CityTraffic.new()
	tr.setup(segs, 5)
	check(CityTraffic.stars(0.0) == 0 and CityTraffic.stars(100.0) == 5, "stars range")
	check(tr.active_cops(0) < tr.active_cops(4), "more cops with more heat")
	var player := Vector2(20 * 48.0, 12 * 48.0)
	var big := Rect2(-1e6, -1e6, 2e6, 2e6)
	var tiny := Rect2(0, 0, 10, 10)
	for i in 4000:
		tr.update(0.25, player, 3 if i > 1000 else 0, tiny)
		for c in tr.cops:
			var sg: Dictionary = c.seg
			check(c.at >= sg.lo - 1.0 and c.at <= sg.hi + 1.0, "cop within segment")
	for c in tr.cops.slice(0, tr.active_cops(3)):
		# Rail cops only patrol since Pursuit owns the chase (PR 396): they no longer gather on the player, they just stay on the map.
		check(Rect2(0, 0, City.W * 48.0, City.H * 48.0).has_point(tr.cop_pos(c)), "patrol cops stay on the map")
	check(tr.history.size() >= 8, "enough street moments: %d" % tr.history.size())
	for i in range(1, tr.history.size()):
		check(tr.history[i] != tr.history[i - 1], "no repeat back to back at %d" % i)
	var ts := 48.0
	for e in tr.events:
		var tx := int(e.pos.x / ts)
		var ty := int(e.pos.y / ts)
		check(tx < City.W and ty < City.H and (city.tiles[ty][tx] == City.ROAD or city.tiles[ty][tx] == City.DIRT), "event on road")
	var life := CityLife.new()
	life.setup(city)
	for i in 3000:
		life.update(0.1)
	var moved := 0
	for p in life.peds:
		if p.speed > 0.0:
			moved += 1
			check(absf(p.dest - p.s) < 16.0 * ts * 3.0, "ped has a nearby destination")
	check(moved > 50, "walkers exist")
	print("STREET LIFE TEST ", "PASS" if ok else "FAIL")
	get_tree().quit()
