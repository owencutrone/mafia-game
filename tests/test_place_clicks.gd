extends Node
## Every place must be clickable and enterable on the big map: its door is a road tile, a road route reaches it
## from the start, no place rect swallows another place's door, and the rect points back to the place.
var fails := 0
func check(c: bool, m: String) -> void:
	if not c:
		fails += 1
		print("FAIL: ", m)
func _ready() -> void:
	await get_tree().process_frame
	Game.new_game("santoro", "wheelman")
	var city := City.new()
	var start := Vector2i(Game.player_tile)
	for id in city.places:
		var p: Dictionary = city.places[id]
		var door: Vector2i = p.door
		check(city.is_road(door), "%s: door %s is not a road" % [id, door])
		check(city.place_at(p.rect.position) == id, "%s: rect corner resolves to %s" % [id, city.place_at(p.rect.position)])
		var owner := city.place_at(door)
		check(owner == "" or owner == id, "%s: door sits inside place %s" % [id, owner])
		check(not city.road_path(start, door).is_empty(), "%s: no road route from start %s to door %s" % [id, start, door])
		var rects_hit := 0
		for o in city.places:
			if o != id and p.rect.intersects(city.places[o].rect):
				rects_hit += 1
		check(rects_hit == 0, "%s: rect overlaps %d other places" % [id, rects_hit])
	print("PASS places" if fails == 0 else "FAILED places: %d" % fails)
	get_tree().quit()
