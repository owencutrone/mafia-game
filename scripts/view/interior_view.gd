extends Node2D
## Draws a walkable room from above: floor, walls with a raised edge, furniture boxes,
## people and the player, sorted top to bottom so nearer things overlap farther ones.

const TS := 48.0

var room: Dictionary
var player_pos := Vector2.ZERO
var hover_person := ""
var target_person := ""
var exit_hint := false # the job is elsewhere: pulse the door
var _t := 0.0
var prod: ProductionFloor
var actors: Actors # null in scripted rooms: people then stand on their tile
var _last_pos := Vector2.ZERO
var _facing := 0
var _phase := 0.0
var _moving := false
var _night := 0.0
var _glow := CityGlow.new()
var _prod_refresh := 0.0
var _floor: Node2D # cached layer: walls, floor and (when possible) still furniture (scripts/view/room_floor.gd)
var _static: Array = [] # [bottom_y, furniture, drawn_rect] of the cached pieces
var _font: Font = load("res://assets/fonts/Inter.ttf")
var shell: RoomShell # homes and story rooms ("art": "home"): cached floor and tall walls with real 2D lights
var home := false


func _ready() -> void:
	home = room.get("art", "") in ["home", "biz"] # "biz" = shops and businesses: same shell, BizArt furniture
	if home:
		shell = RoomShell.new()
		add_child(shell)
		shell.set_room(room)


func _process(delta: float) -> void:
	_t += delta
	var d := player_pos - _last_pos
	_moving = d.length() > 0.2
	if _moving:
		_phase += delta * 12.0
		_facing = (3 if d.x > 0 else 2) if absf(d.x) > absf(d.y) else (0 if d.y > 0 else 1)
	_last_pos = player_pos
	if prod == null and room.has("production") and not ProductionFloor.from_biz(Game.facts.get("biz", {}), _site()).is_empty():
		prod = ProductionFloor.new(room.production)
		prod.sfx.connect(func(k: String):
			var fn: String = {"water": "water_plants", "trim": "scissors", "cut": "scissors", "pack": "box_tape", "load": "van_load", "van": "van_drive_off", "spark": "light_flicker", "fix": "crate_stack"}.get(k, "")
			if fn != "" and Audio.has_method(fn): Audio.call(fn))
	if prod != null:
		_prod_refresh -= delta
		if _prod_refresh <= 0.0: # the business state only changes on actions, so 4 times a second is plenty
			_prod_refresh = 0.25
			prod.set_state(ProductionFloor.from_biz(Game.facts.get("biz", {}), _site()), Game.facts.get("hires", {}))
			prod.set_events(Game.facts.get("biz", {}).get("floor_events", []), int(Game.day))
		prod.step(delta)
	# time-of-day mood from the builder's clock (guarded so rooms still work without it)
	if Game.has_method("light"):
		var lc: Color = Game.light()
		modulate = Color.WHITE.lerp(lc, 1.0 if room.get("outdoor", false) else 0.4)
		_night = clampf(1.0 - lc.get_luminance() * 1.1, 0.0, 1.0)
		if home: # the shell lights and tints the room itself
			modulate = Color.WHITE
			shell.tick(_t, lc, _night)
	queue_redraw()


func _site() -> String:
	return Game.location.substr(5) if Game.location.begins_with("site_") else ""


func tile_center(t: Vector2i) -> Vector2:
	return (Vector2(t) + Vector2(0.5, 0.5)) * TS


func _draw() -> void:
	if room.is_empty():
		return
	var size: Vector2i = room.size
	var fc := Color(room.floor)
	var cached := _cache_ok() and not home
	if home:
		HomeWall.live_wall(self, room, _t)
	elif room.get("outdoor", false):
		InteriorStyle.walls(self, room, _t) # animated water and hedges: drawn live
		InteriorStyle.floor(self, room)
	else:
		if _floor == null:
			_floor = load("res://scripts/view/room_floor.gd").new()
			_floor.z_index = -1
			_floor.view = self
			_floor.full = cached
			add_child(_floor)
			if cached:
				_static = _static_furniture()
		if not is_same(_floor.room, room):
			_floor.room = room
			_floor.queue_redraw()
		InteriorStyle.wall_props(self, room, _t)
	if not cached:
		# floor decor (dance floor, puddles) sits under everything
		for d in room.get("decor", []):
			if home and HomeWall.decor(self, d, _t, room):
				continue
			if home and d[1] == "portraits": # these hang on the tall wall, not on the floor
				draw_set_transform(Vector2(0, -100))
				_draw_decor(d)
				draw_set_transform(Vector2.ZERO)
			else:
				_draw_decor(d)
		# the door gap and a mat (a home's shell paints its own)
		if not home:
			draw_door_and_tint(self)
	if exit_hint:
		_draw_exit_hint()
	var items: Array = []
	if prod != null:
		prod.draw_under(self)
		for w in prod.sorted_workers():
			items.append([w[0], "w", w[1]])
	if cached:
		for f in _live_furniture():
			items.append([float(f[0].end.y) * TS, "f", f])
	else:
		for f in room.furniture:
			var r: Rect2i = f[0]
			items.append([float(r.end.y) * TS, "f", f])
	for e in room.extras:
		items.append([extra_px(e).y + 10, "e", e])
	for id in room.people:
		if Game.people[id].alive:
			items.append([person_px(id).y + 10, "p", id])
	items.append([player_pos.y + 10, "me", null])
	items.sort_custom(func(a, b): return a[0] < b[0])
	for it in items:
		match it[1]:
			"f": _draw_furniture(it[2])
			"e": _draw_actor(room.extras.find(it[2]), "e:%d" % room.extras.find(it[2]), extra_px(it[2]), PixelPerson.look_extra(Color(it[2][1]), Color(it[2][2])))
			"p": _draw_person(it[2])
			"w": prod.draw_worker(self, it[2])
			"me": PixelPerson.draw(self, player_pos, PixelPerson.look_for("player"), _facing, _phase, _moving, true)

	if prod != null:
		prod.draw_fx(self)
		_draw_prod_status(Vector2(size.x - 1, 1) * TS)
	if _glow.get_parent() == null:
		add_child(_glow)
	if home:
		HomeWall.overhead(self, room, _t, _night)
	else:
		InteriorStyle.lighting(self, room, _t, _night, _glow)

## Room status badge (top-right): green tick = ready, clock = growing, red ! = nobody working or trouble.
func _draw_prod_status(corner: Vector2) -> void:
	var col := Color("5ac878")
	var txt := "Cooking %d%%" % roundi(prod.growth * 100.0)
	var icon := "clock"
	if prod.burned or prod.raided or prod.breakin:
		col = Color("d84a3a"); txt = "Trouble: check the desk"; icon = "bang"
	elif prod.workers.is_empty():
		col = Color("d84a3a"); txt = "No workers: hire in the Hiring tab"; icon = "bang"
	elif prod.growth >= 0.95:
		txt = "Batch ready"; icon = "tick"
	var w := 40.0 + _font.get_string_size(txt, HORIZONTAL_ALIGNMENT_LEFT, -1, 14).x
	var r := Rect2(corner + Vector2(-w - 8, 6), Vector2(w, 24))
	draw_rect(r, Color(0.05, 0.05, 0.06, 0.82))
	draw_rect(r, col, false, 2.0)
	var c := r.position + Vector2(13, 12)
	draw_circle(c, 8, col)
	match icon:
		"tick":
			draw_polyline(PackedVector2Array([c + Vector2(-4, 0), c + Vector2(-1, 3), c + Vector2(4, -3)]), Color.BLACK, 2.0)
		"bang":
			draw_rect(Rect2(c + Vector2(-1, -5), Vector2(2, 6)), Color.BLACK)
			draw_rect(Rect2(c + Vector2(-1, 3), Vector2(2, 2)), Color.BLACK)
		_:
			draw_polyline(PackedVector2Array([c + Vector2(0, -5), c, c + Vector2(4, 2)]), Color.BLACK, 2.0)
	draw_string(_font, r.position + Vector2(25, 17), txt, HORIZONTAL_ALIGNMENT_LEFT, -1, 14, Color("f0e8d8"))


## The door gap, its mat, and the mood tint laid over the floor (cached with the floor when possible).
func draw_door_and_tint(ci: CanvasItem) -> void:
	var size: Vector2i = room.size
	var ex: Vector2i = room.exit
	var fc := Color(room.floor)
	ci.draw_rect(Rect2(Vector2(ex) * TS, Vector2(TS, TS)), fc.darkened(0.25))
	ci.draw_rect(Rect2(Vector2(ex) * TS + Vector2(6, -6), Vector2(TS - 12, 10)), Pal.RED)
	if room.has("tint"):
		ci.draw_rect(Rect2(Vector2(TS, TS), Vector2(size.x - 2, size.y - 2) * TS), Color(Color(room.tint), 0.28))


## Everything that never moves, painted once into the cached layer (scripts/view/room_floor.gd):
## decor, door mat, tint and still furniture, sorted by bottom edge like the live pass.
func draw_static(ci: CanvasItem) -> void:
	for d in room.get("decor", []):
		_draw_decor(d, ci)
	draw_door_and_tint(ci)
	for e in _static:
		_draw_furniture(e[1], ci)


## Rooms with a production floor or a dancing floor, and outdoor yards, keep the plain live path.
func _cache_ok() -> bool:
	if room.get("outdoor", false) or room.has("production"):
		return false
	for d in room.get("decor", []):
		if d[1] == "dance":
			return false
	return true


## [bottom_y, furniture, drawn_rect] for every furniture piece that has no animation, bottom edge first.
func _static_furniture() -> Array:
	var out: Array = []
	for f in room.furniture:
		if BizArt.is_live(str(f[1]), str(Game.location)):
			continue
		var r: Rect2i = f[0]
		var box := Rect2(Vector2(r.position) * TS + Vector2(-6, -90), Vector2(r.size) * TS + Vector2(12, 90))
		out.append([float(r.end.y) * TS, f, box])
	out.sort_custom(func(a, b): return a[0] < b[0])
	return out


## Animated furniture, plus any still piece an actor stands behind (redrawn over them so they
## are hidden correctly), plus later pieces overlapping a redrawn one.
func _live_furniture() -> Array:
	var out: Array = []
	for f in room.furniture:
		if BizArt.is_live(str(f[1]), str(Game.location)):
			out.append(f)
	var actors_at: Array = [[player_pos.y + 10, player_pos]]
	for e in room.extras:
		var p := extra_px(e)
		actors_at.append([p.y + 10, p])
	for id in room.people:
		if Game.people[id].alive:
			var q := person_px(id)
			actors_at.append([q.y + 10, q])
	var flagged: Array = []
	for e in _static:
		var hit := false
		for a in actors_at:
			if a[0] < e[0] and e[2].intersects(Rect2(a[1] + Vector2(-20, -66), Vector2(40, 84))):
				hit = true
				break
		if not hit:
			for g in flagged:
				if g[2].intersects(e[2]):
					hit = true
					break
		if hit:
			flagged.append(e)
			out.append(e[1])
	return out


func _draw_furniture(f: Array, ci: CanvasItem = self) -> void:
	var r: Rect2i = f[0]
	if room.get("art", "") == "home" and HomeArt.draw(ci, f[1], r, _t, room):
		return
	if InteriorStyle.prop(ci, f[1], r, _t):
		return
	var k: Array = Interiors.KINDS[f[1]]
	var c := Color(k[0])
	var h: float = k[1] * 0.6
	var rect := Rect2(Vector2(r.position) * TS + Vector2(3, 2), Vector2(r.size) * TS - Vector2(6, 2 + h))
	Pal.box(ci, rect, c, h)
	if InteriorStyle.detail(ci, f[1], rect, c, h, r.size, _t):
		return
	match f[1]:
		"crates":
			for y in r.size.y:
				for x in r.size.x:
					var cr := Rect2(rect.position + Vector2(x, y) * Vector2(rect.size.x / r.size.x, rect.size.y / r.size.y), Vector2(rect.size.x / r.size.x, rect.size.y / r.size.y)).grow(-3)
					ci.draw_rect(cr, c.darkened(0.15), false, 2)
					ci.draw_line(cr.position, cr.end, c.darkened(0.15), 2)
		"stove":
			for i in r.size.x:
				ci.draw_circle(rect.position + Vector2(TS * (i + 0.5), rect.size.y / 2), 8, Color("2a2a2e"))
				ci.draw_arc(rect.position + Vector2(TS * (i + 0.5), rect.size.y / 2), 8, 0, TAU, 16, Color("e76f51", 0.7), 2)
				for q in 3: # steam off the pots
					var sy := fmod(_t * 14.0 + q * 11.0 + i * 5.0, 30.0)
					ci.draw_circle(rect.position + Vector2(TS * (i + 0.5) + sin(_t * 2.0 + q + i) * 3.0, rect.size.y / 2 - 8 - sy), 2.5 + sy * 0.07, Color(1, 1, 1, 0.55 - sy / 60.0))
		"sink":
			ci.draw_rect(rect.grow(-6), Color("6f8a96"))
		"table":
			for i in 3:
				ci.draw_circle(rect.position + Vector2(20 + i * 50, rect.size.y / 2), 7, Color("f4ead5"))
		"bar":
			for i in int(r.size.x * 2):
				var bx := rect.position.x + 14 + i * 24.0
				ci.draw_rect(Rect2(bx, rect.position.y + 2, 6, 10), Color.from_hsv(fmod(i * 0.13, 1.0), 0.5, 0.9, 0.85))
		"booth":
			ci.draw_rect(rect.grow(-8), c.darkened(0.2))
			ci.draw_circle(rect.get_center(), 9, Color("d4a24c"))
		"couch":
			ci.draw_rect(Rect2(rect.position, Vector2(rect.size.x, 10)), c.lightened(0.15))
		"stage":
			ci.draw_rect(rect.grow(-6), c.lightened(0.15 + 0.1 * sin(_t * 3.0)))
		"speaker":
			ci.draw_circle(rect.position + rect.size / 2, rect.size.x * 0.32, Color("0f0f12"))
			ci.draw_circle(rect.position + rect.size / 2, rect.size.x * 0.12 + sin(_t * 12.0) * 1.5, Color("55555a"))
		"jukebox":
			var hue := fmod(_t * 0.4, 1.0)
			ci.draw_rect(rect.grow(-5), Color.from_hsv(hue, 0.6, 1.0, 0.75))
		"dumpster":
			ci.draw_rect(Rect2(rect.position, Vector2(rect.size.x, 8)), c.darkened(0.3))
		"barrels":
			for i in r.size.x * r.size.y:
				ci.draw_circle(rect.position + Vector2(20 + i * 40.0, rect.size.y / 2), 14, c.lightened(0.1))
		"fence":
			for x in range(0, int(rect.size.x), 12):
				ci.draw_line(rect.position + Vector2(x, 0), rect.position + Vector2(x, rect.size.y), c.darkened(0.35), 2)
		"shrine":
			for i in 3:
				ci.draw_rect(Rect2(rect.position + Vector2(30 + i * 60, 2), Vector2(6, 12)), Color("f4ead5"))
				ci.draw_circle(rect.position + Vector2(33 + i * 60, 0), 4 + sin(_t * 9.0 + i) * 1.2, Color("e9c46a"))
		"long_table":
			for i in 8:
				ci.draw_circle(rect.position + Vector2(26 + i * 44.0, rect.size.y / 2), 8, Color("f4ead5"))
		"truck":
			ci.draw_rect(Rect2(rect.position + Vector2(rect.size.x - 44, 4), Vector2(38, rect.size.y - 8)), c.lightened(0.2))


## People turn to look at you when you are close; otherwise they face down.
func _face_player(at: Vector2) -> int:
	var d := player_pos - at
	if d.length() > 110.0:
		return 0
	return (3 if d.x > 0 else 2) if absf(d.x) > absf(d.y) + 10 else (0 if d.y > 0 else 1)


func person_px(id: String) -> Vector2:
	if actors != null and actors.actors.has("p:" + id):
		return actors.actors["p:" + id].pos
	return tile_center(room.people[id])


func extra_px(e: Array) -> Vector2:
	if actors != null:
		var i: int = room.extras.find(e)
		if actors.actors.has("e:%d" % i):
			return actors.actors["e:%d" % i].pos
	return tile_center(e[0])


## Draw one walking/working person: faces the player when close, else what they are doing.
func _draw_actor(_i: int, key: String, p: Vector2, look: Dictionary) -> void:
	var a: Dictionary = actors.get_actor(key) if actors != null else {}
	if a.is_empty():
		PixelPerson.draw(self, p, look, _face_player(p))
		return
	var near: bool = player_pos.distance_to(p) <= 110.0 and not a.moving
	PixelPerson.draw(self, p, look, _face_player(p) if near else a.face, a.phase, a.moving)
	if not a.moving:
		_draw_activity(a.act, p)


func _draw_activity(act: String, p: Vector2) -> void:
	var cream := Color("f4ead5")
	match act:
		"cook", "smoke":
			for i in 3:
				var y := fmod(_t * 18.0 + i * 13.0, 38.0)
				draw_circle(p + Vector2(12 + sin(_t * 2.0 + i) * 3.0, -26 - y), 3.0 + y * 0.06, Color(0.9, 0.9, 0.9, 0.8 - y / 50.0))
		"wash", "prep", "work", "stock", "check", "paperwork", "count":
			var s := sin(_t * 7.0) * 7.0
			draw_line(p + Vector2(10, -16), p + Vector2(14 + s, -26), cream, 3.0)
		"eat", "drink":
			draw_circle(p + Vector2(9, -34 + sin(_t * 2.5) * 4.0), 3.5, Color("e9c46a") if act == "drink" else cream)
		"talk":
			for i in 3:
				var on := int(_t * 2.0) % 4 > i
				draw_circle(p + Vector2(-8 + i * 8, -58), 2.5, Color(1, 1, 1, 0.9 if on else 0.25))
		"sing", "music":
			draw_string(_font, p + Vector2(10, -48 - fmod(_t * 12.0, 14.0)), "~", HORIZONTAL_ALIGNMENT_LEFT, -1, 20, Color("ffd88a"))
		"play":
			draw_rect(Rect2(p + Vector2(8, -24 + sin(_t * 3.0) * 2.0), Vector2(7, 10)), cream)


func _draw_exit_hint() -> void:
	var p := tile_center(room.exit)
	var ph := fposmod(_t * 0.9, 1.0)
	draw_arc(p, 12.0 + 26.0 * ph, 0.0, TAU, 28, Color(1, 0.82, 0.29, 1.0 - ph), 3.0, true)
	draw_arc(p, 14.0, 0.0, TAU, 28, Color(1, 0.82, 0.29, 0.9), 3.0, true)
	draw_string(_font, p + Vector2(-16, -22 - 3.0 * sin(_t * 4.0)), "EXIT", HORIZONTAL_ALIGNMENT_LEFT, -1, 14, Color(1, 0.82, 0.29))


func _draw_person(id: String) -> void:
	var d: Dictionary = Game.PEOPLE[id]
	var p := person_px(id)
	_draw_actor(0, "p:" + id, p, PixelPerson.look_for(id))
	var show_name := id == hover_person or id == target_person
	if show_name:
		var n: String = d.name
		var w := _font.get_string_size(n, HORIZONTAL_ALIGNMENT_LEFT, -1, 14).x + 12
		var pos := p + Vector2(-w / 2, -70)
		draw_rect(Rect2(pos, Vector2(w, 20)), Color(0.1, 0.07, 0.05, 0.85))
		draw_string(_font, pos + Vector2(6, 15), n, HORIZONTAL_ALIGNMENT_LEFT, -1, 14, Pal.INK)
	if id == target_person:
		var pr := fposmod(_t * 0.9, 1.0)
		draw_arc(p + Vector2(0, 6), 14.0 + 22.0 * pr, 0.0, TAU, 28, Color(1, 0.82, 0.29, 1.0 - pr), 3.0, true)
		var bob := sin(_t * 4.0) * 3.0
		var tip := p + Vector2(0, -74 + bob)
		draw_colored_polygon(PackedVector2Array([tip, tip + Vector2(-9, -13), tip + Vector2(9, -13)]), Pal.LINE)


func _draw_decor(d: Array, ci: CanvasItem = self) -> void:
	var r: Rect2i = d[0]
	match d[1]:
		"dance":
			for y in r.size.y:
				for x in r.size.x:
					var hue := fmod(0.75 + 0.1 * sin(_t * 2.0 + x + y * 1.3), 1.0)
					var on := (int(_t * 2.0) + x + y) % 2 == 0
					ci.draw_rect(Rect2((Vector2(r.position) + Vector2(x, y)) * TS, Vector2(TS, TS)), Color.from_hsv(hue, 0.7, 0.8 if on else 0.55, 0.55))
		"path":
			for y in r.size.y:
				for x in r.size.x:
					var o := (Vector2(r.position) + Vector2(x, y)) * TS
					ci.draw_rect(Rect2(o + Vector2(3, 3), Vector2(TS - 6, TS - 6)), Color("b8a888", 0.8))
					ci.draw_rect(Rect2(o + Vector2(3, TS - 6), Vector2(TS - 6, 3)), Color("8a7a5a", 0.8))
		"road":
			for x in range(r.position.x * 2, r.end.x * 2):
				ci.draw_rect(Rect2(Vector2(x * TS / 2.0 + 6, (r.position.y + r.size.y * 0.5) * TS - 2), Vector2(TS / 4.0, 4)), Color("e9c46a", 0.8))
			ci.draw_rect(Rect2(Vector2(r.position) * TS + Vector2(0, 3), Vector2(r.size.x * TS, 3)), Color("f4ead5", 0.35))
			ci.draw_rect(Rect2(Vector2(r.position.x * TS, r.end.y * TS - 6), Vector2(r.size.x * TS, 3)), Color("f4ead5", 0.35))
		"rug":
			ci.draw_rect(Rect2(Vector2(r.position) * TS, Vector2(r.size) * TS), Color("8a2a2a", 0.55))
		"empty_chair":
			var c := tile_center(r.position)
			ci.draw_rect(Rect2(c - Vector2(13, 13), Vector2(26, 26)), Color("6b4a2a"))
			ci.draw_rect(Rect2(c - Vector2(13, 13), Vector2(26, 5)), Color("3b2417"))
		"portraits":
			var i := 0
			for id in Game.PEOPLE:
				if Game.people.has(id) and not Game.people[id].alive:
					var x := (r.position.x + i * 2) * TS + 8
					ci.draw_rect(Rect2(x, TS + 6, 62, 74), Color("d4a24c"))
					ci.draw_rect(Rect2(x + 6, TS + 12, 50, 62), Color("2b2018"))
					ci.draw_circle(Vector2(x + 31, TS + 38), 14, Color(Game.PEOPLE[id].skin))
					ci.draw_rect(Rect2(x + 14, TS + 52, 34, 22), Color(Game.PEOPLE[id].suit))
					ci.draw_string(_font, Vector2(x - 8, TS + 96), Game.PEOPLE[id].name.get_slice(" ", 0), HORIZONTAL_ALIGNMENT_CENTER, 78, 13, Pal.INK)
					i += 1
			if i == 0:
				ci.draw_string(_font, Vector2(r.position.x * TS, TS + 40), "No one yet. Keep it that way.", HORIZONTAL_ALIGNMENT_LEFT, -1, 16, Pal.INK)
		"puddle":
			ci.draw_rect(Rect2(Vector2(r.position) * TS + Vector2(6, 10), Vector2(r.size) * TS - Vector2(12, 20)), Color("2a3a4a", 0.7))
