class_name WaypointLayer
extends Node2D
## Draws the objective and waypoint on the city map, above the fog of war: a pulsing beacon with a light
## beam on each target, and a dotted route along the roads from you to it. Never takes input.
## Unknown parts of town only get a hazy "?" ring (no exact spot, no route).

const TS := 48.0

var city: City
var view: Node2D
var targets: Array = []
var routes := {} # target id -> Array of tiles (empty when not shown)
var _nbrs := {}
var _key := ""
var _t := 0.0


func setup(c: City, v: Node2D) -> void:
	city = c
	view = v
	_nbrs = Territory.neighbors(c)
	z_index = 5
	Game.changed.connect(func(): _key = "")


func _process(delta: float) -> void:
	_t += delta
	if city == null:
		return
	var me: Vector2i = view.tile_at(view.player_pos)
	var wp := Waypoint.custom()
	var key := "%s|%s|%s|%s" % [me, Game.job.get("place", ""), Game.job.get("person", ""), wp.get("tile", "")]
	if key != _key:
		_key = key
		targets = Waypoint.targets(city, _nbrs)
		routes.clear()
		for t in targets:
			routes[t.id] = Waypoint.route(city, me, t.dest) if t.known else []
	queue_redraw()


func _draw() -> void:
	if city == null:
		return
	var zoom: float = get_canvas_transform().get_scale().x
	var s := clampf(0.9 / zoom, 1.0, 3.2) # beacons stay readable when zoomed out
	for t in targets:
		var col: Color = t.color
		var r: Array = routes.get(t.id, [])
		if r.size() > 1:
			_draw_route(r, col, s)
		if t.known:
			_beacon(t.marker * TS, col, s, t.kind == "job")
		else:
			_fuzzy(t.area * TS, col, s)


func _draw_route(r: Array, col: Color, s: float) -> void:
	var pts := PackedVector2Array([view.player_pos])
	for tile in r:
		pts.append((Vector2(tile) + Vector2(0.5, 0.5)) * TS)
	draw_polyline(pts, Color(0, 0, 0, 0.45), 9.0 * s)
	draw_polyline(pts, Color(col.r, col.g, col.b, 0.55), 5.0 * s)
	# bright pulses run along the road toward the target
	var n := pts.size()
	for i in range(1, n):
		var ph := fposmod(float(i) * 0.25 - _t * 2.0, 1.0)
		if ph < 0.5:
			draw_circle(pts[i], (4.0 + 3.0 * ph) * s, Color(1, 1, 0.85, 0.9))


func _beacon(p: Vector2, col: Color, s: float, job: bool) -> void:
	var pulse := 0.5 + 0.5 * sin(_t * 3.2)
	# light beam
	for i in 6:
		var h := 150.0 * s * (1.0 - float(i) / 6.0)
		draw_rect(Rect2(p + Vector2(-9.0 * s - i, -h), Vector2((18.0 * s + i * 2.0), h)), Color(col.r, col.g, col.b, 0.05 + 0.02 * i))
	# ground rings
	for k in 2:
		var ph := fposmod(_t * 0.9 + k * 0.5, 1.0)
		_ring(p, (14.0 + 40.0 * ph) * s, Color(col.r, col.g, col.b, 0.8 * (1.0 - ph)), 3.0 * s)
	_ring(p, 16.0 * s, Color(0, 0, 0, 0.6), 7.0 * s)
	_ring(p, 16.0 * s, col, 4.0 * s)
	# diamond (job) or flag-pin (waypoint) floating above
	var top := p + Vector2(0, -(86.0 + 8.0 * pulse) * s)
	var sz := 15.0 * s
	var d := PackedVector2Array([top + Vector2(0, -sz), top + Vector2(sz * 0.8, 0), top + Vector2(0, sz), top + Vector2(-sz * 0.8, 0)])
	var shadow := PackedVector2Array()
	for q in d:
		shadow.append(q + Vector2(3, 4) * s)
	draw_colored_polygon(shadow, Color(0, 0, 0, 0.4))
	draw_colored_polygon(d, col)
	draw_polyline(PackedVector2Array([d[0], d[1], d[2], d[3], d[0]]), Retro.INK, 3.0 * s)
	if job:
		draw_circle(top, sz * 0.25, Retro.INK)


func _fuzzy(p: Vector2, col: Color, s: float) -> void:
	var pulse := 0.5 + 0.5 * sin(_t * 2.0)
	_ring(p, (70.0 + 10.0 * pulse) * s, Color(col.r, col.g, col.b, 0.35), 5.0 * s)
	_ring(p, 40.0 * s, Color(col.r, col.g, col.b, 0.5), 3.0 * s)
	var f := ThemeDB.fallback_font
	draw_string(f, p + Vector2(-14.0 * s, 16.0 * s), "?", HORIZONTAL_ALIGNMENT_LEFT, -1, int(56.0 * s), Color(col.r, col.g, col.b, 0.9))


func _ring(p: Vector2, r: float, col: Color, w: float) -> void:
	draw_arc(p, r, 0.0, TAU, 40, col, w, true)
