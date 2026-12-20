extends Node
## Boats stay on water, cars stay on road tiles. Run as a Driver autoload like test_cars.gd.
var ok := true

func check(c: bool, what: String) -> void:
	if not c:
		ok = false
		print("FAIL: ", what)

func _ready() -> void:
	await get_tree().process_frame
	var city := City.new()
	var ts: float = CityAnim.TS
	var w: float = City.W * ts
	var land: float = City.BH * City.BLOCK
	for d in CityAnim.lanes(land):
		for i in 400:
			var p := CityAnim.boat_pos(d, i * 7.3, w, land)
			var tx := int(p.x / ts)
			var ty := int(p.y / ts)
			if ty >= City.H:
				continue # open sea beyond the map
			check(tx >= 0 and tx < City.W and city.tiles[ty][tx] == City.WATER, "boat on water at tile %d,%d (%s)" % [tx, ty, d.kind])
	var view: Node2D = load("res://scripts/view/city_view.gd").new()
	view.city = city
	for sg in view._road_segments():
		var a: float = maxf(sg.lo, 0.0)
		var b: float = sg.hi
		var step := 4.0
		var q := a
		while q <= b:
			var tx: int = int(q / ts) if sg.h else int(sg.line)
			var ty: int = int(sg.line) if sg.h else int(q / ts)
			if tx < City.W and ty < City.H:
				var tt: int = city.tiles[ty][tx]
				check(tt == City.ROAD or tt == City.DIRT, "car on road at %d,%d" % [tx, ty])
			q += 40.0
	print("TRAFFIC TEST ", "PASS" if ok else "FAIL")
	get_tree().quit()
