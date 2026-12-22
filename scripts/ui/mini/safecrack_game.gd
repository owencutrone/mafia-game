class_name SafecrackGame
extends MiniGame
## Turn the dial (A/D or arrows), listen to the rumble, press SPACE on the number. Three numbers, 40 seconds.

const LIMIT := 40.0
var dial := 50.0
var targets: Array = []
var cracked := 0
var left := LIMIT
var rng := RandomNumberGenerator.new()
var buzz := 0.0


func setup() -> void:
	title = "Safecrack"
	hint = "Hold A / D to turn the dial. The closer the rumble, the closer the number. SPACE to try it."
	rng.randomize()


func begin() -> void:
	for i in 3:
		targets.append(rng.randi_range(5, 94))


func _dist() -> float:
	return absf(dial - float(targets[cracked]))


func step(d: float) -> void:
	left -= d
	buzz = maxf(0.0, buzz - d)
	var dir := 0.0
	if Input.is_key_pressed(KEY_A) or Input.is_key_pressed(KEY_LEFT):
		dir -= 1.0
	if Input.is_key_pressed(KEY_D) or Input.is_key_pressed(KEY_RIGHT):
		dir += 1.0
	dial = clampf(dial + dir * 32.0 * d, 0.0, 99.0)
	if left <= 0.0:
		finish(grade(false, 0.0, cracked / 3.0), "Out of time. The safe stays shut.")


func key(k: int) -> void:
	if not k in ACT:
		return
	if _dist() <= 2.0:
		cracked += 1
		if cracked >= 3:
			finish(grade(true, left / LIMIT), "Tumblers fall. It's open.")
	else:
		left -= 4.0
		buzz = 0.4


func paint(r: Rect2) -> void:
	var c := r.position + Vector2(220, 300)
	draw_circle(c, 150, Color("3a3d42"))
	draw_circle(c, 126, Color("55595f"))
	var shake := Vector2(sin(t * 80.0), cos(t * 70.0)) * clampf(1.0 - _dist() / 25.0, 0.0, 1.0) * 3.0 if cracked < 3 else Vector2.ZERO
	var ang := dial / 100.0 * TAU - PI / 2.0
	draw_line(c + shake, c + shake + Vector2.from_angle(ang) * 118, Retro.CREAM, 6.0)
	draw_circle(c + shake, 12, Retro.EDGE)
	for i in 20:
		var a := i / 20.0 * TAU
		draw_line(c + Vector2.from_angle(a) * 128, c + Vector2.from_angle(a) * 142, Color("222"), 3.0)
	txt("%02d" % roundi(dial), c + Vector2(-26, 190), 40)
	var heat := clampf(1.0 - _dist() / 30.0, 0.0, 1.0)
	heat = clampf(heat + sin(t * 40.0) * 0.06, 0.0, 1.0)
	txt("RUMBLE", r.position + Vector2(480, 170), 20, Retro.DIM)
	draw_rect(Rect2(r.position + Vector2(480, 190), Vector2(300, 28)), Color("2a2420"))
	draw_rect(Rect2(r.position + Vector2(480, 190), Vector2(300 * heat, 28)), Retro.HOT.lerp(Retro.GREEN, heat))
	txt("Numbers: %d / 3" % cracked, r.position + Vector2(480, 270), 26)
	txt("Time: %d s" % ceili(left), r.position + Vector2(480, 320), 26, Retro.HOT if left < 10.0 else Retro.CREAM)
	if buzz > 0.0:
		txt("WRONG. The wheel pack buzzes (-4 s)", r.position + Vector2(480, 380), 18, Retro.HOT)
