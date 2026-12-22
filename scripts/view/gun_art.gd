class_name GunArt
extends RefCounted
## Side-view pixel guns drawn from rects (one unit = `s` px), pointing right. Used for icons, shop shelves
## and in-hand sprites. Part colours: m metal, l light steel, b black, w wood, p polymer, g brass, o orange (flare tip).
## Add a gun: one SPECS entry of [x, y, w, h, colour-key] rects in a ~26x10 unit box (y down, grip below).

const COL := {"m": "4a4a54", "l": "9a9aa6", "b": "1c1c22", "w": "8a5a2a", "p": "2e2e36", "g": "c9a45a", "o": "e76f51", "r": "c4473a", "t": "5a3a1a"}
const SPECS := {
	"pistol": [[8, 2, 12, 3, "m"], [8, 2, 12, 1, "l"], [8, 5, 5, 1, "m"], [9, 5, 3, 5, "p"], [12, 5, 2, 1, "b"]],
	"revolver": [[10, 2, 11, 2, "l"], [7, 2, 5, 4, "m"], [8, 3, 3, 2, "g"], [6, 4, 3, 4, "w"], [7, 6, 2, 2, "w"]],
	"deagle": [[6, 1, 17, 4, "l"], [6, 1, 17, 1, "m"], [6, 5, 7, 1, "m"], [8, 5, 4, 6, "p"], [12, 5, 2, 1, "b"]],
	"machine_pistol": [[8, 2, 12, 3, "m"], [8, 2, 12, 1, "l"], [9, 5, 4, 3, "p"], [13, 5, 3, 7, "b"], [5, 2, 3, 2, "b"]],
	"smg": [[10, 2, 12, 3, "m"], [3, 2, 7, 4, "p"], [2, 2, 2, 5, "b"], [11, 5, 3, 7, "b"], [8, 5, 3, 4, "p"], [10, 1, 10, 1, "l"]],
	"tommy": [[10, 2, 13, 3, "m"], [2, 2, 8, 4, "w"], [11, 5, 8, 6, "g"], [14, 5, 3, 3, "w"], [20, 1, 3, 1, "l"], [10, 1, 6, 1, "l"]],
	"pump_shotgun": [[8, 2, 18, 2, "m"], [8, 4, 12, 2, "w"], [1, 2, 8, 3, "w"], [3, 5, 3, 3, "w"], [9, 4, 6, 1, "m"], [9, 4, 4, 2, "m"]],
	"sawed_off": [[12, 2, 10, 2, "m"], [12, 4, 10, 1, "l"], [8, 2, 5, 3, "m"], [6, 4, 3, 5, "w"], [7, 3, 2, 2, "w"]],
	"combat_shotgun": [[8, 2, 18, 2, "m"], [8, 4, 14, 2, "p"], [0, 2, 8, 3, "p"], [11, 6, 3, 4, "p"], [3, 5, 3, 3, "p"]],
	"ak": [[11, 2, 14, 2, "m"], [10, 4, 9, 2, "w"], [2, 2, 9, 4, "w"], [12, 4, 4, 8, "b"], [9, 6, 3, 4, "w"], [19, 1, 2, 1, "l"], [11, 1, 8, 1, "l"]],
	"assault_rifle": [[11, 2, 15, 2, "p"], [4, 2, 8, 4, "p"], [1, 2, 4, 5, "b"], [12, 4, 8, 2, "p"], [13, 6, 3, 5, "b"], [10, 6, 2, 4, "p"], [12, 0, 6, 2, "l"]],
	"marksman_rifle": [[11, 3, 15, 2, "m"], [3, 3, 8, 4, "w"], [10, 5, 6, 2, "w"], [13, 7, 2, 3, "b"], [12, 0, 7, 2, "b"], [12, 2, 7, 1, "l"]],
	"bolt_sniper": [[10, 3, 18, 2, "m"], [1, 3, 10, 4, "w"], [11, 5, 6, 2, "w"], [11, 0, 10, 2, "b"], [10, 2, 12, 1, "l"], [23, 5, 1, 3, "l"], [24, 5, 1, 3, "l"], [9, 2, 3, 1, "l"]],
	"semi_sniper": [[11, 3, 17, 2, "p"], [2, 3, 9, 4, "p"], [13, 5, 3, 5, "b"], [11, 0, 11, 2, "b"], [11, 2, 11, 1, "l"], [27, 3, 2, 2, "l"]],
	"lmg": [[10, 2, 15, 3, "m"], [2, 2, 8, 4, "p"], [11, 5, 8, 4, "p"], [13, 8, 7, 4, "g"], [22, 5, 1, 4, "l"], [25, 5, 1, 4, "l"]],
	"flare_gun": [[9, 2, 9, 3, "o"], [6, 4, 3, 4, "p"], [8, 2, 2, 3, "r"]],
}
const ALIAS := {"colt": "pistol", "glock": "pistol", "magnum": "deagle", "uzi": "machine_pistol", "mp5": "smg", "thompson": "tommy",
	"shotgun": "pump_shotgun", "doublebarrel": "sawed_off", "m4": "assault_rifle", "rifle": "assault_rifle", "ak47": "ak",
	"sniper": "bolt_sniper", "dmr": "marksman_rifle", "machinegun": "lmg"}


static func ids() -> Array:
	return SPECS.keys()


## Draw gun `id` with its top-left corner at p. mirror = pointing left.
static func draw(ci: CanvasItem, id: String, p: Vector2, s := 3.0, mirror := false, shadow := true) -> void:
	var spec: Array = SPECS.get(ALIAS.get(id, id), SPECS.pistol)
	var maxx := 0.0
	for r in spec:
		maxx = maxf(maxx, float(r[0]) + float(r[2]))
	for pass_i in (2 if shadow else 1):
		for r in spec:
			var x := float(r[0])
			var w := float(r[2])
			if mirror:
				x = maxx - x - w
			var rect := Rect2(p + Vector2(x, float(r[1])) * s, Vector2(w, float(r[3])) * s)
			if pass_i == 0 and shadow:
				ci.draw_rect(Rect2(rect.position + Vector2(s, s), rect.size), Color(0, 0, 0, 0.3))
			else:
				ci.draw_rect(rect, Color(COL[r[4]]))


## Gun on a tile for inventory/shop icons: dark slot, gun centred, name below.
static func icon(ci: CanvasItem, id: String, box: Rect2, s := 3.0) -> void:
	ci.draw_rect(box, Color("2a1f17"))
	ci.draw_rect(box.grow(-2), Color("3b2d22"), false, 2.0)
	var spec: Array = SPECS.get(ALIAS.get(id, id), SPECS.pistol)
	var mx := 0.0
	var my := 0.0
	for r in spec:
		mx = maxf(mx, float(r[0]) + float(r[2]))
		my = maxf(my, float(r[1]) + float(r[3]))
	var sc := minf(s, minf((box.size.x - 8) / mx, (box.size.y - 8) / my))
	draw(ci, id, box.position + (box.size - Vector2(mx, my) * sc) / 2.0, sc)
