class_name City
extends RefCounted
## The city as plain data: a grid of tiles and blocks grouped into districts, plus named places.
## No drawing here, so a 3D view could replace scripts/view later without touching this.
## District layout follows section 8 of /mnt/project-files/design/mafia/gangs-and-jobs.md.

enum { ROAD, LOT, PARK, WATER, PIER, DIRT, FIELD }

const BLOCK := 5 # a road every 5 tiles, so blocks are 4x4 tiles
const BW := 18 # blocks across: 13 of city, then the countryside
const PAVED_W := 13 * BLOCK # tiles; east of this is Cedar Flats, the far-off countryside
const HWY_Y := 15 # the county highway runs east-west along this tile row, out to Cedar Flats
const HWY_X := 60 # the ring road runs north-south along this tile column
const BH := 6 # blocks down
const W := BW * BLOCK + 1
const H := BH * BLOCK + 3 # + 2 rows of harbor water

## One letter per block. Edit this to reshape the city.
const LAYOUT := [
	"SSMMUUSSOOCCSBBBBB",
	"RRMMUUESOOCCSBBBBB",
	"RRDDJJEEDDCSSBBBBB",
	"FRDDDDEEDDSSSBBBBB",
	"FHRXXRYYRSSEEBBBBB",
	"HHSXXYYYSSEEEBBBBB",
]
## style: how buildings look. floors: [min, max]. faction "" = nobody's turf.
const DISTRICTS := {
	"D": {"name": "Downtown", "faction": "", "style": "tower", "floors": [4, 9], "ground": "6e6450"},
	"M": {"name": "Midtown", "faction": "kim", "style": "shop", "floors": [2, 4], "ground": "7a6a3a"},
	"H": {"name": "Little Harbor", "faction": "romano", "style": "shop", "floors": [1, 3], "ground": "7a6a3a"},
	"E": {"name": "Eastside Industrial", "faction": "", "style": "warehouse", "floors": [1, 2], "ground": "6a604a"},
	"J": {"name": "Sugar Hill", "faction": "jackson", "style": "brick", "floors": [2, 3], "ground": "75603a"},
	"F": {"name": "Harbor Heights", "faction": "ocampo", "style": "shop", "floors": [1, 3], "ground": "7a6a3a"},
	"Y": {"name": "Brighton Row", "faction": "pastel", "style": "brick", "floors": [2, 3], "ground": "6e5e40"},
	"X": {"name": "Southside", "faction": "hernandez", "style": "shop", "floors": [1, 2], "ground": "8a6e3a"},
	"U": {"name": "Uptown", "faction": "santos", "style": "shop", "floors": [2, 5], "ground": "7a6a3a"},
	"S": {"name": "Suburbs", "faction": "", "style": "house", "floors": [1, 1], "ground": "6f8a3a"},
	"R": {"name": "The Rough", "faction": "", "style": "rough", "floors": [1, 2], "ground": "5e5238"},
	"O": {"name": "Old Town", "faction": "", "style": "brick", "floors": [2, 4], "ground": "76603a"},
	"C": {"name": "Chinatown", "faction": "", "style": "shop", "floors": [2, 3], "ground": "7a6232"},
	"B": {"name": "Cedar Flats", "faction": "dixon", "style": "trailer", "floors": [1, 1], "ground": "9a8a4a"},
}
const PARKS := [Vector2i(1, 0), Vector2i(4, 2), Vector2i(6, 5), Vector2i(9, 1), Vector2i(10, 3), Vector2i(8, 5), Vector2i(11, 0)]

## Named places. block = which block, lot = 0..3 (2x2 corner lots) or -1 for the whole block.
## faction = whose place it is (see Game.FACTIONS). interior = a walkable room in Interiors.ROOMS.
const PLACE_DEFS := {
	"lucia": {"name": "Nonna Lucia's", "block": Vector2i(1, 4), "lot": 1, "faction": "romano", "people": [], "interior": "kitchen", "floors": 2},
	"docks": {"name": "Pier 9 Warehouse", "block": Vector2i(1, 5), "lot": -1, "faction": "romano", "people": [], "interior": "warehouse", "floors": 2},
	"home": {"name": "Your Apartment", "block": Vector2i(0, 5), "lot": 0, "faction": "", "people": [], "floors": 3},
	"pizzeria": {"name": "Gino's Pizzeria", "block": Vector2i(1, 4), "lot": 3, "faction": "", "people": ["gino"], "floors": 1},
	"cleaners": {"name": "Sunshine Cleaners", "block": Vector2i(2, 2), "lot": 0, "faction": "", "people": ["park"], "interior": "alley", "floors": 2},
	"dealer": {"name": "Sunset Motors", "block": Vector2i(6, 1), "lot": 2, "faction": "", "people": [], "interior": "showroom", "floors": 1},
	"casino": {"name": "The Golden Horseshoe", "block": Vector2i(4, 3), "lot": 1, "faction": "", "people": [], "interior": "casino", "floors": 7},
	"diner": {"name": "Rosie's Diner", "block": Vector2i(3, 3), "lot": 2, "faction": "", "people": ["ray"], "interior": "diner", "floors": 1},
	"karaoke": {"name": "Seoul Garden Karaoke", "block": Vector2i(2, 0), "lot": 3, "faction": "kim", "people": ["dooho"], "interior": "karaoke", "floors": 3},
	"produce": {"name": "Hernandez Produce", "block": Vector2i(3, 4), "lot": 0, "faction": "hernandez", "people": ["gabriel"], "interior": "truck_yard", "floors": 1},
	"grocery": {"name": "Ocampo Grocery", "block": Vector2i(0, 3), "lot": 3, "faction": "ocampo", "people": [], "interior": "ocampo_store", "floors": 2},
	"starbar": {"name": "Lucky Star Bar", "block": Vector2i(3, 0), "lot": 2, "faction": "kim", "people": ["joon"], "floors": 2},
	"taqueria": {"name": "El Farolito Taqueria", "block": Vector2i(4, 5), "lot": 1, "faction": "hernandez", "people": ["ernesto"], "floors": 1},
	"barbershop": {"name": "Jackson's Barbershop", "block": Vector2i(5, 2), "lot": 0, "faction": "jackson", "people": ["walter"], "interior": "barber", "floors": 2},
	"bathhouse": {"name": "Brighton Bathhouse", "block": Vector2i(6, 4), "lot": 0, "faction": "pastel", "people": ["tal"], "floors": 2},
	"club": {"name": "Club Santos", "block": Vector2i(4, 1), "lot": 2, "faction": "santos", "people": ["rosa"], "interior": "nightclub", "floors": 2},
	"pub": {"name": "The Anchor Pub", "block": Vector2i(8, 1), "lot": 0, "faction": "", "people": [], "interior": "pub", "floors": 2},
	"deli": {"name": "Mulberry Deli", "block": Vector2i(0, 3), "lot": 0, "faction": "", "people": [], "interior": "deli", "floors": 2},
	"tailor": {"name": "Bellini & Sons Tailors", "block": Vector2i(3, 2), "lot": 0, "faction": "", "people": [], "interior": "tailor", "floors": 3},
	"tattoo": {"name": "Ink & Anchor Tattoo", "block": Vector2i(3, 4), "lot": 2, "faction": "", "people": [], "interior": "tattoo", "floors": 1},
	"arms": {"name": "Harbor Arms", "block": Vector2i(5, 1), "lot": 0, "faction": "", "people": [], "interior": "arms", "floors": 1},
	"furnishings": {"name": "Marconi Hi-Fi & Furniture", "block": Vector2i(3, 5), "lot": 2, "faction": "", "people": [], "interior": "furniture", "floors": 2},
	"police": {"name": "Precinct House", "block": Vector2i(8, 2), "lot": 2, "faction": "", "people": [], "interior": "police_station", "floors": 3},
	"funeral": {"name": "Lombardi Funeral Home", "block": Vector2i(9, 0), "lot": 1, "faction": "", "people": [], "interior": "funeral_home", "floors": 2},
	"church": {"name": "St. Dom's Church", "block": Vector2i(9, 0), "lot": 3, "faction": "", "people": [], "interior": "church", "floors": 3},
	"dragon": {"name": "Golden Dragon Restaurant", "block": Vector2i(11, 1), "lot": 1, "faction": "", "people": [], "floors": 2},
	"cityhall": {"name": "City Hall", "block": Vector2i(8, 2), "lot": 0, "faction": "", "people": [], "floors": 7},
	"railyard": {"name": "Eastside Rail Yard", "block": Vector2i(7, 3), "lot": -1, "faction": "", "people": [], "floors": 1},
	"truckstop": {"name": "Highway Truck Stop", "block": Vector2i(13, 2), "lot": 2, "faction": "", "people": [], "floors": 1},
	"gasstation": {"name": "Cedar Flats Gas", "block": Vector2i(14, 3), "lot": 1, "faction": "dixon", "people": [], "floors": 1},
	"feedstore": {"name": "Cedar Flats Feed & Hardware", "block": Vector2i(16, 3), "lot": 0, "faction": "", "people": [], "floors": 1},
	"stadium": {"name": "Eastside Stadium", "block": Vector2i(11, 4), "lot": -1, "faction": "", "people": [], "interior": "stadium", "floors": 3},
	"sub_harbor": {"name": "Harbor Street Station", "block": Vector2i(0, 5), "lot": 3, "faction": "", "people": [], "floors": 1, "station": "subway"},
	"sub_downtown": {"name": "Downtown Central Station", "block": Vector2i(3, 3), "lot": 0, "faction": "", "people": [], "floors": 1, "station": "subway"},
	"sub_midtown": {"name": "Midtown Station", "block": Vector2i(2, 1), "lot": 0, "faction": "", "people": [], "floors": 1, "station": "subway"},
	"sub_uptown": {"name": "Uptown Station", "block": Vector2i(5, 0), "lot": 0, "faction": "", "people": [], "floors": 1, "station": "subway"},
	"sub_southside": {"name": "Southside Station", "block": Vector2i(3, 5), "lot": 0, "faction": "", "people": [], "floors": 1, "station": "subway"},
	"sub_eastside": {"name": "Eastside Station", "block": Vector2i(7, 2), "lot": 0, "faction": "", "people": [], "floors": 1, "station": "subway"},
	"sub_oldtown": {"name": "Old Town Station", "block": Vector2i(8, 0), "lot": 0, "faction": "", "people": [], "floors": 1, "station": "subway"},
	"sub_chinatown": {"name": "Chinatown Station", "block": Vector2i(10, 0), "lot": 0, "faction": "", "people": [], "floors": 1, "station": "subway"},
	"bus_cedar": {"name": "Cedar Flats Bus Stop", "block": Vector2i(13, 2), "lot": 3, "faction": "", "people": [], "floors": 1, "station": "bus"},
	"junkyard": {"name": "Dixon Junkyard", "block": Vector2i(15, 2), "lot": 0, "faction": "dixon", "people": [], "interior": "junkyard_lot", "floors": 1},
}

## People who hang around on the street rather than in a building.
const STREET_PEOPLE := {"nicky": Vector2i(10, 17), "mateo": Vector2i(15, 22)}

var tiles: Array = [] # tiles[y][x]
var buildings: Array = [] # {rect: Rect2i, floors, tint, place, style}
var places := {} # id -> {name, rect, door, faction, people, interior}


func _init(seed_value := 1931) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_value
	for y in H:
		var row: Array = []
		for x in W:
			var t := LOT
			var boonies := x > PAVED_W
			if y > BH * BLOCK:
				t = WATER
			elif y == BH * BLOCK:
				t = PIER # the boardwalk along the harbor
			elif x % BLOCK == 0 or y % BLOCK == 0:
				t = ROAD
				if boonies and y == HWY_Y:
					t = ROAD # the county highway runs on out to Cedar Flats
				elif boonies and (x == 75 or x == 85 or y == 25):
					t = DIRT # out in Cedar Flats only a few dirt roads run
				elif boonies:
					t = FIELD
			elif boonies:
				t = FIELD
			row.append(t)
		tiles.append(row)
	var taken := {}
	for id in PLACE_DEFS:
		var d: Dictionary = PLACE_DEFS[id]
		var r := lot_rect(d.block, d.lot)
		places[id] = {"name": d.name, "rect": r, "door": _door_for(r), "faction": d.faction,
			"people": d.people, "interior": d.get("interior", ""), "station": d.get("station", "")}
		var style: String = DISTRICTS[district_key(d.block)].style
		if style == "house" or style == "trailer" or id == "docks":
			style = "warehouse" if id in ["docks", "junkyard"] else "shop"
		buildings.append({"rect": r, "floors": d.floors, "tint": rng.randf(), "place": id, "style": style})
		for y in range(r.position.y, r.end.y):
			for x in range(r.position.x, r.end.x):
				taken[Vector2i(x, y)] = true
	for by in BH:
		for bx in BW:
			var b := Vector2i(bx, by)
			var dist: Dictionary = DISTRICTS[district_key(b)]
			if b in PARKS:
				_fill(lot_rect(b, -1), PARK)
				continue
			var lots := [0, 1, 2, 3]
			var merge_chance: float = {"tower": 0.35, "warehouse": 0.7}.get(dist.style, 0.1)
			if rng.randf() < merge_chance and not _any_taken(lot_rect(b, -1), taken):
				lots = [-1]
			for l in lots:
				var r := lot_rect(b, l)
				if _any_taken(r, taken):
					continue
				if dist.style == "trailer" and rng.randf() < 0.45:
					continue # open farmland
				buildings.append({"rect": r, "floors": rng.randi_range(dist.floors[0], dist.floors[1]),
					"tint": rng.randf(), "place": "", "style": dist.style})
	buildings.sort_custom(func(a, b): return a.rect.position.y < b.rect.position.y)


func district_key(block: Vector2i) -> String:
	return LAYOUT[clampi(block.y, 0, BH - 1)][clampi(block.x, 0, BW - 1)]


func district_at(tile: Vector2i) -> Dictionary:
	return DISTRICTS[district_key(Vector2i(tile.x / BLOCK, tile.y / BLOCK))]


## Lots: 0 top-left, 1 top-right, 2 bottom-left, 3 bottom-right; -1 the whole block.
func lot_rect(block: Vector2i, lot: int) -> Rect2i:
	var o := Vector2i(block.x * BLOCK + 1, block.y * BLOCK + 1)
	if lot == -1:
		return Rect2i(o, Vector2i(4, 4))
	return Rect2i(o + Vector2i((lot % 2) * 2, (lot / 2) * 2), Vector2i(2, 2))


func _fill(r: Rect2i, t: int) -> void:
	for y in range(r.position.y, r.end.y):
		for x in range(r.position.x, r.end.x):
			tiles[y][x] = t


func _any_taken(r: Rect2i, taken: Dictionary) -> bool:
	for y in range(r.position.y, r.end.y):
		for x in range(r.position.x, r.end.x):
			if taken.has(Vector2i(x, y)):
				return true
	return false


## The road tile in front of a place: prefer the street below or to the side.
func _door_for(r: Rect2i) -> Vector2i:
	var options := [Vector2i(r.position.x, r.end.y), Vector2i(r.end.x, r.end.y - 1),
		Vector2i(r.position.x - 1, r.end.y - 1), Vector2i(r.position.x, r.position.y - 1),
		Vector2i(r.position.x + 1, r.end.y), Vector2i(r.end.x - 1, r.position.y - 1)]
	for p in options:
		if is_road(p):
			return p
	# out in Cedar Flats: lay a dirt driveway straight down to the nearest road
	var d := Vector2i(r.position.x, r.end.y)
	while d.y < H and not is_road(d):
		tiles[d.y][d.x] = DIRT
		d.y += 1
	return Vector2i(r.position.x, r.end.y)


func is_road(p: Vector2i) -> bool:
	if p.x < 0 or p.y < 0 or p.x >= W or p.y >= H:
		return false
	var t: int = tiles[p.y][p.x]
	return t == ROAD or t == PIER or t == DIRT


## Shortest walk along roads (breadth-first; the grid is small).
func road_path(from: Vector2i, to: Vector2i) -> Array:
	if from == to:
		return [to]
	var prev := {from: from}
	var queue: Array = [from]
	while not queue.is_empty():
		var c: Vector2i = queue.pop_front()
		if c == to:
			break
		for d in [Vector2i.RIGHT, Vector2i.LEFT, Vector2i.DOWN, Vector2i.UP]:
			var n: Vector2i = c + d
			if is_road(n) and not prev.has(n):
				prev[n] = c
				queue.append(n)
	if not prev.has(to):
		return [] # unreachable: don't move rather than float across the map
	var path: Array = [to]
	while path[0] != from:
		path.push_front(prev[path[0]])
	return path


## Which place (if any) has its building on this tile.
func place_at(p: Vector2i) -> String:
	for id in places:
		if places[id].rect.has_point(p):
			return id
	return ""


## Center of each district in tiles, for the big faint labels on the map.
func district_centers() -> Dictionary:
	var sums := {}
	for by in BH:
		for bx in BW:
			var k := district_key(Vector2i(bx, by))
			if not sums.has(k):
				sums[k] = [Vector2.ZERO, 0]
			sums[k][0] += Vector2(bx * BLOCK + 2.5, by * BLOCK + 2.5)
			sums[k][1] += 1
	var out := {}
	for k in sums:
		out[k] = sums[k][0] / sums[k][1]
	return out


func is_highway(x: int, y: int) -> bool:
	return (y == HWY_Y and x < W) or (x == HWY_X and y < BH * BLOCK)


## Subway and bus stops: id -> kind. They are places like any other; the city scene offers rides between them.
func stations() -> Array:
	return places.keys().filter(func(id): return places[id].station != "")


## Fare and clock hours for a ride between two stops (the bus out to Cedar Flats is the long, pricey one).
func ride_cost(from_id: String, to_id: String) -> Dictionary:
	var a: Vector2 = Vector2(places[from_id].door)
	var b: Vector2 = Vector2(places[to_id].door)
	var bus: bool = places[from_id].station == "bus" or places[to_id].station == "bus"
	return {"fare": 6 if bus else 2, "hours": (0.25 if bus else 0.1) + a.distance_to(b) * 0.004}
