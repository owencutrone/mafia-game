extends Node2D
## Draws the city from above in the Retro 70s style: roads with dashed lines and crosswalks,
## sidewalks, rooftops with little vents, parks with trees, piers, moving cars.
## Reads City data and a few fields set by the scene; it never changes game state.

const TS := 48.0 # pixels per tile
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
var gang_wants: Array = []   # [{gang, color}] gang cars that should roam (TurfLife.car_wants), set by city.gd
var turf_owners: Dictionary = {}   # district key -> owner gang, for colours, tags and lookouts (TurfLife.owners)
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
var ragdolls := Ragdoll.new()  # people thrown by cars, riders thrown off bikes (scripts/world/ragdoll.gd)
var player_hidden := false      # true while the player is a ragdoll
var _glow := CityGlow.new()
var _beams: Array = []
var _grade := CityGrade.new()
var _traffic := CityTraffic.new()
var _ai := TrafficAI.new()
var _gang_t := 0.0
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
		_cars.append({"seg": sg, "h": sg.h, "line": sg.line, "at": along, "dir": dir, "lo": sg.lo, "hi": sg.hi, "speed": rng.randf_range(40, 95) * (1.6 if sg.hwy else 1.0) * (0.7 if kind in ["delivery", "limo"] else 1.0),
			"color": CityLife.paint(kind, rng.randi()), "kind": kind})
	_life.setup(c)
	ragdolls.solid = func(p: Vector2) -> bool:
		var t := tile_at(p)
		return not city.is_road(t) and city.solid_rect(t).has_point(p)
	_ai.set_rings(c.roundabouts)
	_ai.set_ramps(c.ramps.map(func(t: Vector2i) -> Vector2: return Vector2(t.x * TS + TS, t.y * TS + TS)))
	_ai.setup(segs)
	_traffic.ai = _ai
	_traffic.setup(segs)
	Exteriors.restart_warm()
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
	_life.crowd = StreetEvents.crowd(Game.hour())
	_life.hour = Game.hour()
	_life.update(delta)
	ragdolls.step(delta)
	StreetProps.update(_street_props, delta)
	var dy: int = Game.day
	var hr := Game.hour()
	rain = Weather.rain(dy, hr)
	fog = Weather.fog(dy, hr)
	parade_on = Weather.parade(dy, hr)
	market_on = Weather.market(dy, hr)
	crews = Weather.crew_working(dy, hr)
	var stars_n := CityTraffic.stars(wanted_heat())
	_traffic.on_break = CityTraffic.donut_hour(hr)
	_traffic.update(delta, player_pos, stars_n, _vr, player_dir)
	_gawk_t -= delta
	if _gawk_t <= 0.0:
		_gawk_t = 1.0
		_life.gawk(_traffic.focus_points(), 140.0)   # walkers stop to watch crashes and arrests
	_sync_gang_cars(delta)
	for car in _cars:
		if car.get("stun", 0.0) > 0.0: # shoved by a crash: slides, then sits stalled and smoking
			car.stun -= delta
			car.at = clampf(car.at + car.get("push", 0.0) * delta, car.lo, car.hi)
			car.push = move_toward(car.get("push", 0.0), 0.0, 140.0 * delta)
			car["stuck"] = true
		else:
			car["stuck"] = _traffic.blocks(car.h, car.line, car.at, car.dir)   # behind a fender bender, an arrest, a tow truck
	_ai.honks.clear()
	_ai.step(_cars + _traffic.live_cops(stars_n), delta, player_pos, player_dir, _vr)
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
	_detail = zoom0 > 0.45 and not Settings.low_graphics # zoomed far out: skip tiny ground details nobody can see
	_update_layers(vr, zoom0)
	var zoom: float = get_canvas_transform().get_scale().x
	_draw_cars()
	_draw_tunnels()
	CityAnim.boats(self, _vr, _t, City.W * TS, City.BH * City.BLOCK)
	_draw_skyline_extras()
	if hover_place != "" and city.places.has(hover_place): # the building under the mouse (not in the cached layer)
		draw_rect(lot_px(city.places[hover_place]).grow(-4), Color(1, 1, 1, 0.16))
	for i in _sites.size():
		if Weather.site_active(Game.day, i) and _sites[i].rect.grow(160.0).intersects(_vr):
			CityWeather.construction(self, _sites[i].rect, _t, crews, i)
	_draw_life_details()
	if _detail:
		CityDetail.animated(self, city, _vr, _t, night)
	if market_on:
		CityWeather.market(self, vr, _t)
	if parade_on:
		CityWeather.parade(self, vr, _t)
	for id in street_people:
		var d: Dictionary = Game.PEOPLE[id]
		if Game.people.has(id) and (not Game.people[id].alive or Missions.away(id)):
			continue
		CityLife.person(self, tile_center(street_people[id]) + Vector2(0, 12), PixelPerson.look_for(id), 0, 0.0, false, 0.5)
	_life.draw_peds(self, vr, zoom, night, _lights)
	ragdolls.draw(self, _vr)
	_life.draw_bubbles(self, _font, player_pos, zoom)
	StreetProps.draw(self, street_props, vr)
	_draw_van()
	_draw_stakeout_van()
	if not turf_owners.is_empty():
		TurfMarks.draw(self, city, _vr, _t, turf_owners, player_pos, _font)
	_draw_rival_vans()
	if show_player and not player_hidden:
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
		if _brect(b).grow(60.0).intersects(_vr):
			Exteriors.draw_lit(self, Exteriors.id_of(b), b.rect, _t, night)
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
	_update_layer("ground", vr, zoom, "%d %s" % [int(rain * 8.0), Settings.low_graphics])
	var painted: bool = Exteriors._warmed >= city.buildings.size() # until every building is painted, redraw a few times a second
	_update_layer("buildings", vr, zoom, "%d %s" % [int(night * 10.0), "done" if painted else str(Engine.get_process_frames() / 15)])


func _update_layer(name: String, vr: Rect2, zoom: float, key: String) -> void:
	if not _layers.has(name):
		var node: Node2D = (get_script() as GDScript).new()
		node.layer = name
		node._life = _life # the buildings layer draws the still props and parked cars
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
		node._detail = zoom > 0.45 and not Settings.low_graphics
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
	_life.draw_props(self, _vr) # still things: hydrants, benches, trees, parked cars
	_life.draw_parked(self, _vr, night)
	for b in city.buildings:
		if _brect(b).grow(60.0).intersects(_vr):
			_draw_building(b)


## Bridges: a road tile with water beside it gets a rail on that side (cars cannot leave the deck: water is a wall).
## Tunnels: a roof over the street (cars underneath are hidden by the traffic AI, the player shows through dimly).
func _draw_tunnels() -> void:
	for t: Rect2 in city.tunnels:
		if not t.grow(60.0).intersects(_vr):
			continue
		draw_rect(t, Color(0.12, 0.12, 0.14, 0.86))
		draw_rect(Rect2(t.position, Vector2(t.size.x, 6)), Color("6a6e74"))
		draw_rect(Rect2(t.position + Vector2(0, t.size.y - 6), Vector2(t.size.x, 6)), Color("6a6e74"))
		for k in range(0, int(t.size.x / 96.0)):
			draw_rect(Rect2(t.position + Vector2(48 + k * 96.0, 10), Vector2(10, t.size.y - 20)), Color(1, 0.85, 0.5, 0.18)) # ceiling lights
		for px in [t.position.x, t.end.x - 14.0]:
			draw_rect(Rect2(px, t.position.y - 6, 14, t.size.y + 12), Color("55595f"))


func _bridge_rails(x: int, y: int, r: Rect2) -> void:
	var rail := Color("8a8f96")
	var post := Color("4a4e54")
	if y > 0 and city.tiles[y - 1][x] == City.WATER:
		draw_rect(Rect2(r.position, Vector2(TS, 7)), rail)
		for k in 4:
			draw_rect(Rect2(r.position + Vector2(2 + k * 12, 0), Vector2(3, 9)), post)
	if y < City.H - 1 and city.tiles[y + 1][x] == City.WATER and y < City.BH * City.BLOCK - 1:
		draw_rect(Rect2(r.position + Vector2(0, TS - 7), Vector2(TS, 7)), rail)
		for k in 4:
			draw_rect(Rect2(r.position + Vector2(2 + k * 12, TS - 9), Vector2(3, 9)), post)
	if x > 0 and city.tiles[y][x - 1] == City.WATER:
		draw_rect(Rect2(r.position, Vector2(7, TS)), rail)
	if x < City.W - 1 and city.tiles[y][x + 1] == City.WATER:
		draw_rect(Rect2(r.position + Vector2(TS - 7, 0), Vector2(7, TS)), rail)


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
					_bridge_rails(x, y, r)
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
			var o := Vector2(bx * City.BLOCK + City.RDW, by * City.BLOCK + City.RDW) * TS
			var blk := Rect2(o, Vector2(4, 4) * TS)
			var grid_blk := city.is_grid_block(Vector2i(bx, by))
			if grid_blk and City.DISTRICTS[city.district_key(Vector2i(bx, by))].style != "trailer":
				draw_rect(blk.grow(-City.CURB / 2.0), Pal.WALK, false, City.CURB)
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
			# two-lane streets: a dashed centre line on the seam between the two road rows (or columns)
			if rl and rr and rd and not ru:
				draw_line(Vector2(x, y + 1) * TS + Vector2(10, 0), Vector2(x, y + 1) * TS + Vector2(TS - 10, 0), Pal.LINE, 2)
			elif ru and rd and rr and not rl:
				draw_line(Vector2(x + 1, y) * TS + Vector2(0, 10), Vector2(x + 1, y) * TS + Vector2(0, TS - 10), Pal.LINE, 2)
	# highways: solid double yellow, white edge lines, no dashes
	var hx0 := City.MARGIN * TS
	var hx1 := (City.W - City.MARGIN) * TS
	var hy1 := City.BH * City.BLOCK * TS
	for hyl: int in City.HWY_YS:
		var hy: float = hyl * TS + TS
		for off in [-3.0, 1.0]:
			draw_rect(Rect2(hx0, hy + off, hx1 - hx0, 2), Pal.LINE)
		for off in [-TS + 4.0, TS - 6.0]:
			draw_rect(Rect2(hx0, hy + off, hx1 - hx0, 2), Color(1, 1, 1, 0.5))
	for hxl: int in City.HWY_XS:
		var hx: float = hxl * TS + TS
		for off in [-3.0, 1.0]:
			draw_rect(Rect2(hx + off, hx0, 2, hy1 - hx0), Pal.LINE)
		for off in [-TS + 4.0, TS - 6.0]:
			draw_rect(Rect2(hx + off, hx0, 2, hy1 - hx0), Color(1, 1, 1, 0.5))
	for gy in range(0, City.BH * City.BLOCK, City.BLOCK): # crosswalk stripes at each square crossing
		for gx in range(0, City.W - 1, City.BLOCK):
			var c := Vector2(gx, gy) * TS
			if not Rect2(c, Vector2.ONE * TS * 2).intersects(_vr):
				continue
			if not city.is_grid_block(Vector2i(gx / City.BLOCK, gy / City.BLOCK)) and not city.is_grid_block(Vector2i(gx / City.BLOCK - 1, gy / City.BLOCK - 1)):
				continue
			if not (city.tiles[gy][gx] == City.ROAD and city.tiles[gy + 1][gx + 1] == City.ROAD and city.tiles[gy][gx + 2] == City.ROAD and city.tiles[gy + 2][gx] == City.ROAD):
				continue
			for k in 8: # zebra crossings just outside the 2x2 intersection, east and south of it
				draw_rect(Rect2(c + Vector2(2 * TS + 4, 5 + k * 12), Vector2(12, 5)), Color(1, 1, 1, 0.55))
				draw_rect(Rect2(c + Vector2(5 + k * 12, 2 * TS + 4), Vector2(5, 12)), Color(1, 1, 1, 0.55))
	if _detail:
		CityDetail.draw(self, city, _vr, _draw_lamp)
	for rc in city.roundabouts:
		if Rect2(rc - Vector2(80, 80), Vector2(160, 160)).intersects(_vr):
			draw_circle(rc, City.ISLAND_R + 5.0, Pal.WALK)
			draw_circle(rc, City.ISLAND_R, Pal.GRASS)
			_pxc(rc + Vector2(0, -3), 11.0, Pal.TREE)
	_draw_gates()


## Winding suburban streets: constant-width asphalt with curbs along a smooth centre line, a lane dash, and a
## turnaround with a grass island at cul-de-sac ends.
const CURVE_ROAD := 84.0
const CURVE_CURB := 96.0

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
				draw_circle(cv.bulb * TS, (92.0 if pass_i == 0 else 84.0), col)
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
			draw_circle(cv.bulb * TS, 27.0, Pal.WALK)
			draw_circle(cv.bulb * TS, 22.0, Pal.GRASS)
			_pxc(cv.bulb * TS + Vector2(0, -3), 10.0, Pal.TREE)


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
	# set back from the street: shrink the art by the curb strip on every side that faces a road
	var r: Rect2i = b.rect
	var l := 0.0; var t := 0.0; var rr := 0.0; var bo := 0.0
	for x in range(r.position.x, r.end.x):
		if city.is_road(Vector2i(x, r.position.y - 1)): t = City.CURB
		if city.is_road(Vector2i(x, r.end.y)): bo = City.CURB
	for y in range(r.position.y, r.end.y):
		if city.is_road(Vector2i(r.position.x - 1, y)): l = City.CURB
		if city.is_road(Vector2i(r.end.x, y)): rr = City.CURB
	if l + t + rr + bo > 0.0:
		var px := Rect2(Vector2(r.position) * TS, Vector2(r.size) * TS)
		var sx := (px.size.x - l - rr) / px.size.x
		var sy := (px.size.y - t - bo) / px.size.y
		draw_set_transform_matrix(Transform2D(Vector2(sx, 0), Vector2(0, sy), Vector2(px.position.x * (1.0 - sx) + l, px.position.y * (1.0 - sy) + t)))
		Exteriors.draw(self, Exteriors.id_of(b), b.rect, night, b.place != "" and b.place == hover_place, _ext_pools)
		draw_set_transform_matrix(Transform2D.IDENTITY)
		return
	Exteriors.draw(self, Exteriors.id_of(b), b.rect, night, b.place != "" and b.place == hover_place, _ext_pools)


func _draw_sign(id: String) -> void:
	var p: Dictionary = city.places[id]
	var r := lot_px(p)
	Exteriors.draw_sign(self, id, p.rect, p.name, _font)
	if id == target_place:
		var bob := sin(_t * 4.0) * 4.0
		var tip := Vector2(r.get_center().x, r.position.y - 8 + bob)
		draw_colored_polygon(PackedVector2Array([tip, tip + Vector2(-10, -14), tip + Vector2(10, -14)]), Pal.LINE)
		draw_rect(r.grow(4 + absf(bob) * 0.5), Pal.LINE, false, 3.0)


## Business heat (0-100) drives how many cops patrol and whether they chase.
## True when a cop car is within `r` pixels of you while you are wanted (used by city.gd for the pull-over).
func cop_near(r: float) -> bool:
	return _traffic.cop_near(player_pos, CityTraffic.stars(wanted_heat()), r)


var pursuit: Pursuit = null ## set by city.gd
var _street_props: Array = []
## Cones, bins and barriers (scripts/world/street_props.gd); built on first use.
var street_props: Array:
	get:
		if _street_props.is_empty() and city != null:
			_street_props = StreetProps.build(city)
		return _street_props
var drive_event: DriveEvents = null ## set by city.gd
var world_scene: WorldScenes = null ## set by city.gd (live street scene)


## Hits since the last call from cop rams and gang drive-bys: {rams, shots}.
func ai_hits() -> Dictionary:
	return {"rams": _ai.take_rams(), "shots": _ai.take_shots()}


func wanted_heat() -> float:
	var f: Dictionary = Game.facts
	return Cover.effective(Game, float(f.biz.get("heat", 0.0))) if f.has("biz") else 0.0 # cops act on heat seen through your cover


func _draw_cars() -> void:
	_traffic.draw(self, _vr, _t, night, CityTraffic.stars(wanted_heat()), _lights)
	if pursuit != null:
		PursuitDraw.draw(self, pursuit, _vr, _t, _lights)
	DriveEventDraw.draw(self, drive_event, _vr, _t)
	SceneDraw.draw(self, world_scene, TS, _vr, _t)
	_ai.draw_signals(self, _vr)
	for car in _cars:
		if parade_on and car.h and car.line == CityWeather.PARADE_ROW: # the parade street is closed to traffic
			continue
		var p: Vector2 = TrafficAI.pos(car)
		if not _vr.has_point(p) or TrafficAI.hidden(car):   # underground in a tunnel: not drawn
			continue
		var front := CityLife.car(self, p, not car.h, car.dir, car.kind, car.color, night, car.get("stun", 0.0) <= 0.0, car.get("dmg", 0.0))
		var cd: float = car.get("dmg", 0.0)
		# dents, scrapes and cracked glass are painted by CityLife.body; a hard hit also smokes while the car sits stalled
		if cd >= 30.0 and car.get("stun", 0.0) > 0.0:
			for k in 3:
				var rise := fposmod(_t * 14.0 + k * 9.0, 27.0)
				draw_circle(p + Vector2(sin(_t * 3.0 + k) * 3.0, -8.0 - rise), 3.0 + rise * 0.12, Color(0.35, 0.35, 0.36, 0.55 * (1.0 - rise / 27.0)))
		if car.get("honk", 0.0) > 0.0:
			draw_string(_font, p + Vector2(-3, -20), "!", HORIZONTAL_ALIGNMENT_LEFT, -1, 16, Color("facc15"))
		if night > 0.3:
			_lights.append({"p": front, "r": 34.0})
			var tail_p: Vector2 = p - (Vector2(0, car.dir) if not car.h else Vector2(car.dir, 0)) * 14.0
			_lights.append({"p": tail_p, "r": 11.0, "c": Color(1.0, 0.12, 0.08, 0.34)})   # tail lamps glow red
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
	draw_set_transform(Cars.parked_pos(pk, self), float(pk.get("ang", 0.0)))
	draw_rect(Rect2(Vector2(-12, -5), Vector2(30, 16)), Pal.SHADOW)
	draw_rect(Rect2(Vector2(-15, -8), Vector2(30, 16)), Color(Cars.color_of(Game, str(pk.id))))
	draw_rect(Rect2(Vector2(-6, -6), Vector2(12, 12)), Color("3a3a42"))
	draw_set_transform(Vector2.ZERO)


## Tire marks and smoke puffs left behind by hard stops and sharp corners. Each: {p, a, t, smoke}.
var _skids: Array = []
const MAX_SKIDS := 80


func add_skid(at: Vector2, dir: Vector2, strength: float, smoke: bool) -> void:
	if strength <= 0.0:
		return
	var n: int = 2 + int(strength * 3.0)
	for i in n:
		_skids.append({"p": at - dir * float(i) * 5.0, "a": dir.angle(), "t": 0.0, "smoke": smoke and i < 2, "life": 6.0 + strength * 3.0})
	while _skids.size() > MAX_SKIDS:
		_skids.pop_front()


func _draw_skids(delta: float) -> void:
	for s in _skids:
		s.t += delta
	_skids = _skids.filter(func(s: Dictionary) -> bool: return s.t < s.life)
	for s in _skids:
		var fade: float = 1.0 - s.t / s.life
		draw_set_transform(s.p, s.a)
		draw_rect(Rect2(Vector2(-4, -7), Vector2(8, 2)), Color(0.05, 0.05, 0.06, 0.45 * fade))
		draw_rect(Rect2(Vector2(-4, 5), Vector2(8, 2)), Color(0.05, 0.05, 0.06, 0.45 * fade))
		draw_set_transform(Vector2.ZERO)
		if s.smoke and s.t < 1.2:
			draw_circle(s.p + Vector2(0, -s.t * 14.0), 6.0 + s.t * 10.0, Color(0.85, 0.85, 0.85, 0.35 * (1.0 - s.t / 1.2)))


## Crash sparks and debris: short-lived bright specks thrown from an impact (and a dust puff). Each: {p, v, t, life, col}.
var _sparks: Array = []
const MAX_SPARKS := 60


func add_sparks(at: Vector2, dir: Vector2, strength: float) -> void:
	var n: int = int(clampf(strength, 0.2, 1.0) * (6.0 if Settings.low_graphics else 16.0))
	for i in n:
		var a: float = dir.angle() + randf_range(-1.1, 1.1)
		var warm: bool = randf() < 0.6
		_sparks.append({"p": at, "v": Vector2.from_angle(a) * randf_range(40.0, 150.0) * (0.5 + strength), "t": 0.0, "life": randf_range(0.25, 0.6),
			"col": Color(1.0, randf_range(0.65, 0.95), 0.35) if warm else Color(0.8, 0.78, 0.72)})
	_sparks.append({"p": at, "v": Vector2.ZERO, "t": 0.0, "life": 0.7, "col": Color(0.8, 0.76, 0.68), "dust": true})
	while _sparks.size() > MAX_SPARKS:
		_sparks.pop_front()


func _draw_sparks(delta: float) -> void:
	if _sparks.is_empty():
		return
	for s in _sparks:
		s.t += delta
		s.p += s.v * delta
		s.v *= 0.92
	_sparks = _sparks.filter(func(s: Dictionary) -> bool: return s.t < s.life)
	for s in _sparks:
		var f: float = 1.0 - s.t / s.life
		var c: Color = s.col
		if s.get("dust", false):
			draw_circle(s.p, 8.0 + s.t * 22.0, Color(c.r, c.g, c.b, 0.3 * f))
		else:
			draw_rect(Rect2(s.p - Vector2(1, 1), Vector2(2, 2)), Color(c.r, c.g, c.b, f))


func _draw_player() -> void:
	_draw_skids(get_process_delta_time())
	_draw_sparks(get_process_delta_time())
	_draw_parked()
	if Game.vehicle != "": # the borrowed starter vehicle: Nonna's pizza car, Han's van, the yard's truck
		draw_arc(player_pos, 20, 0, TAU, 24, Pal.RED, 3)
		var vk := {"pizza_car": "hatch", "delivery_van": "delivery", "produce_truck": "pickup", "beater": "sedan"}.get(Game.vehicle, "sedan") as String
		var vc: Color = {"pizza_car": Color("f1ede4"), "delivery_van": Color("2a9d8f"), "produce_truck": Color("8ab17d"), "beater": Color("8a6e4a"), "sedan": Color("1e1e24")}.get(Game.vehicle, Color(Cars.color_of(Game, Game.vehicle)))
		draw_rect(Rect2(player_pos + Vector2(-12, -5), Vector2(32, 16)), Pal.SHADOW)
		draw_set_transform(player_pos, player_dir.angle(), Vector2(1.18, 1.18))
		CityLife.body(self, vk, vc, night, true, 20.0 if Game.vehicle == "beater" else 0.0, false)
		draw_set_transform(Vector2.ZERO)
		return
	var fc := 3 if player_dir.x > 0.5 else (2 if player_dir.x < -0.5 else (0 if player_dir.y > 0 else 1))
	CityLife.person(self, player_pos + Vector2(0, 14), PixelPerson.look_for("player"), fc, _t * 8.0, false, 0.5, true)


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


## Evening tint, then the warm lights on top so they glow: lamps, lit windows, shop fronts.
func _draw_night() -> void:
	var low: bool = Settings.low_graphics
	if rain > 0.02 and not low:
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
			var lc: Color = l.get("c", Color(1.0, 0.7, 0.34, 0.26))
			pools.append({"p": l.p, "r": l.r * 1.6, "c": Color(lc.r, lc.g, lc.b, lc.a * night)})
		else:
			draw_rect(l.rect, Color(1, 0.86, 0.5, 0.95 * night))
			if low:
				continue
			var rc: Rect2 = l.rect
			pools.append({"p": rc.get_center(), "r": 22.0, "c": Color(1.0, 0.8, 0.45, 0.22 * night)})
	_glow.pools = pools
	_glow.cones = [] if low else _beams.duplicate()
	var wet: Array = []
	if rain > 0.1 and not low:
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
						out.append({"h": h, "line": line, "lo": lo, "hi": hi, "hwy": (h and line in City.HWY_YS) or (not h and line in City.HWY_XS)}.merged(city.seg_flags.get("%s:%d" % ["h" if h else "v", line], {})))
					start = -1
	return out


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


## Chimney smoke, steam from the street and birds (scripts/view/city_anim.gd).
func _draw_life_details() -> void:
	var n := 0
	for b in city.buildings:
		n += 1
		var r := _brect(b)
		if n % 4 == 0 and b.place == "" and b.style in ["brick", "warehouse"] and r.grow(60.0).intersects(_vr):
			CityAnim.smoke(self, r.position + Vector2(r.size.x * 0.75, r.size.y * 0.3), _t, n)
	for by in City.BH: # steam from the manholes in the older, busier districts
		for bx in City.BW:
			if (bx * 7 + by * 3) % 4 != 0:
				continue
			var k := city.district_key(Vector2i(bx, by))
			if not k in ["D", "E", "R", "O", "C"]:
				continue
			var vp := Vector2(bx * City.BLOCK + City.RDW + 1.5, by * City.BLOCK + 0.5) * TS
			if _vr.has_point(vp):
				CityAnim.steam(self, vp, _t, bx * 11 + by)
	if night < 0.4 and rain < 0.1:
		CityAnim.birds(self, _vr, _t, City.W * TS)


## Rival-gang cars: while a war has vans on the map, up to 3 gang cars roam and hunt you when you drive near.
func _sync_gang_cars(delta: float) -> void:
	_gang_t -= delta
	if _gang_t > 0.0:
		return
	_gang_t = 1.0
	var wants: Array = gang_wants if not gang_wants.is_empty() else rival_vans.map(func(v): return {"gang": v.gang, "color": Color(str(v.get("color", "5a2a2a")))})
	var want := mini(TurfLife.WAR_CARS, wants.size())
	var have := _cars.filter(func(c): return c.get("gang", false)).size()
	if have < want:
		var sg: Dictionary = _ai.segs[_ai.rng.randi() % _ai.segs.size()]
		for _try in 6: # prefer a street near you (but off screen), so rival turf feels patrolled
			var cand: Dictionary = _ai.segs[_ai.rng.randi() % _ai.segs.size()]
			var cp: Vector2 = TrafficAI.pos({"h": cand.h, "line": cand.line, "at": (cand.lo + cand.hi) * 0.5, "dir": 1.0})
			if cp.distance_to(player_pos) < 1400.0 and cp.distance_to(player_pos) > 500.0:
				sg = cand
				break
		var car := {"seg": sg, "h": sg.h, "line": sg.line, "at": _ai.rng.randf_range(maxf(sg.lo, 0.0), sg.hi), "dir": 1.0, "lo": sg.lo, "hi": sg.hi,
			"speed": 80.0, "color": wants[have % wants.size()].color, "kind": "sedan", "gang": true, "gang_id": wants[have % wants.size()].gang, "hunter": true}
		_cars.append(car)
	elif have > want:
		for i in range(_cars.size() - 1, -1, -1):
			if _cars[i].get("gang", false):
				_cars.remove_at(i)
				break
	for c in _cars:
		if c.get("gang", false):
			var near: bool = TrafficAI.pos(c).distance_to(player_pos) < 700.0 and Game.vehicle != ""
			if near:
				_ai.pursue(c, player_pos, 105.0)
			else:
				_ai.release(c, 80.0)
