class_name BalanceGame
extends MiniGame
## Hold SPACE to push the marker up, let go to let it sink. Keep it in the band. Used for cooking, the hot-towel shave and fishing.
## mode: "cook" (heat flares), "shave" (the jaw line curves), "fish" (the fish bolts).

var mode := "cook"
var pos := 0.3
var vel := 0.0
var zone := 0.55
var zone_target := 0.55
var inside := 0.0
var length := 13.0
var rng := RandomNumberGenerator.new()


func setup() -> void:
	rng.randomize()
	match mode:
		"cook":
			title = "Nonna's sauce"
			hint = "HOLD SPACE to raise the flame, release to lower it. Keep the sauce in the green. It flares up now and then."
		"shave":
			title = "Hot-towel shave"
			hint = "HOLD SPACE to lift the blade, release to lower it. Follow the jawline in the green."
		_:
			title = "Pier fishing"
			hint = "HOLD SPACE to reel up, release to let the line drop. Keep the hook on the fish."


func step(d: float) -> void:
	vel += (3.2 if held else -2.4) * d
	vel = clampf(vel * (1.0 - 1.2 * d), -1.2, 1.2)
	if mode == "cook" and rng.randf() < d * 0.9:
		vel += rng.randf_range(-0.9, 0.9)
	pos = clampf(pos + vel * d, 0.02, 0.98)
	if pos <= 0.02 or pos >= 0.98:
		vel = 0.0
	match mode:
		"shave":
			zone = 0.5 + 0.28 * sin(t * 1.3)
		"fish":
			if rng.randf() < d * 1.1:
				zone_target = rng.randf_range(0.2, 0.85)
			zone = move_toward(zone, zone_target, d * 0.55)
		_:
			zone = 0.55
	if absf(pos - zone) < 0.12:
		inside += d
	if t >= length:
		var s := inside / length
		finish(s, {"cook": "Nonna tastes it. \"Mm. Not bad.\"", "shave": "Smooth as glass. A nice tip.", "fish": "You haul in dinner."}.get(mode, "Done.") if s >= 0.5 else "Burnt, nicked, or gone. Better luck next time.")


func paint(r: Rect2) -> void:
	var bar := Rect2(r.position + Vector2(r.size.x / 2.0 - 40, 90), Vector2(80, 380))
	draw_rect(bar, Color("2a2420"))
	draw_rect(Rect2(bar.position.x, bar.end.y - (zone + 0.12) * bar.size.y, bar.size.x, 0.24 * bar.size.y), Color(Retro.GREEN, 0.7))
	draw_rect(Rect2(bar.position.x - 12, bar.end.y - pos * bar.size.y - 6, bar.size.x + 24, 12), Retro.EDGE)
	txt("In the band: %d%%" % roundi(inside / maxf(t, 0.1) * 100.0), r.position + Vector2(40, 120), 22)
	txt("Time: %d" % maxi(ceili(length - t), 0), r.position + Vector2(40, 160), 22, Retro.DIM)
