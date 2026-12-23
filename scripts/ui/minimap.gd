class_name Minimap
extends Control
## Corner map of the whole city: blocks tinted by who holds them (Turf/Territory), fog of war
## (unknown = dark, rumored = hazy), highways, stations, you (blinking) and the camera's view box.
## Click or drag on it to move the camera there.

const TS := 48.0
const SC := 1.9 # minimap pixels per tile
const PAD := 8.0

var city: City
var cam: Camera2D
var view: Node2D
var _info := {}
var _nbrs := {}
var _t := 0.0
var _redraw_in := 0.0
var _cam_key := Vector3.ZERO
var waypoints: WaypointLayer # targets and routes to mark (set by the city scene)

signal waypoint_requested(tile: Vector2i) # right-click on the minimap


func setup(c: City, camera: Camera2D, city_view: Node2D) -> void:
	city = c
	cam = camera
	view = city_view
	_nbrs = Territory.neighbors(c)
	custom_minimum_size = Vector2(City.W * SC + PAD * 2, City.H * SC + PAD * 2 + 18)
	size = custom_minimum_size
	mouse_filter = Control.MOUSE_FILTER_STOP
	Game.changed.connect(refresh)
	refresh()


func refresh() -> void:
	if city != null:
		_info = Territory.snapshot(city)
	queue_redraw()


func _process(delta: float) -> void:
	_t += delta
	if not visible:
		return
	# The whole-city map is a lot to repaint: 12 times a second is plenty for the blinking and pulsing,
	# and the camera box redraws at once when the view moves.
	_redraw_in -= delta
	var cam_key := Vector3(cam.position.x, cam.position.y, cam.zoom.x) if cam != null else Vector3.ZERO
	if _redraw_in <= 0.0 or cam_key != _cam_key:
		_redraw_in = 1.0 / 12.0
		_cam_key = cam_key
		queue_redraw()


func _gui_input(e: InputEvent) -> void:
	if cam == null:
		return
	if e is InputEventMouseButton and e.pressed and e.button_index == MOUSE_BUTTON_RIGHT:
		var wt: Vector2 = ((e.position - Vector2(PAD, PAD + 16)) / SC).floor()
		waypoint_requested.emit(Vector2i(clampi(int(wt.x), 0, City.W - 1), clampi(int(wt.y), 0, City.H - 3)))
		accept_event()
		return
	if (e is InputEventMouseButton and e.pressed and e.button_index == MOUSE_BUTTON_LEFT) or (e is InputEventMouseMotion and e.button_mask & MOUSE_BUTTON_MASK_LEFT):
		var local: Vector2 = (e.position - Vector2(PAD, PAD + 16)) / SC
		cam.set("follow", false)
		cam.position = local.clamp(Vector2.ZERO, Vector2(City.W, City.H)) * TS
		accept_event()


func _p(tile: Vector2) -> Vector2:
	return Vector2(PAD, PAD + 16) + tile * SC


func _draw() -> void:
	if city == null:
		return
	draw_style_box(Retro.box(Retro.BG, Retro.EDGE, 6, 4), Rect2(Vector2.ZERO, size))
	var f := ThemeDB.fallback_font
	draw_string(f, Vector2(PAD, 15), "CITY MAP  ·  right-click: waypoint", HORIZONTAL_ALIGNMENT_LEFT, -1, 12, Retro.EDGE)
	var land_h: float = City.BH * City.BLOCK
	draw_rect(Rect2(_p(Vector2(0, land_h)), Vector2(City.W, City.H - land_h) * SC), Pal.WATER)
	for by in City.BH:
		for bx in City.BW:
			var k := city.district_key(Vector2i(bx, by))
			var dist: Dictionary = City.DISTRICTS[k]
			var col := Color(dist.ground).lightened(0.15)
			var owner: String = _info.get(k, {}).get("owner", "")
			if owner != "":
				col = col.lerp(Territory.gang_color(owner), 0.6)
			var kn := Game.knowledge(k, _nbrs)
			if kn == 0:
				col = Color(0.07, 0.06, 0.05)
			elif kn == 1:
				col = col.lerp(Color(0.12, 0.11, 0.1), 0.55)
			draw_rect(Rect2(_p(Vector2(bx, by) * City.BLOCK + Vector2(0.5, 0.5)), Vector2.ONE * (City.BLOCK - 0.4) * SC), col)
	# highways
	for hyl: int in City.HWY_YS:
		draw_rect(Rect2(_p(Vector2(0, hyl)), Vector2(City.W * SC, 1.6)), Retro.EDGE.darkened(0.2))
	for hxl: int in City.HWY_XS:
		draw_rect(Rect2(_p(Vector2(hxl, 0)), Vector2(1.6, land_h * SC)), Retro.EDGE.darkened(0.2))
	for id in city.stations():
		var pl: Dictionary = city.places[id]
		if Game.knows_district(city.district_key(Vector2i(pl.rect.position) / City.BLOCK)):
			draw_rect(Rect2(_p(Vector2(pl.door)) - Vector2(1.5, 1.5), Vector2(3, 3)), Color("2a6fd6") if pl.station == "subway" else Color("2f9d57"))
	# landmarks: the casino (famous, always shown) and any pinned place in a part of town you know
	for id in LandmarkPins.PINS:
		if not city.places.has(id):
			continue
		var lp: Dictionary = city.places[id]
		var famous := LandmarkPins.is_famous(id)
		if not famous and Game.knowledge(city.district_key(Vector2i(lp.rect.position) / City.BLOCK), _nbrs) != 2:
			continue
		var lat: Vector2 = _p(Vector2(lp.rect.get_center()))
		if famous:
			var pulse := 0.5 + 0.5 * sin(_t * 3.0)
			draw_circle(lat, 6.5 + pulse * 2.0, Color(0.91, 0.77, 0.42, 0.3))
			draw_circle(lat, 4.5, Retro.INK)
			draw_circle(lat, 3.3, Color("e9c46a"))
			draw_string(f, lat + Vector2(7, 4), "Casino", HORIZONTAL_ALIGNMENT_LEFT, -1, 11, Color("e9c46a"))
		else:
			draw_rect(Rect2(lat - Vector2(2, 2), Vector2(4, 4)), Retro.INK)
			draw_rect(Rect2(lat - Vector2(1.2, 1.2), Vector2(2.4, 2.4)), LandmarkPins.PINS[id][1].lightened(0.3))
	# objective and waypoint: route line, then a pulsing pin
	if waypoints != null:
		for t in waypoints.targets:
			var col: Color = t.color
			var r: Array = waypoints.routes.get(t.id, [])
			if r.size() > 1:
				var pts := PackedVector2Array()
				for tile in r:
					pts.append(_p(Vector2(tile) + Vector2(0.5, 0.5)))
				draw_polyline(pts, Color(0, 0, 0, 0.6), 3.5)
				draw_polyline(pts, col, 1.8)
			var at: Vector2 = _p(t.marker if t.known else t.area)
			var pr := 5.0 + 3.0 * fposmod(_t * 1.2, 1.0)
			draw_arc(at, pr, 0.0, TAU, 20, Color(col.r, col.g, col.b, 1.0 - fposmod(_t * 1.2, 1.0)), 1.5)
			draw_circle(at, 4.2, Retro.INK)
			draw_circle(at, 3.0, col if t.known else Color(col.r, col.g, col.b, 0.5))
	# the camera's view and you
	if cam != null:
		var half := get_viewport_rect().size / cam.zoom.x / TS / 2.0
		var c := cam.get_screen_center_position() / TS
		draw_rect(Rect2(_p(c - half), half * 2.0 * SC), Color(1, 1, 1, 0.8), false, 1.0)
	if view != null and view.pursuit != null:
		for cop in view.pursuit.cops: # patrol cars flash red and blue while you are wanted
			var cp: Vector2 = _p(cop.car.pos / TS)
			draw_circle(cp, 2.4, Color("2a6fd6") if fmod(_t, 0.5) < 0.25 else Color("d62828"))
		for b in view.pursuit.blocks:
			draw_rect(Rect2(_p(b.pos / TS) - Vector2(2.5, 2.5), Vector2(5, 5)), Color("ffd23f"))
	if view != null:
		var me: Vector2 = _p(view.player_pos / TS)
		if fmod(_t, 1.0) < 0.65:
			draw_circle(me, 3.2, Retro.HOT)
		draw_circle(me, 1.6, Color.WHITE)
