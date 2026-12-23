extends Node
## Roads are drivable 2*CURB wider than they look: the car can ride the sidewalk but not enter a building.
var fails := 0
func check(c: bool, m: String) -> void:
	if not c:
		fails += 1
		print("FAIL ", m)
func _ready() -> void:
	var c := City.new()
	var road := Vector2i(-1, -1)
	for y in range(c.H - 1):
		for x in range(1, c.W - 1):
			var p := Vector2i(x, y)
			if c.is_road(p) and c.tiles[y][x] == City.ROAD and c.tiles[y][x + 1] == City.LOT and c.tiles[y][x + 2] == City.LOT and not c.is_road(Vector2i(x + 1, y - 1)) and not c.is_road(Vector2i(x + 1, y + 1)):
				road = p
				break
		if road.x >= 0:
			break
	check(road.x >= 0, "found a road tile beside a lot")
	var lot := road + Vector2i.RIGHT
	var r := c.solid_rect(lot)
	check(is_equal_approx(r.position.x, lot.x * 48.0 + City.CURB), "lot wall starts CURB px in")
	check(is_equal_approx(r.size.x, 48.0 - City.CURB) or r.size.x < 48.0, "lot wall is narrower")
	var car := CarPhysics.new()
	car.is_road = func(t: Vector2i) -> bool: return c.is_road(t)
	car.solid_rect = c.solid_rect
	var edge := Vector2((lot.x) * 48.0 + City.CURB - CarPhysics.RADIUS - 1.0, lot.y * 48.0 + 24.0)
	check(not car._blocked(edge), "car may overlap the sidewalk")
	check(car._blocked(Vector2(lot.x * 48.0 + City.CURB + 2.0, lot.y * 48.0 + 24.0)), "car cannot enter the building")
	print("curb test ", "OK" if fails == 0 else "FAILED")
	get_tree().quit(fails)
