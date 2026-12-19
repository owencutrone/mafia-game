class_name CombatFx
extends RefCounted
## Gunfight effects in flat Retro 70s colors: muzzle flash, tracer, casings, blood stains, impact puffs.
## Stains and casings persist in a capped list: call add_* when it happens, draw(ci) every frame under the people.
## Animated one-shots take t in 0..1 (age / lifetime) and the caller stops drawing them at t >= 1.

const FLASH := Color("e9c46a")
const CORE := Color("e76f51")
const BLOOD := Color("8c2f1f")
const CASING := Color("d4a24c")
const MAX_DECALS := 120

var blood: Array = []    # {pos, size, shade}
var casings: Array = []  # {pos}
var _rng := RandomNumberGenerator.new()


func clear() -> void:
	blood.clear()
	casings.clear()


## A stain: pool under a body (big) or splatter on a hit (small), thrown along dir.
func add_blood(pos: Vector2, dir := Vector2.DOWN, blobs := 4, spread := 24.0) -> void:
	for i in blobs:
		var off := dir.normalized() * _rng.randf_range(3.0, spread) + Vector2(_rng.randf_range(-6, 6), _rng.randf_range(-6, 6))
		blood.append({"pos": pos + off, "size": _rng.randf_range(4.0, 11.0), "shade": _rng.randf_range(-0.1, 0.1)})
	while blood.size() > MAX_DECALS:
		blood.pop_front()


func add_pool(pos: Vector2) -> void:
	for i in 5:
		blood.append({"pos": pos + Vector2(_rng.randf_range(-12, 12), _rng.randf_range(-6, 8)), "size": _rng.randf_range(9.0, 16.0), "shade": _rng.randf_range(-0.12, 0.0)})
	while blood.size() > MAX_DECALS:
		blood.pop_front()


## A smear trail while dragging a body from a to b.
func add_smear(a: Vector2, b: Vector2) -> void:
	var n := maxi(1, int(a.distance_to(b) / 9.0))
	for i in n:
		blood.append({"pos": a.lerp(b, float(i) / n), "size": 4.0, "shade": -0.05})
	while blood.size() > MAX_DECALS:
		blood.pop_front()


func add_casing(from: Vector2, facing: int) -> void:
	var side := [Vector2(18, 4), Vector2(-18, 4), Vector2(-4, 14), Vector2(4, 14)][facing] as Vector2
	casings.append({"pos": from + side + Vector2(_rng.randf_range(-6, 6), _rng.randf_range(-3, 6))})
	while casings.size() > MAX_DECALS:
		casings.pop_front()


## Persistent decals: draw before people so bodies lie on top of their stains.
func draw(ci: CanvasItem) -> void:
	for b in blood:
		var pos: Vector2 = b.pos
		var sz: float = b.size
		Pal.pxc(ci, pos, sz, BLOOD.lightened(b.shade))
	for c in casings:
		var q := Vector2(snappedf(c.pos.x, 3.0), snappedf(c.pos.y, 3.0))
		ci.draw_rect(Rect2(q, Vector2(6, 3)), CASING)


## Muzzle flash at the gun tip, pointing along facing (0 down, 1 up, 2 left, 3 right). big = shotgun.
static func muzzle_flash(ci: CanvasItem, tip: Vector2, facing: int, t := 0.0, big := false) -> void:
	var k := (1.0 - t) * (1.6 if big else 1.0)
	var dir := [Vector2.DOWN, Vector2.UP, Vector2.LEFT, Vector2.RIGHT][facing] as Vector2
	var perp := Vector2(-dir.y, dir.x)
	var c := tip + dir * 6.0 * k
	var pts := PackedVector2Array([tip + perp * 6.0 * k, c + dir * 12.0 * k, tip - perp * 6.0 * k, tip - dir * 3.0 * k])
	ci.draw_colored_polygon(pts, FLASH)
	ci.draw_circle(tip + dir * 3.0 * k, 4.5 * k, CORE)
	ci.draw_circle(tip + dir * 2.0 * k, 2.5 * k, Color("fff3c8"))


## One-frame tracer from muzzle to hit point.
static func tracer(ci: CanvasItem, from: Vector2, to: Vector2, t := 0.0) -> void:
	ci.draw_line(from, to, Color(FLASH.r, FLASH.g, FLASH.b, 1.0 - t), 3.0)
	ci.draw_line(from, to, Color(1, 1, 0.85, 1.0 - t), 1.0)


## Short burst of blood bits flying away from the shooter.
static func blood_burst(ci: CanvasItem, at: Vector2, away: Vector2, t: float) -> void:
	var d := away.normalized()
	for i in 9:
		var ang := (float(i) / 8.0 - 0.5) * 1.5
		var v := d.rotated(ang) * (30.0 + (i % 3) * 18.0)
		var pos := at + v * t + Vector2(0, 40.0 * t * t)
		var s := 6.0 * (1.0 - t)
		ci.draw_rect(Rect2(snappedf(pos.x, 3.0), snappedf(pos.y, 3.0), maxf(3.0, s), maxf(3.0, s)), BLOOD)


## Wood chips, glass bits or sparks on a prop. kind: "wood", "glass", "spark".
static func debris(ci: CanvasItem, at: Vector2, kind: String, t: float) -> void:
	var col := {"wood": Color("a8774a"), "glass": Color("bfe6f0"), "spark": FLASH}.get(kind, FLASH) as Color
	for i in 7:
		var v := Vector2.from_angle(float(i) / 7.0 * TAU) * (24.0 + (i % 3) * 14.0)
		var pos := at + v * t
		ci.draw_rect(Rect2(snappedf(pos.x, 3.0), snappedf(pos.y, 3.0), 3, 3), Color(col.r, col.g, col.b, 1.0 - t))


## Warm grey smoke puff that grows and fades.
static func smoke(ci: CanvasItem, at: Vector2, t: float) -> void:
	for i in 3:
		ci.draw_circle(at + Vector2((i - 1) * 6.0, -18.0 * t - i * 3.0), 5.0 + 9.0 * t, Color(0.62, 0.56, 0.5, 0.35 * (1.0 - t)))
