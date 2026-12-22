class_name BowlingGame
extends MiniGame
## Bowling night: SPACE stops the arrow on the lane, SPACE again sets the power. Five frames, count the pins.

var frame := 0
var pins_down := 0
var phase := "aim"
var aim := 0.0
var lock_aim := 0.0
var power := 0.0
var msg := ""


func setup() -> void:
	title = "Bowling night"
	hint = "SPACE locks the aim (centre is best), SPACE again locks the power (green zone). Five frames."


func step(_d: float) -> void:
	aim = sin(t * 2.6)
	power = 0.5 + 0.5 * sin(t * 3.4)


func key(k: int) -> void:
	if not k in ACT:
		return
	if phase == "aim":
		lock_aim = aim
		phase = "power"
		return
	var q := clampf(1.0 - absf(lock_aim) * 0.9 - absf(power - 0.8) * 1.4, 0.0, 1.0)
	var n := roundi(q * 10.0)
	pins_down += n
	msg = "Strike!" if n >= 10 else "%d pins" % n
	phase = "aim"
	frame += 1
	if frame >= 5:
		var s := clampf(pins_down / 35.0, 0.0, 1.0)
		finish(s, "%d pins. %s" % [pins_down, "The league sends a free round." if s >= 0.6 else "Gutter city."])


func paint(r: Rect2) -> void:
	var lane := Rect2(r.position + Vector2(300, 80), Vector2(260, 280))
	draw_rect(lane, Color("c89a5a"))
	for i in 10:
		draw_circle(lane.position + Vector2(130 + ((i % 4) - 1.5) * 34 + (0 if i < 4 else 0), 30 + (i / 4) * 26), 8, Color.WHITE)
	var a := lock_aim if phase == "power" else aim
	draw_line(lane.position + Vector2(130, 270), lane.position + Vector2(130 + a * 110, 60), Retro.HOT, 3.0)
	draw_rect(Rect2(r.position + Vector2(80, 410), Vector2((r.size.x - 160) * (power if phase == "power" else 0.0), 22)), Retro.EDGE)
	draw_rect(Rect2(r.position.x + 80 + (r.size.x - 160) * 0.68, r.position.y + 410, (r.size.x - 160) * 0.24, 22), Color(Retro.GREEN, 0.4))
	txt("Frame %d / 5   Pins %d   %s" % [mini(frame + 1, 5), pins_down, msg], r.position + Vector2(80, 470), 22)
