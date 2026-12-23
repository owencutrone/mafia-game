class_name City
extends RefCounted
## The city as plain data: a grid of tiles and blocks grouped into districts, plus named places.
## No drawing here, so a 3D view could replace scripts/view later without touching this.
## District layout follows section 8 of /mnt/project-files/design/mafia/gangs-and-jobs.md.

enum { ROAD, LOT, PARK, WATER, PIER, DIRT, FIELD, FOREST, CURVE }

const RDW := 2 # streets are two tiles wide: room to drift, lanes, proper intersections
const BLOCK := 4 + RDW # a street every 6 tiles in the old city: 2 road tiles then a 4x4 block of lots
const OXB := 8 # blocks added west of the original city (suburbs, estates, farmland)
const OYB := 6 # blocks added north of it
const BW := 28 # blocks across: forest edge, new west, the original 18, farmland, forest edge
const BH := 12 # blocks down
const MARGIN := 5 # tiles of forest all round (not the harbor side): roads end there at a closed gate
const PAVED_W := (13 + OXB) * BLOCK # east of this is Cedar Flats, the far-off countryside
const HWY_Y := (3 + OYB) * BLOCK # the county highway runs east-west along this tile row, out to Cedar Flats
const HWY_X := (12 + OXB) * BLOCK
# the highway system: the east-west county highway and the ring road, plus a northern bypass and a western bypass that
# box in downtown and the old city; interchanges where they meet
const HWY_YS := [HWY_Y, 4 * BLOCK]
const HWY_XS := [HWY_X, 6 * BLOCK] # the ring road runs north-south along this tile column
const W := BW * BLOCK + RDW
const H := BH * BLOCK + 3 # + 2 rows of harbor water
## The original city sits at blocks (OXB, OYB) and on. Old tile coordinates (start tiles, street people) add this.
const ORG := Vector2i(OXB * BLOCK, OYB * BLOCK)

## One letter per block. Edit this to reshape the city. Rings go outward: downtown towers, old
## districts, grid suburbs, winding suburbs (S), upper-middle Highland Park (N), Crestwood
## mansions (Q), then farmland (L) and forest. The original 18x6 city is the lower right part.
const LAYOUT := [
	"LLLLLLLLLLLLLLLLLLLLLLLLLLLL",
	"LLLLLLLLLLLLLLLLLLLLLLLLLLLL",
	"LLQQQQQQNNNNSSSSSSSSSSSSSSLL",
	"LQQQQNNNNNSSSSSSSSSSSSSSSLLL",
	"LNNNNNNSSSSSSSSSSSSSSSSSSSSL",
	"LSSSSSSSSSSSSSSSSSSSSSSSSSLL",
	"LSSSSSSSSSMMUUSSOOCCSBBBBBLL",
	"LSSSSSWWRRMMUUESOOCCSBBBBBLL",
	"LSSSWWWWRRDDJJEEDDCSSBBBBBLL",
	"LLLWWWWWFRDDDDEEDDSSSBBBBBLL",
	"LLLLWWWWFHRXXRYYRSSEEBBBBBLL",
	"LLLLLWWWHHSXXYYYSSEEEBBBBBLL",
]
## style: how buildings look. floors: [min, max]. faction "" = nobody's turf.
static var DISTRICTS := {
	"D": {"name": "Downtown", "faction": "", "style": "tower", "floors": [6, 16], "ground": "6e6450"},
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
	"Q": {"name": "Crestwood Estates", "faction": "", "style": "mansion", "floors": [2, 3], "ground": "5c8c48"},
	"N": {"name": "Highland Park", "faction": "", "style": "house", "floors": [1, 2], "ground": "6d9440"},
	"L": {"name": "Greenfields", "faction": "", "style": "trailer", "floors": [1, 1], "ground": "879a4c"},
	"W": {"name": "Westport", "faction": "", "style": "warehouse", "floors": [1, 2], "ground": "625c4a"},
}
## How streets run: grid = square blocks (downtown and the old city), organic = winding streets
## and cul-de-sacs, rural = sparse farm roads.
const ORGANIC := ["S", "N", "Q"]
const RURAL := ["L", "B"]
const PARKS := [Vector2i(1, 0), Vector2i(4, 2), Vector2i(6, 5), Vector2i(9, 1), Vector2i(10, 3), Vector2i(8, 5), Vector2i(11, 0)] # old coordinates, shifted by ORG
const NEW_PARKS := [Vector2i(14, 3), Vector2i(10, 4), Vector2i(3, 6), Vector2i(17, 2), Vector2i(8, 2)] # absolute blocks in the new suburbs

## Named places. block = which block, lot = 0..3 (2x2 corner lots) or -1 for the whole block.
## faction = whose place it is (see Game.FACTIONS). interior = a walkable room in Interiors.ROOMS.
static var PLACE_DEFS := {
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
	"grocery": {"name": "Ocampo Grocery", "block": Vector2i(0, 3), "lot": 3, "faction": "ocampo", "people": ["rayven"], "interior": "ocampo_store", "floors": 2},
	"starbar": {"name": "Lucky Star Bar", "block": Vector2i(3, 0), "lot": 2, "faction": "kim", "people": ["joon"], "floors": 2},
	"taqueria": {"name": "El Farolito Taqueria", "block": Vector2i(4, 5), "lot": 1, "faction": "hernandez", "people": ["ernesto"], "floors": 1},
	"barbershop": {"name": "Jackson's Barbershop", "block": Vector2i(5, 2), "lot": 0, "faction": "jackson", "people": ["walter"], "interior": "barber", "floors": 2},
	"bathhouse": {"name": "Brighton Bathhouse", "block": Vector2i(6, 4), "lot": 0, "faction": "pastel", "people": ["tal"], "floors": 2},
	"club": {"name": "Club Santos", "block": Vector2i(4, 1), "lot": 2, "faction": "santos", "people": ["rosa"], "interior": "nightclub", "floors": 2},
	"pub": {"name": "The Anchor Pub", "block": Vector2i(8, 1), "lot": 0, "faction": "", "people": [], "interior": "pub", "floors": 2},
	"cardshop": {"name": "Paper Tiger Cards", "block": Vector2i(5, 2), "lot": 1, "faction": "", "people": ["sascha"], "interior": "cardshop", "floors": 2},
	"deli": {"name": "Mulberry Deli", "block": Vector2i(0, 3), "lot": 0, "faction": "", "people": [], "interior": "deli", "floors": 2},
	"tailor": {"name": "Bellini & Sons Tailors", "block": Vector2i(3, 2), "lot": 0, "faction": "", "people": [], "interior": "tailor", "floors": 3},
	"tattoo": {"name": "Ink & Anchor Tattoo", "block": Vector2i(3, 4), "lot": 2, "faction": "", "people": [], "interior": "tattoo", "floors": 1},
	"arms": {"name": "Harbor Arms", "block": Vector2i(5, 1), "lot": 0, "faction": "", "people": [], "interior": "arms", "floors": 1},
	"pawnshop": {"name": "Lucky Strike Pawn", "block": Vector2i(6, 1), "lot": 0, "faction": "", "people": [], "interior": "pawn", "floors": 1},
	"furnishings": {"name": "Marconi Hi-Fi & Furniture", "block": Vector2i(3, 5), "lot": 2, "faction": "", "people": [], "interior": "furniture", "floors": 2},
	"courthouse": {"name": "County Courthouse", "block": Vector2i(8, 2), "lot": 1, "faction": "", "people": [], "interior": "courtroom", "floors": 4},
	"police": {"name": "Precinct House", "block": Vector2i(8, 2), "lot": 2, "faction": "", "people": [], "interior": "police_station", "floors": 3},
	"funeral": {"name": "Lombardi Funeral Home", "block": Vector2i(9, 0), "lot": 1, "faction": "", "people": [], "interior": "funeral_home", "floors": 2},
	"church": {"name": "St. Dom's Church", "block": Vector2i(9, 0), "lot": 3, "faction": "", "people": [], "interior": "church", "floors": 3},
	"dragon": {"name": "Golden Dragon Restaurant", "block": Vector2i(11, 1), "lot": 1, "faction": "", "people": [], "floors": 2},
	"cityhall": {"name": "City Hall", "block": Vector2i(8, 2), "lot": 0, "faction": "", "people": [], "floors": 7, "interior": "cityhall"},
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
	"bank_mercantile": {"name": "First Mercantile Bank", "block": Vector2i(2, 3), "lot": -1, "faction": "", "people": [], "floors": 16, "interior": "bank_mercantile"},
	"bank_trust": {"name": "Harbor Trust Bank", "block": Vector2i(5, 3), "lot": 1, "faction": "", "people": [], "floors": 12, "interior": "bank_trust"},
	"bank_savings": {"name": "Pacific Savings & Loan", "block": Vector2i(9, 3), "lot": 0, "faction": "", "people": [], "floors": 10, "interior": "bank_savings"},
	"exchange": {"name": "City Stock Exchange", "block": Vector2i(3, 2), "lot": 3, "faction": "", "people": [], "floors": 18, "interior": "exchange"},
	"club_brighton": {"name": "Brighton Ballroom", "block": Vector2i(6, 4), "lot": 2, "faction": "", "people": [], "floors": 3},
	"gallery": {"name": "Meridian Art Gallery", "block": Vector2i(2, 1), "lot": 3, "faction": "", "people": [], "interior": "gallery", "floors": 3},
	"velvet_room": {"name": "The Velvet Room", "block": Vector2i(3, 0), "lot": 1, "faction": "", "people": [], "interior": "velvet_room", "floors": 2},
	"bodyguards": {"name": "Iron Anvil Security", "block": Vector2i(2, 1), "lot": 1, "faction": "", "people": [], "interior": "bodyguards", "floors": 2},
	"showcase": {"name": "Eldorado Collector Motors", "block": Vector2i(4, 0), "lot": 1, "faction": "", "people": [], "interior": "showcase", "floors": 2},
	"events_office": {"name": "Santoro Family Events", "block": Vector2i(9, 0), "lot": 2, "faction": "", "people": [], "interior": "events_office", "floors": 2},
	"haberdasher": {"name": "Savile & Gold Haberdashers", "block": Vector2i(5, 1), "lot": 1, "faction": "", "people": [], "interior": "haberdasher", "floors": 2},
	"travel_agency": {"name": "Montclair Travel Agency", "block": Vector2i(3, 1), "lot": 0, "faction": "", "people": [], "interior": "travel_agency", "floors": 2},
	"charity_office": {"name": "Father Mike's Parish Office", "block": Vector2i(8, 1), "lot": 2, "faction": "", "people": [], "interior": "charity_office", "floors": 2},
	"alfredos": {"name": "Alfredo's", "block": Vector2i(8, 1), "lot": 3, "faction": "", "people": [], "interior": "alfredos", "floors": 2},
	"junkyard": {"name": "Dixon Junkyard", "block": Vector2i(15, 2), "lot": 0, "faction": "dixon", "people": [], "interior": "junkyard_lot", "floors": 1},
}

## People who hang around on the street rather than in a building.
static var STREET_PEOPLE := {"nicky": from_old(Vector2i(10, 17)), "mateo": from_old(Vector2i(15, 22))}

var tiles: Array = [] # tiles[y][x]
var buildings: Array = [] # {rect: Rect2i, floors, tint, place, style}
var places := {} # id -> {name, rect, door, faction, people, interior}
## Winding suburban streets: smooth centre lines in tile units (tile centre = x+0.5). The view draws them as constant-width
## roads; their tiles are CURVE (not filled) so cars and the walker still follow them tile by tile.
var curves: Array = [] # {pts: PackedVector2Array, bulb: Vector2 (Vector2.INF if none), loop: bool}
var gates: Array = [] # road tiles that end at the forest edge: a barricade is drawn there
var canal_blocks: Array = [] # block column and rows of the Eastside canal (bridges are where streets cross it)
var seg_flags := {} # "h:<line>" / "v:<line>" -> {oneway: 1.0|-1.0, tunnels: [Vector2(lo_px, hi_px)]} merged into the traffic road segments (TrafficAI)
var tunnels: Array = [] # Rect2 in pixels: roofed stretches of street (cars underneath are hidden)
var boulevards := 0 # long curved avenues built across the suburbs
var interchanges: Array = [] # every highway-over-highway junction that got loop ramps
var interchange := Vector2i(-1, -1) # tile of the highway-over-highway junction that has loop ramps
var ramps: Array = [] # highway crossings given slip-ramp corners
var roundabouts: Array = [] # pixel centres of suburban roundabouts (grid crossings with a central island)
const ISLAND_R := 30.0
var hideouts := {} # alley tiles: sit in one and chasing cops lose sight twice as fast
var yard_tiles := {} # open gravel yards (DIRT, but wide open: no hiding)
var carved := {} # blocks turned into an alley or a drift yard (no sidewalk loop, no walkers)
var _grid_blocks := {} # blocks with square streets (the rest wind or run as farm roads)

## Built later by other threads; a place only gets its walk-in room once that room exists.
func _room_ok(room: String) -> bool:
	return room != "" and Interiors.ROOMS.has(room)

## Places the rural and suburban rings are seeded with: [id, name, district letter, w, h, floors, interior]
const SPREAD := [
	["manor_whitfield", "Whitfield Manor", "Q", 4, 3, 3, ""], ["manor_carrington", "Carrington Estate", "Q", 4, 3, 3, ""],
	["manor_vandermeer", "Vandermeer Mansion", "Q", 4, 3, 3, ""], ["country_club", "Hillcrest Country Club", "N", 4, 3, 2, ""],
	["realty", "Sunset Realty", "N", 3, 2, 2, "realty"], ["academy", "St. Agnes Academy", "N", 4, 3, 2, ""],
	["library", "Oakmont Public Library", "N", 3, 2, 2, ""],
	["sub_diner", "Maple Street Diner", "S", 3, 2, 1, ""], ["mall", "Sunnyvale Mall", "S", 5, 3, 2, ""],
	["gas_go", "Suburban Gas & Go", "S", 3, 2, 1, ""], ["chapel", "Good Shepherd Chapel", "S", 3, 2, 2, ""],
	["elementary", "Birchwood Elementary", "S", 4, 2, 2, ""],
	["farm_hollis", "Hollis Family Farm", "L", 3, 2, 1, ""], ["orchard", "Greenfields Orchard & Cider", "L", 3, 2, 1, ""],
	["motel", "Sleepy Hollow Motel", "L", 4, 2, 1, ""], ["fruit_stand", "Roadside Produce Stand", "L", 3, 2, 1, ""],
	["cannery", "Westport Cannery", "W", 4, 3, 2, ""], ["dock12", "Dock 12 Warehouse", "W", 4, 3, 2, ""],
	["scrap", "Salvage & Scrap", "W", 3, 2, 1, ""], ["blackmarket", "Dockside Dealer", "W", 3, 2, 1, "blackmarket"], ["armory", "Fort Weller Surplus Armory", "W", 3, 2, 1, "armory"], ["marina", "Cape Marina", "W", 4, 2, 1, ""],
	["yacht_club", "Cape Marina Yacht Club", "W", 4, 2, 2, "yacht_club"],
]


func _init(seed_value := 1931) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_value
	var ob := Vector2i(OXB, OYB)
	for by in BH:
		for bx in BW:
			var k := district_key(Vector2i(bx, by))
			var in_old := bx >= OXB and bx < OXB + 18 and by >= OYB
			if not (k in ORGANIC or k in RURAL) or (k == "S" and in_old):
				_grid_blocks[Vector2i(bx, by)] = true
	var land_h := BH * BLOCK
	for y in H:
		var row: Array = []
		for x in W:
			var t := LOT
			if y > land_h:
				t = WATER
			elif y == land_h:
				t = PIER if x >= MARGIN and x < W - MARGIN else WATER # the boardwalk along the harbor
			elif x < MARGIN or x >= W - MARGIN or y < MARGIN:
				t = FOREST
			elif _zone(Vector2i(x / BLOCK, y / BLOCK)) == "rural":
				t = FIELD
			row.append(t)
		tiles.append(row)
	# streets: square grid in the old city, arterials every other block elsewhere, then winding streets between
	for y in range(MARGIN, land_h):
		for x in range(MARGIN, W - MARGIN):
			var rt := _road_type(x, y)
			if rt != 0:
				tiles[y][x] = ROAD if rt == 1 else DIRT
	var taken := {}
	var reserved := {}
	for pk in PARKS:
		_reserve(lot_rect(pk + ob, -1), reserved)
		_take(lot_rect(pk + ob, -1), taken)
	for pk in NEW_PARKS:
		_reserve(lot_rect(pk, -1), reserved)
		_take(lot_rect(pk, -1), taken)
	_boulevards(reserved)
	_spread_places(rng, taken, reserved)
	_winding_streets(rng, reserved)
	for pk in PARKS:
		_fill(lot_rect(pk + ob, -1), PARK)
		_take(lot_rect(pk + ob, -1), taken)
	for pk in NEW_PARKS:
		_fill(lot_rect(pk, -1), PARK)
		_take(lot_rect(pk, -1), taken)
	for id in PLACE_DEFS:
		var d: Dictionary = PLACE_DEFS[id]
		var blk: Vector2i = d.block + ob
		var r := lot_rect(blk, d.lot)
		_add_place(id, d, r, taken, rng, DISTRICTS[district_key(blk)].style)
	for by in BH:
		for bx in BW:
			var b := Vector2i(bx, by)
			if not _grid_blocks.has(b) and district_key(b) != "B":
				continue
			var dist: Dictionary = DISTRICTS[district_key(b)]
			if b - ob in PARKS:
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
				_take(r, taken)
	_carve_alleys_and_yards(taken)
	_carve_canal(taken)
	_cut_ramps(taken)
	_place_roundabouts()
	_cut_interchange(taken)
	_one_ways_and_tunnel()
	_houses(rng, taken)
	_houses(rng, taken)
	_find_gates()
	buildings.sort_custom(func(a, b): return a.rect.position.y < b.rect.position.y)


## Alleys through downtown blocks (a car-wide lane with a grass strip beside it, to duck into) and open gravel
## yards in the industrial blocks (room to drift). Only filler blocks are touched, never a named place.
func _carve_alleys_and_yards(taken: Dictionary) -> void:
	for by in BH:
		for bx in BW:
			var b := Vector2i(bx, by)
			if not _grid_blocks.has(b):
				continue
			var k := district_key(b)
			var srng := RandomNumberGenerator.new()
			srng.seed = bx * 7919 + by * 104729 + 17
			var yard: bool = k in ["E", "R"] and srng.randf() < 0.3
			var alley: bool = k in ["D", "M", "U", "O", "C", "Y"] and srng.randf() < 0.2
			if not yard and not alley:
				continue
			var lots: Array = [0, 1, 2, 3] if yard else [1, 3]
			var drop: Array = []
			var ok := true
			for bd in buildings:
				for l in lots:
					if bd.rect == lot_rect(b, l):
						if bd.place != "":
							ok = false
						drop.append(bd)
			if not ok or drop.size() != lots.size():
				continue
			var blk := lot_rect(b, -1)
			if tiles[blk.position.y][blk.position.x] != LOT:
				continue # parks and the like
			carved[b] = "yard" if yard else "alley"
			for bd in drop:
				buildings.erase(bd)
				for y in range(bd.rect.position.y, bd.rect.end.y):
					for x in range(bd.rect.position.x, bd.rect.end.x):
						taken.erase(Vector2i(x, y))
			if yard:
				_fill(blk, DIRT)
				for yy in range(blk.position.y, blk.end.y):
					for xx in range(blk.position.x, blk.end.x):
						yard_tiles[Vector2i(xx, yy)] = true
			else:
				for y in range(blk.position.y, blk.end.y):
					tiles[y][blk.position.x + 2] = ROAD
					hideouts[Vector2i(blk.position.x + 2, y)] = true
					tiles[y][blk.position.x + 3] = PARK


## Some 4-way crossings in the suburbs become roundabouts: the 2x2 crossing stays road (so paths and AI are untouched),
## a round island blocks the middle of it (CarPhysics.blockers) and TrafficAI circles it (set_rings).
func _place_roundabouts() -> void:
	for gy in range(BLOCK * 2, BH * BLOCK - BLOCK, BLOCK):
		for gx in range(BLOCK * 2, W - BLOCK * 2 - RDW, BLOCK):
			if not district_key(Vector2i(gx / BLOCK, gy / BLOCK)) in ["S", "N"] and not district_key(Vector2i(gx / BLOCK - 1, gy / BLOCK - 1)) in ["S", "N"]:
				continue
			if (gx * 31 + gy * 17) % 5 != 0:
				continue
			var ok := true
			for d: Vector2i in [Vector2i(0, 0), Vector2i(1, 0), Vector2i(0, 1), Vector2i(1, 1), Vector2i(-1, 0), Vector2i(-1, 1), Vector2i(2, 0), Vector2i(2, 1), Vector2i(0, -1), Vector2i(1, -1), Vector2i(0, 2), Vector2i(1, 2)]:
				var q: Vector2i = Vector2i(gx, gy) + d
				if tiles[q.y][q.x] != ROAD or is_highway(q.x, q.y):
					ok = false
			if ok:
				roundabouts.append(Vector2(gx + RDW / 2.0, gy + RDW / 2.0) * TILE_PX)


## A drained-in canal two tiles wide down the middle of one column of filler blocks. Streets that cross it are bridges
## (road tiles between water tiles: the water is a wall for cars, so they cannot fall in).
func _carve_canal(taken: Dictionary) -> void:
	var busy := {}
	for id in places:
		var r: Rect2i = places[id].rect
		busy[Vector2i(r.position.x / BLOCK, r.position.y / BLOCK)] = true
		busy[Vector2i((r.end.x - 1) / BLOCK, (r.end.y - 1) / BLOCK)] = true
	var best_x := -1
	var best_y0 := 0
	var best_len := 0
	for bx in range(OXB + 2, BW - 3):
		var run := 0
		for by in range(OYB + 1, BH - 1):
			var b := Vector2i(bx, by)
			var ok: bool = _grid_blocks.has(b) and not busy.has(b) and not carved.has(b) and tiles[lot_rect(b, -1).position.y][lot_rect(b, -1).position.x] == LOT and not (b - ORG / BLOCK in PARKS)
			if ok:
				run += 1
				if run > best_len:
					best_len = run
					best_x = bx
					best_y0 = by - run + 1
			else:
				run = 0
	if best_len < 3:
		return
	for by in range(best_y0, best_y0 + mini(best_len, 6)):
		var b := Vector2i(best_x, by)
		var blk := lot_rect(b, -1)
		for bd in buildings.duplicate():
			if blk.encloses(bd.rect) and bd.place == "":
				buildings.erase(bd)
		for y in range(blk.position.y, blk.end.y):
			for x in range(blk.position.x, blk.end.x):
				taken.erase(Vector2i(x, y))
				tiles[y][x] = WATER if (x - blk.position.x) in [1, 2] else PARK
		canal_blocks.append(b)
		carved[b] = "canal"
	# the canal must not cut the streets: keep the road tiles between blocks as they are (they are the bridges)


## Slip-ramp corners at highway crossings: the four lot tiles touching the crossing become road, rounding the turn on and
## off the highway and giving room to drift.
func _cut_ramps(taken: Dictionary) -> void:
	var cross: Array = []
	for hy: int in HWY_YS:
		for gx in range(BLOCK * 2, W - BLOCK * 2, BLOCK):
			cross.append(Vector2i(gx, hy))
	for hx: int in HWY_XS:
		for gy in range(BLOCK * 2, BH * BLOCK - BLOCK, BLOCK):
			cross.append(Vector2i(hx, gy))
	for c: Vector2i in cross:
		var okc := true
		for d: Vector2i in [Vector2i(-1, 0), Vector2i(RDW, 0), Vector2i(0, -1), Vector2i(0, RDW), Vector2i(-1, 1), Vector2i(RDW, 1), Vector2i(1, -1), Vector2i(1, RDW)]:
			var q: Vector2i = c + d
			if q.x < 0 or q.y < 0 or q.x >= W or q.y >= H or tiles[q.y][q.x] != ROAD:
				okc = false
		if not okc:
			continue
		var done := false
		for d: Vector2i in [Vector2i(-1, -1), Vector2i(RDW, -1), Vector2i(-1, RDW), Vector2i(RDW, RDW)]:
			var q: Vector2i = c + d
			if tiles[q.y][q.x] != LOT or place_at(q) != "":
				continue
			var hit: Dictionary = {}
			for bd in buildings:
				if bd.rect.has_point(q):
					hit = bd
			if not hit.is_empty() and hit.place != "":
				continue
			if not hit.is_empty():
				buildings.erase(hit) # a filler lot gives way: its other tiles become a verge
				for yy in range(hit.rect.position.y, hit.rect.end.y):
					for xx in range(hit.rect.position.x, hit.rect.end.x):
						taken.erase(Vector2i(xx, yy))
						tiles[yy][xx] = PARK
			tiles[q.y][q.x] = ROAD
			carved[Vector2i(q.x / BLOCK, q.y / BLOCK)] = "ramp" # no sidewalk loop through the slip road
			done = true
		if done:
			ramps.append(c)


## Downtown one-way grid: streets with downtown blocks on both sides alternate direction, and one downtown street
## dives into a tunnel under the towers.
func _one_ways_and_tunnel() -> void:
	var n := 0
	for j in range(1, BH):
		var d := 0
		for i in range(BW):
			if district_key(Vector2i(i, j - 1)) == "D" and district_key(Vector2i(i, j)) == "D":
				d += 1
		if d >= 3:
			seg_flags["h:%d" % (j * BLOCK)] = {"oneway": 1.0 if n % 2 == 0 else -1.0}
			n += 1
	var m := 0
	for i in range(1, BW):
		var d2 := 0
		for j in range(BH):
			if district_key(Vector2i(i - 1, j)) == "D" and district_key(Vector2i(i, j)) == "D":
				d2 += 1
		if d2 >= 2:
			seg_flags["v:%d" % (i * BLOCK)] = {"oneway": 1.0 if m % 2 == 0 else -1.0}
			m += 1
	# the tunnel: the longest straight run of downtown blocks along one horizontal street
	var best_j := -1
	var best_i0 := 0
	var best_len := 0
	for j in range(1, BH):
		var run := 0
		for i in range(BW):
			if district_key(Vector2i(i, j - 1)) == "D" and district_key(Vector2i(i, j)) == "D":
				run += 1
				if run > best_len:
					best_len = run
					best_j = j
					best_i0 = i - run + 1
			else:
				run = 0
	if best_len >= 2:
		var lo := float((best_i0 * BLOCK + RDW) * TILE_PX)
		var hi := float(((best_i0 + best_len) * BLOCK) * TILE_PX)
		var y := best_j * BLOCK * TILE_PX
		tunnels.append(Rect2(lo, y, hi - lo, RDW * TILE_PX))
		var key := "h:%d" % (best_j * BLOCK)
		var f: Dictionary = seg_flags.get(key, {})
		f["tunnels"] = [Vector2(lo, hi)]
		seg_flags[key] = f


## Where the two highways cross: four diagonal slip roads (staircases of 2-wide road) join them, a simple interchange.
func _cut_interchange(taken: Dictionary) -> void:
	for X: int in HWY_XS:
		for Y: int in HWY_YS:
			_interchange_at(X, Y, taken)


func _interchange_at(X: int, Y: int, taken: Dictionary) -> void:
	for sx in [1, -1]:
		for sy in [1, -1]:
			for k in 4:
				for extra in 2:
					var q := Vector2i(0, 0)
					# start beside the horizontal highway, end beside the vertical one
					var ox: int = (X + RDW + 3 - k - extra) if sx == 1 else (X - 4 + k + extra)
					var oy: int = (Y - 1 - k) if sy == -1 else (Y + RDW + k)
					q = Vector2i(ox, oy)
					if q.x < 0 or q.y < 0 or q.x >= W or q.y >= H or tiles[q.y][q.x] not in [LOT, PARK]:
						continue
					for bd in buildings.duplicate():
						if bd.rect.has_point(q) and bd.place == "":
							buildings.erase(bd)
							for yy in range(bd.rect.position.y, bd.rect.end.y):
								for xx in range(bd.rect.position.x, bd.rect.end.x):
									taken.erase(Vector2i(xx, yy))
									if tiles[yy][xx] == LOT:
										tiles[yy][xx] = PARK
					if place_at(q) != "":
						continue
					tiles[q.y][q.x] = ROAD
					carved[Vector2i(q.x / BLOCK, q.y / BLOCK)] = "interchange"
	interchanges.append(Vector2i(X, Y))
	interchange = Vector2i(X, Y)


func _add_place(id: String, d: Dictionary, r: Rect2i, taken: Dictionary, rng: RandomNumberGenerator, style_in: String) -> void:
	var door := _door_for(r)
	_used_doors[door] = id
	places[id] = {"name": d.name, "rect": r, "door": door, "faction": d.faction,
		"people": d.people, "interior": d.get("interior", "") if _room_ok(d.get("interior", "")) else "", "station": d.get("station", "")}
	var style := style_in
	if district_key(r.position / BLOCK) == "Q" and not _grid_blocks.has(r.position / BLOCK):
		style = "mansion" # estates keep their grand look; they are still places you can use
	elif style == "house" or style == "trailer" or style == "mansion" or id == "docks":
		style = "warehouse" if id in ["docks", "junkyard", "cannery", "dock12", "scrap", "marina"] else "shop"
	buildings.append({"rect": r, "floors": d.floors, "tint": rng.randf(), "place": id, "style": style})
	for y in range(r.position.y, r.end.y):
		for x in range(r.position.x, r.end.x):
			taken[Vector2i(x, y)] = true


func _take(r: Rect2i, taken: Dictionary) -> void:
	for y in range(r.position.y, r.end.y):
		for x in range(r.position.x, r.end.x):
			taken[Vector2i(x, y)] = true


func _reserve(r: Rect2i, seen: Dictionary) -> void:
	for y in range(r.position.y - 1, r.end.y + 1):
		for x in range(r.position.x - 1, r.end.x + 1):
			seen[Vector2i(x, y)] = true


func is_grid_block(b: Vector2i) -> bool:
	return _grid_blocks.has(b)


## "grid", "organic" or "rural" for a block.
func _zone(b: Vector2i) -> String:
	if _grid_blocks.has(b):
		return "grid"
	var k := district_key(b)
	if k in RURAL:
		return "rural"
	return "organic"


## 0 no street, 1 paved, 2 dirt: does street line i (x = 5i) run through block row j?
func _vact(i: int, j: int) -> int:
	if i <= 1 or i >= BW - 1 or j < 1 or j >= BH:
		return 0
	var a := Vector2i(i - 1, j)
	var b := Vector2i(i, j)
	return _line_rule(i, _zone(a), _zone(b), district_key(a) == "B" or district_key(b) == "B", false)


## Same for street line j (y = 5j) through block column i.
func _hact(i: int, j: int) -> int:
	if j <= 1 or j >= BH or i < 1 or i >= BW - 1:
		return 0
	var a := Vector2i(i, j - 1)
	var b := Vector2i(i, j)
	return _line_rule(j, _zone(a), _zone(b), district_key(a) == "B" or district_key(b) == "B", true)


func _line_rule(n: int, za: String, zb: String, boonies: bool, horizontal: bool) -> int:
	if za == "grid" or zb == "grid":
		return 1
	if za == "rural" and zb == "rural":
		if boonies: # Cedar Flats: only two dirt roads each way
			return 2 if ((n == 5 + OYB) if horizontal else (n == 15 + OXB or n == 17 + OXB)) else 0
		if not horizontal and (n == 15 + OXB or n == 17 + OXB):
			return 2
		return 2 if n % 3 == 0 else 0
	return 1 if n % 2 == 0 else 0 # arterials every other block between winding suburbs, estates and fields


func _road_type(x: int, y: int) -> int:
	if is_highway(x, y):
		return 1
	var i := x / BLOCK
	var j := y / BLOCK
	var vx := x % BLOCK < RDW
	var hy := y % BLOCK < RDW
	if vx and hy:
		var rs := [_vact(i, j), _vact(i, j - 1), _hact(i, j), _hact(i - 1, j)]
		return 1 if 1 in rs else (2 if 2 in rs else 0)
	if vx:
		return _vact(i, j)
	if hy:
		return _hact(i, j)
	return 0


## Winding streets inside each pair of arterials in the organic districts: smooth collectors, cul-de-sacs, loops.
func _winding_streets(rng: RandomNumberGenerator, reserved: Dictionary) -> void:
	for j0 in range(2, BH - 2, 2):
		for i0 in range(2, BW - 2, 2):
			var n_org := 0
			var any_grid := false
			for d in [Vector2i(0, 0), Vector2i(1, 0), Vector2i(0, 1), Vector2i(1, 1)]:
				var zn := _zone(Vector2i(i0, j0) + d)
				if zn == "organic":
					n_org += 1
				elif zn == "grid":
					any_grid = true
			if any_grid or n_org < 2:
				continue
			var k := district_key(Vector2i(i0, j0))
			var o := Vector2(i0 * BLOCK + 0.5, j0 * BLOCK + 0.5)
			var srng := RandomNumberGenerator.new()
			srng.seed = i0 * 1000 + j0 * 31 + 7
			var horiz := srng.randf() < 0.5
			var big := k == "Q" or k == "N"
			# local (u along, v across) -> map position
			var P := func(u: float, v: float) -> Vector2:
				return o + (Vector2(u, v) if horiz else Vector2(v, u)) * (BLOCK / 5.0) # curves were authored for 10-tile superblocks
			if k == "Q": # estates: one long private drive, the rest of the superblock is lawn for mansions
				_cul(P, 0.0, 3.5 + srng.randf() * 3.0, srng.randf_range(5.5, 7.0), reserved, srng)
				continue
			if big:
				var rx := 2.4
				var ry := 1.9
				var c := Vector2(5.0, 5.0)
				var ring: Array = []
				for q in 16:
					var a := TAU * q / 16.0
					ring.append(P.call(c.x - cos(a) * rx, c.y - sin(a) * ry))
				ring.append(ring[0])
				ring.append(ring[1])
				ring.append(ring[2])
				_add_curve(_spline(ring, true), Vector2.INF, true, reserved)
				_add_curve(_spline([P.call(0.0, 5.0), P.call(1.0, 4.6), P.call(c.x - rx - 0.1, 5.0 + 0.0)], false), Vector2.INF, false, reserved)
				if srng.randf() < 0.65:
					_add_curve(_spline([P.call(10.0, 5.0), P.call(9.0, 5.5), P.call(c.x + rx + 0.1, 5.0)], false), Vector2.INF, false, reserved)
				continue
			# S: a collector that wanders between the arterials, or two cul-de-sacs facing each other
			var lane := 3.0 + srng.randf() * 3.0
			if srng.randf() < 0.55:
				var through: Array = [P.call(0.0, lane)]
				var off := lane
				for u in [3.3, 6.6]:
					off = clampf(off + srng.randf_range(-1.8, 1.8), 2.2, 7.8)
					through.append(P.call(u, off))
				through.append(P.call(10.0, clampf(off + srng.randf_range(-1.5, 1.5), 2.2, 7.8)))
				_add_curve(_spline(through, false), Vector2.INF, false, reserved)
				_cul(P, 10.0, 8.2 if lane < 5.0 else 1.8, srng.randf_range(4.0, 5.0), reserved, srng)
			else:
				_cul(P, 0.0, 3.0 + srng.randf() * 1.5, srng.randf_range(5.0, 6.5), reserved, srng)
				_cul(P, 10.0, 6.0 + srng.randf() * 1.5, srng.randf_range(5.0, 6.5), reserved, srng)


## Long curved boulevards sweeping across the organic suburbs, crossing the arterials and the winding streets: the
## network is not one flat grid. Each is skipped if it would run into the old city's grid blocks or a reserved lot.
const BOULEVARDS := [
	[[14, 16], [40, 20], [66, 17], [92, 21], [118, 17], [140, 22]],
	[[26, 40], [50, 30], [74, 34], [96, 28], [120, 34]],
	[[100, 14], [124, 24], [136, 36], [118, 40]],
	[[16, 30], [30, 22], [44, 26]],
]

func _boulevards(reserved: Dictionary) -> void:
	for spec in BOULEVARDS:
		var ctrl: Array = []
		for q in spec:
			ctrl.append(Vector2(q[0], q[1]))
		var pts := _spline(ctrl, false)
		var hits_grid := false
		for cell in _raster(pts):
			if _grid_blocks.has(Vector2i(cell.x / BLOCK, cell.y / BLOCK)):
				hits_grid = true
		if hits_grid:
			continue
		if _add_curve(pts, Vector2.INF, false, reserved):
			boulevards += 1


## A cul-de-sac that leaves an arterial at (u0, v0) and curves in for `length` tiles, ending in a turnaround.
func _cul(P: Callable, u0: float, v0: float, length: float, reserved: Dictionary, srng: RandomNumberGenerator) -> void:
	var dir := -1.0 if u0 > 5.0 else 1.0
	var bend := srng.randf_range(-1.5, 1.5)
	var v1 := clampf(v0 + bend, 1.9, 8.1)
	var pts: Array = [P.call(u0, v0), P.call(u0 + dir * length * 0.35, v0 + bend * 0.3), P.call(u0 + dir * length * 0.7, v1), P.call(u0 + dir * length, v1)]
	var end: Vector2 = pts[3]
	_add_curve(_spline(pts, false), end, false, reserved)


## Catmull-Rom through the control points, sampled finely (tile units).
func _spline(ctrl: Array, closed: bool) -> PackedVector2Array:
	var out := PackedVector2Array()
	var pts: Array = ctrl.duplicate()
	if closed:
		pts = ctrl.duplicate() # caller repeats the first two points at the end
	else:
		pts.insert(0, ctrl[0] + (ctrl[0] - ctrl[1]))
		pts.append(ctrl[-1] + (ctrl[-1] - ctrl[-2]))
	for i in range(1, pts.size() - 2):
		var p0: Vector2 = pts[i - 1]
		var p1: Vector2 = pts[i]
		var p2: Vector2 = pts[i + 1]
		var p3: Vector2 = pts[i + 2]
		for s in 8:
			var t := s / 8.0
			var t2 := t * t
			var t3 := t2 * t
			out.append(0.5 * ((2.0 * p1) + (-p0 + p2) * t + (2.0 * p0 - 5.0 * p1 + 4.0 * p2 - p3) * t2 + (-p0 + 3.0 * p1 - 3.0 * p2 + p3) * t3))
	out.append(pts[pts.size() - 2])
	return out


## Lay a smooth street (and an optional cul-de-sac bulb) into the tile grid if all its tiles are free.
func _add_curve(pts: PackedVector2Array, bulb: Vector2, loop: bool, reserved: Dictionary) -> bool:
	# streets are two tiles wide like the grid: rasterise the centre line, then widen each cell right and down
	var shifted := PackedVector2Array()
	for q in pts:
		shifted.append(q - Vector2(0.5, 0.5))
	var cells := _raster(shifted)
	if bulb != Vector2.INF:
		for dy in range(-3, 4):
			for dx in range(-3, 4):
				var c := Vector2i(floori(bulb.x - 0.5) + dx, floori(bulb.y - 0.5) + dy)
				if Vector2(c.x + 1.0, c.y + 1.0).distance_to(bulb) <= 1.9:
					cells.append(c)
	var wide: Array = []
	for c: Vector2i in cells:
		for d in [Vector2i(0, 0), Vector2i(1, 0), Vector2i(0, 1), Vector2i(1, 1)]:
			wide.append(c + d)
	cells = wide
	for c in cells:
		if c.x < MARGIN + 1 or c.y < MARGIN + 1 or c.x >= W - MARGIN - 1 or c.y >= BH * BLOCK or reserved.has(c):
			return false
		var t: int = tiles[c.y][c.x]
		if t != LOT and t != ROAD and t != DIRT and t != CURVE and t != FIELD:
			return false
	for c in cells:
		if tiles[c.y][c.x] == LOT or tiles[c.y][c.x] == FIELD:
			tiles[c.y][c.x] = CURVE
	var box := Rect2(pts[0], Vector2.ZERO)
	for q in pts:
		box = box.expand(q)
	if bulb != Vector2.INF:
		box = box.expand(bulb - Vector2(2, 2)).expand(bulb + Vector2(2, 2))
	curves.append({"pts": pts, "bulb": bulb, "loop": loop, "rect": box.grow(2.0)})
	return true


## Tiles the centre line passes through, joined edge to edge (no diagonal gaps).
func _raster(pts: PackedVector2Array) -> Array:
	var out: Array = []
	var last := Vector2i(-9999, -9999)
	for p in pts:
		var t := Vector2i(floori(p.x), floori(p.y))
		if t == last:
			continue
		if last.x != -9999 and absi(t.x - last.x) + absi(t.y - last.y) == 2:
			var c1 := Vector2i(t.x, last.y)
			var c2 := Vector2i(last.x, t.y)
			out.append(c1 if p.distance_to(Vector2(c1.x + 0.5, c1.y + 0.5)) < p.distance_to(Vector2(c2.x + 0.5, c2.y + 0.5)) else c2)
		out.append(t)
		last = t
	return out


func _road_like(t: int) -> bool:
	return t == ROAD or t == DIRT or t == CURVE or t == PIER


## Houses along the winding streets and the suburban arterials. Rich blocks get bigger lots.
func _houses(rng: RandomNumberGenerator, taken: Dictionary) -> void:
	for y in range(MARGIN, BH * BLOCK):
		for x in range(MARGIN, W - MARGIN):
			if tiles[y][x] != ROAD and tiles[y][x] != DIRT and tiles[y][x] != CURVE:
				continue
			var blk := Vector2i(x / BLOCK, y / BLOCK)
			if _grid_blocks.has(blk):
				continue
			var k := district_key(blk)
			var back := 1 if tiles[y][x] == CURVE else 0 # winding streets are drawn wider than a tile centre: keep a yard clear
			var size := Vector2i(2, 2)
			var gap := 1
			var odds := 0.75
			var style := "house"
			match k:
				"N":
					size = Vector2i(3, 3)
					odds = 0.65
				"Q":
					size = Vector2i(4, 3)
					gap = 2
					odds = 0.9
					style = "mansion"
				"L":
					size = Vector2i(3, 2)
					gap = 5
					odds = 0.09
				"B":
					continue
			if rng.randf() > odds:
				continue
			var side := rng.randi() % 4
			var r: Rect2i
			match side:
				0: r = Rect2i(x, y - size.y - back, size.x, size.y)
				1: r = Rect2i(x, y + 1 + back, size.x, size.y)
				2: r = Rect2i(x - size.x - back, y, size.x, size.y)
				_: r = Rect2i(x + 1 + back, y, size.x, size.y)
			if not _free_lot(r, gap, taken) or _curve_near(r):
				continue
			var bs := style
			var fl: int = rng.randi_range(DISTRICTS[k].floors[0], DISTRICTS[k].floors[1])
			if k == "L":
				bs = "warehouse" if rng.randf() < 0.4 else "house"
			buildings.append({"rect": r, "floors": fl, "tint": rng.randf(), "place": "", "style": bs})
			_take(r, taken)
			if k == "Q":
				_lawn(r.grow(1), taken) # the estate lawn


## A winding street within one tile of this rect (buildings keep a yard from them).
func _curve_near(r: Rect2i) -> bool:
	for yy in range(r.position.y - 1, r.end.y + 1):
		for xx in range(r.position.x - 1, r.end.x + 1):
			if xx >= 0 and yy >= 0 and xx < W and yy < H and tiles[yy][xx] == CURVE:
				return true
	return false


func _lawn(r: Rect2i, taken: Dictionary) -> void:
	for y in range(r.position.y, r.end.y):
		for x in range(r.position.x, r.end.x):
			if tiles[y][x] == LOT and not taken.has(Vector2i(x, y)):
				tiles[y][x] = PARK


func _free_lot(r: Rect2i, gap: int, taken: Dictionary) -> bool:
	for yy in range(r.position.y - gap, r.end.y + gap):
		for xx in range(r.position.x - gap, r.end.x + gap):
			var p := Vector2i(xx, yy)
			if taken.has(p):
				return false
			if xx < 0 or yy < 0 or xx >= W or yy >= BH * BLOCK:
				return false
			var inside := r.has_point(p)
			var t: int = tiles[yy][xx]
			if inside and t != LOT and t != FIELD:
				return false
			if inside and district_key(Vector2i(xx / BLOCK, yy / BLOCK)) in ["B"]:
				return false
	return true


## The named places that live out in the rings: mansions, a country club, farms, a marina.
func _spread_places(rng: RandomNumberGenerator, taken: Dictionary, reserved: Dictionary) -> void:
	var cand := {}
	for y in range(MARGIN + 2, BH * BLOCK):
		for x in range(MARGIN, W - MARGIN - 6):
			if tiles[y][x] == ROAD or tiles[y][x] == DIRT:
				var k := district_key(Vector2i(x / BLOCK, y / BLOCK))
				if k != "W" and _grid_blocks.has(Vector2i(x / BLOCK, y / BLOCK)):
					continue # keep out of the old city's blocks
				if not cand.has(k):
					cand[k] = []
				cand[k].append(Vector2i(x, y))
	for spec in SPREAD:
		var list: Array = cand.get(spec[2], []).duplicate()
		# deterministic shuffle, then take the first spot where the building fits above or below the road
		for i in range(list.size() - 1, 0, -1):
			var j := rng.randi() % (i + 1)
			var tmp: Vector2i = list[i]
			list[i] = list[j]
			list[j] = tmp
		for c: Vector2i in list:
			if spec[0] in ["marina", "yacht_club"] and c.y < BH * BLOCK - 6:
				continue
			for r: Rect2i in [Rect2i(c.x, c.y - spec[4], spec[3], spec[4]), Rect2i(c.x, c.y + 1, spec[3], spec[4])]:
				if not _free_lot(r, 1, taken) or _curve_near(r):
					continue
				if district_key(Vector2i(r.get_center().x / BLOCK, r.get_center().y / BLOCK)) != spec[2]:
					continue
				var d := {"name": spec[1], "faction": "", "people": [], "floors": spec[5], "interior": spec[6]}
				_add_place(spec[0], d, r, taken, rng, "shop")
				_reserve(r, reserved)
				break
			if places.has(spec[0]):
				break


## Every road tile with forest at the end of it gets a barricade.
func _find_gates() -> void:
	for y in range(MARGIN, BH * BLOCK):
		for x in range(MARGIN, W - MARGIN):
			if tiles[y][x] != ROAD and tiles[y][x] != DIRT:
				continue
			for d in [Vector2i.LEFT, Vector2i.RIGHT, Vector2i.UP]:
				var n: Vector2i = Vector2i(x, y) + d
				if n.x >= 0 and n.y >= 0 and n.x < W and tiles[n.y][n.x] == FOREST:
					gates.append(Vector2i(x, y))
					break


## A tile in the old 5-tile-block city (street every 5, relative to ORG) on this map. Street tiles map to the first
## road tile of the street, lot tiles keep their place in the block.
static func from_old(t: Vector2i) -> Vector2i:
	var f := func(v: int) -> int:
		var b: int = v / 5
		var k: int = v % 5
		return b * BLOCK + (0 if k == 0 else k + RDW - 1)
	return Vector2i(f.call(t.x), f.call(t.y)) + ORG


func district_key(block: Vector2i) -> String:
	return LAYOUT[clampi(block.y, 0, BH - 1)][clampi(block.x, 0, BW - 1)]


func district_at(tile: Vector2i) -> Dictionary:
	return DISTRICTS[district_key(Vector2i(tile.x / BLOCK, tile.y / BLOCK))]


## Lots: 0 top-left, 1 top-right, 2 bottom-left, 3 bottom-right; -1 the whole block.
func lot_rect(block: Vector2i, lot: int) -> Rect2i:
	var o := Vector2i(block.x * BLOCK + RDW, block.y * BLOCK + RDW)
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
var _used_doors := {}

func _door_for(r: Rect2i) -> Vector2i:
	var options := [Vector2i(r.position.x, r.end.y), Vector2i(r.end.x, r.end.y - 1),
		Vector2i(r.position.x - 1, r.end.y - 1), Vector2i(r.position.x, r.position.y - 1),
		Vector2i(r.position.x + 1, r.end.y), Vector2i(r.end.x - 1, r.position.y - 1)]
	for p in options:
		if is_road(p) and not _used_doors.has(p):
			return p
	for p in options:
		if is_road(p):
			return p
	# out in Cedar Flats: lay a dirt driveway straight down to the nearest road
	var d := Vector2i(r.position.x, r.end.y)
	while d.y < H - 3 and not is_road(d):
		tiles[d.y][d.x] = DIRT
		d.y += 1
	return Vector2i(r.position.x, r.end.y)


## Pixels of mountable sidewalk between a road and the building/lawn beside it: roads drive 2*CURB wider than they look
## and buildings are drawn set back by the same amount, so drifting round a corner has room.
const CURB := 10.0
const TILE_PX := 48.0


func curb_sides(p: Vector2i) -> Vector4:
	if p.x < 0 or p.y < 0 or p.x >= W or p.y >= H:
		return Vector4.ZERO
	var t: int = tiles[p.y][p.x]
	if t != LOT and t != PARK and t != FIELD:
		return Vector4.ZERO
	return Vector4(1.0 if is_road(p + Vector2i.LEFT) else 0.0, 1.0 if is_road(p + Vector2i.UP) else 0.0,
		1.0 if is_road(p + Vector2i.RIGHT) else 0.0, 1.0 if is_road(p + Vector2i.DOWN) else 0.0)


## The part of a non-road tile a car cannot enter (the tile shrunk by CURB on every side that touches a road).
func solid_rect(p: Vector2i) -> Rect2:
	var c := curb_sides(p)
	var o := Vector2(p) * TILE_PX
	return Rect2(o + Vector2(c.x, c.y) * CURB, Vector2(TILE_PX, TILE_PX) - Vector2(c.x + c.z, c.y + c.w) * CURB)


## True where a chased driver can tuck out of sight: an alley or a dirt lane (not an open gravel yard).
func is_hideout(p: Vector2i) -> bool:
	if hideouts.has(p):
		return true
	return p.x >= 0 and p.y >= 0 and p.y < tiles.size() and p.x < tiles[0].size() and tiles[p.y][p.x] == DIRT and not yard_tiles.has(p)


func is_road(p: Vector2i) -> bool:
	if p.x < 0 or p.y < 0 or p.x >= W or p.y >= H:
		return false
	var t: int = tiles[p.y][p.x]
	return t == ROAD or t == PIER or t == DIRT or t == CURVE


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
			sums[k][0] += Vector2(bx * BLOCK + BLOCK / 2.0, by * BLOCK + BLOCK / 2.0)
			sums[k][1] += 1
	var out := {}
	for k in sums:
		out[k] = sums[k][0] / sums[k][1]
	return out


func is_highway(x: int, y: int) -> bool:
	for hy: int in HWY_YS:
		if y >= hy and y < hy + RDW and x < W:
			return true
	for hx: int in HWY_XS:
		if x >= hx and x < hx + RDW and y < BH * BLOCK:
			return true
	return false


## Subway and bus stops: id -> kind. They are places like any other; the city scene offers rides between them.
func stations() -> Array:
	return places.keys().filter(func(id): return places[id].station != "")


## Fare and clock hours for a ride between two stops (the bus out to Cedar Flats is the long, pricey one).
func ride_cost(from_id: String, to_id: String) -> Dictionary:
	var a: Vector2 = Vector2(places[from_id].door)
	var b: Vector2 = Vector2(places[to_id].door)
	var bus: bool = places[from_id].station == "bus" or places[to_id].station == "bus"
	return {"fare": 6 if bus else 2, "hours": (0.25 if bus else 0.1) + a.distance_to(b) * 0.004}
