class_name TurfMarks
extends RefCounted
## Gang turf you can see on the open map: a colour wash and curb stripe per block, graffiti tags, and lookouts
## standing on the corners (a dot over each head shows how that gang feels about you). Reads TurfLife.owners(),
## so the marks change the moment Turf does. Only blocks near the screen are drawn.

const TS := 48.0


static func draw(ci: CanvasItem, city: City, vr: Rect2, t: float, owners: Dictionary, player: Vector2, font: Font) -> void:
	for by in City.BH:
		for bx in City.BW:
			var o := Vector2(bx * City.BLOCK + City.RDW, by * City.BLOCK + City.RDW) * TS
			var r := Rect2(o, Vector2.ONE * (City.BLOCK - City.RDW) * TS)
			if not r.grow(60.0).intersects(vr):
				continue
			var g: String = str(owners.get(city.district_key(Vector2i(bx, by)), ""))
			if g == "":
				continue
			var col := TurfLife.tag_color(g)
			ci.draw_rect(r.grow(10), Color(col.r, col.g, col.b, 0.09), true)
			ci.draw_rect(r.grow(8), Color(col.r, col.g, col.b, 0.45), false, 3.0)
			_tags(ci, r, col, g, bx * 31 + by * 17)
			if g != "you" and TurfLife.is_gang(g):
				_lookouts(ci, bx, by, col, g, t, player, font)


## Three spray tags per block, on the wall side of the sidewalk: a scrawl and the gang's initial.
static func _tags(ci: CanvasItem, r: Rect2, col: Color, g: String, seed_v: int) -> void:
	for i in 3:
		var u := float((seed_v * (i + 3) * 7) % 100) / 100.0
		var p := r.position + Vector2(8.0 + u * (r.size.x - 40.0), -3.0 if i % 2 == 0 else r.size.y - 5.0)
		var pts := PackedVector2Array()
		for k in 6:
			pts.append(p + Vector2(k * 4.0, sin(k * 1.9 + seed_v + i) * 3.5))
		ci.draw_polyline(pts, Color(col.r, col.g, col.b, 0.85), 2.0)
		if g == "you":
			ci.draw_line(p + Vector2(0, 7), p + Vector2(22, 7), Color(col.r, col.g, col.b, 0.6), 1.5)
		else:
			ci.draw_circle(p + Vector2(10, -6), 2.2, Color(col.r, col.g, col.b, 0.9))


static func _lookouts(ci: CanvasItem, bx: int, by: int, col: Color, g: String, t: float, player: Vector2, font: Font) -> void:
	var m := TurfLife.mood(g)
	var dot := Color("5ac85a") if m == "friend" else (Color("e04040") if m == "hostile" else Color("e0c040"))
	var spots: Array = TurfLife.lookout_spots(bx, by)
	for i in spots.size():
		var p: Vector2 = spots[i]
		var look := {"suit": col.darkened(0.25), "skin": Color("c89a72"), "hat": true, "hair": Color("1c1410"), "long": false, "tie": col}
		look.merge(CityLife._variety(bx * 5 + by * 3 + i, false))
		CityLife.person(ci, p, look, (bx + i) % 4, sin(t * 1.3 + i) * 0.1, false, 0.5)
		var bob := sin(t * 3.0 + bx + i) * 1.5
		ci.draw_circle(p + Vector2(0, -34 + bob), 3.0, dot)
		if m == "hostile" and p.distance_to(player) < TurfLife.LOOKOUT_RANGE:
			ci.draw_string(font, p + Vector2(-3, -40), "!", HORIZONTAL_ALIGNMENT_LEFT, -1, 14, Color("ff5050"))
