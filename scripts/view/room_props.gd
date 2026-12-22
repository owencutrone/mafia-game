class_name RoomProps
extends RefCounted
## Room-specific furniture art for the Santo Perro rooms (lockers, meat racks, sacks, flames...).
## InteriorStyle.prop calls draw() first; return false for kinds not handled here.
const TS := 48.0
const KINDS := {
	"locker": ["4a6a8a", 30], "meat_rack": ["b8b8c0", 30], "chopblock": ["a8774a", 12], "sacks": ["d8c8a0", 14],
	"flames": ["ff7a30", 10], "charred": ["2a1a12", 10], "bus_shelter": ["8ac0d0", 30], "rod_rack": ["8a5a30", 26], "trophy_case": ["6a4a2a", 26],
}

static func draw(ci: CanvasItem, kind: String, r: Rect2i, t: float) -> bool:
	if not KINDS.has(kind):
		return false
	var R := Rect2(Vector2(r.position) * TS, Vector2(r.size) * TS)
	var by := R.end.y
	ci.draw_rect(Rect2(R.position.x + 6, by - 8, R.size.x - 4, 8), Color(0, 0, 0, 0.2))
	match kind:
		"locker":
			var n := maxi(int(R.size.x / 28.0), 1)
			var w := (R.size.x - 6) / n
			var top := by - 54.0
			ci.draw_rect(Rect2(R.position.x + 3, top - 4, R.size.x - 6, 58), Color("2a3a4a"))
			for i in n:
				var x := R.position.x + 3 + i * w
				var col := Color("4a6a8a") if i % 3 != 1 else Color("5a7a9a")
				ci.draw_rect(Rect2(x + 1, top, w - 2, 50), col)
				ci.draw_rect(Rect2(x + 1, top, w - 2, 4), col.lightened(0.25))
				for v in 3:
					ci.draw_rect(Rect2(x + 5, top + 6 + v * 3, w - 10, 1.5), col.darkened(0.45))
				ci.draw_rect(Rect2(x + w - 9, top + 26, 3, 8), Color("c8ccd2"))
				if i % 4 == 2:
					ci.draw_rect(Rect2(x + 5, top + 14, w - 10, 9), Color("f4ead5", 0.85)) # taped jersey card
		"meat_rack":
			ci.draw_rect(Rect2(R.position.x + 2, by - 58, R.size.x - 4, 5), Color("8a8e94"))
			var n2 := maxi(int(R.size.x / 34.0), 1)
			for i in n2:
				var x2 := R.position.x + 14 + i * (R.size.x - 28) / maxf(n2 - 1, 1)
				var sway := sin(t * 1.2 + i) * 1.5
				ci.draw_line(Vector2(x2, by - 54), Vector2(x2 + sway, by - 40), Color("8a8e94"), 2)
				ci.draw_rect(Rect2(x2 - 8 + sway, by - 40, 16, 30), Color("b03a3a"))
				ci.draw_rect(Rect2(x2 - 8 + sway, by - 40, 5, 30), Color("d86a6a"))
				ci.draw_rect(Rect2(x2 - 2 + sway, by - 36, 3, 22), Color("f0d0c0", 0.7))
		"chopblock":
			ci.draw_rect(Rect2(R.position.x + 6, by - 26, R.size.x - 12, 22), Color("7a5028"))
			ci.draw_rect(Rect2(R.position.x + 6, by - 30, R.size.x - 12, 8), Color("c8905a"))
			ci.draw_rect(Rect2(R.position.x + 16, by - 31, 18, 3), Color("c8ccd2"))
			ci.draw_rect(Rect2(R.position.x + 34, by - 32, 8, 4), Color("3a2a1c"))
		"sacks":
			var cols := 0
			for y in r.size.y:
				for x in r.size.x:
					var o := R.position + Vector2(x, y) * TS
					for j in 2:
						var s := Rect2(o + Vector2(4 + j * 22, 12 - j * 4), Vector2(20, 30))
						ci.draw_rect(s, Color("d8c8a0") if (x + y + j) % 2 == 0 else Color("c8b88a"))
						ci.draw_rect(Rect2(s.position, Vector2(s.size.x, 5)), Color("a89870"))
						ci.draw_rect(Rect2(s.position + Vector2(5, 12), Vector2(10, 6)), Color("8a2a2a", 0.7))
					cols += 1
		"flames":
			ci.draw_rect(Rect2(R.position.x + 4, by - 14, R.size.x - 8, 10), Color("2a1008"))
			var n3 := maxi(int(R.size.x / 18.0), 2)
			for i in n3:
				var fx := R.position.x + 10 + i * (R.size.x - 20) / maxf(n3 - 1, 1)
				var hgt := 26 + 16 * sin(t * 7.0 + i * 1.7) + 8 * sin(t * 13.0 + i)
				ci.draw_rect(Rect2(fx - 8, by - 12 - hgt, 16, hgt), Color("e0451a", 0.9))
				ci.draw_rect(Rect2(fx - 5, by - 12 - hgt * 0.7, 10, hgt * 0.7), Color("ff9a30"))
				ci.draw_rect(Rect2(fx - 2, by - 12 - hgt * 0.4, 4, hgt * 0.4), Color("ffe080"))
		"charred":
			ci.draw_rect(Rect2(R.position.x + 4, by - 16, R.size.x - 8, 12), Color("1a100a"))
			for i in int(R.size.x / 14.0):
				ci.draw_rect(Rect2(R.position.x + 8 + i * 14, by - 24 + (i * 7) % 9, 6, 12), Color("2a1a12"))
			ci.draw_rect(Rect2(R.position.x + 10, by - 20, 5, 4), Color("ff7a30", 0.5 + 0.4 * sin(t * 5.0)))
		"bus_shelter":
			ci.draw_rect(Rect2(R.position.x + 2, by - 62, R.size.x - 4, 8), Color("3a3a40"))
			ci.draw_rect(Rect2(R.position.x + 4, by - 54, R.size.x - 8, 44), Color("8ac0d0", 0.28))
			for p in [R.position.x + 4, R.end.x - 8]:
				ci.draw_rect(Rect2(p, by - 54, 4, 46), Color("3a3a40"))
			ci.draw_rect(Rect2(R.position.x + 14, by - 50, 26, 34), Color("e8e0c8"))
			ci.draw_rect(Rect2(R.position.x + 18, by - 46, 18, 4), Color("2a6a8a"))
			ci.draw_line(Vector2(R.position.x + 20, by - 34), Vector2(R.position.x + 34, by - 24), Color("c0392b"), 2)
			ci.draw_rect(Rect2(R.position.x + 6, by - 24, R.size.x - 12, 5), Color("a8774a"))
		"rod_rack":
			ci.draw_rect(Rect2(R.position.x + 2, by - 14, R.size.x - 4, 12), Color("5a3a1c"))
			var n4 := maxi(int(R.size.x / 12.0), 2)
			for i in n4:
				var rx := R.position.x + 8 + i * (R.size.x - 16) / maxf(n4 - 1, 1)
				ci.draw_line(Vector2(rx, by - 12), Vector2(rx + 10, by - 62), Color(["6a4a2a", "2a6a4a", "8a2a2a"][i % 3]), 2)
				ci.draw_circle(Vector2(rx + 10, by - 62), 2.5, Color("c8ccd2"))
		"trophy_case":
			ci.draw_rect(Rect2(R.position.x + 2, by - 56, R.size.x - 4, 52), Color("4a3018"))
			ci.draw_rect(Rect2(R.position.x + 6, by - 52, R.size.x - 12, 40), Color("1a1410"))
			ci.draw_rect(Rect2(R.position.x + 6, by - 52, R.size.x - 12, 40), Color("8ac0d0", 0.12))
			var n5 := maxi(int(R.size.x / 22.0), 1)
			for i in n5:
				var tx := R.position.x + 10 + i * (R.size.x - 20) / n5
				ci.draw_rect(Rect2(tx + 2, by - 30, 12, 4), Color("e9c46a"))
				ci.draw_rect(Rect2(tx + 6, by - 38, 4, 8), Color("e9c46a"))
				ci.draw_rect(Rect2(tx, by - 48, 16, 10), Color("e9c46a"))
				ci.draw_rect(Rect2(tx, by - 48, 5, 10), Color("fff0a0"))
	return true
