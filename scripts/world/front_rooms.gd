class_name FrontRooms
extends RefCounted
## Fills a walk-in front room (Interiors.ROOMS "front_<kind>") with the sign, staff and regulars.
## Staff stand in fixed spots by role (shirt colors differ); regulars sit at the back. Rules: staff.gd.

const SPOTS := {"manager": Vector2i(3, 2), "bookkeeper": Vector2i(5, 2), "lookout": Vector2i(1, 4)}
const SHIRT := {"manager": "f1ede4", "bookkeeper": "4a6a8a", "lookout": "3a3a40"}
const REG_SHIRTS := ["b8801c", "8a4a6a", "5a8a5a", "a8322a"]


static func fill(room: Dictionary, kind: String, game: Node) -> Dictionary:
	if not game.facts.has("biz"):
		return room
	var b: Dictionary = game.facts.biz
	var fr: Dictionary = Fronts.st(b).fronts.get(kind, {})
	if fr.is_empty():
		return room
	room.name = "%s (your %s)" % [fr.name, Fronts.FRONTS[kind].name.to_lower()]
	var size: Vector2i = room.size
	var extras: Array = room.get("extras", []).duplicate()
	for st in Staff.list(fr):
		var spot: Vector2i = SPOTS[st.role]
		if spot.x < size.x - 1 and spot.y < size.y - 1:
			extras.append([spot, SHIRT[st.role], "d8b08c"])
	extras.append([Vector2i(size.x / 2, size.y - 3), "c8946a", "e8c4a0"]) # a couple of customers
	extras.append([Vector2i(size.x / 2 + 3, size.y - 3), "5a8a8a", "c8946a"])
	var regs: Array = Staff.regulars(fr)
	for i in regs.size():
		extras.append([Vector2i(size.x - 3 - i * 2, size.y - 4), REG_SHIRTS[(int(regs[i].i) + i) % REG_SHIRTS.size()], "e0b090"])
	if not Fronts.open(b, kind, game):
		extras = []
	room.extras = extras
	return room
