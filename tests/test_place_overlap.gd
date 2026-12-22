extends Node
## Run as an autoload (Driver). No two named places may share ground, or clicking one opens the other (Pudge's Garage sat on the card shop),
## and every door must be on a road that connects to the barbershop.
var ok := true
func check(c: bool, what: String) -> void:
	if not c:
		ok = false
		print("FAIL: ", what)
func _ready() -> void:
	for mode in ["perro", ""]:
		Game.new_game("jackson", "", false, mode)
		var c := Waypoint.shared_city()
		var ids: Array = c.places.keys()
		for i in ids.size():
			var a: Dictionary = c.places[ids[i]]
			for j in range(i + 1, ids.size()):
				check(not a.rect.intersects(c.places[ids[j]].rect), "%s overlaps %s (%s)" % [ids[i], ids[j], mode])
		if mode == "perro":
			for id in ["barbershop", "pudge", "laundromat", "edie"]:
				if c.places.has(id) and c.places.has("barbershop"):
					check(not c.road_path(c.places.barbershop.door, c.places[id].door).is_empty() or id == "barbershop", "no road to " + id)
	print("PASS: place overlap" if ok else "FAILED: place overlap")
	get_tree().quit(0 if ok else 1)
