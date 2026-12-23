class_name CutStage
extends RefCounted
## Painted-in-code backdrops and lighting for staged cutscenes (Cutscene shots with "place").
## place ids match story_scenes.json: lucia (kitchen), pizzeria, church, diner, club, karaoke, bathhouse, warehouse (Pier 9), street, harbor.
## Everything is drawn into a Rect2 `vp` (the screen). The wall ends at hz(vp); actors stand on the floor below it.
## `tod`: "day" | "dusk" | "night" | "" (auto from the game clock). Retro 70s palette, flat shapes, no outlines.

const PLACES := ["lucia", "pizzeria", "church", "diner", "club", "karaoke", "bathhouse", "warehouse", "street", "harbor", "edie_kitchen", "lisa_couch", "pudge_garage", "rec_steps", "bait_shop", "rooftop", "casa", "cistern", "vault", "barber", "laundromat", "terrace_street", "county_gate", "locker_room", "butcher_shop", "burning_walkup", "sugar_mill", "fifty_yard", "bus_stop", "walkup_fire", "edie_shell", "funeral_home", "palazzo", "stadium_field", "garage_roof", "carwash", "hospital", "glades", "roadhouse", "nightclub"]
const AMBIENT := {"lucia": "popup", "pizzeria": "shop_bell", "church": "", "diner": "shop_bell", "warehouse": "crate_stack", "street": "", "harbor": ""}


static func hz(vp: Vector2) -> float:
	return vp.y * 0.55


static func tod_now(tod: String) -> String:
	if tod != "":
		return tod
	var h := Game.hour()
	return "night" if Clock.is_dark(h) else ("dusk" if h >= 17 or h < 7 else "day")


static func _r(ci: CanvasItem, x: float, y: float, w: float, h: float, c: Color) -> void:
	ci.draw_rect(Rect2(x, y, w, h), c)


static func backdrop(ci: CanvasItem, place: String, vp: Vector2, t: float, tod: String) -> void:
	if place == "nightclub":
		place = "club"
	tod = tod_now(tod)
	var h := hz(vp)
	var u := vp.y / 720.0 # layout unit: everything scales with the screen height
	match place:
		"street", "harbor", "terrace_street", "rec_steps", "county_gate", "fifty_yard", "bus_stop":
			_outdoor(ci, vp, h, u, t, tod, place == "harbor")
			_street_extras(ci, place, vp, h, u, t)
		"rooftop":
			_rooftop(ci, vp, h, u, t, tod)
		"walkup_fire", "edie_shell":
			_walkup(ci, vp, h, u, t, tod, place == "walkup_fire")
		"stadium_field":
			_field(ci, vp, h, u, t)
		"garage_roof":
			_garage_roof(ci, vp, h, u, t)
		"glades":
			_glades(ci, vp, h, u, t)
		"roadhouse":
			_roadhouse(ci, vp, h, u, t)
		_:
			_indoor(ci, place, vp, h, u, t, tod)
	# time-of-day grade over the whole picture
	match tod:
		"night": _r(ci, 0, 0, vp.x, vp.y, Color(0.02, 0.03, 0.12, 0.34))
		"dusk": _r(ci, 0, 0, vp.x, vp.y, Color(0.85, 0.35, 0.1, 0.13))


static func vignette(ci: CanvasItem, vp: Vector2) -> void:
	for i in 6:
		var a := 0.07 * (6 - i)
		var w := 40.0 * i + 10.0
		_r(ci, 0, 0, w, vp.y, Color(0, 0, 0, a * 0.5))
		_r(ci, vp.x - w, 0, w, vp.y, Color(0, 0, 0, a * 0.5))


# ---------- indoor rooms ----------
static func _indoor(ci: CanvasItem, place: String, vp: Vector2, h: float, u: float, t: float, tod: String) -> void:
	var night := tod == "night"
	var wall := Color("c9a46a")
	var floor_a := Color("7a4a32")
	var floor_b := Color("6a3e2a")
	match place:
		"lucia": wall = Color("d8b878"); floor_a = Color("c9b79a"); floor_b = Color("8a3a2a")
		"pizzeria": wall = Color("9a3a2a"); floor_a = Color("e8dcc0"); floor_b = Color("3a3a3a")
		"church": wall = Color("cfc3a8"); floor_a = Color("8a6a4a"); floor_b = Color("7a5a3c")
		"diner": wall = Color("5a9a8a"); floor_a = Color("e8e0d0"); floor_b = Color("2a2a2a")
		"club": wall = Color("5a2a4a"); floor_a = Color("3a2040"); floor_b = Color("2a1030")
		"karaoke": wall = Color("2a3a5a"); floor_a = Color("3a2a4a"); floor_b = Color("2a1a3a")
		"bathhouse": wall = Color("7ab0a8"); floor_a = Color("a8c8c0"); floor_b = Color("88a8a0")
		"warehouse": wall = Color("6a5a4a"); floor_a = Color("4a4036"); floor_b = Color("3e362e")
		"edie_kitchen": wall = Color("b0885a"); floor_a = Color("c8b48a"); floor_b = Color("a89468")
		"lisa_couch": wall = Color("6a8a8a"); floor_a = Color("9a7a5a"); floor_b = Color("8a6a4a")
		"pudge_garage": wall = Color("6a5a4a"); floor_a = Color("7a746a"); floor_b = Color("6a645a")
		"bait_shop": wall = Color("5a7a7a"); floor_a = Color("7a6a50"); floor_b = Color("6a5a42")
		"casa": wall = Color("a8482a"); floor_a = Color("b88a58"); floor_b = Color("9a7444")
		"cistern": wall = Color("4a5a6a"); floor_a = Color("b8b0a0"); floor_b = Color("8a8478")
		"barber": wall = Color("8a3a2a"); floor_a = Color("e8dcc0"); floor_b = Color("2a2a2e")
		"laundromat": wall = Color("8ab0c0"); floor_a = Color("d8d8d0"); floor_b = Color("b0b0a8")
		"locker_room": wall = Color("3a5a7a"); floor_a = Color("8a8a84"); floor_b = Color("7a7a74")
		"butcher_shop": wall = Color("8a2a2a"); floor_a = Color("d8d4c8"); floor_b = Color("b8b4a8")
		"burning_walkup": wall = Color("4a2a1a"); floor_a = Color("5a4a3a"); floor_b = Color("4a3a2a")
		"sugar_mill": wall = Color("5a4a3a"); floor_a = Color("6a5e4a"); floor_b = Color("5a4e3a")
		"funeral_home": wall = Color("6a5a6a"); floor_a = Color("5a3a3a"); floor_b = Color("4a2e2e")
		"palazzo": wall = Color("e8e4d8"); floor_a = Color("f0ece0"); floor_b = Color("b8b4a8")
		"carwash": wall = Color("5a8a9a"); floor_a = Color("8a8a84"); floor_b = Color("7a7a74")
		"hospital": wall = Color("c8dcd8"); floor_a = Color("d8e0dc"); floor_b = Color("b8c4c0")
		"vault": wall = Color("4a4e54"); floor_a = Color("5a5e62"); floor_b = Color("505458")
	_r(ci, 0, 0, vp.x, h, wall)
	_r(ci, 0, h - 14 * u, vp.x, 14 * u, wall.darkened(0.25)) # skirting
	# floor: checker or planks in perspective-ish bands
	var tile := 70.0 * u
	var rows := int((vp.y - h) / (tile * 0.5)) + 1
	for r in rows:
		var y := h + r * tile * 0.5
		var bh := tile * 0.5 * (1.0 + r * 0.08)
		for c in int(vp.x / tile) + 2:
			var chk := (c + r) % 2 == 0
			var col := floor_a if chk else floor_b
			if place in ["warehouse", "church", "club", "karaoke", "sugar_mill", "burning_walkup", "pudge_garage", "vault", "bait_shop", "lisa_couch"]:
				col = floor_a.lerp(floor_b, 0.5 * float((c * 7 + r * 3) % 3 == 0))
			_r(ci, c * tile - (r % 2) * tile * 0.3, y, tile + 1, minf(bh, vp.y - y) + 1, col)
	match place:
		"lucia": _kitchen(ci, vp, h, u, t, night)
		"pizzeria": _pizzeria(ci, vp, h, u, t)
		"church": _church(ci, vp, h, u, t)
		"diner": _diner(ci, vp, h, u, t, night)
		"club", "karaoke": _club(ci, vp, h, u, t, place == "karaoke")
		"bathhouse": _bath(ci, vp, h, u, t)
		"warehouse": _warehouse(ci, vp, h, u, t, night)
		"edie_kitchen": _edie_kitchen(ci, vp, h, u, t, night)
		"lisa_couch": _lisa_couch(ci, vp, h, u, t, night)
		"pudge_garage": _garage(ci, vp, h, u, t, night)
		"barber": _barber(ci, vp, h, u, t)
		"laundromat": _laundromat(ci, vp, h, u, t)
		"bait_shop": _bait(ci, vp, h, u, t, night)
		"casa": _casa(ci, vp, h, u, t)
		"cistern": _cistern(ci, vp, h, u, t)
		"vault": _vault(ci, vp, h, u, t)
		"funeral_home": _funeral(ci, vp, h, u, t)
		"palazzo": _palazzo(ci, vp, h, u, t)
		"carwash": _carwash(ci, vp, h, u, t)
		"hospital": _hospital(ci, vp, h, u, t)
		"locker_room": _locker(ci, vp, h, u, t)
		"butcher_shop": _butcher(ci, vp, h, u, t)
		"burning_walkup": _burning(ci, vp, h, u, t)
		"sugar_mill": _mill(ci, vp, h, u, t)
	# soft light pooling from the top
	_r(ci, 0, 0, vp.x, h * 0.25, Color(0, 0, 0, 0.12))


static func _window(ci: CanvasItem, x: float, y: float, w: float, hh: float, night: bool, u: float) -> void:
	_r(ci, x - 6 * u, y - 6 * u, w + 12 * u, hh + 12 * u, Color("3a2417"))
	_r(ci, x, y, w, hh, Color("14203a") if night else Color("f0c88a"))
	if night:
		for i in 6:
			_r(ci, x + 8 * u + i * 14 * u, y + hh * (0.45 + 0.1 * (i % 3)), 5 * u, 7 * u, Color("e9c46a"))
	_r(ci, x + w / 2 - 2 * u, y, 4 * u, hh, Color("3a2417"))
	_r(ci, x, y + hh / 2 - 2 * u, w, 4 * u, Color("3a2417"))


static func _kitchen(ci: CanvasItem, vp: Vector2, h: float, u: float, t: float, night: bool) -> void:
	_window(ci, vp.x * 0.07, h * 0.18, 150 * u, 130 * u, night, u)
	# tile splash back, stove, hanging pots
	for i in int(vp.x / (40 * u)):
		_r(ci, i * 40 * u, h * 0.52, 38 * u, 38 * u, Color("f0e6cc"))
		_r(ci, i * 40 * u, h * 0.52 + 38 * u, 38 * u, 2 * u, Color("c9b79a"))
	var sx := vp.x * 0.36
	_r(ci, sx, h - 150 * u, 230 * u, 150 * u, Color("2a2a2e"))
	_r(ci, sx, h - 156 * u, 230 * u, 12 * u, Color("5a5a60"))
	for k in 2: # pots with steam
		var px := sx + 40 * u + k * 100 * u
		_r(ci, px, h - 196 * u, 70 * u, 40 * u, Color("8a8a92"))
		for s in 3:
			var ph := fmod(t * 0.6 + s * 0.33 + k * 0.2, 1.0)
			ci.draw_circle(Vector2(px + 20 * u + s * 14 * u + sin(t * 2 + s) * 4 * u, h - 200 * u - ph * 90 * u), (6 + ph * 8) * u, Color(1, 1, 1, 0.35 * (1.0 - ph)))
	for i in 5:
		var px := vp.x * 0.62 + i * 44 * u
		_r(ci, px + 18 * u, 0, 3 * u, h * 0.2, Color("3a2417"))
		ci.draw_circle(Vector2(px + 19 * u, h * 0.2 + 12 * u), (14 + (i % 2) * 6) * u, Color("b87333").darkened(0.1 * (i % 3)))
	# saint's shelf with a candle and a framed photo
	_r(ci, vp.x * 0.84, h * 0.3, 110 * u, 8 * u, Color("5a3a22"))
	_r(ci, vp.x * 0.84 + 10 * u, h * 0.3 - 40 * u, 30 * u, 40 * u, Color("e9c46a"))
	_r(ci, vp.x * 0.84 + 70 * u, h * 0.3 - 18 * u, 8 * u, 18 * u, Color("f2e8d0"))
	ci.draw_circle(Vector2(vp.x * 0.84 + 74 * u, h * 0.3 - 24 * u), (5 + sin(t * 9) * 1.2) * u, Color("ffb347"))
	# prep table in front with a sack of flour and a crate of cans
	_r(ci, vp.x * 0.1, h + 30 * u, vp.x * 0.8, 14 * u, Color("5a3a22"))


static func _pizzeria(ci: CanvasItem, vp: Vector2, h: float, u: float, t: float) -> void:
	for i in 8: # awning stripes on the wall
		_r(ci, vp.x * 0.1 + i * 60 * u, h * 0.08, 30 * u, 50 * u, Color("f2e8d0") if i % 2 == 0 else Color("c0392b"))
	_r(ci, vp.x * 0.08, h * 0.3, vp.x * 0.5, 14 * u, Color("2a1a10")) # counter
	_r(ci, vp.x * 0.08, h * 0.3 + 14 * u, vp.x * 0.5, 160 * u, Color("5a3a22"))
	_r(ci, vp.x * 0.66, h * 0.2, 200 * u, 190 * u, Color("5a4034")) # brick oven
	_r(ci, vp.x * 0.66 + 40 * u, h * 0.2 + 70 * u, 120 * u, 80 * u, Color("1a0f0a"))
	ci.draw_circle(Vector2(vp.x * 0.66 + 100 * u, h * 0.2 + 130 * u), (24 + sin(t * 11) * 3) * u, Color("ff8c1a", 0.8))
	_r(ci, vp.x * 0.45, h * 0.1, 90 * u, 40 * u, Color("2a1a10"))
	_r(ci, vp.x * 0.45 + 8 * u, h * 0.1 + 8 * u, 74 * u, 24 * u, Color("ff5a3a") if int(t * 1.5) % 4 != 3 else Color("7a2a1a"))


static func _church(ci: CanvasItem, vp: Vector2, h: float, u: float, t: float) -> void:
	for i in 3: # tall stained windows
		var x := vp.x * (0.12 + i * 0.3)
		_r(ci, x, h * 0.06, 90 * u, h * 0.6, Color("2a1a30"))
		for j in 6:
			var c: Color = [Color("c0392b"), Color("e9c46a"), Color("2a6aa0"), Color("3a8a5a")][(i + j) % 4]
			_r(ci, x + 6 * u + (j % 2) * 40 * u, h * 0.08 + (j / 2) * 70 * u, 38 * u, 62 * u, c.darkened(0.15))
	_r(ci, vp.x * 0.42, h * 0.5, 160 * u, 16 * u, Color("e8e0d0")) # altar
	_r(ci, vp.x * 0.42 + 10 * u, h * 0.5 + 16 * u, 140 * u, 90 * u, Color("a89878"))
	_r(ci, vp.x * 0.5 - 4 * u, h * 0.18, 8 * u, 90 * u, Color("e9c46a")) # cross
	_r(ci, vp.x * 0.5 - 28 * u, h * 0.28, 56 * u, 8 * u, Color("e9c46a"))
	for i in 7: # votive candles
		var x := vp.x * 0.08 + i * 18 * u
		_r(ci, x, h - 40 * u, 8 * u, 24 * u, Color("f2e8d0"))
		ci.draw_circle(Vector2(x + 4 * u, h - 46 * u), (4 + sin(t * 8 + i) * 1.0) * u, Color("ffb347"))
	for i in 3: # pews
		_r(ci, vp.x * 0.02, h + 70 * u + i * 90 * u, vp.x * 0.22, 20 * u, Color("4a2a18"))
		_r(ci, vp.x * 0.76, h + 70 * u + i * 90 * u, vp.x * 0.22, 20 * u, Color("4a2a18"))


static func _diner(ci: CanvasItem, vp: Vector2, h: float, u: float, t: float, night: bool) -> void:
	_window(ci, vp.x * 0.08, h * 0.14, 280 * u, 150 * u, night, u)
	_r(ci, vp.x * 0.1, h * 0.14 + 20 * u, 90 * u, 30 * u, Color("c0392b")) # neon DINER
	_r(ci, vp.x * 0.5, h * 0.4, vp.x * 0.45, 12 * u, Color("c9c9d0")) # counter and stools
	_r(ci, vp.x * 0.5, h * 0.4 + 12 * u, vp.x * 0.45, 120 * u, Color("c0392b"))
	for i in 5:
		_r(ci, vp.x * 0.53 + i * 70 * u, h * 0.4 + 130 * u, 36 * u, 12 * u, Color("c0392b"))
		_r(ci, vp.x * 0.53 + 16 * u + i * 70 * u, h * 0.4 + 140 * u, 4 * u, 36 * u, Color("8a8a92"))
	_r(ci, vp.x * 0.84, h * 0.1, 70 * u, 70 * u, Color("f2e8d0")) # wall clock
	ci.draw_circle(Vector2(vp.x * 0.84 + 35 * u, h * 0.1 + 35 * u), 30 * u, Color("f2e8d0"))
	ci.draw_line(Vector2(vp.x * 0.84 + 35 * u, h * 0.1 + 35 * u), Vector2(vp.x * 0.84 + 35 * u + cos(t * 0.2) * 22 * u, h * 0.1 + 35 * u + sin(t * 0.2) * 22 * u), Color("14100d"), 3 * u)


static func _club(ci: CanvasItem, vp: Vector2, h: float, u: float, t: float, karaoke: bool) -> void:
	_r(ci, vp.x * 0.3, h * 0.3, vp.x * 0.4, h * 0.35, Color("14100d")) # stage / screen
	if not karaoke: # a real stage: velvet curtains, a drum kit, a mic stand and a marquee
		_r(ci, vp.x * 0.3, h * 0.3, vp.x * 0.05, h * 0.35, Color("7a1a2a"))
		_r(ci, vp.x * 0.65, h * 0.3, vp.x * 0.05, h * 0.35, Color("7a1a2a"))
		_r(ci, vp.x * 0.3, h * 0.3, vp.x * 0.4, 8 * u, Color("a82a3a"))
		_r(ci, vp.x * 0.3, h * 0.65 - 6 * u, vp.x * 0.4, 6 * u, Color("5a3a22"))
		ci.draw_circle(Vector2(vp.x * 0.5, h * 0.55), 22 * u, Color("c8a838"))
		ci.draw_circle(Vector2(vp.x * 0.5, h * 0.55), 14 * u, Color("e9c46a"))
		ci.draw_circle(Vector2(vp.x * 0.42, h * 0.5), 10 * u, Color("c8a838"))
		ci.draw_circle(Vector2(vp.x * 0.58, h * 0.5), 10 * u, Color("c8a838"))
		_r(ci, vp.x * 0.62 - 1.5 * u, h * 0.4, 3 * u, h * 0.24, Color("8a8a92"))
		ci.draw_circle(Vector2(vp.x * 0.62, h * 0.4), 5 * u, Color("2a2a30"))
		var lit := Color("ffd070") if int(t * 2) % 2 == 0 else Color("e9a040")
		_r(ci, vp.x * 0.36, h * 0.22, vp.x * 0.28, h * 0.07, Color("1c1410"))
		ci.draw_string(ThemeDB.fallback_font, Vector2(vp.x * 0.375, h * 0.275), "LIVE TONIGHT", HORIZONTAL_ALIGNMENT_LEFT, -1, int(h * 0.05), lit)
	if karaoke:
		_r(ci, vp.x * 0.32, h * 0.33, vp.x * 0.36, h * 0.28, Color("1a2a6a"))
		for i in 3:
			_r(ci, vp.x * 0.34, h * 0.37 + i * 30 * u, (120 + 60 * ((int(t * 2) + i) % 3)) * u, 10 * u, Color("f2e8d0"))
	for i in 5: # light beams swinging
		var a := sin(t * 1.4 + i * 1.3)
		var col: Color = [Color("ff70c0"), Color("70c8ff"), Color("ffd070")][i % 3]
		ci.draw_colored_polygon(PackedVector2Array([Vector2(vp.x * (0.15 + i * 0.17), 0), Vector2(vp.x * (0.15 + i * 0.17) - 50 * u + a * 80 * u, h), Vector2(vp.x * (0.15 + i * 0.17) + 50 * u + a * 80 * u, h)]), Color(col, 0.13))
	_r(ci, vp.x * 0.04, h * 0.45, vp.x * 0.2, 14 * u, Color("5a3a22")) # bar top
	_r(ci, vp.x * 0.04, h * 0.45 + 14 * u, vp.x * 0.2, 110 * u, Color("2a1a10"))


static func _bath(ci: CanvasItem, vp: Vector2, h: float, u: float, t: float) -> void:
	for i in int(vp.x / (60 * u)): # tile lines
		_r(ci, i * 60 * u, 0, 2 * u, h, Color("5a8a82"))
	_r(ci, vp.x * 0.3, h * 0.45, vp.x * 0.4, 130 * u, Color("5ab0c8")) # plunge pool
	_r(ci, vp.x * 0.3, h * 0.45 - 8 * u, vp.x * 0.4, 8 * u, Color("e8e0d0"))
	for i in 12:
		var ph := fmod(t * 0.4 + i * 0.083, 1.0)
		ci.draw_circle(Vector2(vp.x * (0.1 + i * 0.075) + sin(t + i) * 10 * u, h * 0.45 - ph * h * 0.4), (10 + ph * 20) * u, Color(1, 1, 1, 0.2 * (1.0 - ph)))
	_r(ci, vp.x * 0.78, h * 0.25, 160 * u, 120 * u, Color("8a6a4a")) # sauna bench


static func _warehouse(ci: CanvasItem, vp: Vector2, h: float, u: float, t: float, night: bool) -> void:
	# big rolling door open onto the water
	_r(ci, vp.x * 0.3, h * 0.12, vp.x * 0.4, h * 0.78, Color("2a2824"))
	_r(ci, vp.x * 0.31, h * 0.14, vp.x * 0.38, h * 0.74, Color("14203a") if night else Color("e0b070"))
	_r(ci, vp.x * 0.31, h * 0.58, vp.x * 0.38, h * 0.3, Color("1c3a5a") if night else Color("4a7a9a"))
	for i in 6:
		_r(ci, vp.x * 0.32 + fposmod(i * 70.0 + t * 14.0, vp.x * 0.36), h * 0.62 + i * 14 * u, 36 * u, 3 * u, Color(1, 1, 1, 0.25))
	for i in 3: # crates, barrels
		_r(ci, vp.x * 0.04 + i * 80 * u, h - 80 * u - (i % 2) * 50 * u, 74 * u, 74 * u + (i % 2) * 50 * u, Color("8a6a3a").darkened(0.1 * i))
		_r(ci, vp.x * 0.04 + i * 80 * u, h - 80 * u - (i % 2) * 50 * u, 74 * u, 5 * u, Color("5a3a1a"))
	_r(ci, vp.x * 0.82, h - 100 * u, 70 * u, 100 * u, Color("3a5a4a")) # barrel
	# a single hanging lamp swinging a little
	var lx := vp.x * 0.5 + sin(t * 1.1) * 14 * u
	_r(ci, vp.x * 0.5 - 1.5 * u, 0, 3 * u, h * 0.08, Color("14100d"))
	ci.draw_colored_polygon(PackedVector2Array([Vector2(lx - 26 * u, h * 0.14), Vector2(lx + 26 * u, h * 0.14), Vector2(lx, h * 0.08)]), Color("2a2a2e"))
	ci.draw_colored_polygon(PackedVector2Array([Vector2(lx - 18 * u, h * 0.14), Vector2(lx + 18 * u, h * 0.14), Vector2(lx + 150 * u, vp.y * 0.8), Vector2(lx - 150 * u, vp.y * 0.8)]), Color("ffe9a8", 0.08))


# ---------- Santo Perro rooms ----------
static func _frames(ci: CanvasItem, x0: float, y0: float, n: int, u: float, cols: Array) -> void:
	for i in n: # little framed photos in a loose grid
		var fx := x0 + (i % 4) * 54 * u
		var fy := y0 + (i / 4) * 62 * u + (i % 3) * 3 * u
		_r(ci, fx, fy, 44 * u, 52 * u, Color("d4a24c"))
		_r(ci, fx + 4 * u, fy + 4 * u, 36 * u, 44 * u, Color("2b2018"))
		ci.draw_circle(Vector2(fx + 22 * u, fy + 20 * u), 8 * u, Color(cols[i % cols.size()]))
		_r(ci, fx + 12 * u, fy + 30 * u, 20 * u, 14 * u, Color(cols[(i + 1) % cols.size()]))


static func _edie_kitchen(ci: CanvasItem, vp: Vector2, h: float, u: float, t: float, night: bool) -> void:
	_window(ci, vp.x * 0.7, h * 0.16, 140 * u, 120 * u, night, u)
	_frames(ci, vp.x * 0.08, h * 0.3, 8, u, ["8a5a3a", "e0b090", "a8714a", "c8946a"]) # the photo wall
	_r(ci, vp.x * 0.1, h - 90 * u, vp.x * 0.5, 10 * u, Color("5a3a22")) # shelf of cans
	# the card table, a folding one with a lamp and fanned cards
	var tx := vp.x * 0.3
	_r(ci, tx, h + 50 * u, vp.x * 0.4, 16 * u, Color("3a5a3a"))
	_r(ci, tx + 20 * u, h + 66 * u, 8 * u, 50 * u, Color("2a2a2e"))
	_r(ci, tx + vp.x * 0.4 - 28 * u, h + 66 * u, 8 * u, 50 * u, Color("2a2a2e"))
	for i in 5:
		_r(ci, tx + vp.x * 0.14 + i * 16 * u, h + 38 * u - absf(i - 2) * 3 * u, 20 * u, 28 * u, Color("f4ead5"))
	_r(ci, vp.x * 0.5, h * 0.3, 40 * u, 52 * u, Color("c0392b")) # D-Bo's signed jersey photo
	_r(ci, vp.x * 0.5 + 6 * u, h * 0.3 + 6 * u, 28 * u, 40 * u, Color("e8802a"))
	_r(ci, vp.x * 0.58, h * 0.32, 20 * u, 24 * u, Color("e9c46a")) # Shawn at 14 with a trophy
	for i in 8: # a rosary on a nail
		ci.draw_circle(Vector2(vp.x * 0.64 + sin(i * 0.5) * 6 * u, h * 0.28 + i * 8 * u), 3 * u, Color("7a2a2a"))
	for i in 4: # four odd chairs
		_r(ci, tx - 20 * u + i * vp.x * 0.11, h + 76 * u, 34 * u, 44 * u, [Color("8a3a2a"), Color("5a7a5a"), Color("c8a878"), Color("4a5a8a")][i])
	ci.draw_circle(Vector2(vp.x * 0.88, h * 0.62), (6 + sin(t * 8) * 1.0) * u, Color("ffb347")) # candle on the piano
	_r(ci, vp.x * 0.8, h * 0.66, 130 * u, h * 0.34, Color("2a2024"))


static func _lisa_couch(ci: CanvasItem, vp: Vector2, h: float, u: float, t: float, night: bool) -> void:
	_window(ci, vp.x * 0.62, h * 0.18, 130 * u, 120 * u, night, u)
	_r(ci, vp.x * 0.08, h - 70 * u, vp.x * 0.42, 110 * u, Color("5a6a8a")) # couch where Shawn sleeps
	_r(ci, vp.x * 0.08, h - 110 * u, vp.x * 0.42, 44 * u, Color("4a5a7a"))
	_r(ci, vp.x * 0.1, h - 30 * u, vp.x * 0.1, 26 * u, Color("c8a878")) # folded blanket
	_r(ci, vp.x * 0.78, h * 0.5, 120 * u, 80 * u, Color("2a2a30")) # tv
	_r(ci, vp.x * 0.78 + 8 * u, h * 0.5 + 8 * u, 104 * u, 64 * u, Color("5a7a9a") if int(t * 2) % 4 else Color("7a9aba"))
	_frames(ci, vp.x * 0.3, h * 0.1, 2, u, ["8a5a3a", "c0392b"])


static func _garage(ci: CanvasItem, vp: Vector2, h: float, u: float, t: float, night: bool) -> void:
	_r(ci, vp.x * 0.55, h * 0.1, vp.x * 0.36, h * 0.8, Color("3a3a3e")) # roll-up door, half open
	_r(ci, vp.x * 0.56, h * 0.5, vp.x * 0.34, h * 0.38, Color("14203a") if night else Color("e0b070"))
	for i in 5:
		_r(ci, vp.x * 0.55, h * 0.1 + i * h * 0.08, vp.x * 0.36, 3 * u, Color("2a2a2e"))
	_r(ci, vp.x * 0.06, h * 0.2, vp.x * 0.4, 10 * u, Color("5a3a22")) # tool wall
	for i in 8:
		_r(ci, vp.x * 0.07 + i * 36 * u, h * 0.2 + 10 * u, 6 * u, (30 + (i % 3) * 14) * u, Color("8a8a92"))
	_r(ci, vp.x * 0.57, h * 0.72, vp.x * 0.32, h * 0.16, Color("3a3a40") if night else Color("8a8a84")) # a car seen through the door
	_r(ci, vp.x * 0.62, h * 0.64, vp.x * 0.2, h * 0.1, Color("2a3a4a"))
	ci.draw_circle(Vector2(vp.x * 0.64, h * 0.88), 14 * u, Color("1a1a1e"))
	ci.draw_circle(Vector2(vp.x * 0.8, h * 0.88), 14 * u, Color("1a1a1e"))
	_r(ci, vp.x * 0.56, h * 0.02, vp.x * 0.34, h * 0.07, Color("1c1410")) # the sign over the door
	ci.draw_string(ThemeDB.fallback_font, Vector2(vp.x * 0.575, h * 0.07), "PUDGE'S AUTO", HORIZONTAL_ALIGNMENT_LEFT, -1, int(h * 0.05), Color("e9c46a"))
	_frames(ci, vp.x * 0.1, h * 0.46, 1, u, ["8a5a3a"]) # the photo: a girl with braces
	_r(ci, vp.x * 0.3, h + 44 * u, vp.x * 0.2, 14 * u, Color("8a8a8a")) # folding table
	_r(ci, vp.x * 0.05, h + 70 * u, vp.x * 0.22, 20 * u, Color("6a5a7a")) # mattress
	_r(ci, vp.x * 0.34, h + 20 * u, 50 * u, 38 * u, Color("2a2a30")) # rabbit-ear TV
	ci.draw_line(Vector2(vp.x * 0.34 + 25 * u, h + 20 * u), Vector2(vp.x * 0.34 + 8 * u, h - 14 * u), Color("8a8a92"), 2 * u)
	ci.draw_line(Vector2(vp.x * 0.34 + 25 * u, h + 20 * u), Vector2(vp.x * 0.34 + 44 * u, h - 10 * u), Color("8a8a92"), 2 * u)
	for i in 3: # tires
		ci.draw_circle(Vector2(vp.x * 0.08 + i * 30 * u, h - 20 * u - i * 26 * u), 24 * u, Color("2a2a2e"))
		ci.draw_circle(Vector2(vp.x * 0.08 + i * 30 * u, h - 20 * u - i * 26 * u), 10 * u, Color("5a5a62"))
	var lx := vp.x * 0.35 + sin(t * 1.3) * 8 * u
	_r(ci, vp.x * 0.35 - 1.5 * u, 0, 3 * u, h * 0.07, Color("14100d"))
	ci.draw_circle(Vector2(lx, h * 0.1), 10 * u, Color("ffe9a8"))


static func _bait(ci: CanvasItem, vp: Vector2, h: float, u: float, t: float, night: bool) -> void:
	_window(ci, vp.x * 0.1, h * 0.18, 120 * u, 100 * u, night, u)
	_r(ci, vp.x * 0.45, h * 0.3, vp.x * 0.22, h * 0.7, Color("c8dce4")) # the chest freezer, big and humming
	_r(ci, vp.x * 0.45, h * 0.3, vp.x * 0.22, 8 * u, Color("8aa0aa"))
	_r(ci, vp.x * 0.5, h * 0.4, 30 * u, 12 * u, Color("5a6a72"))
	ci.draw_string(ThemeDB.fallback_font, Vector2(vp.x * 0.465, h * 0.62), "LIVE BAIT", HORIZONTAL_ALIGNMENT_LEFT, -1, int(h * 0.05), Color("2a6a8a"))
	ci.draw_string(ThemeDB.fallback_font, Vector2(vp.x * 0.465, h * 0.7), "ICE", HORIZONTAL_ALIGNMENT_LEFT, -1, int(h * 0.08), Color("5a8aa0"))
	for i in 6: # rods on the wall
		_r(ci, vp.x * 0.74 + i * 22 * u, h * 0.08, 4 * u, h * 0.6, Color("5a3a22"))
	var neon := Color("ff5a9a") if int(t * 3) % 9 != 0 else Color("7a2a4a") # neon fish
	ci.draw_circle(Vector2(vp.x * 0.3, h * 0.3), 24 * u, neon)
	ci.draw_colored_polygon(PackedVector2Array([Vector2(vp.x * 0.3 + 18 * u, h * 0.3), Vector2(vp.x * 0.3 + 48 * u, h * 0.3 - 16 * u), Vector2(vp.x * 0.3 + 48 * u, h * 0.3 + 16 * u)]), neon)
	_r(ci, vp.x * 0.2, h - 30 * u, vp.x * 0.2, 30 * u, Color("5a9ab0")) # bait tank
	for i in 3:
		ci.draw_circle(Vector2(vp.x * 0.22 + i * 40 * u + sin(t * 2 + i) * 4 * u, h - 14 * u), 3 * u, Color(1, 1, 1, 0.5))


## D-Bo's billboard: teal and orange, smiling face, "D-BO" and "88". Kept below the letterbox bars (top 70 px).
static func _billboard(ci: CanvasItem, x: float, y: float, w: float, hh: float, u: float) -> void:
	_r(ci, x + w * 0.2, y + hh, 6 * u, hh * 0.9, Color("3a3a3e"))
	_r(ci, x + w * 0.75, y + hh, 6 * u, hh * 0.9, Color("3a3a3e"))
	_r(ci, x, y, w, hh, Color("1f8a8a"))
	_r(ci, x + 6 * u, y + 6 * u, w - 12 * u, hh - 12 * u, Color("e8802a"))
	var fc := Vector2(x + w * 0.24, y + hh * 0.5)
	var fr := hh * 0.34
	ci.draw_circle(fc, fr, Color("8a5a3a"))
	ci.draw_circle(fc + Vector2(-fr * 0.35, -fr * 0.2), fr * 0.1, Color("1c1410"))
	ci.draw_circle(fc + Vector2(fr * 0.35, -fr * 0.2), fr * 0.1, Color("1c1410"))
	ci.draw_arc(fc + Vector2(0, fr * 0.05), fr * 0.55, 0.25, PI - 0.25, 12, Color("f4f4f0"), maxf(2.0, 3 * u))
	var f := ThemeDB.fallback_font
	ci.draw_string(f, Vector2(x + w * 0.45, y + hh * 0.52), "D-BO", HORIZONTAL_ALIGNMENT_LEFT, -1, int(hh * 0.3), Color("fdf6e3"))
	ci.draw_string(f, Vector2(x + w * 0.45, y + hh * 0.86), "88", HORIZONTAL_ALIGNMENT_LEFT, -1, int(hh * 0.32), Color("1f8a8a"))


static func _barber(ci: CanvasItem, vp: Vector2, h: float, u: float, t: float) -> void:
	_r(ci, vp.x * 0.1, h * 0.12, vp.x * 0.5, h * 0.5, Color("c8dce4")) # mirror wall
	_r(ci, vp.x * 0.1, h * 0.62, vp.x * 0.5, 12 * u, Color("3a2a22"))
	for i in 3: # reflections in the mirror: a chair, a head, a shine
		var mx := vp.x * (0.15 + i * 0.15)
		_r(ci, mx, h * 0.42, 50 * u, 60 * u, Color("a8322a", 0.55))
		ci.draw_circle(Vector2(mx + 25 * u, h * 0.34), 16 * u, Color("5a3a2a", 0.5))
	for k in 4:
		ci.draw_line(Vector2(vp.x * (0.14 + k * 0.12), h * 0.14), Vector2(vp.x * (0.2 + k * 0.12), h * 0.26), Color(1, 1, 1, 0.5), 3 * u)
	_r(ci, vp.x * 0.1, h * 0.04, vp.x * 0.5, h * 0.07, Color("1c1410")) # the shop sign over the mirror
	ci.draw_string(ThemeDB.fallback_font, Vector2(vp.x * 0.13, h * 0.095), "MOSS'S BARBERSHOP", HORIZONTAL_ALIGNMENT_LEFT, -1, int(h * 0.05), Color("e9c46a"))
	for i in 3: # two chairs and a pole
		_r(ci, vp.x * (0.16 + i * 0.15), h + 30 * u, 60 * u, 70 * u, Color("a8322a"))
		_r(ci, vp.x * (0.16 + i * 0.15) + 10 * u, h + 6 * u, 40 * u, 34 * u, Color("8a2a22"))
	for k in 8:
		_r(ci, vp.x * 0.78, h * 0.1 + k * 22 * u, 26 * u, 11 * u, Color("c0392b") if k % 2 == 0 else Color("f4f4f0"))
	_r(ci, vp.x * 0.7, h * 0.5, 14 * u, 40 * u, Color("e9c46a")) # gold crown sign, the Kings


static func _laundromat(ci: CanvasItem, vp: Vector2, h: float, u: float, t: float) -> void:
	for i in 5: # a row of dryers
		var dx := vp.x * (0.05 + i * 0.12)
		_r(ci, dx, h * 0.3, 90 * u, h * 0.7, Color("e8e8e0"))
		ci.draw_circle(Vector2(dx + 45 * u, h * 0.62), 28 * u, Color("5a6a72"))
		ci.draw_circle(Vector2(dx + 45 * u, h * 0.62), 20 * u, Color("8ab0c0"))
		if i % 2 == 0:
			ci.draw_circle(Vector2(dx + 45 * u + sin(t * 5 + i) * 8 * u, h * 0.62 + cos(t * 5 + i) * 8 * u), 6 * u, Color("c0392b"))
	for i in 2: # Dee's rolling carts
		_r(ci, vp.x * (0.7 + i * 0.12), h + 20 * u, 80 * u, 50 * u, Color("8a8a92"))
		_r(ci, vp.x * (0.7 + i * 0.12) + 6 * u, h + 6 * u, 68 * u, 22 * u, Color("f4ead5"))


## Street-level backdrops that sit on the existing street scene.
static func _street_extras(ci: CanvasItem, place: String, vp: Vector2, h: float, u: float, t: float) -> void:
	match place:
		"terrace_street": # D-Bo's billboard above the corner of 9th and Terrace
			_billboard(ci, vp.x * 0.5, h * 0.3, vp.x * 0.3, h * 0.36, u)
			_r(ci, vp.x * 0.1, h * 0.55, 8 * u, 40 * u, Color("5a5a60")) # street sign
		"rec_steps": # concrete steps up to the Rec Center doors
			for i in 5:
				_r(ci, vp.x * (0.2 - i * 0.015), h + 10 * u + i * 12 * u, vp.x * (0.5 + i * 0.03), 12 * u, Color("a8a49a").darkened(0.05 * i))
			_r(ci, vp.x * 0.3, h * 0.35, vp.x * 0.3, h * 0.35, Color("5a3a22")) # double doors
			_r(ci, vp.x * 0.3 + vp.x * 0.15 - 2 * u, h * 0.35, 4 * u, h * 0.35, Color("1c1410"))
			_r(ci, vp.x * 0.27, h * 0.22, vp.x * 0.36, h * 0.1, Color("1c1410")) # the sign
			ci.draw_string(ThemeDB.fallback_font, Vector2(vp.x * 0.29, h * 0.3), "REC CENTER", HORIZONTAL_ALIGNMENT_LEFT, -1, int(h * 0.075), Color("e9c46a"))
		"fifty_yard": # the 50-yard line seen from the grass
			_r(ci, 0, h + 60 * u, vp.x, 6 * u, Color("f4f4f0"))
			ci.draw_string(ThemeDB.fallback_font, Vector2(vp.x * 0.46, h + 150 * u), "50", HORIZONTAL_ALIGNMENT_LEFT, -1, int(80 * u), Color("f4f4f0", 0.7))
			for i in 5:
				_r(ci, vp.x * (0.1 + i * 0.2), h * 0.4, 40 * u, 8 * u, Color("e9c46a"))
		"bus_stop": # a shelter and a schedule sign
			_r(ci, vp.x * 0.3, h * 0.45, vp.x * 0.3, 6 * u, Color("5a5a60"))
			_r(ci, vp.x * 0.3, h * 0.45, 5 * u, h * 0.5, Color("5a5a60"))
			_r(ci, vp.x * 0.6, h * 0.45, 5 * u, h * 0.5, Color("5a5a60"))
			_r(ci, vp.x * 0.32, h * 0.5, vp.x * 0.26, h * 0.35, Color("8ab0c0", 0.3))
			_r(ci, vp.x * 0.7, h * 0.4, 36 * u, 50 * u, Color("2a6a3a"))
		"county_gate": # chain-link and a rolling gate, D-Bo's billboard on the hill behind
			_billboard(ci, vp.x * 0.62, h * 0.12 + 40 * u, vp.x * 0.24, h * 0.3, u)
			for i in int(vp.x / (22 * u)):
				_r(ci, i * 22 * u, h * 0.3, 2 * u, h * 0.7, Color("8a8a8e", 0.6))
			_r(ci, 0, h * 0.3, vp.x, 4 * u, Color("6a6a6e"))
			_r(ci, vp.x * 0.42, h * 0.25, 10 * u, h * 0.75, Color("3a3a3e"))
			_r(ci, vp.x * 0.58, h * 0.25, 10 * u, h * 0.75, Color("3a3a3e"))


static func _locker(ci: CanvasItem, vp: Vector2, h: float, u: float, t: float) -> void:
	for i in 9: # rows of lockers
		var lx := vp.x * 0.04 + i * 86 * u
		_r(ci, lx, h * 0.22, 78 * u, h * 0.78, Color("4a6a8a"))
		_r(ci, lx + 8 * u, h * 0.3, 62 * u, 6 * u, Color("2a3a4a"))
		_r(ci, lx + 60 * u, h * 0.55, 6 * u, 20 * u, Color("c8ccd2"))
	_r(ci, vp.x * 0.1, h + 40 * u, vp.x * 0.8, 16 * u, Color("8a6a3a")) # bench
	_r(ci, vp.x * 0.62, h * 0.08, 150 * u, 60 * u, Color("e8802a")) # a #88 jersey on a hook
	ci.draw_string(ThemeDB.fallback_font, Vector2(vp.x * 0.62 + 50 * u, h * 0.08 + 44 * u), "88", HORIZONTAL_ALIGNMENT_LEFT, -1, int(36 * u), Color("1f8a8a"))


static func _butcher(ci: CanvasItem, vp: Vector2, h: float, u: float, t: float) -> void:
	for i in int(vp.x / (40 * u)): # white tile
		_r(ci, i * 40 * u, h * 0.4, 38 * u, h * 0.6, Color("f0ece0"))
	_r(ci, 0, h * 0.4, vp.x, 4 * u, Color("8a2a2a"))
	for i in 6: # hanging hooks and sides of meat
		var hx := vp.x * (0.1 + i * 0.13) + sin(t * 0.8 + i) * 3 * u
		_r(ci, hx, h * 0.05, 3 * u, h * 0.22, Color("8a8a92"))
		_r(ci, hx - 14 * u, h * 0.27, 30 * u, 70 * u, Color("b04a4a"))
	_r(ci, vp.x * 0.1, h + 20 * u, vp.x * 0.8, 40 * u, Color("c8ccd2")) # cold case
	_r(ci, vp.x * 0.1, h + 20 * u, vp.x * 0.8, 6 * u, Color("8a8e94"))


static func _burning(ci: CanvasItem, vp: Vector2, h: float, u: float, t: float) -> void:
	_r(ci, 0, 0, vp.x, vp.y, Color(0.5, 0.1, 0.0, 0.25))
	for i in 14: # flames climbing the walls
		var fx := vp.x * (i / 14.0)
		var fh := (60 + (sin(t * 6 + i * 2.1) + 1.0) * 50 + (i * 31) % 60) * u
		ci.draw_colored_polygon(PackedVector2Array([Vector2(fx, h), Vector2(fx + 60 * u, h), Vector2(fx + 30 * u, h - fh)]), Color("e8501a", 0.9))
		ci.draw_colored_polygon(PackedVector2Array([Vector2(fx + 14 * u, h), Vector2(fx + 46 * u, h), Vector2(fx + 30 * u, h - fh * 0.55)]), Color("ffd060", 0.9))
	for i in 10: # smoke
		var ph := fmod(t * 0.3 + i * 0.1, 1.0)
		ci.draw_circle(Vector2(vp.x * (0.05 + i * 0.1), h * 0.5 - ph * h * 0.5), (30 + ph * 40) * u, Color(0.1, 0.1, 0.1, 0.3 * (1.0 - ph)))
	_r(ci, vp.x * 0.8, h * 0.45, 130 * u, h * 0.55, Color("2a2024")) # Edie's piano, burning


static func _mill(ci: CanvasItem, vp: Vector2, h: float, u: float, t: float) -> void:
	for i in 3: # big rusted rollers and hoppers
		var mx := vp.x * (0.1 + i * 0.3)
		_r(ci, mx, h * 0.15, 120 * u, h * 0.7, Color("6a4a3a").darkened(0.1 * i))
		ci.draw_circle(Vector2(mx + 60 * u, h * 0.5), 38 * u, Color("4a3a30"))
		ci.draw_circle(Vector2(mx + 60 * u, h * 0.5), 16 * u, Color("7a6a58"))
	for i in 4: # stacked sugar sacks along the floor
		for r2 in 2:
			for k in 3 - r2:
				_r(ci, vp.x * (0.06 + i * 0.25) + k * 34 * u + r2 * 17 * u, h + 6 * u - r2 * 22 * u, 30 * u, 22 * u, Color("d8c8a0") if (k + r2 + i) % 2 == 0 else Color("c8b88a"))
	_r(ci, vp.x * 0.93, h * 0.1, 6 * u, h * 0.9, Color("3a2a22")) # ladder
	for i in 8:
		_r(ci, vp.x * 0.91, h * 0.14 + i * h * 0.1, 40 * u, 4 * u, Color("3a2a22"))
	for i in 5: # hanging chains
		var chx := vp.x * (0.12 + i * 0.2)
		for k in 6:
			ci.draw_circle(Vector2(chx + sin(t * 0.8 + i) * 2 * u, h * 0.13 + k * 12 * u), 3 * u, Color("2a2a2e"))
	ci.draw_colored_polygon(PackedVector2Array([Vector2(vp.x * 0.45, h * 0.05), Vector2(vp.x * 0.55, h * 0.05), Vector2(vp.x * 0.62, h + 40 * u), Vector2(vp.x * 0.38, h + 40 * u)]), Color(1, 0.9, 0.6, 0.07)) # light shaft
	_r(ci, 0, h * 0.12, vp.x, 8 * u, Color("3a2a22")) # catwalk
	for i in 12: # sugar dust in the light
		var ph := fmod(t * 0.05 + i * 0.083, 1.0)
		ci.draw_circle(Vector2(vp.x * ph, h * 0.2 + ((i * 53) % 100) / 100.0 * h * 0.8), 2 * u, Color(1, 0.95, 0.8, 0.4))


static func _sky(ci: CanvasItem, vp: Vector2, h: float, tod: String) -> Color:
	var sky := Color("7ab4e0") if tod == "day" else (Color("d8703a") if tod == "dusk" else Color("0e1830"))
	_r(ci, 0, 0, vp.x, vp.y, sky)
	return sky


static func _walkup(ci: CanvasItem, vp: Vector2, h: float, u: float, t: float, tod: String, burning: bool) -> void:
	_sky(ci, vp, h, "night" if burning else tod)
	_r(ci, 0, h + 30 * u, vp.x, vp.y, Color("3a3a3e")) # street
	_r(ci, 0, h, vp.x, 30 * u, Color("6a6a68")) # sidewalk
	var bx := vp.x * 0.3
	var bw := vp.x * 0.4
	var by := h * 0.42 # the roof has to clear the 70px letterbox, or nobody sees it burn
	_r(ci, bx, by, bw, h - by, Color("e8a0b0") if burning else Color("1a1214")) # the pink walk-up, or its black shell
	for f in 3:
		for k in 4:
			var wx := bx + 24 * u + k * (bw - 48 * u) / 4.0
			var wy := by + 14 * u + f * (h - by) / 3.1
			if burning:
				var fl := 0.6 + 0.4 * sin(t * 9 + f * 3 + k * 2)
				_r(ci, wx, wy, 44 * u, 48 * u, Color("ff7a20").lerp(Color("ffe060"), fl))
				var lick := (34 + 22 * sin(t * 8 + f * 2.1 + k * 1.3)) * u
				ci.draw_colored_polygon(PackedVector2Array([Vector2(wx - 4 * u, wy + 10 * u), Vector2(wx + 48 * u, wy + 10 * u), Vector2(wx + 22 * u, wy - lick)]), Color("ff8a2a", 0.9))
			else:
				_r(ci, wx, wy, 44 * u, 48 * u, Color("050304"))
	if burning:
		for i in 9:
			var fx := bx + i * bw / 9.0
			var fh := (80 + (sin(t * 7 + i * 1.7) + 1.0) * 60) * u
			ci.draw_colored_polygon(PackedVector2Array([Vector2(fx, by + 20 * u), Vector2(fx + 50 * u, by + 20 * u), Vector2(fx + 25 * u, by - fh)]), Color("e8501a", 0.9))
		for i in 8:
			var ph := fmod(t * 0.25 + i * 0.125, 1.0)
			ci.draw_circle(Vector2(bx + i * bw / 8.0, by - ph * h * 0.5), (30 + ph * 50) * u, Color(0.08, 0.08, 0.08, 0.35 * (1.0 - ph)))
		_r(ci, 0, 0, vp.x, vp.y, Color(0.6, 0.15, 0.0, 0.18))
	else: # flowers and candles on the steps
		for i in 9:
			var cx := bx + bw * 0.3 + i * 22 * u
			_r(ci, cx, h - 8 * u, 12 * u, 14 * u, [Color("e8a0b0"), Color("f4e06a"), Color("c0392b")][i % 3])
			ci.draw_circle(Vector2(cx + 20 * u, h - 14 * u), (3 + sin(t * 8 + i) * 0.8) * u, Color("ffb347"))
		for f in 3: # soot streaks above the windows, boards nailed across the lower floor
			for k in 4:
				var sx := bx + 24 * u + k * (bw - 48 * u) / 4.0
				_r(ci, sx + 6 * u, by + 14 * u + f * (h - by) / 3.1 - 14 * u, 32 * u, 12 * u, Color("0a0608"))
		for k in 4:
			var kx := bx + 24 * u + k * (bw - 48 * u) / 4.0
			var ky := by + 14 * u + 2 * (h - by) / 3.1
			_r(ci, kx - 4 * u, ky + 10 * u, 52 * u, 8 * u, Color("8a6a40"))
			_r(ci, kx - 4 * u, ky + 28 * u, 52 * u, 8 * u, Color("7a5a34"))
		ci.draw_line(Vector2(bx - 10 * u, h - 46 * u), Vector2(bx + bw + 10 * u, h - 30 * u), Color("e9c46a"), 4 * u) # police tape
		ci.draw_line(Vector2(bx - 10 * u, h - 34 * u), Vector2(bx + bw + 10 * u, h - 18 * u), Color("e9c46a"), 4 * u)
		_r(ci, bx + bw * 0.62, h - 26 * u, 20 * u, 24 * u, Color("a8714a")) # teddy bear by the steps
		ci.draw_circle(Vector2(bx + bw * 0.62 + 10 * u, h - 32 * u), 9 * u, Color("a8714a"))
		for i in 10: # ash drifting down
			var ph2 := fmod(t * 0.08 + i * 0.1, 1.0)
			ci.draw_circle(Vector2(vp.x * (0.2 + 0.08 * i) + sin(t + i) * 6 * u, h * 0.1 + ph2 * h * 0.8), 2 * u, Color(0.8, 0.8, 0.8, 0.5 * (1.0 - ph2)))
	_r(ci, vp.x * 0.88, h - 40 * u, 8 * u, 60 * u, Color("5a4a3a")) # fence post
	_r(ci, 0, h * 0.3, vp.x * 0.16, h * 0.7 - 10 * u, Color("7a4a2a")) # chicken spot across the street
	_r(ci, 0, h * 0.3, vp.x * 0.16, 14 * u, Color("c0392b"))


static func _funeral(ci: CanvasItem, vp: Vector2, h: float, u: float, t: float) -> void:
	_r(ci, vp.x * 0.38, h * 0.3, vp.x * 0.24, 70 * u, Color("3a2a22")) # closed casket
	_r(ci, vp.x * 0.38, h * 0.3, vp.x * 0.24, 8 * u, Color("5a4a3a"))
	for i in 8:
		ci.draw_circle(Vector2(vp.x * 0.4 + i * 18 * u, h * 0.3 - 4 * u), 8 * u, [Color("f4f4f0"), Color("e8a0b0"), Color("c0392b")][i % 3])
	_frames(ci, vp.x * 0.47, h * 0.08, 1, u, ["8a5a3a"]) # Edie's photo
	_r(ci, vp.x * 0.46, h * 0.08 + 62 * u, 46 * u, 4 * u, Color("101010"))
	for r in 3: # rows of chairs
		for k in 6:
			_r(ci, vp.x * (0.1 + k * 0.07) + (0 if k < 3 else vp.x * 0.3), h + 30 * u + r * 56 * u, 40 * u, 34 * u, Color("2a2a30"))
	_r(ci, vp.x * 0.44, h * 0.0 + 10 * u, vp.x * 0.12, h * 0.3, Color("2a1a10")) # door at the back
	for sx in [0.22, 0.78]: # standing lily sprays
		_r(ci, vp.x * sx, h * 0.32, 4 * u, h * 0.6, Color("3a5a2a"))
		for k in 5:
			ci.draw_circle(Vector2(vp.x * sx + (k - 2) * 9 * u, h * 0.3 + (k % 2) * 10 * u), 9 * u, Color("f4f4f0"))
	for sx in [0.33, 0.67]: # candle stands
		_r(ci, vp.x * sx, h * 0.5, 6 * u, h * 0.45, Color("c8a860"))
		ci.draw_circle(Vector2(vp.x * sx + 3 * u, h * 0.5 - 6 * u), (5 + sin(t * 7 + sx * 9) * 1.2) * u, Color("ffb347"))
	_r(ci, 0, 0, vp.x * 0.07, h, Color("4a1a22")) # velvet drapes
	_r(ci, vp.x * 0.93, 0, vp.x * 0.07, h, Color("4a1a22"))
	_r(ci, vp.x * 0.37, h + 4 * u, vp.x * 0.26, 10 * u, Color("5a2a2a")) # kneeler


static func _palazzo(ci: CanvasItem, vp: Vector2, h: float, u: float, t: float) -> void:
	for i in 4:
		_r(ci, vp.x * (0.08 + i * 0.28), 0, 30 * u, h, Color("d8d4c8"))
	for k in 8: # a staircase going up on the right
		_r(ci, vp.x * 0.68 + k * 26 * u, h - 18 * u - k * 22 * u, vp.x * 0.3 - k * 26 * u, 22 * u, Color("f4f0e4").darkened(0.03 * k))
	for i in 3: # tall arched windows and gilt paintings between the columns
		var wx := vp.x * (0.2 + i * 0.28)
		_r(ci, wx, h * 0.18, 70 * u, h * 0.5, Color("8ab0d0"))
		ci.draw_circle(Vector2(wx + 35 * u, h * 0.18), 35 * u, Color("8ab0d0"))
		_r(ci, wx + 33 * u, h * 0.18, 4 * u, h * 0.5, Color("e8e4d8"))
		_r(ci, wx - 6 * u, h * 0.68, 82 * u, 8 * u, Color("c8a838"))
	_r(ci, vp.x * 0.15, h + 36 * u, vp.x * 0.45, 18 * u, Color("f4f4f0")) # long white table
	for i in 6:
		ci.draw_circle(Vector2(vp.x * 0.2 + i * 60 * u, h + 30 * u), 10 * u, Color("c8a838"))
	ci.draw_circle(Vector2(vp.x * 0.45, h * 0.12), 26 * u, Color("ffe9a8", 0.35 + 0.05 * sin(t * 2))) # chandelier glow


static func _field(ci: CanvasItem, vp: Vector2, h: float, u: float, t: float) -> void:
	_r(ci, 0, 0, vp.x, vp.y, Color("0a1020"))
	for r in 5: # stands going up into the dark
		for k in int(vp.x / (14 * u)):
			var lit := (k * 7 + r * 13) % 5 == 0
			_r(ci, k * 14 * u, h * 0.2 + r * 30 * u, 10 * u, 22 * u, Color("3a4a6a") if not lit else Color("8a9ab8"))
	for i in 4: # light banks
		var lx := vp.x * (0.1 + i * 0.26)
		_r(ci, lx, h * 0.02, 60 * u, 24 * u, Color("fff4d0"))
		ci.draw_colored_polygon(PackedVector2Array([Vector2(lx + 4 * u, h * 0.02 + 24 * u), Vector2(lx + 56 * u, h * 0.02 + 24 * u), Vector2(lx + 160 * u, vp.y), Vector2(lx - 100 * u, vp.y)]), Color("fff4d0", 0.07))
	_r(ci, 0, h, vp.x, vp.y - h, Color("2f6b2e")) # turf
	for k in 8:
		_r(ci, k * vp.x / 8.0, h, vp.x / 16.0, vp.y - h, Color(0, 0, 0, 0.08))
	_r(ci, 0, h + 60 * u, vp.x, 5 * u, Color("f4f4f0"))
	ci.draw_string(ThemeDB.fallback_font, Vector2(vp.x * 0.46, h + 150 * u), "50", HORIZONTAL_ALIGNMENT_LEFT, -1, int(80 * u), Color("f4f4f0", 0.7))


static func _garage_roof(ci: CanvasItem, vp: Vector2, h: float, u: float, t: float) -> void:
	_r(ci, 0, 0, vp.x, vp.y, Color("0a1226"))
	for i in 24: # the city below, lit windows
		var bw := 50.0 * u
		var bh := (80 + (i * 53) % 160) * u
		_r(ci, i * bw * 0.9, h + 10 * u - bh, bw, bh, Color("1a2236"))
		for k in 6:
			if (i * 3 + k * 5) % 3 == 0:
				_r(ci, i * bw * 0.9 + 8 * u, h + 14 * u - bh + k * 22 * u, 8 * u, 10 * u, Color("e9c46a"))
	for i in 3: # fireworks
		var ph := fmod(t * 0.4 + i * 0.33, 1.0)
		var c := Vector2(vp.x * (0.25 + i * 0.25), h * (0.3 + 0.1 * i))
		for k in 12:
			var a := k * TAU / 12.0
			ci.draw_circle(c + Vector2(cos(a), sin(a)) * ph * 90 * u + Vector2(0, ph * ph * 30 * u), 3 * u, Color.from_hsv(float(i) * 0.3, 0.6, 1.0, 1.0 - ph))
	_r(ci, 0, h + 20 * u, vp.x, vp.y, Color("4a4a4e")) # concrete deck
	_r(ci, 0, h + 20 * u, vp.x, 14 * u, Color("7a7a7e")) # parapet
	for i in 6:
		_r(ci, vp.x * (0.1 + i * 0.16), h + 110 * u, 6 * u, 60 * u, Color("e9c46a", 0.6)) # parking lines


static func _glades(ci: CanvasItem, vp: Vector2, h: float, u: float, t: float) -> void:
	_r(ci, 0, 0, vp.x, vp.y, Color("0a1a1a"))
	_r(ci, vp.x * 0.62, h * 0.18, 70 * u, h * 0.6, Color("2a2a28")) # sugar mill ruins
	_r(ci, vp.x * 0.7, h * 0.05, 26 * u, h * 0.5, Color("2a2a28")) # chimney
	_r(ci, 0, h, vp.x, vp.y - h, Color("14302a")) # water
	for i in 7: # cypress with hanging moss
		var cx := vp.x * (0.04 + i * 0.15)
		_r(ci, cx, h * 0.3, 14 * u, h * 0.8, Color("1a1a14"))
		ci.draw_circle(Vector2(cx + 7 * u, h * 0.3), 46 * u, Color("0e2a1c"))
	for i in 8: # fog banks
		var fx := fposmod(vp.x * i * 0.15 + t * 10 * u, vp.x + 200 * u) - 100 * u
		ci.draw_circle(Vector2(fx, h * (0.9 + (i % 3) * 0.15)), 90 * u, Color(0.7, 0.8, 0.8, 0.10))
	ci.draw_circle(Vector2(vp.x * 0.2, h * 0.12), 22 * u, Color("c8d0c0", 0.8)) # moon


static func _roadhouse(ci: CanvasItem, vp: Vector2, h: float, u: float, t: float) -> void:
	_r(ci, 0, 0, vp.x, vp.y, Color("0a0e18"))
	_r(ci, 0, h + 20 * u, vp.x, vp.y, Color("4a4238")) # gravel
	for i in 60:
		_r(ci, (i * 97 % 1000) / 1000.0 * vp.x, h + 30 * u + (i * 53 % 200) / 200.0 * (vp.y - h - 40 * u), 4 * u, 3 * u, Color("6a6254"))
	_r(ci, vp.x * 0.2, h * 0.2, vp.x * 0.6, h * 0.8 + 20 * u, Color("3a2a22")) # the roadhouse
	_r(ci, vp.x * 0.2, h * 0.2, vp.x * 0.6, 14 * u, Color("5a3a22"))
	_r(ci, vp.x * 0.36, h * 0.42, 150 * u, 100 * u, Color("ffc060")) # one lit window
	_r(ci, vp.x * 0.36 + 20 * u, h * 0.42 + 50 * u, 110 * u, 50 * u, Color("8a2a2a")) # the booth
	_r(ci, vp.x * 0.36 + 60 * u, h * 0.42 + 40 * u, 30 * u, 24 * u, Color("c8a878"))
	_r(ci, vp.x * 0.62, h * 0.3, 120 * u, 40 * u, Color("ff5a5a") if int(t * 2) % 7 else Color("5a2a2a")) # neon sign
	ci.draw_colored_polygon(PackedVector2Array([Vector2(vp.x * 0.36, h * 0.42 + 100 * u), Vector2(vp.x * 0.36 + 150 * u, h * 0.42 + 100 * u), Vector2(vp.x * 0.36 + 260 * u, vp.y), Vector2(vp.x * 0.36 - 110 * u, vp.y)]), Color("ffc060", 0.08))


static func _carwash(ci: CanvasItem, vp: Vector2, h: float, u: float, t: float) -> void:
	_frames(ci, vp.x * 0.06, h * 0.22, 8, u, ["8a5a3a", "e0b090", "a8714a"]) # wall of framed photos
	for i in 5: # newspaper clippings
		_r(ci, vp.x * 0.45 + i * 46 * u, h * 0.2 + (i % 2) * 40 * u, 38 * u, 48 * u, Color("e8e0c8"))
		_r(ci, vp.x * 0.45 + i * 46 * u + 4 * u, h * 0.2 + (i % 2) * 40 * u + 6 * u, 30 * u, 3 * u, Color("2a2a2a"))
	_r(ci, vp.x * 0.1, h + 40 * u, vp.x * 0.5, 14 * u, Color("6a4a2a")) # desk
	for i in 3: # plastic chairs
		_r(ci, vp.x * (0.65 + i * 0.1), h + 50 * u, 44 * u, 50 * u, Color("2a6a8a"))
	for i in 4: # buzzing ceiling tubes
		_r(ci, vp.x * (0.12 + i * 0.22), h * 0.04, 90 * u, 6 * u, Color("f4f0d8") if int(t * 2 + i) % 7 != 0 else Color("a8a490"))
	_r(ci, vp.x * 0.72, h * 0.12, vp.x * 0.2, h * 0.5, Color("8ac0d0", 0.45)) # window onto the wash tunnel
	for i in 4:
		_r(ci, vp.x * (0.74 + i * 0.045), h * 0.14, 14 * u, h * 0.44, Color("c0392b", 0.7)) # spinning brushes
	_r(ci, vp.x * 0.7, h * 0.1, vp.x * 0.24, 6 * u, Color("3a3e44"))
	_r(ci, vp.x * 0.22, h + 18 * u, 26 * u, 22 * u, Color("f4ead5")) # coffee, paperwork on the desk
	_r(ci, vp.x * 0.27, h + 22 * u, 14 * u, 16 * u, Color("8a5a30"))


static func _hospital(ci: CanvasItem, vp: Vector2, h: float, u: float, t: float) -> void:
	_r(ci, vp.x * 0.62, h * 0.12, 150 * u, 130 * u, Color("2a2a30")) # window with blinds
	for i in 7:
		_r(ci, vp.x * 0.62 + 6 * u, h * 0.12 + 8 * u + i * 17 * u, 138 * u, 9 * u, Color("c8d0d0"))
	_r(ci, vp.x * 0.05, h * 0.1, vp.x * 0.5, h * 0.52, Color("b8c8c8")) # curtain track and a pulled curtain
	for k in 10:
		_r(ci, vp.x * 0.05 + k * vp.x * 0.05, h * 0.1, 4 * u, h * 0.52, Color("9aacac"))
	_r(ci, vp.x * 0.44, h * 0.03, 32 * u, 32 * u, Color("f4f4f0")) # red cross on the wall
	_r(ci, vp.x * 0.44 + 12 * u, h * 0.03 + 4 * u, 8 * u, 24 * u, Color("c0392b"))
	_r(ci, vp.x * 0.44 + 4 * u, h * 0.03 + 12 * u, 24 * u, 8 * u, Color("c0392b"))
	_r(ci, vp.x * 0.52, h * 0.5, 4 * u, h * 0.5, Color("8a8e94")) # IV stand
	_r(ci, vp.x * 0.5, h * 0.5, 22 * u, 30 * u, Color("c8dce4"))
	_r(ci, vp.x * 0.82, h * 0.5, 40 * u, 40 * u, Color("8a5a3a")) # chair and a vase of flowers
	_r(ci, vp.x * 0.82, h * 0.2, 30 * u, 30 * u, Color("c8a838"))
	_r(ci, vp.x * 0.15, h + 20 * u, vp.x * 0.35, 40 * u, Color("f4f4f0")) # the bed
	_r(ci, vp.x * 0.15, h - 40 * u, 30 * u, 70 * u, Color("8a8e94"))
	_r(ci, vp.x * 0.58, h * 0.4, 70 * u, 56 * u, Color("1a1a20")) # monitor
	var y := h * 0.4 + 28 * u + sin(t * 6) * 8 * u
	ci.draw_line(Vector2(vp.x * 0.58 + 6 * u, h * 0.4 + 28 * u), Vector2(vp.x * 0.58 + 64 * u, y), Color("5aff8a"), 2 * u)


static func _casa(ci: CanvasItem, vp: Vector2, h: float, u: float, t: float) -> void:
	for i in 4: # wall candles in tin sconces
		var cx := vp.x * (0.12 + i * 0.25)
		_r(ci, cx, h * 0.3, 14 * u, 40 * u, Color("2a1a10"))
		ci.draw_circle(Vector2(cx + 7 * u, h * 0.3 - 6 * u), (6 + sin(t * 8 + i) * 1.2) * u, Color("ffb347"))
	_r(ci, vp.x * 0.15, h + 40 * u, vp.x * 0.7, 18 * u, Color("5a3a22")) # the long table
	for i in 6:
		ci.draw_circle(Vector2(vp.x * 0.2 + i * vp.x * 0.1, h + 36 * u), 12 * u, Color("f4ead5"))
	_r(ci, 0, h * 0.62, vp.x, h * 0.38, Color("7a3a22")) # painted tile dado
	for k in range(0, int(vp.x), int(48 * u)):
		_r(ci, k, h * 0.62, 24 * u, 3 * u, Color("e9c46a", 0.6))
		_r(ci, k + 24 * u, h * 0.8, 24 * u, 3 * u, Color("2a6a8a", 0.5))
	for i in 3: # strings of paper flags
		for k in 14:
			var fx := vp.x * (0.08 + i * 0.3) + k * 14 * u
			_r(ci, fx, h * 0.08 + sin(k * 0.45) * 8 * u, 9 * u, 12 * u, [Color("c0392b"), Color("e9c46a"), Color("2a9d8f")][(k + i) % 3])
	_frames(ci, vp.x * 0.43, h * 0.14, 1, u, ["8a5a3a"]) # the old man's portrait
	_r(ci, vp.x * 0.42, h * 0.14 + 62 * u, 54 * u, 5 * u, Color("e9c46a"))
	for i in 2: # guitars on the wall
		_r(ci, vp.x * (0.28 + i * 0.4), h * 0.12, 12 * u, 56 * u, Color("a8714a"))
		ci.draw_circle(Vector2(vp.x * (0.28 + i * 0.4) + 6 * u, h * 0.12 + 52 * u), 16 * u, Color("c8905a"))


static func _cistern(ci: CanvasItem, vp: Vector2, h: float, u: float, t: float) -> void:
	for i in 5: # marble columns
		var cx := vp.x * (0.06 + i * 0.22)
		_r(ci, cx, 0, 36 * u, h, Color("d8d4c8"))
		_r(ci, cx - 4 * u, h - 18 * u, 44 * u, 18 * u, Color("a8a498"))
	_r(ci, vp.x * 0.3, h * 0.1, vp.x * 0.4, 60 * u, Color("1c2a3a")) # sign
	_r(ci, vp.x * 0.32, h * 0.1 + 8 * u, vp.x * 0.36, 44 * u, Color("e9c46a"))
	_r(ci, vp.x * 0.1, h + 40 * u, vp.x * 0.8, 20 * u, Color("6a5a3a")) # teller counter
	for i in 4: # teller windows with brass grilles
		var wx := vp.x * (0.14 + i * 0.2)
		_r(ci, wx, h + 12 * u, 90 * u, 30 * u, Color("2a3a4a"))
		for g in 8:
			_r(ci, wx + g * 11 * u, h + 12 * u, 2 * u, 30 * u, Color("d8b860"))
	ci.draw_circle(Vector2(vp.x * 0.5, h * 0.55), 22 * u, Color("f4ead5")) # clock
	ci.draw_arc(Vector2(vp.x * 0.5, h * 0.55), 22 * u, 0, TAU, 24, Color("3a2a1a"), 3 * u)
	ci.draw_line(Vector2(vp.x * 0.5, h * 0.55), Vector2(vp.x * 0.5, h * 0.55 - 15 * u), Color("1a1a1a"), 2 * u)
	ci.draw_line(Vector2(vp.x * 0.5, h * 0.55), Vector2(vp.x * 0.5 + 10 * u, h * 0.55), Color("1a1a1a"), 2 * u)
	_r(ci, vp.x * 0.05, h + 78 * u, vp.x * 0.9, 4 * u, Color("d8b860", 0.7)) # velvet rope rail


static func _vault(ci: CanvasItem, vp: Vector2, h: float, u: float, t: float) -> void:
	# dark steel room, a round door, one bulb swinging on a cord
	ci.draw_circle(Vector2(vp.x * 0.5, h * 0.55), 120 * u, Color("3a3e44"))
	ci.draw_circle(Vector2(vp.x * 0.5, h * 0.55), 90 * u, Color("5a5e64"))
	ci.draw_circle(Vector2(vp.x * 0.5, h * 0.55), 18 * u, Color("2a2e34"))
	for i in 8:
		var a := i * TAU / 8.0
		_r(ci, vp.x * 0.5 + cos(a) * 62 * u - 4 * u, h * 0.55 + sin(a) * 62 * u - 4 * u, 8 * u, 8 * u, Color("8a8e94"))
	for k in 2: # deposit-box walls
		for i in 4:
			for j in 3:
				_r(ci, vp.x * (0.04 + k * 0.82) + i * 34 * u, h * 0.2 + j * 40 * u, 30 * u, 36 * u, Color("6a6e72"))
	var lx := vp.x * 0.5 + sin(t * 1.0) * 18 * u
	_r(ci, vp.x * 0.5 - 1.5 * u, 0, 3 * u, h * 0.12, Color("14100d"))
	ci.draw_line(Vector2(vp.x * 0.5, h * 0.12), Vector2(lx, h * 0.2), Color("14100d"), 3 * u)
	ci.draw_circle(Vector2(lx, h * 0.22), 9 * u, Color("fff0b0"))
	ci.draw_colored_polygon(PackedVector2Array([Vector2(lx - 8 * u, h * 0.24), Vector2(lx + 8 * u, h * 0.24), Vector2(lx + 220 * u, vp.y * 0.95), Vector2(lx - 220 * u, vp.y * 0.95)]), Color("ffe9a8", 0.10))
	_r(ci, 0, 0, vp.x, vp.y, Color(0, 0, 0, 0.18))


static func _rooftop(ci: CanvasItem, vp: Vector2, h: float, u: float, t: float, tod: String) -> void:
	var sky := Color("7ab4e0") if tod == "day" else (Color("d8703a") if tod == "dusk" else Color("0e1830"))
	_r(ci, 0, 0, vp.x, h, sky)
	for i in 9: # skyline
		var bw := 70.0 * u
		var bh := (60 + (i * 37) % 120) * u
		_r(ci, i * bw * 1.2, h - bh, bw, bh, sky.darkened(0.45))
	_r(ci, 0, h, vp.x, vp.y - h, Color("6a6a68")) # tar roof
	_r(ci, 0, h - 8 * u, vp.x, 10 * u, Color("8a8a84")) # parapet
	_billboard(ci, vp.x * 0.3, h * 0.28, vp.x * 0.42, h * 0.4, u)
	_r(ci, vp.x * 0.1, h + 30 * u, 80 * u, 60 * u, Color("5a6a6a")) # vent
	_r(ci, vp.x * 0.76, h + 20 * u, 70 * u, 90 * u, Color("5a9ab0")) # water tank


# ---------- outdoors ----------
static func _outdoor(ci: CanvasItem, vp: Vector2, h: float, u: float, t: float, tod: String, harbor: bool) -> void:
	var night := tod == "night"
	var top := Color("0d1424") if night else (Color("e8884a") if tod == "dusk" else Color("86b8d8"))
	var bot := Color("2a2438") if night else (Color("f6c680") if tod == "dusk" else Color("f2e2b8"))
	for i in 12:
		_r(ci, 0, h * i / 12.0, vp.x, h / 12.0 + 1, top.lerp(bot, i / 11.0))
	if night:
		for i in 30:
			_r(ci, fposmod(i * 197.0, vp.x), fposmod(i * 71.0, h * 0.5), 2 * u, 2 * u, Color(1, 1, 1, 0.5 + 0.4 * sin(t * 2 + i)))
		ci.draw_circle(Vector2(vp.x * 0.82, h * 0.2), 34 * u, Color("f2e8d0"))
	elif tod == "dusk":
		ci.draw_circle(Vector2(vp.x * 0.2, h * 0.9), 70 * u, Color("ffd890"))
	# skyline: far then near rows
	for layer in 2:
		var base := Color("1b1722") if night else (Color("7a4a52") if tod == "dusk" else Color("8a7a82"))
		base = base.darkened(0.25 * layer)
		var w := (80 + layer * 40) * u
		for i in int(vp.x / w) + 2:
			var bh := (70 + fposmod((i * 53 + layer * 31) * 1.0, 130)) * u + layer * 40 * u
			_r(ci, i * w, h - bh, w - 5 * u, bh + 2, base)
			if night:
				for wy in int(bh / (36 * u)):
					if fposmod(i * 7.0 + wy * 3.0 + layer, 3.0) < 1.2:
						_r(ci, i * w + 16 * u, h - bh + 12 * u + wy * 36 * u, 12 * u, 16 * u, Color("e9c46a", 0.75))
	if harbor:
		_r(ci, 0, h, vp.x, vp.y - h, Color("1c3a5a") if night else Color("4a7a9a"))
		for i in 20:
			_r(ci, fposmod(i * 131.0 + t * 12.0, vp.x), h + 20 * u + fposmod(i * 47.0, vp.y - h), 50 * u, 3 * u, Color(1, 1, 1, 0.2))
		# a freighter with lit portholes, dock cranes, birds: the establishing shot of Little Harbor
		var sx := vp.x * 0.52
		_r(ci, sx, h - 60 * u, 360 * u, 60 * u, Color("2a2e3a"))
		_r(ci, sx + 30 * u, h - 110 * u, 120 * u, 50 * u, Color("c9c2b0"))
		_r(ci, sx + 70 * u, h - 140 * u, 20 * u, 30 * u, Color("c0392b"))
		for i in 9:
			_r(ci, sx + 20 * u + i * 36 * u, h - 40 * u, 8 * u, 8 * u, Color("ffd890") if night or tod == "dusk" else Color("8a9aa8"))
		for k in 3:
			var cx := vp.x * (0.08 + k * 0.17)
			_r(ci, cx, h - 210 * u, 10 * u, 210 * u, Color("14100d"))
			_r(ci, cx - 60 * u, h - 210 * u, 150 * u, 8 * u, Color("14100d"))
			_r(ci, cx + 70 * u, h - 202 * u, 2 * u, 70 * u + sin(t * 0.8 + k) * 6 * u, Color("14100d"))
		if not night:
			birds(ci, vp, t)
		_r(ci, 0, h + (vp.y - h) * 0.55, vp.x, 26 * u, Color("5a4a3a")) # pier planks
		for i in 24:
			_r(ci, i * 60 * u, h + (vp.y - h) * 0.55, 3 * u, 26 * u, Color("3a2a1a"))
		return
	# street: sidewalk, road, shopfronts
	_r(ci, 0, h, vp.x, vp.y - h, Color("2a272e") if night else Color("5a4f4a"))
	_r(ci, 0, h, vp.x, 60 * u, Color("8a8478") if not night else Color("4a4a50")) # sidewalk
	_r(ci, 0, h + 60 * u, vp.x, 6 * u, Color("3a3a40"))
	for i in int(vp.x / (240 * u)) + 1: # shop doors with awnings
		var x := i * 240 * u + 30 * u
		_r(ci, x, h - 170 * u, 160 * u, 170 * u, [Color("8a3a2a"), Color("3a5a6a"), Color("6a5a2a")][i % 3])
		_r(ci, x + 10 * u, h - 150 * u, 60 * u, 150 * u, Color("2a1a10"))
		_r(ci, x + 85 * u, h - 140 * u, 60 * u, 70 * u, Color("ffe08a") if night else Color("a8c8d8"))
		_r(ci, x - 6 * u, h - 188 * u, 172 * u, 22 * u, Color("c0392b") if i % 2 == 0 else Color("e9c46a"))
		var shop: String = ["BODEGA", "FLORIST", "CHICKEN", "BEAUTY", "LIQUOR", "LAUNDRY", "DELI", "PAWN"][i % 8]
		ci.draw_string(ThemeDB.fallback_font, Vector2(x + 6 * u, h - 171 * u), shop, HORIZONTAL_ALIGNMENT_LEFT, -1, int(15 * u), Color("fdf6e3") if i % 2 == 0 else Color("2a1a10"))
		for k in 5: # awning stripes
			_r(ci, x - 6 * u + k * 34 * u, h - 166 * u, 17 * u, 4 * u, Color("fdf6e3", 0.55))
		_r(ci, x + 85 * u, h - 140 * u, 60 * u, 4 * u, Color("2a1a10")) # window frame and an OPEN sign
		_r(ci, x + 92 * u, h - 125 * u, 28 * u, 14 * u, Color("2a1a10"))
		_r(ci, x + 95 * u, h - 122 * u, 22 * u, 8 * u, Color("e0463a") if not night else Color("ff6a5a"))
	var dash := fposmod(t * 0.0, 160.0)
	for i in int(vp.x / (160 * u)) + 2:
		_r(ci, i * 160 * u - dash, vp.y * 0.86, 80 * u, 6 * u, Color("e9c46a", 0.6))
	# streetlamps
	for i in int(vp.x / (520 * u)) + 1:
		var lx := 140 * u + i * 520 * u
		_r(ci, lx, h - 230 * u, 6 * u, 230 * u, Color("0a0808"))
		ci.draw_circle(Vector2(lx + 3 * u, h - 236 * u), 12 * u, Color("ffe9a8") if night else Color("cfc3a0"))
		if night:
			ci.draw_colored_polygon(PackedVector2Array([Vector2(lx + 3 * u, h - 230 * u), Vector2(lx - 90 * u, h + 60 * u), Vector2(lx + 96 * u, h + 60 * u)]), Color("ffe9a8", 0.1))


# ---------- establishing shots for the opening ----------
## Draws a small sprite-ish prop used between lines (steam, smoke, birds). Kept tiny on purpose.
static func birds(ci: CanvasItem, vp: Vector2, t: float) -> void:
	for i in 3:
		var x := fposmod(vp.x * 0.1 + i * 90.0 + t * 30.0, vp.x + 100.0) - 50.0
		var y := vp.y * (0.12 + 0.03 * i) + sin(t * 3 + i) * 6.0
		ci.draw_line(Vector2(x - 8, y), Vector2(x, y + 4 * sin(t * 6 + i)), Color("14100d", 0.7), 2.0)
		ci.draw_line(Vector2(x, y + 4 * sin(t * 6 + i)), Vector2(x + 8, y), Color("14100d", 0.7), 2.0)
