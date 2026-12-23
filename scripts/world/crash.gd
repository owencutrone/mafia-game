class_name Crash
extends RefCounted
## Crash rules, no drawing: momentum exchange between two cars, damage from closing speed, spin-outs,
## occupant injury and damage states. CarPhysics supplies wall hits (last_impact, last_normal); city.gd feeds traffic hits.

const MIN_CLOSING := 40.0 # px/s of closing speed below which it is only a bump
const MASS := {"delivery": 2.0, "limo": 1.6, "van": 1.8, "truck": 2.4, "sedan": 1.0, "coupe": 0.85, "taxi": 1.0, "cop": 1.1}
const STATES := ["clean", "dented", "smoking", "wrecked"]


static func mass_of(kind: String) -> float:
	return float(MASS.get(kind, 1.0))


## Damage points from the closing speed along the contact normal. Quadratic: a tap is nothing, a full-speed wall is a write-off.
static func damage_for(closing: float, armored := false) -> float:
	if closing < MIN_CLOSING:
		return 0.0
	var d := clampf(pow(closing / 50.0, 1.8) * 3.0, 1.0, 45.0)
	return d * (0.5 if armored else 1.0)


## Injury (0..100 added) to whoever sits inside. Low speed is harmless; a hard hit hurts.
static func injury_for(closing: float, armored := false) -> float:
	if closing < 120.0:
		return 0.0
	var i := clampf((closing - 120.0) / 4.0, 2.0, 55.0)
	return i * (0.6 if armored else 1.0)


static func state(damage: float) -> String:
	if damage >= 80.0:
		return "wrecked"
	if damage >= 50.0:
		return "smoking"
	if damage >= 15.0:
		return "dented"
	return "clean"


## Perfectly-inelastic-to-elastic 1D collision along the unit `n` (points from car B toward car A).
## Returns {va, vb, closing}. Tangential velocity is kept; the normal part is exchanged by mass.
static func exchange(va: Vector2, ma: float, vb: Vector2, mb: float, n: Vector2, restitution := 0.35) -> Dictionary:
	var closing := (vb - va).dot(n)
	if closing <= 0.0:
		return {"va": va, "vb": vb, "closing": 0.0}
	var j := (1.0 + restitution) * closing / (1.0 / ma + 1.0 / mb)
	return {"va": va + n * (j / ma), "vb": vb - n * (j / mb), "closing": closing}


## Spin from an off-centre hit: a glancing blow on a fast car throws it round, a head-on one does not.
static func spin_kick(heading: float, n: Vector2, closing: float) -> float:
	var fv := Vector2.from_angle(heading)
	var off := fv.cross(n) # -1..1: how sideways the contact is
	return clampf(off * closing / 70.0, -6.0, 6.0)


## Injury lingers (facts.injury 0..100) and slows you on foot and at the wheel; it heals with time.
static func injure(game: Node, amount: float) -> void:
	if amount <= 0.0:
		return
	game.facts.injury = clampf(injury(game) + amount, 0.0, 100.0)


static func injury(game: Node) -> float:
	return float(game.facts.get("injury", 0.0))


static func heal(game: Node, amount: float) -> void:
	if game.facts.has("injury"):
		game.facts.injury = maxf(0.0, injury(game) - amount)


static func body_mult(game: Node) -> float:
	return clampf(1.0 - injury(game) * 0.005, 0.6, 1.0)
