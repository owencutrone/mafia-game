extends Node
func _ready() -> void:
	await get_tree().process_frame

	for k in ["vending","laundromat","carwash","pizzeria","funeral","freight"]:
		var loc: String = "front_" + k
		if not Interiors.ROOMS.has(loc):
			print("FAIL missing room ", loc); continue
		var room: Dictionary = Interiors.ROOMS[loc].duplicate()
		room.people = Schedule.people_in(loc, Game)
		room.extras = Schedule.extras_in(loc, Game)
		room = FrontRooms.fill(room, k, Game)
		var sz: Vector2i = room.size
		var ok: bool = room.exit.x >= 0 and room.exit.x < sz.x and room.exit.y >= 0 and room.exit.y < sz.y
		for f in room.furniture:
			var r: Rect2i = f[0]
			if r.position.x < 0 or r.position.y < 0 or r.end.x > sz.x or r.end.y > sz.y:
				print("FAIL furniture out of bounds ", loc, " ", r); ok = false
		if ok: print("ok ", loc)
	print("PASS front rooms")
	get_tree().quit()
