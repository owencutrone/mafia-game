extends Node
## Every pedestrian's whole sidewalk loop must stay on solid ground (no road, water, forest or off-map),
## and walkers must never get stuck. Needs the Driver autoload.
var fails := 0

func check(c: bool, msg: String) -> void:
	if not c:
		fails += 1
		if fails < 15: print("FAIL: ", msg)

func _ready() -> void:
	await get_tree().process_frame
	var city := City.new()
	var life := CityLife.new()
	life.setup(city)
	var ts := CityLife.TS
	var bad := {}
	for p in life.peds:
		var o := Vector2(p.block.x * City.BLOCK + City.RDW, p.block.y * City.BLOCK + City.RDW) * ts
		for k in 64:
			var pos: Vector2 = life._perimeter(o, float(k) / 64.0 * 16.0 * ts, 3.0)
			var tx := int(pos.x / ts)
			var ty := int(pos.y / ts)
			if tx < 0 or ty < 0 or tx >= City.W or ty >= City.H:
				bad[p.block] = "off map"; continue
			var t: int = city.tiles[ty][tx]
			if t in [City.ROAD, City.WATER, City.FOREST]:
				bad[p.block] = "tile %d at %s" % [t, str(Vector2i(tx, ty))]
	for b in bad:
		check(false, "walker loop of block %s crosses %s" % [str(b), bad[b]])
	# nobody gets stuck: after a long run every walker has moved or is mid-pause
	var start := []
	for p in life.peds: start.append(p.s)
	var moved := []
	for p in life.peds: moved.append(false)
	for i in 6000:
		life.update(0.1)
		if i % 50 == 0: # a walker that loops back to its start is not stuck: note any movement along the way
			for j in life.peds.size():
				if absf(life.peds[j].s - start[j]) >= 0.01:
					moved[j] = true
	var stuck := 0
	for i in life.peds.size():
		var p: Dictionary = life.peds[i]
		if p.speed > 0.0 and not moved[i] and absf(p.s - start[i]) < 0.01 and p.pause <= 0.0:
			stuck += 1
		check(is_finite(p.s) and is_finite(p.dest), "ped %d position finite" % i)
		check(absf(p.dest - p.s) < 16.0 * ts * 3.0, "ped %d destination near" % i)
	check(stuck == 0, "%d walkers stuck" % stuck)
	print("walker paths: %d walkers, %d bad blocks, fails=%d" % [life.peds.size(), bad.size(), fails])
	get_tree().quit(fails)
