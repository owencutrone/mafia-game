class_name PixelPerson
extends RefCounted
## Full-body pixel-art person (3px "pixels"), drawn with rects. Feet are at p + (0, FEET).
## look: {suit, skin, hat, hair, long (bool, longer hair / dress), tie}. facing: 0 down, 1 up, 2 left, 3 right.
## phase: walk cycle position (radians); pass 0 with moving=false to stand.

const U := 3.0
const FEET := 18.0
const HAIRS := {"lucia": "d8d4cc", "sal": "6a6a6a", "tony": "1c1410", "paulie": "8a8a8a", "vince": "3a2418", "park": "1c1410",
	"gino": "2a1a10", "ray": "6a4a2a", "nicky": "3a2a1a", "rosa": "1c1410", "tal": "c8b890", "gabriel": "1c1410", "dooho": "1c1410"}
const LONG := ["lucia", "rosa"]


static func look_for(id: String) -> Dictionary:
	if id == "player": # the Santo Perro hero is Shawn, with his own row in the cast art
		return Shops.player_look(Game, _base_look("shawn" if Game.campaign == "perro" else id))
	return _base_look(id)


static func _base_look(id: String) -> Dictionary:
	if Looks.has(id):
		var c: Dictionary = Looks.entry(id)
		var skin := Color(Looks.SKIN[c.skin])
		var kind: String = c.get("hat", "none")
		var hc := Color(c.get("hatc", "")) if c.has("hatc") else Color(c.outfit).darkened(0.55)
		return {"suit": Color(c.outfit), "skin": skin, "hat": kind != "none", "hatk": kind, "hatc": hc,
			"hair": skin if c.style == "bald" else Color(c.hair), "style": c.style,
			"long": c.style == "long" or c.collar == "blouse", "tie": Color(c.accent), "collar": c.collar,
			"face": c.face, "facec": Color(c.hair), "glasses": "glasses" in c.extras, "apron": "apron" in c.extras, "extras": c.extras}
	var d: Dictionary = Game.PEOPLE[id]
	return {"suit": Color(d.suit), "skin": Color(d.skin), "hat": d.hat, "hair": Color(HAIRS.get(id, "2a1a10")),
		"long": id in LONG, "tie": Color("e76f51") if d.suit != "f1ede4" else Color("2a9d8f")}


## Look for background extras: just suit and skin, hair from a hash of the suit.
static func look_extra(suit: Color, skin: Color) -> Dictionary:
	var hairs := ["1c1410", "3a2418", "6a4a2a", "8a8a8a", "a0642a"]
	return {"suit": suit, "skin": skin, "hat": false, "hair": Color(hairs[int(suit.r8 + suit.g8) % hairs.size()]), "long": int(suit.b8) % 3 == 0, "tie": Pal.RED}


static func draw(ci: CanvasItem, p: Vector2, look: Dictionary, facing := 0, phase := 0.0, moving := false, marker := false) -> void:
	var o := Vector2(snappedf(p.x, U), snappedf(p.y + FEET, U))
	var suit: Color = look.suit
	var pants := suit.darkened(0.35)
	var skin: Color = look.skin
	var hair: Color = look.hair
	var step := 0
	if moving:
		step = int(sign(sin(phase)))
	var bob := 0 if step == 0 and not moving else (0 if absf(sin(phase)) > 0.5 else -1)
	# shadow + optional player marker
	_r(ci, o, -4, -1, 10, 2, Pal.SHADOW)   # cast down-right like every other shadow
	if marker:
		_r(ci, o, -6, 1, 12, 1, Pal.RED)
	# legs (swing opposite each other); a long-haired woman gets a skirt instead
	var lh := 5
	var l_up := 1 if step > 0 else 0
	var r_up := 1 if step < 0 else 0
	var xs: Array = look.get("extras", [])
	var side := facing >= 2
	var lx := 0   # side view: the legs swing forward and back instead of up and down
	if side and moving:
		lx = step
		l_up = 0 if step != 0 else l_up
		r_up = 0 if step != 0 else r_up
	var pants_c := pants
	if look.get("shorts", false):
		pants_c = skin
	if look.long:
		_r(ci, o, -4, -9 + bob, 8, 5, suit.darkened(0.15))
		_r(ci, o, -3, -4, 2, 4 - l_up, skin)
		_r(ci, o, 1, -4, 2, 4 - r_up, skin)
		_r(ci, o, -3, -1 - l_up, 2, 1, Color("1c1410"))
		_r(ci, o, 1, -1 - r_up, 2, 1, Color("1c1410"))
	else:
		_r(ci, o, -3 + lx, -lh, 2, lh - l_up, pants)
		_r(ci, o, 1 - lx, -lh, 2, lh - r_up, pants)
		if look.get("shorts", false):
			_r(ci, o, -3 + lx, -3, 2, 2, skin)
			_r(ci, o, 1 - lx, -3, 2, 2, skin)
		_r(ci, o, -3 + lx, -1 - l_up, 2, 1, Color("1c1410"))
		_r(ci, o, 1 - lx, -1 - r_up, 2, 1, Color("1c1410"))
	var by := bob
	# arms swing opposite to the legs
	var la := -1 if step > 0 else (1 if step < 0 else 0)
	_r(ci, o, -5, -11 + by + (1 if la > 0 else 0), 1, 5, suit.darkened(0.15))
	_r(ci, o, 4, -11 + by + (1 if la < 0 else 0), 1, 5, suit.darkened(0.15))
	_r(ci, o, -5, -6 + by + (1 if la > 0 else 0), 1, 1, skin)
	_r(ci, o, 4, -6 + by + (1 if la < 0 else 0), 1, 1, skin)
	# torso, shirt and tie
	_r(ci, o, -4, -11 + by, 8, 6, suit)
	_r(ci, o, -4, -6 + by, 8, 1, suit.darkened(0.2))
	var collar: String = look.get("collar", "tie")
	_r(ci, o, -4, -11 + by, 1, 6, suit.lightened(0.1)) # lit shoulder, light from the left
	if "pinstripe" in xs:
		for sx in [-3, -1, 1, 3]:
			_r(ci, o, sx, -10 + by, 1, 4, suit.lightened(0.14))
	if facing != 1 and collar == "tie":
		_r(ci, o, -2, -11 + by, 1, 3, suit.darkened(0.25)) # lapels frame the tie
		_r(ci, o, 1, -11 + by, 1, 3, suit.darkened(0.25))
	if facing != 1 and not look.long:
		_r(ci, o, -4, -6 + by, 8, 1, Color("1c1410")) # belt
		_r(ci, o, 0, -6 + by, 1, 1, Color("e9c46a"))
	if facing != 1:
		if collar == "tie":
			_r(ci, o, -1, -11 + by, 2, 2, Color("f1ede4"))
			_r(ci, o, 0, -10 + by, 1, 4, look.tie)
		elif collar == "priest":
			_r(ci, o, -1, -11 + by, 2, 1, Color("f5f5f0"))
		elif collar == "blouse":
			_r(ci, o, -1, -11 + by, 2, 1, look.tie)
		else:
			_r(ci, o, -1, -11 + by, 2, 1, skin)
		if look.get("apron", false):
			_r(ci, o, -3, -9 + by, 6, 5, look.tie)
			_r(ci, o, -3, -9 + by, 6, 1, (look.tie as Color).lightened(0.3))
	if "backpack" in xs and facing != 0:
		_r(ci, o, -3, -10 + by, 6, 5, suit.darkened(0.4))
		_r(ci, o, -3, -10 + by, 6, 1, suit.darkened(0.55))
	elif "backpack" in xs:
		_r(ci, o, -5, -10 + by, 1, 3, suit.darkened(0.5))
		_r(ci, o, 4, -10 + by, 1, 3, suit.darkened(0.5))
	if "bag" in xs:
		_r(ci, o, 3, -8 + by, 3, 3, Color("8a5a2a"))
		_r(ci, o, 3, -9 + by, 1, 1, Color("5a3a1a"))
	if "camera" in xs and facing == 0:
		_r(ci, o, -1, -8 + by, 2, 1, Color("1c1c20"))
	# head
	_r(ci, o, -3, -17 + by, 6, 6, skin)
	match facing:
		1:  # back of head
			_r(ci, o, -3, -17 + by, 6, 6, hair)
		2:
			_r(ci, o, -3, -17 + by, 6, 2, hair)
			_r(ci, o, 1, -17 + by, 2, 5, hair)
			_r(ci, o, -2, -14 + by, 1, 1, Color("0a0806"))
		3:
			_r(ci, o, -3, -17 + by, 6, 2, hair)
			_r(ci, o, -3, -17 + by, 2, 5, hair)
			_r(ci, o, 1, -14 + by, 1, 1, Color("0a0806"))
		_:
			_r(ci, o, -3, -17 + by, 6, 2, hair)
			_r(ci, o, -2, -14 + by, 1, 1, Color("0a0806"))
			_r(ci, o, 1, -14 + by, 1, 1, Color("0a0806"))
			var fc: Color = look.get("facec", hair)
			match look.get("face", "none"):
				"stache": _r(ci, o, -2, -12 + by, 4, 1, fc)
				"goatee": _r(ci, o, -1, -12 + by, 2, 2, fc)
				"beard":
					_r(ci, o, -3, -12 + by, 6, 2, fc)
					_r(ci, o, -3, -13 + by, 1, 1, fc)
					_r(ci, o, 2, -13 + by, 1, 1, fc)
				"stubble": _r(ci, o, -2, -12 + by, 4, 1, skin.darkened(0.25))
			if look.get("glasses", false):
				var gc := Color("2a1d14")
				_r(ci, o, -3, -15 + by, 6, 1, gc)
				_r(ci, o, -3, -13 + by, 2, 1, gc)
				_r(ci, o, 1, -13 + by, 2, 1, gc)
	var st: String = look.get("style", "short")
	match st:
		"slick":
			_r(ci, o, -3, -18 + by, 6, 1, hair.lightened(0.18)) # glossy pomade top
			_r(ci, o, -4, -17 + by, 1, 3, hair)
		"messy":
			_r(ci, o, -4, -18 + by, 2, 1, hair)
			_r(ci, o, 0, -18 + by, 3, 1, hair)
			_r(ci, o, 2, -17 + by, 2, 2, hair)
		"side":
			_r(ci, o, -3, -17 + by, 6, 2, hair)
			_r(ci, o, -4, -17 + by, 1, 4, hair)
		"bun":
			_r(ci, o, -1, -19 + by, 3, 2, hair)
			_r(ci, o, -2, -18 + by, 5, 1, hair)
		"bald":
			_r(ci, o, -3, -17 + by, 6, 1, skin.lightened(0.12)) # shiny head
	if facing == 0:
		if "scar" in xs:
			_r(ci, o, 1, -16 + by, 1, 3, skin.darkened(0.28).lerp(Color("a8574a"), 0.35)) # a healed scar, not a red stripe
		if "lips" in xs:
			_r(ci, o, -1, -12 + by, 2, 1, Color("c4473a"))
		if "earring" in xs or "hoops" in xs:
			_r(ci, o, -4, -13 + by, 1, 1, Color("e9c46a"))
			_r(ci, o, 3, -13 + by, 1, 1, Color("e9c46a"))
		if "chain" in xs:
			_r(ci, o, -2, -10 + by, 4, 1, Color("e9c46a"))
		if "cigar" in xs:
			_r(ci, o, 1, -12 + by, 3, 1, Color("8a5a2a"))
			_r(ci, o, 4, -12 + by, 1, 1, Color("ff7a3a"))
		if "flower" in xs:
			_r(ci, o, 2, -18 + by, 2, 2, Color("e76f51"))
	if look.long and facing != 0:
		_r(ci, o, -3, -15 + by, 6, 6, hair) if facing == 1 else null
	elif look.long:
		_r(ci, o, -4, -16 + by, 1, 6, hair)
		_r(ci, o, 3, -16 + by, 1, 6, hair)
	if look.hat:
		var hk: String = look.get("hatk", "fedora")
		var hc: Color = look.get("hatc", suit.darkened(0.55))
		match hk:
			"cap":
				_r(ci, o, -3, -19 + by, 6, 3, hc)
				if facing == 0: _r(ci, o, -3, -16 + by, 6, 1, hc.darkened(0.2))
			"flat":
				_r(ci, o, -5, -18 + by, 10, 1, hc)
				_r(ci, o, -4, -19 + by, 8, 1, hc.lightened(0.08))
			"scarf":
				_r(ci, o, -4, -18 + by, 8, 3, hc)
			"beanie", "helmet", "furhat", "paper":
				_r(ci, o, -3, -20 + by, 6, 4, hc)
				_r(ci, o, -4, -17 + by, 8, 1, hc.darkened(0.2))
			"flatcap", "copcap":
				_r(ci, o, -4, -19 + by, 8, 2, hc)
				_r(ci, o, -5, -17 + by, 10, 1, hc.darkened(0.25))
			"wide":
				_r(ci, o, -6, -18 + by, 12, 1, hc)
				_r(ci, o, -3, -20 + by, 6, 2, hc.lightened(0.05))
			_:
				_r(ci, o, -5, -17 + by, 10, 1, hc)
				_r(ci, o, -3, -20 + by, 6, 3, hc.lightened(0.08))
				_r(ci, o, -3, -18 + by, 6, 1, Pal.RED.darkened(0.3))
	if marker:
		pass


static func _r(ci: CanvasItem, o: Vector2, x: float, y: float, w: float, h: float, c: Color) -> void:
	ci.draw_rect(Rect2(o + Vector2(x, y) * U, Vector2(w, h) * U), c)


## ---- Combat poses (reuse the walk body; the extra frames are code) ----
## state: "aim", "shoot", "wounded" (limp), "fall" (progress 0..1), "dead", "down" (lying, breathing).
## flash 0..1 whitens the sprite (hit flash). Returns the muzzle tip position for aim/shoot, else p.
## fall/dead/down tip the body over: it pivots at the feet toward the side given by `facing`.
static func draw_combat(ci: CanvasItem, p: Vector2, look: Dictionary, facing := 0, state := "aim", t := 0.0, flash := 0.0, progress := 0.0, phase := 0.0) -> Vector2:
	var lk := look
	if flash > 0.0:
		lk = look.duplicate()
		for k in ["suit", "skin", "hair", "tie", "hatc", "facec"]:
			if not look.has(k): continue
			lk[k] = (look[k] as Color).lerp(Color.WHITE, flash)
	var tip := p
	match state:
		"aim", "shoot":
			var kick := (1.0 if state == "shoot" else 0.0) * U
			var back := [Vector2(0, -kick), Vector2(0, kick), Vector2(kick, 0), Vector2(-kick, 0)][facing] as Vector2
			var q := p + back
			draw(ci, q, lk, facing, 0.0, false)
			var o := Vector2(snappedf(q.x, U), snappedf(q.y + FEET, U))
			var gun := Color("1c1c20")
			var arm: Color = (lk.suit as Color).darkened(0.15)
			match facing:
				0:
					_r(ci, o, 1, -10, 1, 4, arm); _r(ci, o, 1, -9, 2, 4, gun); _r(ci, o, 1, -10, 1, 1, lk.skin)
					tip = o + Vector2(2, -5) * U
				1:
					_r(ci, o, 3, -15, 1, 4, arm); _r(ci, o, 2, -17, 2, 4, gun); _r(ci, o, 3, -12, 1, 1, lk.skin)
					tip = o + Vector2(3, -18) * U
				2:
					_r(ci, o, -7, -10, 4, 1, arm); _r(ci, o, -10, -10, 4, 2, gun); _r(ci, o, -6, -10, 1, 1, lk.skin)
					tip = o + Vector2(-10, -9) * U
				_:
					_r(ci, o, 3, -10, 4, 1, arm); _r(ci, o, 6, -10, 4, 2, gun); _r(ci, o, 5, -10, 1, 1, lk.skin)
					tip = o + Vector2(10, -9) * U
		"wounded":
			# limp: half-speed walk, dips low on every step, pain drops
			var dip := 1.0 if sin(phase * 0.5) > 0.0 else 0.0
			draw(ci, p + Vector2(0, dip * U), lk, facing, phase * 0.5, true)
			if int(t * 2.0) % 2 == 0:
				var o2 := Vector2(snappedf(p.x, U), snappedf(p.y + FEET, U))
				_r(ci, o2, 5, -17, 1, 2, Color("8c2f1f"))
				_r(ci, o2, 5, -14, 1, 1, Color("8c2f1f"))
		"fall", "dead", "down":
			var ang := PI * 0.5 * (progress if state == "fall" else 1.0)
			var side := -1.0 if facing == 3 else 1.0
			var pivot := Vector2(snappedf(p.x, U), snappedf(p.y + FEET, U))
			var breathe := 1.0 + (0.03 * sin(t * 3.0) if state == "down" else 0.0)
			ci.draw_set_transform(pivot, ang * side, Vector2(breathe, breathe))
			draw(ci, Vector2(0, -FEET), lk, 1 if state == "dead" and facing == 1 else 0, 0.0, false)
			ci.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
	return tip


## A person thrown or falling, drawn as loose pieces (head, torso, flailing limbs) around p, which is the body centre.
## angle tumbles the whole body; t is seconds since the hit; settled 0..1 blends from flailing to lying splayed.
static func draw_ragdoll(ci: CanvasItem, p: Vector2, look: Dictionary, angle := 0.0, t := 0.0, settled := 0.0, scale := 1.0) -> void:
	var suit: Color = look.suit
	var skin: Color = look.skin
	var pants := suit.darkened(0.35)
	ci.draw_rect(Rect2(p + Vector2(-5, 3) * scale, Vector2(12, 4) * scale), Pal.SHADOW)
	ci.draw_set_transform(p, angle, Vector2(scale, scale))
	var fl := (1.0 - settled)
	var a1 := sin(t * 14.0) * 5.0 * fl + 4.0 * settled
	var a2 := sin(t * 14.0 + 2.1) * 5.0 * fl - 4.0 * settled
	# legs, then arms, then torso and head on top
	ci.draw_line(Vector2(-1, 5), Vector2(-3 + a1, 12), pants, 2.5)
	ci.draw_line(Vector2(1, 5), Vector2(3 + a2, 12), pants, 2.5)
	ci.draw_rect(Rect2(-4 + a1, 11.5, 3, 1.5), Color("1c1410"))
	ci.draw_rect(Rect2(2 + a2, 11.5, 3, 1.5), Color("1c1410"))
	ci.draw_line(Vector2(-4, -4), Vector2(-8 - a2, 3 + a1 * 0.4), suit.darkened(0.15), 2.0)
	ci.draw_line(Vector2(4, -4), Vector2(8 + a1, 3 + a2 * 0.4), suit.darkened(0.15), 2.0)
	ci.draw_circle(Vector2(-8 - a2, 3 + a1 * 0.4), 1.3, skin)
	ci.draw_circle(Vector2(8 + a1, 3 + a2 * 0.4), 1.3, skin)
	ci.draw_rect(Rect2(-4, -6, 8, 12), suit)
	ci.draw_rect(Rect2(-4, -6, 1, 12), suit.lightened(0.1))
	ci.draw_rect(Rect2(-4, 3, 8, 1), Color("1c1410"))
	ci.draw_circle(Vector2(0, -9), 3.5, skin)
	ci.draw_circle(Vector2(0, -10.2), 3.5, look.hair)
	ci.draw_circle(Vector2(0, -8.6), 2.6, skin)
	ci.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
