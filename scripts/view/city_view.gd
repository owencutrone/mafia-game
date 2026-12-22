extends Node2D
## Draws the city from above in the Retro 70s style: roads with dashed lines and crosswalks,
## sidewalks, rooftops with little vents, parks with trees, piers, moving cars.
## Reads City data and a few fields set by the scene; it never changes game state.

const TS := 48.0 # pixels per tile
const NEON_PLACES := ["karaoke", "starbar", "club", "diner", "taqueria", "pizzeria", "grocery", "barbershop", "casino"]
## District mood: a faint colour wash per district so each part of town reads differently at a glance.
const MOOD := {"D": Color(0.55, 0.7, 1.0, 0.07), "U": Color(1.0, 0.85, 0.5, 0.08), "R": Color(0.45, 0.55, 0.3, 0.13),
	"E": Color(0.5, 0.55, 0.65, 0.1), "O": Color(0.9, 0.6, 0.35, 0.08), "C": Color(1.0, 0.3, 0.25, 0.07),
	"B": Color(0.85, 0.75, 0.4, 0.09), "X": Color(1.0, 0.6, 0.2, 0.07), "S": Color(0.7, 1.0, 0.6, 0.05)}
const OUT_ROAD := 20 # tiles the streets keep running past the map edge
const OUT_PAD := 2600.0 # how far the countryside and sea are drawn around the map

var city: City
var hover_place := ""
var target_place := ""
var player_pos := Vector2.ZERO
var player_dir := Vector2.RIGHT # the car faces where it drives
var van_pos := Vector2.INF # your delivery van out on a run (city.gd moves it)
var van_dir := Vector2.RIGHT
var rival_vans: Array = []   # [{gang, district, kind, color}] set by city.gd from RivalWar.map_vans
var show_player := true
var street_people := {} # id -> tile
var label_alpha := 1.0 # district names fade in when zoomed out
var night := 0.45 # 0 = day, 1 = full night: dims the city and turns on lamps and lit windows
var _ext_pools: Array = [] # light pools from the painted buildings (Exteriors)
var _lights: Array = [] # [{p: Vector2, r: float}] lamps and {rect: Rect2} windows, drawn after the night tint
var _centers := {}
var _nbrs := {}
var _t := 0.0
var _outside: Node2D
const FLAG_PLACES := {"cityhall": Color("e9c46a"), "stadium": Color("c0392b"), "church": Color("f4ead5"), "docks": Color("2a9d8f"), "railyard": Color("e76f51")}
var rain := 0.0 # 0..1, from Weather (set each frame in _process)
var fog := 0.0
var parade_on := false
var market_on := false
var crews := false
var sites_on: Array = [] # which construction sites have a crew in this week
var _sites: Array = [] # [{rect: Rect2}] buildings that get scaffolding on their days
var _vr := Rect2(-1e6, -1e6, 2e6, 2e6)
var _cars: Array = [] # {pos, dir, color, lane_axis}
var _life := CityLife.new()
var _glow := CityGlow.new()
var _beams: Array = []
var _grade := CityGrade.new()
var _traffic := CityTraffic.new()
var layer := "" # "ground" or "buildings" on the child CityViews that draw only that cached layer (see _update_layer)
var _layers := {} # layer name -> {node, rect, zoom, key}
var _gawk_t := 0.0
var _font: Font = load("res://assets/fonts/BebasNeue.ttf")


func set_city(c: City) -> void:
	texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS # painted buildings stay smooth when zoomed out
	city = c
	_centers = c.district_centers()
	var rng := RandomNumberGenerator.new()
	rng.seed = 7
	_cars.clear()
	var segs := _road_segments()
	for i in 48:
		var sg: Dictionary = segs[rng.randi() % segs.size()]
		var dir := 1.0 if rng.randf() < 0.5 else -1.0
		var along := rng.randf_range(maxf(sg.lo, 0.0), minf(sg.hi, (City.W if sg.h else City.H) * TS))
		var kind: String = CityLife.KINDS[rng.randi() % CityLife.KINDS.size()]
		_cars.append({"h": sg.h, "line": sg.line, "at": along, "dir": dir, "lo": sg.lo, "hi": sg.hi, "speed": rng.randf_range(40, 95) * (1.6 if sg.hwy else 1.0) * (0.7 if kind in ["delivery", "limo"] else 1.0),
			"color": CityLife.paint(kind, rng.randi()), "kind": kind})
	_life.setup(c)
	_traffic.setup(segs)
	_pick_sites()
	_build_outside()
	queue_redraw()


func size_px() -> Vector2:
	return Vector2(City.W, City.H) * TS


func tile_at(world: Vector2) -> Vector2i:
	return Vector2i(floori(world.x / TS), floori(world.y / TS))


func tile_center(t: Vector2i) -> Vector2:
	return (Vector2(t) + Vector2(0.5, 0.5)) * TS


func _process(delta: float) -> void:
	_t += delta
	night = Clock.night(Game.hour()) # mood follows the clock (scripts/world/clock.gd)
	if _glow.get_parent() == null:
		add_child(_glow)
		add_child(_grade)
	_grade.update(Game.hour(), night, Weather.rain(Game.day, Game.hour()), delta)
	_life.update(delta)
	var dy: int = Game.day
	var hr := Game.hour()
	rain = Weather.rain(dy, hr)
	fog = Weather.fog(dy, hr)
	parade_on = Weather.parade(dy, hr)
	market_on = Weather.market(dy, hr)
	crews = Weather.crew_working(dy, hr)
	var stars_n := CityTraffic.stars(wanted_heat())
	_traffic.on_break = CityTraffic.donut_hour(hr)
	_traffic.update(delta, player_pos, stars_n, _vr)
	_gawk_t -= delta
	if _gawk_t <= 0.0:
		_gawk_t = 1.0
		_life.gawk(_traffic.focus_points(), 140.0)   # walkers stop to watch crashes and arrests
	for car in _cars:
		if _traffic.blocks(car.h, car.line, car.at, car.dir):
			continue   # stuck behind a fender bender, an arrest, a tow truck
		car.at += car.dir * car.speed * delta
		if car.at > car.hi:
			car.at = car.hi
			car.dir = -1.0
		elif car.at < car.lo:
			car.at = car.lo
			car.dir = 1.0
	Exteriors.warm(city.buildings)
	queue_redraw()


var _draw_ms := 0.0 # script cost of the last _draw, smoothed


func _draw() -> void:
	if city == null:
		return
	if layer == "ground":
		_draw_ground()
		return
	if layer == "buildings":
		_draw_building_layer()
		return
	var t_start := Time.get_ticks_usec()
	_draw_all()
	_draw_ms = lerpf(_draw_ms, (Time.get_ticks_usec() - t_start) / 1000.0, 0.2)


func _draw_all() -> void:
	_lights.clear()
	_beams.clear()
	_ext_pools.clear()
	var vr: Rect2 = get_canvas_transform().affine_inverse() * get_viewport_rect()
	_vr = vr.grow(160.0) # everything off screen is skipped: the city is big now
	var zoom0: float = get_canvas_transform().get_scale().x
	_detail = zoom0 > 0.45 # zoomed far out: skip tiny ground details nobody can see
	_update_layers(vr, zoom0)
	var zoom: float = get_canvas_transform().get_scale().x
	_life.draw_props(self, vr)
	_life.draw_parked(self, vr, night)
	_draw_cars()
	CityAnim.boats(self, _vr, _t, City.W * TS, City.BH * City.BLOCK)
	_draw_skyline_extras()
	if hover_place != "" and city.places.has(hover_place): # the building under the mouse (not in the cached layer)
		draw_rect(lot_px(city.places[hover_place]).grow(-4), Color(1, 1, 1, 0.16))
	for i in _sites.size():
		if Weather.site_active(Game.day, i) and _sites[i].rect.grow(160.0).intersects(_vr):
			CityWeather.construction(self, _sites[i].rect, _t, crews, i)
	_draw_life_details()
	if market_on:
		CityWeather.market(self, vr, _t)
	if parade_on:
		CityWeather.parade(self, vr, _t)
	for id in street_people:
		var d: Dictionary = Game.PEOPLE[id]
		if Game.people.has(id) and not Game.people[id].alive:
			continue
		CityLife.person(self, tile_center(street_people[id]) + Vector2(0, 12), PixelPerson.look_for(id), 0, 0.0, false, 0.5)
	_life.draw_peds(self, vr, zoom)
	_life.draw_bubbles(self, _font, player_pos, zoom)
	_draw_van()
	_draw_stakeout_van()
	_draw_rival_vans()
	if show_player:
		_draw_player()
	for by in City.BH:
		for bx in City.BW:
			var mk: String = city.district_key(Vector2i(bx, by))
			if MOOD.has(mk):
				var mr := Rect2(Vector2(bx, by) * City.BLOCK * TS, Vector2.ONE * City.BLOCK * TS)
				if mr.intersects(_vr):
					draw_rect(mr, MOOD[mk])
	_draw_night()
	for b in city.buildings:
		if Exteriors.has(b.place) and _brect(b).grow(60.0).intersects(_vr):
			Exteriors.draw_lit(self, b.place, b.rect, _t, night)
	if night > 0.2:
		for b in city.buildings:
			if NEON_PLACES.has(b.place) and not Exteriors.has(b.place):
				CityLife.neon(self, _brect(b), Color(CityLife.NEON[b.place]), night, _t)
	# fog of war: unknown blocks are dark, rumored ones hazy (Game.knowledge)
	if _nbrs.is_empty():
		_nbrs = Territory.neighbors(city)
	for by in City.BH:
		for bx in City.BW:
			if not Rect2(Vector2(bx, by) * City.BLOCK * TS, Vector2.ONE * City.BLOCK * TS).intersects(_vr):
				continue
			var kn := Game.knowledge(city.district_key(Vector2i(bx, by)), _nbrs)
			if kn < 2:
				draw_rect(Rect2(Vector2(bx, by) * City.BLOCK * TS, Vector2(City.BLOCK, City.BLOCK) * TS), Color(0.07, 0.06, 0.05, 0.78 if kn == 0 else 0.4))
	for k in _centers:
		var kk := Game.knowledge(k, _nbrs)
		var dn: String = City.DISTRICTS[k].name.to_upper() if kk == 2 else (City.DISTRICTS[k].name.to_upper() + "?" if kk == 1 else "???")
		var fs := 30
		var w := _font.get_string_size(dn, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x
		draw_string(_font, _centers[k] * TS + Vector2(-w / 2 + 2, 2), dn, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, Color(0, 0, 0, 0.35 * label_alpha))
		draw_string(_font, _centers[k] * TS + Vector2(-w / 2, 0), dn, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, Color(1, 0.95, 0.85, 0.55 * label_alpha))
	for id in city.places:
		if id == target_place or Game.knowledge(city.district_key(Vector2i(city.places[id].rect.position) / City.BLOCK), _nbrs) == 2:
			_draw_sign(id)


## The ground a building may cover: its lot minus a thin strip of pavement. Nothing solid is ever
## drawn outside this, so a building can't hang over the street (tests/test_building_bounds.gd).
static func lot_px(b: Dictionary) -> Rect2:
	var r: Rect2i = b.rect
	return Rect2(Vector2(r.position) * TS + Vector2(6, 5), Vector2(r.size) * TS - Vector2(12, 9))


## The roof: what is left of the lot above the front wall.
static func _brect(b: Dictionary) -> Rect2:
	var l := lot_px(b)
	return Rect2(l.position, l.size - Vector2(0, _height(b)))


## How tall the front wall looks. Tall buildings show more wall and less roof, up to half the lot.
static func _height(b: Dictionary) -> float:
	var floors: int = b.get("floors", 2)
	return clampf(6.0 + floors * 4.0, 10.0, lot_px(b).size.y * 0.5)


var _detail := true
const WEAR := {"R": 0.14, "E": 0.09, "B": 0.10, "Y": 0.05}

## Roads, parks, lamps and buildings barely change, so child CityViews draw them behind this one and
## redraw only when they have to: the view left the cached area, zoom changed by more than ~1.6x (or
## crossed the detail threshold), or their own key changed (rain for the ground; time of day and the
## hovered place for buildings). Godot keeps what a node drew between redraws, so on every other frame
## these cost no script time. Lamps and lit windows they collect are re-added to _lights each frame.
func _update_layers(vr: Rect2, zoom: float) -> void:
	_update_layer("ground", vr, zoom, str(int(rain * 8.0)))
	_update_layer("buildings", vr, zoom, "%d %d" % [int(Game.hour() * 2.0), int(night * 10.0)]) # shadows move with the sun; windows follow night


func _update_layer(name: String, vr: Rect2, zoom: float, key: String) -> void:
	if not _layers.has(name):
		var node: Node2D = (get_script() as GDScript).new()
		node.layer = name
		node.show_behind_parent = true
		add_child(node)
		node.set_process(false) # after add_child: entering the tree would switch it back on
		_layers[name] = {"node": node, "rect": Rect2(), "zoom": 0.001, "key": ""}
	var L: Dictionary = _layers[name]
	var ratio: float = zoom / L.zoom
	if not L.rect.encloses(vr) or ratio > 1.6 or ratio < 0.62 or key != L.key or (zoom > 0.45) != (L.zoom > 0.45):
		var node: Node2D = L.node
		L.zoom = zoom
		L.key = key
		L.rect = vr.grow(maxf(300.0, vr.size.x * 0.4))
		node.city = city
		node.rain = rain
		node.night = night
		node._t = _t
		node._detail = zoom > 0.45
		node._vr = L.rect
		node._lights = []
		node._ext_pools = []
		node.queue_redraw()
	if name == "buildings":
		_ext_pools.append_array(L.node._ext_pools)
	for l in L.node._lights:
		var p: Vector2 = l.p if l.has("p") else l.rect.get_center()
		if p.x > _vr.position.x - 80 and p.x < _vr.end.x + 80 and p.y > _vr.position.y - 80 and p.y < _vr.end.y + 80:
			_lights.append(l)


func _draw_building_layer() -> void:
	var sorted := city.buildings
	for b in sorted: # all shadows first, so no shadow lands on a neighbour's roof
		if b.place != "" or b.style == "house" or b.style == "trailer": # painted buildings carry their own shade
			continue
		var r := _brect(b)
		if not r.grow(40.0).intersects(_vr):
			continue
		var sh := _sun_shadow()
		draw_rect(Rect2(r.position + Vector2(sh.x, sh.y + _height(b)), r.size), Color(0.05, 0.02, 0.1, sh.z))
	for b in sorted:
		if _brect(b).grow(60.0).intersects(_vr):
			_draw_building(b)


func _draw_ground() -> void:
	draw_rect(Rect2(Vector2.ZERO, size_px()), Pal.GROUND)
	for by in City.BH:
		for bx in City.BW:
			if not Rect2(Vector2(bx, by) * City.BLOCK * TS, Vector2.ONE * (City.BLOCK + 1) * TS).intersects(_vr):
				continue
			var dist: Dictionary = City.DISTRICTS[city.district_key(Vector2i(bx, by))]
			draw_rect(Rect2(Vector2(bx, by) * City.BLOCK * TS, Vector2.ONE * (City.BLOCK + 1) * TS), Color(dist.ground))
	var tx0 := clampi(floori(_vr.position.x / TS), 0, City.W - 1)
	var tx1 := clampi(ceili(_vr.end.x / TS), 0, City.W - 1)
	var ty0 := clampi(floori(_vr.position.y / TS), 0, City.H - 1)
	var ty1 := clampi(ceili(_vr.end.y / TS), 0, City.H - 1)
	for y in range(ty0, ty1 + 1):
		for x in range(tx0, tx1 + 1):
			var t: int = city.tiles[y][x]
			var r := Rect2(Vector2(x, y) * TS, Vector2(TS, TS))
			match t:
				City.ROAD:
					draw_rect(r, Pal.ROAD)
					if city.is_highway(x, y):
						draw_rect(r, Color(0, 0, 0, 0.14))
					if not _detail:
						continue
					_speckle(r, x, y, Pal.ROAD.lightened(0.08), 3)
					var wk: String = city.district_key(Vector2i(x / City.BLOCK, y / City.BLOCK))
					CityWeather.road_wear(self, r, x, y, WEAR.get(wk, 0.025) as float)
					if rain > 0.02:
						CityWeather.puddles(self, r, x, y, rain)
				City.WATER:
					draw_rect(r, Pal.WATER)
					var wob := sin(x * 0.9 + y * 1.7) * 6.0 # still: the ground is cached
					draw_line(r.position + Vector2(10 + wob, 18), r.position + Vector2(26 + wob, 18), Pal.WATER.lightened(0.15), 2)
					if (x * 7 + y * 13) % 19 == 0:
						_draw_boat(r.position + Vector2(TS / 2, TS / 2 + wob * 0.3), (x + y) % 2 == 0)
				City.PIER:
					draw_rect(r, Pal.PIER)
					for i in (4 if _detail else 0):
						draw_line(r.position + Vector2(0, 12 * i), r.position + Vector2(TS, 12 * i), Pal.side(Pal.PIER), 1)
				City.PARK:
					draw_rect(r, Pal.GRASS)
					if _detail:
						_speckle(r, x, y, Pal.GRASS.lightened(0.12), 6)
						_speckle(r, y, x, Pal.GRASS.darkened(0.15), 4)
				City.DIRT:
					draw_rect(r, Color("8a6a45"))
					if _detail:
						_speckle(r, x, y, Color("8a6a45").darkened(0.12), 3)
				City.FOREST:
					draw_rect(r, Pal.TREE.darkened(0.42))
					if _detail:
						var fh: int = (x * 73 + y * 151) % 7
						var fc2 := r.position + Vector2(12 + fh * 4, 14 + ((x * 31 + y * 17) % 5) * 5)
						_pxc(fc2 + Vector2(4, 6), 15, Pal.SHADOW)
						_pxc(fc2, 16, Pal.TREE.darkened(0.25))
						_pxc(fc2 + Vector2(-3, -3), 7, Pal.TREE.lightened(0.02))
				City.FIELD:
					var fc := Color("a8984f") if (x / 3 + y / 4) % 2 == 0 else Color("8f9a48")
					draw_rect(r, fc)
					for i in (3 if _detail else 0):
						draw_line(r.position + Vector2(0, 8 + 16 * i), r.position + Vector2(TS, 8 + 16 * i), fc.darkened(0.12), 2)
	_draw_curves()
	# sidewalks around every block, then the street paint
	for by in City.BH:
		for bx in City.BW:
			if not Rect2(Vector2(bx, by) * City.BLOCK * TS, Vector2.ONE * (City.BLOCK + 1) * TS).intersects(_vr):
				continue
			var o := Vector2(bx * City.BLOCK + 1, by * City.BLOCK + 1) * TS
			var blk := Rect2(o, Vector2(4, 4) * TS)
			var grid_blk := city.is_grid_block(Vector2i(bx, by))
			if grid_blk and City.DISTRICTS[city.district_key(Vector2i(bx, by))].style != "trailer":
				draw_rect(blk, Pal.WALK, false, 6.0)
			if Vector2i(bx, by) in City.NEW_PARKS or Vector2i(bx, by) - City.ORG / City.BLOCK in City.PARKS:
				_draw_park(blk)
			if grid_blk and City.DISTRICTS[city.district_key(Vector2i(bx, by))].style != "trailer":
				_draw_lamp(o + Vector2(1, 1))
				_draw_lamp(o + blk.size - Vector2(1, 1))
	# lane dashes on every paved straight (windy suburban streets get them too), skipping crossings
	var lx0 := clampi(floori(_vr.position.x / TS), 0, City.W - 1)
	var lx1 := clampi(ceili(_vr.end.x / TS), 0, City.W - 1)
	var ly0 := clampi(floori(_vr.position.y / TS), 0, City.H - 1)
	var ly1 := clampi(ceili(_vr.end.y / TS), 0, City.H - 1)
	for y in range(ly0, ly1 + 1):
		for x in range(lx0, lx1 + 1):
			if city.tiles[y][x] != City.ROAD or city.is_highway(x, y):
				continue
			var rl: bool = city.tiles[y][x - 1] == City.ROAD if x > 0 else false
			var rr: bool = city.tiles[y][x + 1] == City.ROAD if x < City.W - 1 else false
			var ru: bool = city.tiles[y - 1][x] == City.ROAD if y > 0 else false
			var rd: bool = city.tiles[y + 1][x] == City.ROAD if y < City.H - 1 else false
			var c := Vector2(x, y) * TS + Vector2(TS, TS) / 2
			if rl and rr and not ru and not rd:
				draw_line(c + Vector2(-12, 0), c + Vector2(12, 0), Pal.LINE, 2)
			elif ru and rd and not rl and not rr:
				draw_line(c + Vector2(0, -12), c + Vector2(0, 12), Pal.LINE, 2)
	# highways: solid double yellow, white edge lines, no dashes
	var hy := City.HWY_Y * TS + TS / 2
	var hx := City.HWY_X * TS + TS / 2
	var hx0 := City.MARGIN * TS
	var hx1 := (City.W - City.MARGIN) * TS
	var hy1 := City.BH * City.BLOCK * TS
	for off in [-3.0, 1.0]:
		draw_rect(Rect2(hx0, hy + off, hx1 - hx0, 2), Pal.LINE)
		draw_rect(Rect2(hx + off, hx0, 2, hy1 - hx0), Pal.LINE)
	for off in [-21.0, 19.0]:
		draw_rect(Rect2(hx0, hy + off, hx1 - hx0, 2), Color(1, 1, 1, 0.5))
		draw_rect(Rect2(hx + off, hx0, 2, hy1 - hx0), Color(1, 1, 1, 0.5))
	for gy in range(0, City.BH * City.BLOCK, City.BLOCK): # crosswalk stripes at each square crossing
		for gx in range(0, City.W - 1, City.BLOCK):
			var c := Vector2(gx, gy) * TS
			if not Rect2(c, Vector2.ONE * TS * 2).intersects(_vr):
				continue
			if not city.is_grid_block(Vector2i(gx / City.BLOCK, gy / City.BLOCK)) and not city.is_grid_block(Vector2i(gx / City.BLOCK - 1, gy / City.BLOCK - 1)):
				continue
			if not (city.tiles[gy][gx] == City.ROAD and city.tiles[gy][gx + 1] == City.ROAD and city.tiles[gy + 1][gx] == City.ROAD):
				continue
			for k in 4:
				draw_rect(Rect2(c + Vector2(TS + 2, 6 + k * 10), Vector2(6, 5)), Color(1, 1, 1, 0.55))
				draw_rect(Rect2(c + Vector2(6 + k * 10, TS + 2), Vector2(5, 6)), Color(1, 1, 1, 0.55))
	_draw_gates()


## Winding suburban streets: constant-width asphalt with curbs along a smooth centre line, a lane dash, and a
## turnaround with a grass island at cul-de-sac ends.
const CURVE_ROAD := 38.0
const CURVE_CURB := 46.0

func _draw_curves() -> void:
	var vis: Array = []
	for cv in city.curves:
		var rt: Rect2 = cv.rect
		if Rect2(rt.position * TS, rt.size * TS).intersects(_vr):
			vis.append(cv)
	for pass_i in 2:
		var col: Color = Pal.WALK if pass_i == 0 else Pal.ROAD
		var w: float = CURVE_CURB if pass_i == 0 else CURVE_ROAD
		for cv in vis:
			var pts: PackedVector2Array = PackedVector2Array()
			for q in cv.pts:
				pts.append(q * TS)
			draw_polyline(pts, col, w, true)
			draw_circle(pts[0], w / 2.0, col)
			draw_circle(pts[pts.size() - 1], w / 2.0, col)
			if cv.bulb != Vector2.INF:
				draw_circle(cv.bulb * TS, (44.0 if pass_i == 0 else 38.0), col)
	for cv in vis:
		var acc := 0.0
		var prev: Vector2 = cv.pts[0] * TS
		for qi in range(1, cv.pts.size()):
			var cur: Vector2 = cv.pts[qi] * TS
			acc += prev.distance_to(cur)
			if acc > 30.0 and int(acc / 12.0) % 2 == 0 and cur.distance_to(cv.pts[cv.pts.size() - 1] * TS) > 30.0:
				draw_line(prev, cur, Pal.LINE, 2.0)
			prev = cur
		if cv.bulb != Vector2.INF:
			draw_circle(cv.bulb * TS, 15.0, Pal.WALK)
			draw_circle(cv.bulb * TS, 12.0, Pal.GRASS)
			_pxc(cv.bulb * TS + Vector2(0, -2), 6.0, Pal.TREE)


## Where a road runs into the forest it just stops behind a barricade: no invisible wall, a closed road.
func _draw_gates() -> void:
	for g in city.gates:
		var r := Rect2(Vector2(g) * TS, Vector2(TS, TS))
		if not r.grow(40).intersects(_vr):
			continue
		var hwy := city.is_highway(g.x, g.y)
		var vertical: bool = g.y <= City.MARGIN or city.tiles[g.y - 1][g.x] == City.FOREST
		var bar := Rect2(r.position + Vector2(2, TS * 0.55), Vector2(TS - 4, 9)) if vertical else Rect2(r.position + Vector2(TS * 0.55, 2), Vector2(9, TS - 4))
		for k in 6:
			var seg := Rect2(bar.position + (Vector2(k * bar.size.x / 6.0, 0) if vertical else Vector2(0, k * bar.size.y / 6.0)), Vector2(bar.size.x / 6.0, bar.size.y) if vertical else Vector2(bar.size.x, bar.size.y / 6.0))
			draw_rect(seg, Color("e8e2d0") if k % 2 == 0 else Color("c0392b"))
		if hwy:
			var sp := r.position + Vector2(8, 6) if vertical else r.position + Vector2(6, 8)
			draw_rect(Rect2(sp, Vector2(28, 14)), Color("e9c46a"))
			draw_rect(Rect2(sp, Vector2(28, 14)), Retro.INK, false, 2.0)
			draw_string(_font, sp + Vector2(3, 12), "CLOSED", HORIZONTAL_ALIGNMENT_LEFT, -1, 11, Retro.INK)


func _draw_park(r: Rect2) -> void:
	var inner := r.grow(-8)
	draw_line(inner.position + Vector2(0, inner.size.y / 2), inner.end - Vector2(0, inner.size.y / 2), Pal.WALK, 8)
	draw_line(inner.position + Vector2(inner.size.x / 2, 0), inner.end - Vector2(inner.size.x / 2, 0), Pal.WALK, 8)
	var rng := RandomNumberGenerator.new()
	rng.seed = int(r.position.x * 7 + r.position.y)
	var cen := inner.get_center()
	match int(r.position.x / TS + r.position.y / TS) % 3:
		0: # pond with a lily pad
			_pxc(cen, 30, Pal.WALK)
			_pxc(cen, 25, Pal.WATER)
			_pxc(cen + Vector2(-8, 5), 5, Pal.TREE.lightened(0.2))
		1: # fountain
			_pxc(cen + Vector2(3, 5), 26, Pal.SHADOW)
			_pxc(cen, 26, Pal.WALK)
			_pxc(cen, 20, Pal.WATER.lightened(0.1))
			_pxc(cen, 6 + sin(_t * 3.0) * 1.5, Color("cfe3e0"))
		_: # bandstand
			Pal.box(self, Rect2(cen - Vector2(22, 16), Vector2(44, 32)), Color("c9b79c"), 6)
			draw_rect(Rect2(cen - Vector2(10, 6), Vector2(20, 12)), Color("e76f51"))
	for bs in [Vector2(-0.5, -0.5), Vector2(0.5, 0.5)]: # benches on the path
		var bp := cen + Vector2(inner.size.x * 0.28 * signf(bs.x), -9 if bs.x < 0 else 3)
		draw_rect(Rect2(bp - Vector2(9, 3), Vector2(18, 6)), Pal.side(Pal.PIER))
	for i in 14:
		var p := inner.position + Vector2(rng.randf(), rng.randf()) * inner.size
		var rad := rng.randf_range(9, 15)
		_pxc(p + Vector2(5, 7), rad, Pal.SHADOW)
		_pxc(p + Vector2(0, 3), rad, Pal.side(Pal.TREE))
		_pxc(p, rad, Pal.TREE)
		_pxc(p + Vector2(-3, -3), rad * 0.45, Pal.TREE.lightened(0.12))


func _draw_building(b: Dictionary) -> void:
	var pid: String = b.place
	if Exteriors.has(pid):
		Exteriors.draw(self, pid, b.rect, night, pid == hover_place, _ext_pools)
		return
	if pid == "stadium":
		_draw_stadium(lot_px(b))
		return
	_draw_building_body(b)
	if pid != "" and city.places[pid].station == "" and city.places[pid].faction != "dixon":
		Landmarks.base(self, _brect(b), _height(b), Pal.BUILDINGS[int(b.tint * 97) % Pal.BUILDINGS.size()], _t)
	if pid != "":
		_draw_place_trim(b)
	if pid != "" and Landmarks.has(pid):
		Landmarks.draw(self, pid, _brect(b), _height(b), _t, night)
	if pid != "" and city.places[pid].station != "":
		_draw_station_sign(_brect(b), city.places[pid].station)


## Everything you can walk into gets a bright awning at the door, gold roof trim and a doormat, so it
## reads as a proper building next to the plain filler around it.
func _draw_place_trim(b: Dictionary) -> void:
	var r := _brect(b)
	var h := _height(b)
	var tint: Color = Color(Game.FACTIONS[city.places[b.place].faction].color) if city.places[b.place].faction != "" else Color("e9c46a")
	var top := r
	draw_rect(top.grow(1), Retro.INK, false, 2.0)
	draw_rect(Rect2(top.position + Vector2(2, 2), Vector2(top.size.x - 4, 3)), tint.lightened(0.25))
	var aw := Rect2(Vector2(r.position.x + r.size.x * 0.5 - 15, r.end.y + h - 13), Vector2(30, 9))
	for k in 5:
		draw_rect(Rect2(aw.position + Vector2(k * 6, 0), Vector2(6, aw.size.y)), tint if k % 2 == 0 else Color("f4ead5"))
	draw_rect(Rect2(aw.position + Vector2(0, aw.size.y), Vector2(aw.size.x, 2)), Color(0, 0, 0, 0.3))
	draw_rect(Rect2(Vector2(r.position.x + r.size.x * 0.5 - 7, r.end.y + h - 3), Vector2(14, 3)), Color("7b2a2a")) # doormat


func _draw_building_body(b: Dictionary) -> void:
	var r := _brect(b)
	var h := _height(b)
	var c: Color = Pal.BUILDINGS[int(b.tint * 97) % Pal.BUILDINGS.size()]
	var place: String = b.place
	if place != "":
		var f: String = city.places[place].faction
		if f != "":
			c = Color(Game.FACTIONS[f].color)
	var rng := RandomNumberGenerator.new()
	rng.seed = int(b.tint * 100000)
	match b.style:
		"house": # a small house on a lawn with a pitched roof
			if place == "":
				var lawn := Rect2(Vector2(b.rect.position) * TS + Vector2(4, 4), Vector2(b.rect.size) * TS - Vector2(8, 8))
				draw_rect(lawn, Pal.GRASS.lightened(0.05))
				var hr := Rect2(lawn.position + Vector2(10, 8), lawn.size * Vector2(0.6, 0.5))
				Pal.box(self, hr, c, 7)
				draw_rect(Rect2(hr.position, Vector2(hr.size.x, hr.size.y / 2)), c.lightened(0.12))
				draw_line(Vector2(hr.position.x, hr.get_center().y), Vector2(hr.end.x, hr.get_center().y), c.darkened(0.25), 2)
				draw_rect(Rect2(hr.end - Vector2(14, hr.size.y - 4), Vector2(7, 9)), Color("8a4a32"))
				draw_rect(Rect2(lawn.position + Vector2(2, lawn.size.y - 10), Vector2(lawn.size.x * 0.4, 6)), Pal.WALK) # driveway
				var t := lawn.end - Vector2(14, 14)
				_pxc(t + Vector2(3, 5), 10, Pal.SHADOW)
				_pxc(t, 10, Pal.TREE)
				return
		"mansion": # an estate: stone body, pitched slate roof, columns, a fountain on the drive
			var lawn2 := Rect2(Vector2(b.rect.position) * TS + Vector2(3, 3), Vector2(b.rect.size) * TS - Vector2(6, 6))
			var body := Rect2(lawn2.position + Vector2(lawn2.size.x * 0.12, lawn2.size.y * 0.1), Vector2(lawn2.size.x * 0.76, lawn2.size.y * 0.58))
			var stone: Color = [Color("e6dcc6"), Color("d8c9ae"), Color("cfd4d0")][int(b.tint * 31) % 3]
			Pal.box(self, body, stone, 16)
			draw_rect(Rect2(body.position, Vector2(body.size.x, body.size.y * 0.5)), Color("5b6672")) # slate roof
			draw_rect(Rect2(body.position, Vector2(body.size.x, 4)), Color("7a8794"))
			draw_line(Vector2(body.position.x, body.get_center().y), Vector2(body.end.x, body.get_center().y), Color("3f4852"), 3)
			for ci in 4: # columns
				draw_rect(Rect2(body.position.x + 10 + ci * (body.size.x - 24) / 3.0, body.position.y + body.size.y * 0.52, 5, body.size.y * 0.46), Color("fbf6ea"))
			for wi in 3:
				draw_rect(Rect2(body.position.x + 18 + wi * (body.size.x - 44) / 2.0, body.position.y + body.size.y * 0.2, 9, 8), Color("e9c46a").darkened(0.1))
			var fc := Vector2(lawn2.get_center().x, lawn2.end.y - 12)
			_pxc(fc, 9, Pal.WALK)
			_pxc(fc, 6, Pal.WATER.lightened(0.15))
			draw_rect(Rect2(lawn2.position + Vector2(2, 2), lawn2.size - Vector2(4, 4)), Color("2f5f2f"), false, 2.0) # hedge
			for tp in [Vector2(10, lawn2.size.y - 14), Vector2(lawn2.size.x - 12, lawn2.size.y - 14)]:
				_pxc(lawn2.position + tp + Vector2(3, 5), 8, Pal.SHADOW)
				_pxc(lawn2.position + tp, 8, Pal.TREE)
			return
		"trailer": # a mobile home and a pickup truck in the dirt
			var tr := Rect2(Vector2(b.rect.position) * TS + Vector2(14, 22), Vector2(56, 22))
			Pal.box(self, tr, Color("e9e2cf"), 5)
			draw_line(tr.position + Vector2(0, 11), tr.position + Vector2(56, 11), Color("c4473a"), 3)
			Pal.box(self, Rect2(tr.position + Vector2(10, 34), Vector2(22, 12)), Color("8a4f3a"), 3)
			return
		"tower":
			c = [Color("8a9a9a"), Color("b8b0a0"), Color("2a9d8f"), Color("6e7f80")][int(b.tint * 31) % 4] if place == "" else c
		"rough":
			c = c.darkened(0.3) if place == "" else c
		"brick":
			c = [Color("a8553a"), Color("8a4a32"), Color("c26a4a")][int(b.tint * 31) % 3] if place == "" else c
		"warehouse":
			c = [Color("8a8478"), Color("9a6a4a"), Color("6e7a7a")][int(b.tint * 31) % 3] if place == "" else c
	if place == "": # generic filler: toned down so the buildings you can use stand out
		c = c.lerp(Color(c.get_luminance(), c.get_luminance(), c.get_luminance()), 0.35).darkened(0.06)
	Pal.box(self, r, c, h, false)
	# pixel-art shading: light top and left edge, dark bottom and right edge, tile lines
	draw_rect(Rect2(r.position, Vector2(r.size.x, 3)), c.lightened(0.2))
	draw_rect(Rect2(r.position, Vector2(3, r.size.y)), c.lightened(0.12))
	draw_rect(Rect2(r.position + Vector2(0, r.size.y - 3), Vector2(r.size.x, 3)), c.darkened(0.18))
	draw_rect(Rect2(r.position + Vector2(r.size.x - 3, 0), Vector2(3, r.size.y)), c.darkened(0.12))
	if b.style in ["shop", "brick", "rough"]:
		var ty := r.position.y + 9
		while ty < r.end.y - 6:
			draw_rect(Rect2(r.position.x + 3, ty, r.size.x - 6, 2), c.darkened(0.1))
			ty += 9
	# roof rim and vents, so it reads as a rooftop
	draw_rect(r.grow(-5), c.darkened(0.08), false, 2.0)
	_draw_face(r, h, c, b.style, rng, place != "")
	if b.style == "warehouse":
		var x := r.position.x + 12
		while x < r.end.x - 6:
			draw_line(Vector2(x, r.position.y + 6), Vector2(x, r.end.y - 6), c.darkened(0.12), 2)
			x += 14
		return
	if b.style == "tower":
		for gx in range(1, int(r.size.x / 18)):
			for gy in range(1, int(r.size.y / 18)):
				draw_rect(Rect2(r.position + Vector2(gx, gy) * 18 - Vector2(4, 4), Vector2(8, 8)), c.lightened(0.15))
	if b.style == "tower" and r.size.x > 60:
		var tk := r.end - Vector2(24, 24)
		_pxc(tk + Vector2(4, 6), 11, Pal.SHADOW)
		_pxc(tk, 11, Color("8a6a45"))
		_pxc(tk, 8, Color("a8825a"))
	for i in rng.randi_range(1, 3):
		var vs := Vector2(rng.randf_range(8, 16), rng.randf_range(8, 14))
		var vp := r.position + Vector2(rng.randf_range(8, r.size.x - vs.x - 8), rng.randf_range(8, r.size.y - vs.y - 8))
		Pal.box(self, Rect2(vp, vs), c.lightened(0.25) if i % 2 == 0 else Color("b8b0a0"), 3, false)


## Breaks a name over two lines if it must, then shrinks it, so a sign is never wider than its building.
static func sign_lines(text: String, font: Font, max_w: float) -> Dictionary:
	var best: Array[String] = [text]
	var fs := 15
	if font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x + 10.0 > max_w and " " in text:
		var words := text.split(" ")
		var best_w := INF
		for cut in range(1, words.size()):
			var a := " ".join(words.slice(0, cut))
			var b := " ".join(words.slice(cut))
			var w := maxf(font.get_string_size(a, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x, font.get_string_size(b, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x)
			if w < best_w:
				best_w = w
				best = [a, b]
	while fs > 9:
		var widest := 0.0
		for ln in best:
			widest = maxf(widest, font.get_string_size(ln, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x)
		if widest + 10.0 <= max_w:
			break
		fs -= 1
	return {"text": best, "size": fs}


func _draw_sign(id: String) -> void:
	var p: Dictionary = city.places[id]
	var r := lot_px(p)
	var painted := Exteriors.draw_sign(self, id, p.rect, p.name, _font)
	if not painted:
		_draw_plate(p, r)
	if id == target_place:
		var bob := sin(_t * 4.0) * 4.0
		var tip := Vector2(r.get_center().x, r.position.y - 8 + bob)
		draw_colored_polygon(PackedVector2Array([tip, tip + Vector2(-10, -14), tip + Vector2(10, -14)]), Pal.LINE)
		draw_rect(r.grow(4 + absf(bob) * 0.5), Pal.LINE, false, 3.0)


## The plain name plate for buildings that don't have a painted sign board yet.
func _draw_plate(p: Dictionary, r: Rect2) -> void:
	var lines := sign_lines(p.name, _font, r.size.x - 6.0)
	var fs: int = lines.size
	var w := 0.0
	for ln: String in lines.text:
		w = maxf(w, _font.get_string_size(ln, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x)
	w += 10.0
	var pos := Vector2(r.get_center().x - w / 2, r.position.y + 2)
	var bh: float = lines.text.size() * (fs + 1.0) + 5.0
	var col := Pal.WALL
	if p.faction != "":
		col = Color(Game.FACTIONS[p.faction].color).darkened(0.45)
	draw_rect(Rect2(pos + Vector2(2, 3), Vector2(w, bh)), Pal.SHADOW)
	draw_rect(Rect2(pos, Vector2(w, bh)), col)
	for i in lines.text.size():
		var lw := _font.get_string_size(lines.text[i], HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x
		draw_string(_font, Vector2(r.get_center().x - lw / 2, pos.y + fs + 1 + i * (fs + 1)), lines.text[i], HORIZONTAL_ALIGNMENT_LEFT, -1, fs, Pal.INK)


## Business heat (0-100) drives how many cops patrol and whether they chase.
## True when a cop car is within `r` pixels of you while you are wanted (used by city.gd for the pull-over).
func cop_near(r: float) -> bool:
	return _traffic.cop_near(player_pos, CityTraffic.stars(wanted_heat()), r)


func wanted_heat() -> float:
	var f: Dictionary = Game.facts
	return float(f.biz.get("heat", 0.0)) if f.has("biz") else 0.0


func _draw_cars() -> void:
	_traffic.draw(self, _vr, _t, night, CityTraffic.stars(wanted_heat()), _lights)
	for car in _cars:
		if parade_on and car.h and car.line == CityWeather.PARADE_ROW: # the parade street is closed to traffic
			continue
		var lane: float = car.line * TS + TS / 2 + (8.0 if car.dir > 0 else -8.0)
		var p: Vector2 = Vector2(car.at, lane) if car.h else Vector2(lane, car.at)
		if not _vr.has_point(p):
			continue
		var front := CityLife.car(self, p, not car.h, car.dir, car.kind, car.color, night)
		if night > 0.3:
			_lights.append({"p": front, "r": 34.0})
			var fd := Vector2(0, car.dir) if not car.h else Vector2(car.dir, 0)
			_beams.append({"p": front, "d": fd, "len": 70.0, "c": Color(1.0, 0.92, 0.65, 0.34 * night)})


## The detective's unmarked van, parked on the road outside your apartment while a case is open.
func _draw_stakeout_van() -> void:
	if not Surveillance.active(Game) or not city.places.has("home"):
		return
	var d: Vector2i = city.places["home"].door
	var best := d
	var bd := 99.0
	for y in range(d.y - 3, d.y + 4):
		for x in range(d.x - 3, d.x + 4):
			var t := Vector2i(x, y)
			if city.is_road(t) and Vector2(t).distance_to(Vector2(d)) < bd:
				bd = Vector2(t).distance_to(Vector2(d))
				best = t
	var p := tile_center(best) + Vector2(0, 14)
	if not _vr.grow(60).has_point(p):
		return
	draw_rect(Rect2(p + Vector2(-16, -9) + Vector2(3, 4), Vector2(32, 18)), Pal.SHADOW)
	draw_rect(Rect2(p + Vector2(-16, -9), Vector2(32, 18)), Color("6a7480"))
	draw_rect(Rect2(p + Vector2(6, -8), Vector2(9, 16)), Color("2a2e36"))
	draw_rect(Rect2(p + Vector2(-12, -3), Vector2(14, 6)), Color("d9d4c0")) # PLUMBING
	draw_line(p + Vector2(-8, -9), p + Vector2(-8, -17), Color("2a2e36"), 2.0) # antenna


func _draw_van() -> void:
	if van_pos == Vector2.INF:
		return
	draw_set_transform(van_pos, van_dir.angle())
	draw_rect(Rect2(Vector2(-16, -9) + Vector2(3, 4), Vector2(32, 18)), Pal.SHADOW)
	draw_rect(Rect2(Vector2(-16, -9), Vector2(32, 18)), Color("d9d4c0"))
	draw_rect(Rect2(Vector2(6, -8), Vector2(9, 16)), Color("3a3a42"))
	draw_rect(Rect2(Vector2(-12, -3), Vector2(14, 6)), Color("e76f51")) # FLOWERS
	draw_set_transform(Vector2.ZERO)


## A rival gang's van circling its target district; burning ones leave smoke.
func _draw_rival_vans() -> void:
	var n := 0
	for v in rival_vans:
		if not _centers.has(v.district):
			continue
		var a: float = _t * 0.5 + n * 2.1
		var c: Vector2 = _centers[v.district] * TS + Vector2(cos(a) * 3.0, sin(a) * 2.0) * TS
		n += 1
		if not _vr.grow(80.0).has_point(c):
			continue
		var dir := Vector2(-sin(a), cos(a))
		draw_set_transform(c, dir.angle())
		draw_rect(Rect2(Vector2(-16, -9) + Vector2(3, 4), Vector2(32, 18)), Pal.SHADOW)
		draw_rect(Rect2(Vector2(-16, -9), Vector2(32, 18)), Color(v.color))
		draw_rect(Rect2(Vector2(6, -8), Vector2(9, 16)), Color("1c1c20"))
		draw_rect(Rect2(Vector2(-12, -2), Vector2(12, 4)), Color("1c1c20"))
		draw_set_transform(Vector2.ZERO)
		if v.kind == "arson" or v.kind == "muscle":
			for i in 4:
				var up: float = fmod(_t * 18.0 + i * 11.0, 44.0)
				draw_circle(c + Vector2(sin(_t + i) * 6.0, -up - 8.0), 5.0 + up * 0.12, Color(0.2, 0.2, 0.22, 0.5 - up / 100.0))
		draw_string(_font, c + Vector2(-26, -20), str(v.gang).capitalize(), HORIZONTAL_ALIGNMENT_LEFT, -1, 12, Color(1, 0.95, 0.85, 0.9))


func _draw_parked() -> void:
	if Game.vehicle != "" or not Game.facts.has("parked"):
		return
	var pk: Dictionary = Game.facts.parked
	var c := tile_center(Vector2i(int(pk.x), int(pk.y)))
	draw_rect(Rect2(c + Vector2(-12, -5), Vector2(30, 16)), Pal.SHADOW)
	draw_rect(Rect2(c + Vector2(-15, -8), Vector2(30, 16)), Color(Cars.color_of(Game, str(pk.id))))
	draw_rect(Rect2(c + Vector2(-6, -6), Vector2(12, 12)), Color("3a3a42"))


func _draw_player() -> void:
	_draw_parked()
	if Game.vehicle != "": # the borrowed starter vehicle: Nonna's pizza car, Han's van, the yard's truck
		draw_arc(player_pos, 20, 0, TAU, 24, Pal.RED, 3)
		draw_set_transform(player_pos, player_dir.angle())
		var r := Rect2(Vector2(-15, -8), Vector2(30, 16))
		draw_rect(Rect2(r.position + Vector2(3, 4), r.size), Pal.SHADOW)
		draw_rect(r, {"pizza_car": Color("f1ede4"), "delivery_van": Color("2a9d8f"), "produce_truck": Color("8ab17d"), "beater": Color("8a6e4a"), "sedan": Color("1e1e24")}.get(Game.vehicle, Color(Cars.color_of(Game, Game.vehicle))))
		draw_rect(Rect2(r.position + Vector2(9, 2), Vector2(12, 12)), Color("3a3a42"))
		draw_rect(Rect2(r.position + Vector2(11, 5), Vector2(8, 6)), Pal.RED)
		draw_rect(Rect2(Vector2(13, -6), Vector2(2, 4)), Color("ffe9a0")) # headlights show which way it faces
		draw_rect(Rect2(Vector2(13, 2), Vector2(2, 4)), Color("ffe9a0"))
		draw_set_transform(Vector2.ZERO)
		return
	var fc := 3 if player_dir.x > 0.5 else (2 if player_dir.x < -0.5 else (0 if player_dir.y > 0 else 1))
	CityLife.person(self, player_pos + Vector2(0, 14), PixelPerson.look_for("player"), fc, _t * 8.0, false, 0.5, true)


## Front face details under a rooftop: shop awnings, window rows (some lit at night), garage doors.
func _draw_face(r: Rect2, h: float, c: Color, style: String, rng: RandomNumberGenerator, is_place: bool) -> void:
	var y0 := r.end.y
	var dark := Pal.side(c)
	match style:
		"shop":
			var x := r.position.x + 4
			var k := 0
			while x < r.end.x - 8:
				var seg := minf(10.0, r.end.x - 4 - x)
				draw_rect(Rect2(x, y0, seg, minf(6.0, h - 1)), Color("f4ead5") if k % 2 == 0 else c.lightened(0.2).darkened(0.25))
				x += 10
				k += 1
			if h > 12: # lit shop window under the awning
				var wr := Rect2(r.position.x + 6, y0 + 7, r.size.x - 12, h - 8)
				draw_rect(wr, dark.darkened(0.3))
				_lights.append({"rect": wr.grow(-1)})
		"warehouse":
			var dx := r.position.x + 10
			while dx < r.end.x - 24:
				draw_rect(Rect2(dx, y0 + 2, 20, h - 2), dark.darkened(0.35))
				for ln in 2:
					draw_line(Vector2(dx, y0 + 5 + ln * 4), Vector2(dx + 20, y0 + 5 + ln * 4), dark, 1)
				dx += 34
		_:
			var rows := maxi(1, int((h - 4) / 12))
			var cols := int((r.size.x - 8) / 14)
			for ry in rows:
				for cx in cols:
					var wr := Rect2(r.position.x + 7 + cx * 14, y0 + 4 + ry * 12, 7, 6)
					draw_rect(wr, dark.darkened(0.35))
					if style == "rough":
						draw_line(wr.position, wr.end, Pal.PIER, 1) # boarded up
					elif rng.randf() < (0.55 if style == "tower" else 0.4):
						_lights.append({"rect": wr})
			if style == "brick": # fire escape zigzag down the corner
				for z in rows:
					draw_line(Vector2(r.end.x - 6, y0 + 3 + z * 12), Vector2(r.end.x - 12, y0 + 11 + z * 12), Color("2a2a30"), 2)


func _draw_lamp(p: Vector2) -> void:
	_pxc(p + Vector2(2, 3), 3.5, Pal.SHADOW)
	_pxc(p, 3.5, Color("2a2a30"))
	_pxc(p, 2.0, Color("e9c46a"))
	_lights.append({"p": p, "r": 52.0})


func _draw_boat(p: Vector2, horizontal: bool) -> void:
	var sz := Vector2(34, 14) if horizontal else Vector2(14, 34)
	var hull := Rect2(p - sz / 2, sz)
	draw_rect(Rect2(hull.position + Vector2(3, 4), sz), Pal.SHADOW)
	draw_rect(hull, Color("c9b79c"))
	draw_rect(hull.grow(-3), Color("a8775a"))
	var cabin := Rect2(p - Vector2(5, 4), Vector2(10, 8))
	Pal.box(self, cabin, Color("f4ead5"), 3, false)
	draw_line(hull.position + Vector2(-8 if horizontal else 7, 7 if horizontal else -8), hull.position + Vector2(-2 if horizontal else 7, 7 if horizontal else -2), Color(1, 1, 1, 0.5), 2)


## Sun shadows: long and to the west in the morning, short at noon, long to the east at dusk, gone at night.
## Returns (dx, dy, alpha).
func _sun_shadow() -> Vector3:
	var h := fposmod(Game.hour(), 24.0)
	var k := clampf((h - 6.0) / 12.0, 0.0, 1.0) # 0 sunrise .. 1 sunset
	var dx := lerpf(-22.0, 22.0, k)
	var len := 1.0 - sin(k * PI) # 1 at the horizon, 0 at noon
	var a := 0.2 * (1.0 - night) + 0.08 * night
	return Vector3(dx * (0.35 + len * 0.9), 6.0 + len * 8.0, a)


## Evening tint, then the warm lights on top so they glow: lamps, lit windows, shop fronts.
func _draw_night() -> void:
	if rain > 0.02:
		for l in _lights:
			if l.has("p") and l.r < 60.0 and _vr.has_point(l.p):
				CityWeather.reflection(self, l.p, rain, maxf(night, 0.3))
	if night <= 0.01:
		_glow.pools = []
		_glow.cones = []
		_glow.streaks = []
		_glow.queue_redraw()
		_draw_weather_overlay()
		return
	var tc: Color = Clock.tint(Game.hour())
	draw_rect(Rect2(Vector2(-OUT_PAD, -OUT_PAD), size_px() + Vector2(OUT_PAD, OUT_PAD) * 2), Color(tc.r, tc.g, tc.b, 0.6 * night))
	var pools: Array = _ext_pools.duplicate()
	for l in _lights:
		if l.has("p"):
			pools.append({"p": l.p, "r": l.r * 1.6, "c": Color(1.0, 0.7, 0.34, 0.26 * night)})
		else:
			draw_rect(l.rect, Color(1, 0.86, 0.5, 0.95 * night))
			var rc: Rect2 = l.rect
			pools.append({"p": rc.get_center(), "r": 22.0, "c": Color(1.0, 0.8, 0.45, 0.22 * night)})
	_glow.pools = pools
	_glow.cones = _beams.duplicate()
	var wet: Array = []
	if rain > 0.1:
		for l in _lights:
			if l.has("p") and l.r < 60.0 and _vr.has_point(l.p):
				wet.append({"p": l.p, "c": Color(1.0, 0.8, 0.5, 0.28 * rain * maxf(night, 0.3))})
	_glow.streaks = wet
	_glow.queue_redraw()
	_draw_weather_overlay()


## Pixel-art circle: horizontal scanlines snapped to a 3px grid, so it reads as chunky pixels.
func _pxc(p: Vector2, rad: float, col: Color) -> void:
	var step := 3.0
	var y := -rad
	while y < rad:
		var cy := y + step / 2
		var hw := sqrt(maxf(rad * rad - cy * cy, 0.0))
		var x0 := snappedf(p.x - hw, step)
		var x1 := snappedf(p.x + hw, step)
		if x1 > x0:
			draw_rect(Rect2(x0, snappedf(p.y + y, step), x1 - x0, step), col)
		y += step


## A deterministic scatter of 2x2 dots on a tile: pixel-art texture for roads and grass.
func _speckle(r: Rect2, a: int, b: int, col: Color, n: int) -> void:
	var h := (a * 73856093) ^ (b * 19349663)
	for i in n:
		h = (h * 1103515245 + 12345) & 0x7fffffff
		var px := (h % 16) * 3.0
		var py := ((h >> 8) % 16) * 3.0
		draw_rect(Rect2(r.position + Vector2(px, py), Vector2(3, 3)), col)


## The world around the map, drawn once behind everything: sea to the south, fields east,
## grass and woods west and north, with the streets carrying on past the edge to a turnaround.
func _build_outside() -> void:
	if _outside != null:
		_outside.queue_free()
	_outside = Node2D.new()
	_outside.z_index = -50
	add_child(_outside)
	_outside.draw.connect(_draw_outside)
	_outside.queue_redraw()


func _draw_outside() -> void:
	var o := _outside
	var m := size_px()
	var land := Vector2(m.x, City.BH * City.BLOCK * TS)
	var big := Rect2(Vector2(-OUT_PAD, -OUT_PAD), m + Vector2(OUT_PAD, OUT_PAD) * 2)
	var forest_floor := Pal.TREE.darkened(0.42)
	o.draw_rect(big, forest_floor)
	# sea: everything south of the harbor
	var sea := Rect2(Vector2(big.position.x, m.y), Vector2(big.size.x, OUT_PAD))
	o.draw_rect(sea, Pal.WATER)
	for i in 160:
		var wx := big.position.x + fposmod(i * 977.0, big.size.x)
		var wy := m.y + 40 + fposmod(i * 389.0, OUT_PAD - 60)
		o.draw_rect(Rect2(wx, wy, 36, 3), Pal.WATER.lightened(0.14))
	# dense woods all round, thinning toward the map so the tiles' own trees blend in
	var rng := RandomNumberGenerator.new()
	rng.seed = 4242
	var x := big.position.x
	while x < big.end.x:
		var y := big.position.y
		while y < land.y + 60:
			var p := Vector2(x + rng.randf() * 80, y + rng.randf() * 80)
			y += 74
			if Rect2(Vector2.ZERO, land).has_point(p):
				continue
			var rad := rng.randf_range(15, 24)
			Pal.pxc(o, p + Vector2(5, 7), rad, Pal.SHADOW)
			Pal.pxc(o, p + Vector2(0, 3), rad, Pal.side(Pal.TREE).darkened(0.2))
			Pal.pxc(o, p, rad, Pal.TREE.darkened(0.2))
			Pal.pxc(o, p + Vector2(-3, -3), rad * 0.45, Pal.TREE.lightened(0.04))
		x += 74
	# mountains: ridges well past the trees on the north, west and east, so the world seems to go on
	for side in 3:
		var span: float = (m.x + 1800.0) if side == 0 else (land.y + 1800.0)
		var n := int(span / 170.0)
		for k in n:
			var along := -900.0 + k * 170.0 + rng.randf() * 80.0
			var off := 820.0 + rng.randf() * 380.0
			var c := Vector2(along, -off) if side == 0 else (Vector2(-off, along + 300.0) if side == 1 else Vector2(m.x + off, along + 300.0))
			var hgt := 380.0 + rng.randf() * 420.0
			var wid := 300.0 + rng.randf() * 240.0
			var tip := c + Vector2(0, -hgt)
			o.draw_colored_polygon(PackedVector2Array([c + Vector2(-wid, 0), tip, c + Vector2(wid, 0)]), Color("5d6a73").darkened(0.15))
			o.draw_colored_polygon(PackedVector2Array([tip, c + Vector2(wid, 0), c + Vector2(wid * 0.1, 0)]), Color("5d6a73").darkened(0.38))
			o.draw_colored_polygon(PackedVector2Array([tip + Vector2(-wid * 0.2, hgt * 0.3), tip, tip + Vector2(wid * 0.2, hgt * 0.3), tip + Vector2(0, hgt * 0.2)]), Color("e9eef0"))


func _outside_road(r: Rect2, col: Color, horizontal: bool) -> void:
	pass


func _near_outside_road(p: Vector2) -> bool:
	return false


## Every street as a stretch of real road. Cars drive each stretch end to end and turn around at the
## ends, so they never leave the tarmac: streets that run off the west, north or east edge keep going
## out into the countryside, the others end at the boardwalk, the paving or the last dirt track.
func _road_segments() -> Array:
	var out: Array = []
	for h in [true, false]:
		var lines: Array = range(0, City.BH * City.BLOCK, City.BLOCK) if h else range(0, City.W, City.BLOCK)
		var length: int = City.W if h else City.BH * City.BLOCK
		for line in lines:
			var start := -1
			for k in length + 1:
				var ok := false
				if k < length:
					var tx: int = k if h else line
					var ty: int = line if h else k
					var t: int = city.tiles[ty][tx]
					ok = t == City.ROAD or t == City.DIRT
				if ok and start < 0:
					start = k
				elif not ok and start >= 0:
					if k - start >= 8:
						var lo := (start + 0.5) * TS
						var hi := (k - 0.5) * TS
						if start == 0:
							lo = -OUT_ROAD * TS
						if k == length and h:
							hi = (length + OUT_ROAD) * TS
						out.append({"h": h, "line": line, "lo": lo, "hi": hi, "hwy": (h and line == City.HWY_Y) or (not h and line == City.HWY_X)})
					start = -1
	return out


## Pixel ellipse (scanlines snapped to the 3px grid).
func _pxe(c: Vector2, rx: float, ry: float, col: Color) -> void:
	var step := 3.0
	var y := -ry
	while y < ry:
		var cy := (y + step / 2) / ry
		var hw := rx * sqrt(maxf(1.0 - cy * cy, 0.0))
		var x0 := snappedf(c.x - hw, step)
		var x1 := snappedf(c.x + hw, step)
		if x1 > x0:
			draw_rect(Rect2(x0, snappedf(c.y + y, step), x1 - x0, step), col)
		y += step


func _draw_stadium(r: Rect2) -> void:
	var c := r.get_center()
	_pxe(c + Vector2(8, 18), 88, 82, Pal.SHADOW)
	_pxe(c + Vector2(0, 10), 86, 80, Color("55606a").darkened(0.35)) # outer wall, the 2.5D side
	_pxe(c, 86, 80, Color("8a949c")) # concrete bowl
	_pxe(c, 74, 68, Color("c0392b").darkened(0.1)) # stands
	_pxe(c, 62, 56, Color("55606a"))
	_pxe(c, 56, 50, Color("5a8f3a")) # pitch
	for k in 5:
		draw_rect(Rect2(c.x - 42 + k * 17, c.y - 34, 8, 68), Color("6aa044") if k % 2 == 0 else Color("5a8f3a"))
	draw_rect(Rect2(c.x - 40, c.y - 32, 80, 2), Color(1, 1, 1, 0.8))
	draw_rect(Rect2(c.x - 40, c.y + 30, 80, 2), Color(1, 1, 1, 0.8))
	draw_rect(Rect2(c.x - 1, c.y - 32, 2, 64), Color(1, 1, 1, 0.8))
	_pxc(c, 9, Color(1, 1, 1, 0.5))
	for corner in [Vector2(-80, -70), Vector2(80, -70), Vector2(-80, 70), Vector2(80, 70)]: # floodlight towers
		var tp: Vector2 = c + corner * 0.9
		Pal.box(self, Rect2(tp - Vector2(4, 4), Vector2(8, 8)), Color("c9b79c"), 22, false)
		_lights.append({"p": tp + Vector2(0, -6), "r": 64.0})


func _draw_station_sign(r: Rect2, kind: String) -> void:
	var col := Color("2a6fd6") if kind == "subway" else Color("2f9d57")
	var pos := r.position + Vector2(r.size.x - 22, 4)
	draw_rect(Rect2(pos + Vector2(2, 3), Vector2(18, 18)), Pal.SHADOW)
	draw_rect(Rect2(pos, Vector2(18, 18)), col)
	draw_rect(Rect2(pos, Vector2(18, 18)), Color("f4ead5"), false, 2.0)
	draw_string(_font, pos + Vector2(4, 15), "M" if kind == "subway" else "B", HORIZONTAL_ALIGNMENT_LEFT, -1, 14, Color("f4ead5"))
	_lights.append({"p": pos + Vector2(9, 9), "r": 40.0})


## Things you notice from far away: harbor cranes along the boardwalk and the Harbor Bridge, which is
## the ring road carried out over the water on a causeway.
func _draw_skyline_extras() -> void:
	var py := City.BH * City.BLOCK * TS
	for cx in [5 + City.OXB * 5, 9 + City.OXB * 5, 38 + City.OXB * 5, 43 + City.OXB * 5, 50 + City.OXB * 5, 56 + City.OXB * 5]: # tile columns along the boardwalk
		var p := Vector2(cx * TS + TS / 2, py + 8)
		if not Rect2(p - Vector2(60, 160), Vector2(120, 260)).intersects(_vr):
			continue
		draw_rect(Rect2(p + Vector2(8, 6), Vector2(14, 14)), Pal.SHADOW)
		Pal.box(self, Rect2(p + Vector2(-9, -9), Vector2(18, 18)), Color("e9a23b"), 44, false) # tower
		draw_rect(Rect2(p + Vector2(-3, -12), Vector2(6, 90)), Color("c0392b")) # boom over the water
		draw_rect(Rect2(p + Vector2(-3, -12 + 90), Vector2(6, 4)), Color("7a1f14"))
		Pal.box(self, Rect2(p + Vector2(-8, 58), Vector2(16, 10)), Color("2a9d8f") if cx % 2 == 0 else Color("e76f51"), 6) # container on the hook
	var hx := City.HWY_X * TS + TS / 2
	var y0 := py + TS
	var y1 := (City.H + 34) * TS
	if Rect2(hx - 60, y0, 120, y1 - y0).intersects(_vr):
		var seg := 96.0
		var y := y0
		while y < y1:
			var a := clampf((y1 - y) / (seg * 6.0), 0.0, 1.0) # fades into the haze at the far end
			if Rect2(hx - 40, y, 80, seg).intersects(_vr):
				draw_rect(Rect2(hx - 20, y + 14, 44, seg), Color(0, 0, 0, 0.18 * a)) # shadow on the water
				draw_rect(Rect2(hx - 22, y + 8, 44, seg), Color(Pal.side(Pal.ROAD), a)) # underside
				draw_rect(Rect2(hx - 22, y, 44, seg), Color(Pal.ROAD, a))
				draw_rect(Rect2(hx - 2, y, 4, seg), Color(Pal.LINE, a))
				draw_rect(Rect2(hx - 22, y, 3, seg), Color(1, 1, 1, 0.5 * a))
				draw_rect(Rect2(hx + 19, y, 3, seg), Color(1, 1, 1, 0.5 * a))
				draw_rect(Rect2(hx - 26, y + 20, 8, 12), Color(Pal.WALK.darkened(0.2), a)) # pier
				draw_rect(Rect2(hx + 18, y + 20, 8, 12), Color(Pal.WALK.darkened(0.2), a))
				_lights.append({"p": Vector2(hx - 22, y + 4), "r": 40.0})
				_lights.append({"p": Vector2(hx + 22, y + 4), "r": 40.0})
			y += seg


func _draw_weather_overlay() -> void:
	var zoom: float = get_canvas_transform().get_scale().x
	if rain > 0.02:
		CityWeather.rain(self, _vr, _t, zoom, rain)
	if fog > 0.02:
		CityWeather.fog(self, _vr, _t, fog)


## Lot-sized buildings that get scaffolding and a crane on their construction days (six days in ten).
func _pick_sites() -> void:
	_sites.clear()
	var n := 0
	for b in city.buildings:
		if b.place != "" or b.style in ["house", "trailer"] or b.floors < 2:
			continue
		n += 1
		if n % 23 == 0:
			_sites.append({"rect": _brect(b)})


## Chimney smoke, steam from the street, flags, shop signs and birds (scripts/view/city_anim.gd).
func _draw_life_details() -> void:
	var n := 0
	for b in city.buildings:
		n += 1
		var r := _brect(b)
		if not r.grow(60.0).intersects(_vr):
			continue
		if b.place == "" and b.style == "house":
			var lawn := Rect2(Vector2(b.rect.position) * TS + Vector2(4, 4), Vector2(b.rect.size) * TS - Vector2(8, 8))
			var hr := Rect2(lawn.position + Vector2(10, 8), lawn.size * Vector2(0.6, 0.5))
			if n % 3 != 0:
				CityAnim.smoke(self, hr.end - Vector2(14, hr.size.y - 4) + Vector2(3.5, 0), _t, n)
		elif b.place == "" and b.style == "shop" and b.floors >= 2 and fmod(b.tint * 97.0, 1.0) < 0.45 and (night > 0.15 or fog > 0.1):
			CityAnim.open_sign(self, r, _height(b), fmod(b.tint * 13.0, 1.0), _t, night, _lights)
		elif b.place == "" and b.style in ["brick", "warehouse"] and n % 4 == 0:
			CityAnim.smoke(self, r.position + Vector2(r.size.x * 0.75, r.size.y * 0.3), _t, n)
	for pid in FLAG_PLACES:
		if Exteriors.has(pid):
			continue # they fly their own
		var pl: Dictionary = city.places[pid]
		var fr := _brect({"rect": pl.rect})
		if fr.grow(60.0).intersects(_vr):
			CityAnim.flag(self, fr.position + Vector2(10, 12), FLAG_PLACES[pid], _t)
			if pid == "cityhall" or pid == "stadium":
				CityAnim.flag(self, fr.position + Vector2(fr.size.x - 14, 12), Color("2a6fd6"), _t + 1.0)
	for by in City.BH: # steam from the manholes in the older, busier districts
		for bx in City.BW:
			if (bx * 7 + by * 3) % 4 != 0:
				continue
			var k := city.district_key(Vector2i(bx, by))
			if not k in ["D", "E", "R", "O", "C"]:
				continue
			var vp := Vector2(bx * City.BLOCK + 2.5, by * City.BLOCK + 0.5) * TS
			if _vr.has_point(vp):
				CityAnim.steam(self, vp, _t, bx * 11 + by)
	if night < 0.4 and rain < 0.1:
		CityAnim.birds(self, _vr, _t, City.W * TS)
