class_name RoomProps
extends RefCounted
## Room-specific furniture art for the Santo Perro rooms (lockers, meat racks, sacks, flames...).
## InteriorStyle.prop calls draw() first; return false for kinds not handled here.
const TS := 48.0
const KINDS := {
	"locker": ["4a6a8a", 30], "meat_rack": ["b8b8c0", 30], "chopblock": ["a8774a", 12], "sacks": ["d8c8a0", 14],
	"flames": ["ff7a30", 10], "charred": ["2a1a12", 10], "bus_shelter": ["8ac0d0", 30], "rod_rack": ["8a5a30", 26], "trophy_case": ["6a4a2a", 26],
	"fridge": ["d8dcd8", 30], "tool_wall": ["5a5e66", 26], "teller_cage": ["b8a878", 30], "deposit_wall": ["8a8e94", 30], "pot_rack": ["8a5a30", 24],
	"toy_box": ["c0392b", 12], "laundry_rack": ["b8b8c0", 26], "vending": ["2a6aa0", 30], "hoop": ["c8ccd2", 30], "ac_unit": ["a8acb2", 20], "water_tower": ["6a4a2a", 40],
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
		"fridge":
			ci.draw_rect(Rect2(R.position.x + 6, by - 62, R.size.x - 12, 56), Color("d8dcd8"))
			ci.draw_rect(Rect2(R.position.x + 6, by - 62, R.size.x - 12, 5), Color("f0f4f0"))
			ci.draw_rect(Rect2(R.position.x + 6, by - 36, R.size.x - 12, 2), Color("8a8e8a"))
			ci.draw_rect(Rect2(R.end.x - 16, by - 54, 3, 14), Color("6a6e6a"))
			ci.draw_rect(Rect2(R.end.x - 16, by - 30, 3, 14), Color("6a6e6a"))
			ci.draw_rect(Rect2(R.position.x + 14, by - 54, 12, 14), Color("e9c46a")) # kid drawing magnet
		"pot_rack":
			ci.draw_rect(Rect2(R.position.x + 2, by - 56, R.size.x - 4, 4), Color("5a3a1c"))
			var n6 := maxi(int(R.size.x / 26.0), 2)
			for i in n6:
				var px := R.position.x + 12 + i * (R.size.x - 24) / maxf(n6 - 1, 1)
				ci.draw_line(Vector2(px, by - 52), Vector2(px, by - 44), Color("8a8e94"), 2)
				ci.draw_circle(Vector2(px, by - 34), 10 if i % 2 == 0 else 7, Color("6a6e72"))
				ci.draw_circle(Vector2(px - 2, by - 36), 4, Color("a8acb2"))
		"tool_wall":
			ci.draw_rect(Rect2(R.position.x + 2, by - 58, R.size.x - 4, 54), Color("3a3e44"))
			var n7 := maxi(int(R.size.x / 16.0), 2)
			for i in n7:
				var tx := R.position.x + 8 + i * (R.size.x - 16) / maxf(n7 - 1, 1)
				var col: Color = [Color("c0392b"), Color("c8ccd2"), Color("e9c46a")][i % 3]
				ci.draw_rect(Rect2(tx - 2, by - 52, 4, 14 + (i * 5) % 14), col)
				ci.draw_circle(Vector2(tx, by - 52), 4, col.darkened(0.2))
			ci.draw_rect(Rect2(R.position.x + 6, by - 20, R.size.x - 12, 14), Color("c0392b"))
			ci.draw_rect(Rect2(R.position.x + 6, by - 20, R.size.x - 12, 3), Color("e0584a"))
		"teller_cage":
			ci.draw_rect(Rect2(R.position.x + 2, by - 24, R.size.x - 4, 18), Color("6a4a2a"))
			ci.draw_rect(Rect2(R.position.x + 2, by - 26, R.size.x - 4, 4), Color("c8a860"))
			var n8 := maxi(int(R.size.x / 36.0), 1)
			for i in n8 + 1:
				var bx := R.position.x + 4 + i * (R.size.x - 8) / n8
				ci.draw_rect(Rect2(bx - 1, by - 62, 3, 36), Color("d8b860"))
			ci.draw_rect(Rect2(R.position.x + 2, by - 62, R.size.x - 4, 4), Color("d8b860"))
			for i in n8:
				var wx := R.position.x + 10 + i * (R.size.x - 8) / n8
				ci.draw_rect(Rect2(wx, by - 22, 12, 8), Color("f4ead5")) # ledger
		"deposit_wall":
			ci.draw_rect(Rect2(R.position.x + 2, by - 60, R.size.x - 4, 56), Color("5a5e66"))
			var cw := 12.0
			for y in 5:
				for x in int((R.size.x - 8) / (cw + 2)):
					var bx2 := R.position.x + 5 + x * (cw + 2)
					ci.draw_rect(Rect2(bx2, by - 56 + y * 10, cw, 8), Color("a8acb2"))
					ci.draw_rect(Rect2(bx2 + 4, by - 53 + y * 10, 3, 3), Color("2a2a2e"))
		"toy_box":
			ci.draw_rect(Rect2(R.position.x + 6, by - 24, R.size.x - 12, 18), Color("c0392b"))
			ci.draw_rect(Rect2(R.position.x + 6, by - 26, R.size.x - 12, 4), Color("e0584a"))
			ci.draw_rect(Rect2(R.position.x + 12, by - 34, 10, 10), Color("e9c46a")) # blocks
			ci.draw_rect(Rect2(R.position.x + 24, by - 30, 10, 10), Color("2a9d8f"))
			ci.draw_circle(Vector2(R.end.x - 16, by - 30), 6, Color("2a6aa0"))
		"laundry_rack":
			for i in 3:
				var lx := R.position.x + 8 + i * (R.size.x - 16) / 2.0
				ci.draw_line(Vector2(lx, by - 54), Vector2(lx, by - 6), Color("8a8e94"), 2)
			ci.draw_line(Vector2(R.position.x + 8, by - 50), Vector2(R.end.x - 8, by - 50), Color("8a8e94"), 2)
			for i in 4:
				var cx := R.position.x + 14 + i * (R.size.x - 28) / 3.0
				ci.draw_rect(Rect2(cx - 7 + sin(t * 1.5 + i) * 1.5, by - 50, 14, 22), [Color("f4ead5"), Color("e8a0b0"), Color("2a6aa0"), Color("e9c46a")][i])
		"vending":
			ci.draw_rect(Rect2(R.position.x + 8, by - 64, R.size.x - 16, 58), Color("2a6aa0"))
			ci.draw_rect(Rect2(R.position.x + 12, by - 58, R.size.x - 36, 34), Color("101820"))
			for y in 3:
				for x in 3:
					ci.draw_rect(Rect2(R.position.x + 15 + x * 8, by - 55 + y * 10, 6, 7), [Color("e0584a"), Color("e9c46a"), Color("2a9d8f")][(x + y) % 3])
			ci.draw_rect(Rect2(R.end.x - 22, by - 56, 8, 24), Color("f4ead5", 0.8))
			ci.draw_rect(Rect2(R.position.x + 14, by - 18, R.size.x - 28, 8), Color("0a0a0a"))
		"hoop":
			ci.draw_rect(Rect2(R.position.x + R.size.x * 0.5 - 3, by - 14, 6, 10), Color("3a3e44"))
			ci.draw_rect(Rect2(R.position.x + 10, by - 62, R.size.x - 20, 36), Color("f4f4f0"))
			ci.draw_rect(Rect2(R.position.x + 10, by - 62, R.size.x - 20, 36), Color("3a3e44"), false, 2)
			ci.draw_rect(Rect2(R.position.x + R.size.x * 0.5 - 10, by - 44, 20, 14), Color("c0392b"), false, 2)
			ci.draw_arc(Vector2(R.position.x + R.size.x * 0.5, by - 24), 10, 0, PI, 10, Color("e76f51"), 2)
		"ac_unit":
			ci.draw_rect(Rect2(R.position.x + 4, by - 32, R.size.x - 8, 26), Color("a8acb2"))
			ci.draw_rect(Rect2(R.position.x + 4, by - 32, R.size.x - 8, 4), Color("d8dce2"))
			ci.draw_circle(Vector2(R.position.x + R.size.x * 0.5, by - 19), 9, Color("3a3e44"))
			for i in 3:
				ci.draw_line(Vector2(R.position.x + R.size.x * 0.5, by - 19), Vector2(R.position.x + R.size.x * 0.5 + cos(t * 6 + i * 2.1) * 8, by - 19 + sin(t * 6 + i * 2.1) * 8), Color("c8ccd2"), 2)
		"water_tower":
			for i in 4:
				ci.draw_line(Vector2(R.position.x + 8 + i * (R.size.x - 16) / 3.0, by - 30), Vector2(R.position.x + 6 + i * (R.size.x - 12) / 3.0, by - 4), Color("3a2a1c"), 3)
			ci.draw_rect(Rect2(R.position.x + 4, by - 84, R.size.x - 8, 56), Color("6a4a2a"))
			ci.draw_rect(Rect2(R.position.x + 4, by - 84, 10, 56), Color("8a6a3a"))
			for y in [by - 70, by - 52, by - 36]:
				ci.draw_rect(Rect2(R.position.x + 4, y, R.size.x - 8, 3), Color("2a2a2e"))
			ci.draw_rect(Rect2(R.position.x + 2, by - 96, R.size.x - 4, 14), Color("4a3018"))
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
