class_name TurfGrid
extends Control
## The phone's turf map: one square per city block, coloured by who holds its district (TurfLife.owners).

func _draw() -> void:
	var own := TurfLife.owners()
	var cw := size.x / City.BW
	var ch := size.y / City.BH
	for by in City.BH:
		for bx in City.BW:
			var k: String = City.LAYOUT[by][bx]
			var g: String = str(own.get(k, ""))
			var c := Territory.gang_color(g) if g != "" else Color(0.3, 0.3, 0.32)
			if not Game.knows_district(k):
				c = Color(0.16, 0.16, 0.18)
			draw_rect(Rect2(bx * cw, by * ch, cw - 1.0, ch - 1.0), c)
