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
	_r(ci, o, -5, -1, 10, 2, Pal.SHADOW)
	if marker:
		_r(ci, o, -6, 1, 12, 1, Pal.RED)
	# legs (swing opposite each other); a long-haired woman gets a skirt instead
	var lh := 5
	var l_up := 1 if step > 0 else 0
	var r_up := 1 if step < 0 else 0
	if look.long:
		_r(ci, o, -4, -9 + bob, 8, 5, suit.darkened(0.15))
		_r(ci, o, -3, -4, 2, 4 - l_up, skin)
		_r(ci, o, 1, -4, 2, 4 - r_up, skin)
		_r(ci, o, -3, -1 - l_up, 2, 1, Color("1c1410"))
		_r(ci, o, 1, -1 - r_up, 2, 1, Color("1c1410"))
	else:
		_r(ci, o, -3, -lh, 2, lh - l_up, pants)
		_r(ci, o, 1, -lh, 2, lh - r_up, pants)
		_r(ci, o, -3, -1 - l_up, 2, 1, Color("1c1410"))
		_r(ci, o, 1, -1 - r_up, 2, 1, Color("1c1410"))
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
	if facing != 1:
		_r(ci, o, -1, -11 + by, 2, 2, Color("f1ede4"))
		_r(ci, o, 0, -10 + by, 1, 4, look.tie)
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
	if look.long and facing != 0:
		_r(ci, o, -3, -15 + by, 6, 6, hair) if facing == 1 else null
	elif look.long:
		_r(ci, o, -4, -16 + by, 1, 6, hair)
		_r(ci, o, 3, -16 + by, 1, 6, hair)
	if look.hat:
		var hc := suit.darkened(0.55)
		_r(ci, o, -5, -17 + by, 10, 1, hc)
		_r(ci, o, -3, -20 + by, 6, 3, hc.lightened(0.08))
		_r(ci, o, -3, -18 + by, 6, 1, Pal.RED.darkened(0.3))
	if marker:
		pass


static func _r(ci: CanvasItem, o: Vector2, x: float, y: float, w: float, h: float, c: Color) -> void:
	ci.draw_rect(Rect2(o + Vector2(x, y) * U, Vector2(w, h) * U), c)
