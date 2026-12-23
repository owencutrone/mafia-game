class_name LandmarkPins
extends Node2D
## Map pins for the places you must be able to find: a shield on a pole with a little icon and a name chip.
## Drawn above the fog of war (the casino is famous, so it shows even in parts of town you haven't found),
## sized up when zoomed out, and at night the casino throws searchlights into the sky.
## Never takes input.

const TS := 48.0
const GOLD := Color("e9c46a")
const RED := Color("c4473a")
const CREAM := Color("f4ead5")
const INK := Color("2a1d14")

## Places everybody in town knows about: pinned, listed in the phone and routable even in fog.
const FAMOUS := ["casino"]
## id -> [icon, shield colour]. Other pins only show once you know that part of town.
const PINS := {
	"casino": ["horseshoe", Color("c4473a")],
	"lucia": ["fork", Color("5a9a4a")],
	"home": ["house", Color("4aa8ff")],
	"docks": ["anchor", Color("6e8a9a")],
	"cityhall": ["dome", Color("b8b0a0")],
	"church": ["cross", Color("e9e2cf")],
	"police": ["star", Color("2f4f9a")],
	"club": ["note", Color("8a4ac0")],
	"karaoke": ["note", Color("d04a8a")],
	"dealer": ["dollar", Color("2a9d8f")],
	"arms": ["dollar", Color("6a6a74")],
	"funeral": ["cross", Color("3a3a44")],
}

var city: City
var view: Node2D
var _nbrs := {}
var _t := 0.0


func setup(c: City, v: Node2D) -> void:
	city = c
	view = v
	_nbrs = Territory.neighbors(c)
	z_index = 4 # above the fog, below the waypoint beacons


static func is_famous(pid: String) -> bool:
	return pid in FAMOUS


func _process(delta: float) -> void:
	_t += delta
	queue_redraw()


func _draw() -> void:
	if city == null:
		return
	var zoom: float = get_canvas_transform().get_scale().x
	var s := clampf(0.85 / zoom, 0.9, 2.8)
	var vr: Rect2 = get_canvas_transform().affine_inverse() * get_viewport_rect()
	var night: float = view.night
	var me: Vector2 = view.player_pos
	for id in PINS:
		if not city.places.has(id):
			continue
		var pl: Dictionary = city.places[id]
		var known := Game.knowledge(city.district_key(Vector2i(pl.rect.position) / City.BLOCK), _nbrs) == 2
		if not known and not is_famous(id):
			continue
		var c := Vector2(pl.rect.get_center()) * TS
		if id == "casino" and night > 0.25:
			_searchlights(c + Vector2(0, -20), night)
		if not vr.grow(160.0 * s).has_point(c):
			continue
		var near := me.distance_to(c) < 14.0 * TS
		# zoomed in the roof art speaks for itself; keep pins for far views, near places and the casino
		if zoom > 1.15 and not near and id != "casino":
			continue
		if zoom > 1.15 and id != "casino" and near:
			_chip(c + Vector2(0, -34), pl.name, 0.9, id == "casino")
			continue
		_pin(c, s, id, pl.name, near or zoom < 0.7 or id == "casino")
	if Game.facts.has("biz"): # your own depots (always pinned: you own them)
		var wb: Dictionary = Game.facts.biz
		for i in Warehouses.count(wb):
			var pid: String = Warehouses.PLACES[i]
			if not city.places.has(pid):
				continue
			var dc := Vector2(city.places[pid].rect.get_center()) * TS
			if not vr.grow(160.0 * s).has_point(dc):
				continue
			if zoom > 1.15:
				if me.distance_to(dc) < 14.0 * TS:
					_chip(dc + Vector2(0, -34), "Depot: " + str(Warehouses.DEPOTS[i]["name"]), 0.9, false)
				continue
			_pin(dc, s, pid, "Depot: " + str(Warehouses.DEPOTS[i]["name"]), true, ["crate", Color("c06a3a")])


func _pin(c: Vector2, s: float, id: String, nm: String, show_name: bool, spec_in: Array = []) -> void:
	var spec: Array = spec_in if not spec_in.is_empty() else PINS[id]
	var col: Color = spec[1]
	var famous := id == "casino"
	var bob := sin(_t * 2.4 + c.x) * 2.5 * s if famous else 0.0
	var top := c + Vector2(0, -(46.0 + (14.0 if famous else 0.0)) * s + bob)
	# pole and ground shadow
	draw_line(c + Vector2(0, -6 * s), top + Vector2(0, 14 * s), Color(0, 0, 0, 0.5), 5.0 * s)
	draw_line(c + Vector2(0, -6 * s), top + Vector2(0, 14 * s), CREAM, 2.5 * s)
	if famous:
		var pulse := 0.5 + 0.5 * sin(_t * 3.0)
		for i in 3:
			draw_circle(c, (46.0 + i * 16.0 + pulse * 10.0) * s, Color(GOLD.r, GOLD.g, GOLD.b, 0.07))
	# shield
	var w := 15.0 * s * (1.25 if famous else 1.0)
	var h := 17.0 * s * (1.25 if famous else 1.0)
	var pts := PackedVector2Array([top + Vector2(-w, -h), top + Vector2(w, -h), top + Vector2(w, h * 0.3), top + Vector2(0, h), top + Vector2(-w, h * 0.3)])
	var sh := PackedVector2Array()
	for p in pts:
		sh.append(p + Vector2(3, 4) * s)
	draw_colored_polygon(sh, Color(0, 0, 0, 0.4))
	draw_colored_polygon(pts, col)
	var line := pts.duplicate()
	line.append(pts[0])
	draw_polyline(line, GOLD if famous else INK, (3.5 if famous else 2.5) * s)
	_icon(spec[0], top + Vector2(0, -2 * s), 10.0 * s * (1.25 if famous else 1.0))
	if show_name:
		_chip(top + Vector2(0, h + 12 * s), nm, s, famous)


## A name plate (always readable, no matter how far out the camera is).
func _chip(p: Vector2, text: String, s: float, gold: bool) -> void:
	var f := ThemeDB.fallback_font
	var fs := int(15.0 * s)
	var tw := f.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x + 14.0 * s
	var r := Rect2(p - Vector2(tw / 2, 10 * s), Vector2(tw, 20 * s))
	draw_rect(Rect2(r.position + Vector2(3, 3) * s, r.size), Color(0, 0, 0, 0.45))
	draw_rect(r, INK)
	draw_rect(r.grow(-1.5 * s), GOLD if gold else CREAM.darkened(0.1), false, 1.5 * s)
	draw_string(f, r.position + Vector2(7 * s, 15 * s), text, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, GOLD if gold else CREAM)


func _icon(kind: String, c: Vector2, u: float) -> void:
	var ink := CREAM
	match kind:
		"horseshoe":
			draw_arc(c + Vector2(0, 1) * u / 10.0, u * 0.7, 0.0, PI, 14, GOLD, u * 0.38)
			draw_rect(Rect2(c.x - u * 0.95, c.y - u * 0.55, u * 0.38, u * 0.55), GOLD)
			draw_rect(Rect2(c.x + u * 0.57, c.y - u * 0.55, u * 0.38, u * 0.55), GOLD)
			draw_rect(Rect2(c.x - u * 0.95, c.y - u * 0.55, u * 0.38, u * 0.18), CREAM)
			draw_rect(Rect2(c.x + u * 0.57, c.y - u * 0.55, u * 0.38, u * 0.18), CREAM)
		"house":
			draw_colored_polygon(PackedVector2Array([c + Vector2(-u, -u * 0.1), c + Vector2(0, -u * 0.9), c + Vector2(u, -u * 0.1)]), ink)
			draw_rect(Rect2(c.x - u * 0.7, c.y - u * 0.1, u * 1.4, u * 0.9), ink)
		"cross":
			draw_rect(Rect2(c.x - u * 0.18, c.y - u * 0.9, u * 0.36, u * 1.8), INK if ink == CREAM and false else ink)
			draw_rect(Rect2(c.x - u * 0.6, c.y - u * 0.4, u * 1.2, u * 0.36), ink)
		"star":
			var pts := PackedVector2Array()
			for i in 10:
				var a := -PI / 2 + i * PI / 5
				pts.append(c + Vector2(cos(a), sin(a)) * u * (0.95 if i % 2 == 0 else 0.42))
			draw_colored_polygon(pts, GOLD)
		"anchor":
			draw_line(c + Vector2(0, -u * 0.8), c + Vector2(0, u * 0.7), ink, u * 0.22)
			draw_line(c + Vector2(-u * 0.5, -u * 0.35), c + Vector2(u * 0.5, -u * 0.35), ink, u * 0.2)
			draw_arc(c + Vector2(0, u * 0.1), u * 0.7, 0.2, PI - 0.2, 10, ink, u * 0.22)
		"dome":
			draw_arc(c + Vector2(0, u * 0.3), u * 0.8, PI, TAU, 12, ink, u * 0.5)
			draw_rect(Rect2(c.x - u * 0.9, c.y + u * 0.3, u * 1.8, u * 0.4), ink)
			draw_line(c + Vector2(0, -u * 0.5), c + Vector2(0, -u * 1.0), GOLD, u * 0.15)
		"note":
			draw_circle(c + Vector2(-u * 0.25, u * 0.5), u * 0.38, ink)
			draw_rect(Rect2(c.x + u * 0.05, c.y - u * 0.85, u * 0.2, u * 1.4), ink)
			draw_rect(Rect2(c.x + u * 0.05, c.y - u * 0.85, u * 0.7, u * 0.3), ink)
		"dollar":
			draw_string(ThemeDB.fallback_font, c + Vector2(-u * 0.45, u * 0.5), "$", HORIZONTAL_ALIGNMENT_LEFT, -1, int(u * 1.7), GOLD)
		"crate":
			draw_rect(Rect2(c.x - u * 0.8, c.y - u * 0.6, u * 1.6, u * 1.2), ink)
			draw_rect(Rect2(c.x - u * 0.8, c.y - u * 0.6, u * 1.6, u * 0.28), INK)
			draw_line(c + Vector2(-u * 0.8, 0.0), c + Vector2(u * 0.8, 0.0), INK, u * 0.14)
		"fork":
			for i in 3:
				draw_rect(Rect2(c.x - u * 0.6 + i * u * 0.5, c.y - u * 0.9, u * 0.14, u * 0.8), ink)
			draw_rect(Rect2(c.x - u * 0.6, c.y - u * 0.15, u * 1.14, u * 0.18), ink)
			draw_rect(Rect2(c.x - u * 0.03, c.y - u * 0.15, u * 0.2, u * 1.0), ink)


## Two crossing searchlights over the Golden Horseshoe so the neon strip glows from anywhere on the map.
func _searchlights(p: Vector2, night: float) -> void:
	for i in 2:
		var sgn := -1.0 if i == 0 else 1.0
		var a := -PI / 2 + sgn * (0.45 + 0.3 * sin(_t * 0.8 + i * 2.0))
		var dir := Vector2(cos(a), sin(a))
		var side := Vector2(-dir.y, dir.x)
		var base := p + Vector2(sgn * 22.0, 0)
		var far := base + dir * 640.0
		draw_colored_polygon(PackedVector2Array([base + side * 4.0, far + side * 46.0, far - side * 46.0, base - side * 4.0]), Color(1, 0.92, 0.55, 0.11 * night))
		draw_colored_polygon(PackedVector2Array([base + side * 2.0, base + dir * 420.0 + side * 18.0, base + dir * 420.0 - side * 18.0, base - side * 2.0]), Color(1, 0.96, 0.75, 0.1 * night))
	for i in 4:
		draw_circle(p + Vector2(0, 22), 150.0 - i * 32.0, Color(1, 0.8, 0.3, 0.05 * night))
