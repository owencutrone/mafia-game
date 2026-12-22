extends Node
## Every building's drawn body (roof plus front wall) and its sign stay on its own lot, and no lot covers a road.
## Run as a Driver autoload like test_traffic.gd.
const View := preload("res://scripts/view/city_view.gd")
var ok := true

func check(c: bool, what: String) -> void:
	if not c:
		ok = false
		print("FAIL: ", what)

func _ready() -> void:
	await get_tree().process_frame
	var city := City.new()
	var font: Font = load("res://assets/fonts/BebasNeue.ttf")
	for b in city.buildings:
		var who: String = "%s at %s" % [b.place if b.place != "" else b.style, b.rect]
		var lot := Rect2(Vector2(b.rect.position) * View.TS, Vector2(b.rect.size) * View.TS)
		var roof: Rect2 = View._brect(b)
		var wall: float = View._height(b)
		check(lot.encloses(Rect2(roof.position, roof.size + Vector2(0, wall))), "%s stays on its lot" % who)
		check(roof.size.y >= 20.0, "%s keeps a roof" % who)
		for y in range(b.rect.position.y, b.rect.end.y):
			for x in range(b.rect.position.x, b.rect.end.x):
				check(city.tiles[y][x] != City.ROAD, "%s covers road tile %d,%d" % [who, x, y])
	for id in city.places:
		var p: Dictionary = city.places[id]
		var room: float = View.lot_px(p).size.x
		var s: Dictionary = View.sign_lines(p.name, font, room - 6.0)
		for ln: String in s.text:
			check(font.get_string_size(ln, HORIZONTAL_ALIGNMENT_LEFT, -1, s.size).x + 10.0 <= room, "sign for %s fits its building" % id)
	print("BUILDING BOUNDS TEST ", "PASS" if ok else "FAIL")
	get_tree().quit()
