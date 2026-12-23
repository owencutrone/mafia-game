class_name CityLife
extends RefCounted
## Life on the city map: pixel pedestrians on the sidewalks, parked cars, street props and car art.
## Everything is culled to the camera and people are skipped when zoomed far out, to stay light.

const TS := 48.0
const PED_SCALE := 0.36
const KINDS := ["sedan", "sedan", "sedan", "hatch", "hatch", "van", "pickup", "taxi", "suv", "suv", "delivery", "limo"]
const TAXI_YELLOW := Color("f2c230")
const DELIVERY_STRIPES := [Color("c1432a"), Color("2a5a9a"), Color("2a8a5a")]


## Paint for a kind: taxis are always yellow, delivery vans white, limos black, the rest pick from the palette.
static func paint(kind: String, idx: int) -> Color:
	match kind:
		"taxi": return TAXI_YELLOW
		"delivery": return Color("ecebe4")
		"limo": return Color("17171c")
	return Color(CAR_COLORS[idx % CAR_COLORS.size()])
const CAR_COLORS := ["e76f51", "2a9d8f", "f4a261", "264653", "c9b79c", "a8432a", "5a7a3a", "3a3a46", "d8cfae", "8a5a8a"]
const NEON := {"karaoke": "ff5aa8", "starbar": "5ad8ff", "club": "c070ff", "diner": "ff7a5a", "taqueria": "5aff8a", "pizzeria": "ff4a4a", "grocery": "ffe85a", "barbershop": "5ad8ff", "casino": "ffd24a"}

var peds: Array = []     # {block, s, dir, speed, pause, look, facing, phase}
var parked: Array = []   # {pos, vertical, kind, color, dir}
var props: Array = []    # {pos, kind, seed}
var city: City
const NAMES := ["Rosa", "Tito", "Marlene", "Big Dee", "Hector", "Nina", "Walt", "Lupe", "Corey", "June", "Mo", "Ines", "Pete", "Dolores", "Sunny", "Gus"]
const JOBS := ["baker", "bus driver", "nurse", "mechanic", "clerk", "waiter", "cab driver", "barber", "student", "dockhand", "cashier", "tailor"]
var hour := 12.0
var turf_owners: Dictionary = {}   # district key -> owner gang (TurfLife.owners), so gang members dress in their colours
var crowd := 1.0 # share of walkers out at this hour (StreetEvents.crowd)


func setup(c: City) -> void:
	city = c
	var rng := RandomNumberGenerator.new()
	rng.seed = 4242
	peds.clear(); parked.clear(); props.clear()
	var suits := ["3b2f2a", "264653", "6b5a45", "8a4f3a", "2a9d8f", "e9c46a", "b0303a", "5a6e8a", "f1ede4", "4a5a3a", "a07a3a"]
	var skins := ["e8c4a0", "d9a77e", "c8946a", "a8714a", "f0c8a8", "eccaa4"]
	for by in City.BH:
		for bx in City.BW:
			var b := Vector2i(bx, by)
			var dist: Dictionary = City.DISTRICTS[c.district_key(b)]
			if dist.style == "trailer" or not c.is_grid_block(b) or c.carved.has(b):
				continue
			var dkey := c.district_key(b)
			var busy := maxi({"tower": 3, "shop": 2, "brick": 2, "warehouse": 1, "house": 1, "rough": 1}.get(dist.style, 1) as int, {"C": 3, "O": 3, "D": 3}.get(dkey, 0) as int)
			var tourist_zone: bool = dkey in ["D", "O", "C", "H"]
			for g in busy:
				var group := 1 + (rng.randi() % 3 if rng.randf() < 0.45 else 0)
				var s0 := rng.randf() * 16.0 * TS
				var dir := 1.0 if rng.randf() < 0.5 else -1.0
				var spd := rng.randf_range(14.0, 26.0)
				var stand := rng.randf() < 0.3
				var tourists: bool = tourist_zone and rng.randf() < 0.4 # sunhats, bright shirts, always stopping to look up
				if tourists:
					stand = rng.randf() < 0.5
				for k in group:
					var hair := ["1c1410", "3a2418", "6a4a2a", "8a8a8a", "a0642a"][rng.randi() % 5] as String
					peds.append({"slot": rng.randf(), "name": NAMES[rng.randi() % NAMES.size()], "job": JOBS[rng.randi() % JOBS.size()], "works": rng.randf() < 0.35, "block": b, "s": s0 + k * 22.0, "dir": dir, "speed": 0.0 if stand else spd, "pause": rng.randf_range(0.0, 6.0),
						"dest": s0 + k * 22.0 + dir * rng.randf_range(3.0, 8.0) * TS, "inside": false, "look": {"suit": Color(["ffcf33", "ff6f91", "3cd4c4", "ff9a3c", "9be564"][rng.randi() % 5]) if tourists else Color(suits[rng.randi() % suits.size()]), "skin": Color(skins[rng.randi() % skins.size()]), "hat": tourists or rng.randf() < 0.18,
							"hair": Color(hair), "long": rng.randf() < 0.3, "tie": Pal.RED}.merged(_variety(peds.size(), tourists)), "facing": rng.randi() % 4, "phase": rng.randf() * 6.0})
			# street props on the corners and mid-sides of the sidewalk loop
			var o := Vector2(bx * City.BLOCK + City.RDW, by * City.BLOCK + City.RDW) * TS
			var kinds := ["hydrant", "mailbox", "trash", "bench", "tree", "tree"]
			if dist.style == "house":
				kinds = ["tree", "tree", "tree", "mailbox", "hydrant", "tree"]
			for i in 6:
				var sd := (float(i) + rng.randf_range(0.2, 0.8)) / 6.0 * 16.0 * TS
				props.append({"pos": _perimeter(o, sd, 3.0), "kind": kinds[i], "seed": rng.randi()})
	# parked cars along the curbs of the square streets, mid-block only
	for line in range(0, City.BH * City.BLOCK, City.BLOCK):   # horizontal streets
		for blk in range(0, City.BW):
			for side in [-1.0, 1.0]:
				if rng.randf() < 0.45:
					var x := (blk * City.BLOCK + rng.randf_range(2.8, 4.8)) * TS
					if _paved_run(c, int(x / TS), line, true):
						parked.append(_parked_car(Vector2(x, line * TS + TS + side * (TS - 13.0)), false, rng))
	for line in range(0, City.W, City.BLOCK):   # vertical streets
		for blk in range(0, City.BH):
			for side in [-1.0, 1.0]:
				if rng.randf() < 0.4:
					var y := (blk * City.BLOCK + rng.randf_range(2.8, 4.8)) * TS
					if _paved_run(c, line, int(y / TS), false):
						parked.append(_parked_car(Vector2(line * TS + TS + side * (TS - 13.0), y), true, rng))


## Extra look variety for a walker (hair cut, beard, glasses, hat kind, bag) from a hash of its index, so the
## map layout and the shared random stream stay exactly as before.
static func _variety(i: int, tourist: bool) -> Dictionary:
	var r := RandomNumberGenerator.new()
	r.seed = 9100 + i * 31
	var styles := ["short", "short", "slick", "messy", "side", "bun", "bald", "short"]
	var hats := ["cap", "flatcap", "beanie", "flat", "wide", "fedora"]
	var xs: Array = []
	var v := {"style": styles[r.randi() % styles.size()], "face": "none", "collar": ["open", "open", "tie", "blouse"][r.randi() % 4]}
	if r.randf() < 0.22:
		v.face = ["stache", "stubble", "beard", "goatee"][r.randi() % 4]
	if r.randf() < 0.2:
		v.glasses = true
	if r.randf() < 0.25:
		xs.append("bag")
	elif r.randf() < 0.18:
		xs.append("backpack")
	if r.randf() < 0.12:
		xs.append("pinstripe")
	if tourist:
		v.hatk = "wide"
		xs.append("camera")
	else:
		v.hatk = hats[r.randi() % hats.size()]
	v.extras = xs
	v.shorts = r.randf() < 0.14
	return v


## Is this a straight paved stretch (road both ways along it, and a grid block beside it)?
func _paved_run(c: City, x: int, y: int, horizontal: bool) -> bool:
	var d := Vector2i(1, 0) if horizontal else Vector2i(0, 1)
	for k in range(-1, 2):
		var t := Vector2i(x, y) + d * k
		if t.x < 0 or t.y < 0 or t.x >= City.W or t.y >= City.H or c.tiles[t.y][t.x] != City.ROAD:
			return false
	return c.is_grid_block(Vector2i(x / City.BLOCK, y / City.BLOCK)) or c.is_grid_block(Vector2i(maxi(x / City.BLOCK - (0 if horizontal else 1), 0), maxi(y / City.BLOCK - (1 if horizontal else 0), 0)))


func _parked_car(pos: Vector2, vertical: bool, rng: RandomNumberGenerator) -> Dictionary:
	var kind: String = KINDS[rng.randi() % KINDS.size()]
	return {"pos": pos, "vertical": vertical, "kind": kind, "color": paint(kind, rng.randi()), "dir": 1.0 if rng.randf() < 0.5 else -1.0}


## Point on the sidewalk loop of a block, s = distance clockwise from the top-left corner.
func _perimeter(o: Vector2, s: float, inset: float) -> Vector2:
	var side := 4.0 * TS
	s = fposmod(s, 4.0 * side)
	var a := o + Vector2(inset, inset)
	var l := side - inset * 2.0
	if s < side:
		return a + Vector2(minf(s, l), 0)
	if s < 2.0 * side:
		return a + Vector2(l, minf(s - side, l))
	if s < 3.0 * side:
		return a + Vector2(maxf(l - (s - 2.0 * side), 0), l)
	return a + Vector2(0, maxf(l - (s - 3.0 * side), 0))


func _side_of(s: float) -> int:
	return int(fposmod(s, 16.0 * TS) / (4.0 * TS))   # 0 top, 1 right, 2 bottom, 3 left


func update(delta: float) -> void:
	for p in peds:
		if p.slot > crowd:
			continue # not out at this hour
		if p.get("down", 0.0) > 0.0:
			p.down -= delta # knocked flat by a car: lies there (the ragdoll is drawn instead), then gets up
			continue
		p.phase += delta * 8.0
		if p.speed <= 0.0 or at_work(p):
			continue
		if p.pause > 0.0:
			p.pause -= delta
			if p.pause <= 0.0:
				p.inside = false
				p.dest = p.s + (randf_range(3.0, 9.0) * (1.0 if randf() < 0.5 else -1.0)) * TS   # leaves the shop, heads for the next errand
			continue
		var diff: float = p.dest - p.s
		if absf(diff) < 3.0:   # arrived: goes inside, or stops to check the phone
			p.pause = randf_range(3.0, 9.0)
			p.inside = randf() < 0.55
			continue
		p.dir = signf(diff)
		p.s += p.dir * minf(p.speed * rush() * delta, absf(diff))


## Workers stand at their post (shop door, stall, bus stop) from 9 to 17.
func at_work(p: Dictionary) -> bool:
	return p.works and hour >= 9.0 and hour < 17.0


## Everyone hurries on the morning and evening commute and dawdles late at night.
func rush() -> float:
	if (hour >= 7.0 and hour < 9.0) or (hour >= 17.0 and hour < 19.0):
		return 1.5
	return 0.7 if hour >= 22.0 or hour < 5.0 else 1.0


## What a walker is up to right now: "Rosa, baker: on shift".
func routine(p: Dictionary) -> String:
	var what := "on shift" if at_work(p) else ("rushing to work" if hour >= 7.0 and hour < 9.0 else "heading home" if hour >= 17.0 and hour < 19.0 else "out for the night" if hour >= 19.0 or hour < 5.0 else "running errands")
	if p.works and hour >= 9.0 and hour < 17.0:
		what = "on shift"
	return "%s, %s: %s" % [p.name, p.job, what]


## Walkers within `radius` of a point (a crash, an arrest) stop and watch for a while.
func gawk(points: Array, radius: float) -> void:
	for p in peds:
		if p.speed <= 0.0 or p.pause > 0.0:
			continue
		var pos := _perimeter(_o(p.block), p.s, 3.0)
		for q in points:
			if pos.distance_to(q) < radius:
				p.pause = randf_range(4.0, 9.0)
				p.inside = false
				p.dest = p.s
				break


func _o(b: Vector2i) -> Vector2:
	return Vector2(b.x * City.BLOCK + City.RDW, b.y * City.BLOCK + City.RDW) * TS


func draw_props(ci: CanvasItem, vr: Rect2, night := 0.0) -> void:
	for pr in props:
		var p: Vector2 = pr.pos
		if not vr.has_point(p):
			continue
		var alt: int = int(pr.seed) % 3   # some props swap for a cousin so every block looks different
		var kind: String = pr.kind
		if kind == "mailbox" and alt == 0:
			kind = "newsstand"
		elif kind == "trash" and alt == 0:
			kind = "dumpster"
		elif kind == "bench" and alt == 0:
			kind = "busstop"
		elif kind == "hydrant" and alt == 0:
			kind = "cone"
		match kind:
			"hydrant":
				ci.draw_rect(Rect2(p + Vector2(0, 0), Vector2(5, 4)), Pal.SHADOW)
				ci.draw_rect(Rect2(p + Vector2(-2, -3), Vector2(5, 7)), Color("c1432a"))
				ci.draw_rect(Rect2(p + Vector2(-3, -1), Vector2(7, 2)), Color("e76f51"))
				ci.draw_rect(Rect2(p + Vector2(-2, -4), Vector2(5, 1)), Color("8a2a1e"))
			"cone":
				ci.draw_rect(Rect2(p + Vector2(-1, 1), Vector2(6, 3)), Pal.SHADOW)
				ci.draw_rect(Rect2(p + Vector2(-3, 1), Vector2(7, 3)), Color("2a2a2e"))
				ci.draw_rect(Rect2(p + Vector2(-2, -3), Vector2(5, 4)), Color("ff7a1a"))
				ci.draw_rect(Rect2(p + Vector2(-2, -2), Vector2(5, 1)), Color("f1ede4"))
			"mailbox":
				ci.draw_rect(Rect2(p + Vector2(0, -1), Vector2(6, 6)), Pal.SHADOW)
				ci.draw_rect(Rect2(p + Vector2(-3, -4), Vector2(7, 8)), Color("2a5a9a"))
				ci.draw_rect(Rect2(p + Vector2(-3, -4), Vector2(7, 2)), Color("4a7aba"))
				ci.draw_rect(Rect2(p + Vector2(-2, 0), Vector2(5, 1)), Color("1a3a6a"))
			"newsstand":
				ci.draw_rect(Rect2(p + Vector2(-5, -1), Vector2(12, 7)), Pal.SHADOW)
				ci.draw_rect(Rect2(p + Vector2(-6, -5), Vector2(12, 9)), Color("6a4a2a"))
				ci.draw_rect(Rect2(p + Vector2(-6, -6), Vector2(12, 3)), Color("b0303a"))   # awning
				for k in 4:
					ci.draw_rect(Rect2(p + Vector2(-5 + k * 3, -2), Vector2(2, 3)), [Color("f1ede4"), Color("e9c46a"), Color("8ab17d"), Color("e76f51")][k])
			"trash":
				ci.draw_rect(Rect2(p + Vector2(0, 0), Vector2(6, 7)), Pal.SHADOW)
				ci.draw_rect(Rect2(p + Vector2(-3, -3), Vector2(7, 8)), Color("6a6e72"))
				ci.draw_rect(Rect2(p + Vector2(-4, -4), Vector2(9, 2)), Color("4a4e52"))
				ci.draw_rect(Rect2(p + Vector2(-2, -1), Vector2(1, 5)), Color("8a8e92"))
			"dumpster":
				ci.draw_rect(Rect2(p + Vector2(-5, 0), Vector2(14, 7)), Pal.SHADOW)
				ci.draw_rect(Rect2(p + Vector2(-7, -4), Vector2(14, 9)), Color("2a5a3a"))
				ci.draw_rect(Rect2(p + Vector2(-7, -5), Vector2(14, 2)), Color("1a3a28"))
				ci.draw_rect(Rect2(p + Vector2(-6, -2), Vector2(12, 1)), Color("3a7a50"))
			"bench":
				ci.draw_rect(Rect2(p + Vector2(-5, -1), Vector2(15, 5)), Pal.SHADOW)
				ci.draw_rect(Rect2(p + Vector2(-7, -3), Vector2(15, 5)), Color("a8774a"))
				ci.draw_rect(Rect2(p + Vector2(-7, -5), Vector2(15, 2)), Color("8a5a30"))
				ci.draw_rect(Rect2(p + Vector2(-7, 2), Vector2(2, 2)), Color("3a2a1a"))
				ci.draw_rect(Rect2(p + Vector2(6, 2), Vector2(2, 2)), Color("3a2a1a"))
			"busstop":
				ci.draw_rect(Rect2(p + Vector2(-6, 0), Vector2(16, 6)), Pal.SHADOW)
				ci.draw_rect(Rect2(p + Vector2(-8, -6), Vector2(16, 3)), Color("2a5a7a"))   # roof
				ci.draw_rect(Rect2(p + Vector2(-8, -3), Vector2(1, 8)), Color("3a3a42"))
				ci.draw_rect(Rect2(p + Vector2(7, -3), Vector2(1, 8)), Color("3a3a42"))
				ci.draw_rect(Rect2(p + Vector2(-6, -2), Vector2(12, 4)), Color(0.6, 0.8, 0.9, 0.35))   # glass
				ci.draw_rect(Rect2(p + Vector2(-5, 2), Vector2(10, 2)), Color("a8774a"))
				if night > 0.3:
					ci.draw_rect(Rect2(p + Vector2(-6, -5), Vector2(12, 1)), Color(1.0, 0.95, 0.7, 0.8))
			"tree":
				Pal.pxc(ci, p + Vector2(4, 6), 9, Pal.SHADOW)
				Pal.pxc(ci, p + Vector2(0, 1), 9, Color("2a5a2a"))
				Pal.pxc(ci, p, 9, Color("3f7a34"))
				Pal.pxc(ci, p + Vector2(-3, -3), 4, Color("5a9a48"))
				if alt == 1:
					Pal.pxc(ci, p + Vector2(3, 2), 2, Color("e9c46a"))   # blossom / fruit


func draw_parked(ci: CanvasItem, vr: Rect2, night: float) -> void:
	for c in parked:
		if vr.has_point(c.pos):
			car(ci, c.pos, c.vertical, c.dir, c.kind, c.color, night, false, 0.0, true)


## Walkers within `radius` of a moving vehicle at `pos` are knocked down for `down` seconds. Returns [{pos, look}] of those hit.
func knock_down(pos: Vector2, radius: float, down := 7.0) -> Array:
	var hit: Array = []
	for p in peds:
		if p.slot > crowd or p.inside or p.get("down", 0.0) > 0.0 or at_work(p):
			continue
		var wp := _perimeter(_o(p.block), p.s, 3.0)
		if absf(wp.x - pos.x) > radius or absf(wp.y - pos.y) > radius or wp.distance_to(pos) > radius:
			continue
		p.down = down
		p.pause = 0.0
		p.dest = p.s
		hit.append({"pos": wp, "look": p.look})
	return hit


func draw_peds(ci: CanvasItem, vr: Rect2, zoom: float, night := 0.0, lights: Array = []) -> void:
	if zoom < 0.4 or (Settings.low_graphics and zoom < 0.6):
		return # Low graphics: no walkers until you are close
	var skip: int = 2 if Settings.low_graphics else 1 # Low graphics draws every other walker
	for i in peds.size():
		var p: Dictionary = peds[i]
		if p.inside or p.slot > crowd or p.get("down", 0.0) > 0.0 or i % skip != 0 or (at_work(p) and fmod(hour, 1.0) >= 0.5 + p.slot * 0.4):
			continue # on shift they step inside for part of every hour
		var o := _o(p.block)
		var pos := _perimeter(o, p.s, 3.0)
		if not vr.grow(40).has_point(pos):
			continue
		var moving: bool = p.speed > 0.0 and p.pause <= 0.0 and not at_work(p)
		var facing: int = p.facing
		if moving:
			var sd := _side_of(p.s)
			var fwd: bool = p.dir > 0.0
			facing = [3, 0, 2, 1][sd] if fwd else [2, 1, 3, 0][sd]
		if night > 0.3 and zoom >= 0.7 and i % 4 == 0 and lights.size() < 90:
			lights.append({"p": pos + Vector2(0, -4), "r": 12.0, "c": Color(0.7, 0.85, 1.0, 0.2)})   # a phone or torch glow
		ci.draw_set_transform(pos + Vector2(0, -PED_SCALE * 18.0 * 3.0 * 0.0), 0.0, Vector2(PED_SCALE, PED_SCALE))
		PixelPerson.draw(ci, Vector2.ZERO - Vector2(0, PixelPerson.FEET), _member_look(p, i), facing, p.phase, moving)
		ci.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)


## A walker in a gang's district: every third one wears the gang's colour (cached per walker until the owner changes).
func _member_look(p: Dictionary, i: int) -> Dictionary:
	if turf_owners.is_empty():
		return p.look
	if not p.has("dk"):
		p["dk"] = city.district_key(p.block)
	var g: String = str(turf_owners.get(p.dk, ""))
	if p.get("tg", "?") != g:
		p["tg"] = g
		var tint := TurfLife.walker_tint(g, i)
		p["look_t"] = p.look if tint.a == 0.0 else (p.look as Dictionary).merged({"suit": tint, "tie": TurfLife.tag_color(g).lightened(0.3)})
	return p.look_t


## Opinion bubbles over walkers close to the player (text from Gossip.bubble, scripts/world/gossip.gd).
func draw_bubbles(ci: CanvasItem, font: Font, near: Vector2, zoom: float) -> void:
	if zoom < 0.7:
		return
	for i in peds.size():
		var p: Dictionary = peds[i]
		if p.inside or p.speed <= 0.0 or p.slot > crowd:
			continue
		var pos := _perimeter(_o(p.block), p.s, 3.0)
		if pos.distance_to(near) > 60.0:
			continue
		var txt := Gossip.bubble(Game, i)
		if txt == "" and pos.distance_to(near) < 34.0:
			txt = routine(p) # close enough to see who it is and what they are doing
		if txt == "":
			continue
		var w := font.get_string_size(txt, HORIZONTAL_ALIGNMENT_LEFT, -1, 9).x + 8.0
		var r := Rect2(pos + Vector2(-w / 2.0, -34), Vector2(w, 13))
		ci.draw_rect(r, Color(0.98, 0.95, 0.86, 0.95))
		ci.draw_rect(r, Color(0.1, 0.08, 0.06, 0.8), false, 1.0)
		ci.draw_string(font, r.position + Vector2(4, 10), txt, HORIZONTAL_ALIGNMENT_LEFT, -1, 9, Color(0.1, 0.08, 0.06))


## A pixel person on the map (the player on foot). `ring` marks the player.
static func person(ci: CanvasItem, pos: Vector2, look: Dictionary, facing := 0, phase := 0.0, moving := false, scale := 0.5, marker := false) -> void:
	ci.draw_set_transform(pos, 0.0, Vector2(scale, scale))
	PixelPerson.draw(ci, Vector2(0, -PixelPerson.FEET), look, facing, phase, moving, marker)
	ci.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)


## Car footprint (length, width) per kind.
static func dims(kind: String) -> Vector2:
	match kind:
		"van": return Vector2(28, 14)
		"pickup": return Vector2(27, 13)
		"hatch": return Vector2(21, 13)
		"suv": return Vector2(25, 14)
		"delivery": return Vector2(30, 14)
		"limo": return Vector2(34, 13)
	return Vector2(24, 13)


## A car seen from above. dir +1/-1 is the travel direction along its axis (vertical: +1 = down).
## dmg is the crash damage (15+ dents, 30+ crumples). parked cars get dim lamps. Returns the front headlight position.
static func car(ci: CanvasItem, p: Vector2, vertical: bool, dir: float, kind: String, color: Color, night := 0.0, moving := true, dmg := 0.0, parked := false) -> Vector2:
	var d := dims(kind)
	var L := d.x
	var W := d.y
	var ang := (PI * 0.5 if dir > 0 else -PI * 0.5) if vertical else (0.0 if dir > 0 else PI)
	# soft two-step shadow stays unrotated, cast down-right like every other shadow
	var sz := Vector2(W, L) if vertical else Vector2(L, W)
	ci.draw_rect(Rect2(p - sz / 2 + Vector2(3, 4), sz), Pal.SHADOW)
	ci.draw_rect(Rect2(p - sz / 2 + Vector2(1.5, 2), sz), Color(0, 0, 0, 0.12))
	ci.draw_set_transform(p, ang, Vector2.ONE)
	body(ci, kind, color, night, moving, dmg, parked)
	ci.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
	var fwd := Vector2(0, dir) if vertical else Vector2(dir, 0)
	return p + fwd * (L / 2 + 2)


## The car body in local space: nose points +x, centred on (0, 0). Call inside a draw transform.
## kind "cop" is a black-and-white cruiser (the siren is drawn by the caller).
static func body(ci: CanvasItem, kind: String, color: Color, night := 0.0, moving := true, dmg := 0.0, parked := false) -> void:
	var d := dims("sedan" if kind == "cop" else kind)
	var L := d.x
	var W := d.y
	var glass := Color("2c3a46")
	var dark := color.darkened(0.45)
	var hw := W / 2
	# body, lower edge, rim light on the top edge
	ci.draw_rect(Rect2(-L / 2, -hw + 2, L, W), dark)
	ci.draw_rect(Rect2(-L / 2, -hw, L, W), color)
	ci.draw_rect(Rect2(-L / 2 + 1, -hw, L - 2, 1), color.lightened(0.22))
	# wheels with arches
	for sx in [-0.3, 0.3]:
		for sy in [-1.0, 1.0]:
			var wy: float = sy * hw - (0.0 if sy < 0 else 1.0) - 0.5
			ci.draw_rect(Rect2(L * sx - 3.0, wy - 0.5, 6, 3), dark.darkened(0.3))
			ci.draw_rect(Rect2(L * sx - 2.5, wy, 5, 2), Color("1c1c20"))
	# bumpers and a hood crease
	ci.draw_rect(Rect2(L / 2 - 1, -hw + 1, 1, W - 2), Color("8a8e94"))
	ci.draw_rect(Rect2(-L / 2, -hw + 1, 1, W - 2), Color("6a6e74"))
	match kind:
		"van":
			ci.draw_rect(Rect2(-L / 2 + 2, -hw + 2, L * 0.62, W - 4), color.lightened(0.18))
			ci.draw_rect(Rect2(-L / 2 + 2, -0.5, L * 0.62, 1), color.darkened(0.12))              # roof ridge
			ci.draw_rect(Rect2(L * 0.14, -hw + 2, L * 0.2, W - 4), glass)
		"pickup":
			ci.draw_rect(Rect2(-L / 2 + 2, -hw + 2, L * 0.42, W - 4), color.darkened(0.3))
			ci.draw_rect(Rect2(-L / 2 + 2, -hw + 2, L * 0.42, 1), color.darkened(0.5))             # bed wall
			ci.draw_rect(Rect2(-L * 0.02, -hw + 2, L * 0.28, W - 4), glass)
			ci.draw_rect(Rect2(L * 0.02, -hw + 3, L * 0.14, W - 6), color.lightened(0.1))
		"delivery":
			ci.draw_rect(Rect2(-L / 2 + 2, -hw + 2, L * 0.64, W - 4), color.darkened(0.06))
			ci.draw_rect(Rect2(-L / 2 + 2, -1, L * 0.64, 2), DELIVERY_STRIPES[int(L + W + dmg + color.r8) % 3])
			ci.draw_rect(Rect2(L * 0.2, -hw + 2, L * 0.16, W - 4), glass)
		"suv":
			ci.draw_rect(Rect2(-L * 0.3, -hw + 2, L * 0.6, W - 4), glass)
			ci.draw_rect(Rect2(-L * 0.26, -hw + 3, L * 0.42, W - 6), color.lightened(0.1))
			ci.draw_rect(Rect2(-L * 0.26, -hw + 3, L * 0.42, 1), color.darkened(0.25))
			ci.draw_rect(Rect2(-L * 0.26, hw - 4, L * 0.42, 1), color.darkened(0.25))
		"limo":
			ci.draw_rect(Rect2(-L * 0.36, -hw + 2, L * 0.7, W - 4), glass)
			ci.draw_rect(Rect2(-L * 0.32, -hw + 3, L * 0.62, W - 6), color.lightened(0.08))
			ci.draw_rect(Rect2(-L * 0.1, -hw + 2, 1, W - 4), glass)
			ci.draw_rect(Rect2(L * 0.38, -1, 3, 2), Color("e9c46a"))                                # hood ornament
		"hatch":
			ci.draw_rect(Rect2(-L * 0.28, -hw + 2, L * 0.56, W - 4), glass)                          # one long glasshouse
			ci.draw_rect(Rect2(-L * 0.22, -hw + 3, L * 0.34, W - 6), color.lightened(0.12))
			ci.draw_rect(Rect2(-L * 0.28, -hw + 2, 1, W - 4), color.darkened(0.2))                   # tailgate edge
		_:
			ci.draw_rect(Rect2(-L * 0.2, -hw + 2, L * 0.46, W - 4), glass)
			ci.draw_rect(Rect2(-L * 0.12, -hw + 3, L * 0.28, W - 6), color.lightened(0.12))
			ci.draw_rect(Rect2(L * 0.26, -hw + 2, 1, W - 4), Color("5a7a8a"))                         # windshield glint
			ci.draw_rect(Rect2(L * 0.12, -2, L * 0.26, 4), color.lightened(0.06))                    # hood panel
			if kind == "taxi":
				ci.draw_rect(Rect2(-L * 0.04, -2, 5, 4), Color("fff3b0"))
				ci.draw_rect(Rect2(-L * 0.2, -hw + 2, L * 0.46, 1), Color("1c1c20"))
			elif kind == "cop":
				ci.draw_rect(Rect2(-L * 0.18, -hw, L * 0.4, 2), Color("e8ecf0"))                        # white doors
				ci.draw_rect(Rect2(-L * 0.18, hw - 2, L * 0.4, 2), Color("e8ecf0"))
				ci.draw_rect(Rect2(L * 0.26, -hw + 2, 1, W - 4), Color("5a7a8a"))
	# side mirrors
	ci.draw_rect(Rect2(L * 0.2, -hw - 1, 2, 1), dark)
	ci.draw_rect(Rect2(L * 0.2, hw, 2, 1), dark)
	# lamps: yellow front, red rear; brake red when stopped, dim when parked, glow at night
	var lit := Color("ffe9a0") if (night > 0.3 or moving) and not parked else Color("a89a68")
	ci.draw_rect(Rect2(L / 2 - 2, -hw + 1, 2, 3), lit)
	ci.draw_rect(Rect2(L / 2 - 2, hw - 4, 2, 3), lit)
	var tail := Color("c1432a") if (moving or parked) else Color("ff3a2a")
	if parked and night < 0.3:
		tail = Color("8a2a1e")
	ci.draw_rect(Rect2(-L / 2, -hw + 1, 2, 3), tail)
	ci.draw_rect(Rect2(-L / 2, hw - 4, 2, 3), tail)
	if dmg >= 15.0:   # scrapes, a dent and a cracked windscreen
		ci.draw_rect(Rect2(-3, -hw + 1, 8, 2), color.darkened(0.55))
		ci.draw_rect(Rect2(L * 0.1, hw - 3, 6, 1), Color("1a1414"))
		ci.draw_rect(Rect2(L * 0.12, -2, 1, 5), Color("c8d4da"))
		ci.draw_rect(Rect2(L * 0.12 - 1, 0, 3, 1), Color("c8d4da"))
	if dmg >= 30.0:   # crumpled nose, a dead headlight, popped hood
		ci.draw_rect(Rect2(L / 2 - 4, -hw + 1, 4, W - 2), dark.darkened(0.2))
		ci.draw_rect(Rect2(L / 2 - 2, -hw + 1, 2, 3), Color("2a2a2e"))
		ci.draw_rect(Rect2(L * 0.14, -hw + 3, 4, W - 6), color.lightened(0.3))


## A bike or motorcycle with its rider seen from above. kind "moto" or "bike"; dir +1/-1 along the axis
## (vertical: +1 = down). lean -1..1 tips the rider into the corner. Returns the headlight position.
static func bike(ci: CanvasItem, p: Vector2, vertical: bool, dir: float, kind: String, color: Color, rider: Dictionary, lean := 0.0, moving := true, night := 0.0) -> Vector2:
	var ang := (PI * 0.5 if dir > 0 else -PI * 0.5) if vertical else (0.0 if dir > 0 else PI)
	var L := 17.0 if kind == "moto" else 14.0
	var sz := Vector2(5, L) if vertical else Vector2(L, 5)
	ci.draw_rect(Rect2(p - sz / 2 + Vector2(2, 3), sz), Pal.SHADOW)
	ci.draw_set_transform(p, ang, Vector2.ONE)
	bike_body(ci, kind, color, rider, lean, moving)
	ci.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
	var fwd := Vector2(0, dir) if vertical else Vector2(dir, 0)
	return p + fwd * (L / 2 + 2)


## Bike body in local space, nose +x. Wheels, frame, bars, then the rider's back, helmet and arms on top.
static func bike_body(ci: CanvasItem, kind: String, color: Color, rider: Dictionary, lean := 0.0, moving := true) -> void:
	var moto := kind == "moto"
	var L := 17.0 if moto else 14.0
	var wheel := Color("1c1c20")
	var wh := 3.0 if moto else 1.5
	ci.draw_rect(Rect2(-L / 2, -wh / 2, 4.5, wh), wheel)          # rear wheel
	ci.draw_rect(Rect2(L / 2 - 4.5, -wh / 2, 4.5, wh), wheel)     # front wheel
	ci.draw_rect(Rect2(-L / 2 + 3, -1.5 if moto else -0.5, L - 7, 3 if moto else 1), color)   # frame / tank
	if moto:
		ci.draw_rect(Rect2(-1, -1.5, 5, 3), color.lightened(0.2))  # tank highlight
		ci.draw_rect(Rect2(-L / 2 - 1, -1, 2, 2), Color("c1432a" if moving else "ff3a2a"))   # tail lamp
		ci.draw_rect(Rect2(L / 2, -1, 2, 2), Color("ffe9a0"))      # headlamp
	ci.draw_rect(Rect2(L / 2 - 4, -3, 1, 6), Color("3a3a42"))      # handlebars
	var ly := lean * 2.0
	var suit: Color = rider.get("suit", Color("3a3a46"))
	var skin: Color = rider.get("skin", Color("d9a77e"))
	ci.draw_rect(Rect2(-3, -3 + ly, 6, 6), suit)                   # back and shoulders
	ci.draw_rect(Rect2(-3, -3 + ly, 6, 1), suit.lightened(0.15))
	ci.draw_rect(Rect2(3, -3 + ly * 0.5, 4, 1), suit.darkened(0.15))   # arms to the bars
	ci.draw_rect(Rect2(3, 2 + ly * 0.5, 4, 1), suit.darkened(0.15))
	ci.draw_circle(Vector2(0, ly), 2.6, Color("1c1c20") if moto else rider.get("hair", Color("3a2418")))   # helmet / hair
	if moto:
		ci.draw_rect(Rect2(1, -1 + ly, 1, 2), skin.darkened(0.2))    # visor edge
	if not moving:
		ci.draw_rect(Rect2(-1, 3, 1, 2), Color("1c1c20"))             # a foot down


## Neon sign glow over a shop front. Call after the night tint.
static func neon(ci: CanvasItem, rect: Rect2, col: Color, night: float, t: float) -> void:
	if night < 0.2:
		return
	var p := Vector2(rect.position.x + rect.size.x * 0.5, rect.end.y - 6)
	var flick := 1.0 if int(t * 3.0 + p.x) % 29 != 0 else 0.4
	for i in 4:
		ci.draw_circle(p, (30.0 - i * 6.0), Color(col.r, col.g, col.b, 0.05 * night * flick))
	ci.draw_rect(Rect2(p + Vector2(-9, -2), Vector2(18, 4)), Color(col.r, col.g, col.b, 0.95 * night * flick))
	ci.draw_rect(Rect2(p + Vector2(-6, -1), Vector2(12, 2)), Color(1, 1, 1, 0.8 * night * flick))
