class_name PoolGame
extends MiniGame
## One-button rack: five shots. SPACE locks the aim, SPACE again locks the power. Sink three to win the table.

var shot := 0
var sunk := 0
var phase := "aim" # aim, power, roll
var aim := 0.0
var power := 0.0
var lock_aim := 0.0
var roll_t := 0.0
var last_ok := false
var log_line := ""


func setup() -> void:
	title = "Pool"
	hint = "SPACE locks the aim at the middle, SPACE locks the power in the green. Five shots."


func step(d: float) -> void:
	if phase == "aim":
		aim = sin(t * 2.4)
	elif phase == "power":
		power = 0.5 + 0.5 * sin(t * 3.2 + 2.0)
	else:
		roll_t += d
		if roll_t >= 1.1:
			shot += 1
			phase = "aim"
			if shot >= 5:
				var s := sunk / 5.0
				finish(s, "%d of 5 sunk. %s" % [sunk, "Rack 'em, you're the house." if sunk >= 3 else "Hustled. Badly."])


func key(k: int) -> void:
	if not k in ACT:
		return
	if phase == "aim":
		lock_aim = aim
		phase = "power"
	elif phase == "power":
		last_ok = absf(lock_aim) < 0.2 and absf(power - 0.72) < 0.14
		if last_ok:
			sunk += 1
		phase = "roll"
		roll_t = 0.0
		log_line = "Pocketed!" if last_ok else ("Wide." if absf(lock_aim) >= 0.2 else "Wrong speed.")


func paint(r: Rect2) -> void:
	var tb := Rect2(r.position + Vector2(80, 90), Vector2(r.size.x - 160, 250))
	draw_rect(tb.grow(14), Color("5a3a22"))
	draw_rect(tb, Color("1f6b45"))
	var pocket := tb.position + Vector2(tb.size.x, 0)
	draw_circle(pocket, 18, Color.BLACK)
	var cue := tb.position + Vector2(90, 170)
	var ball := tb.position + Vector2(tb.size.x * 0.55, 100)
	var pos := ball
	if phase == "roll":
		var f := clampf(roll_t / 0.8, 0.0, 1.0)
		var dest := pocket if last_ok else ball + Vector2(160, -30 + lock_aim * 300.0)
		pos = ball.lerp(dest, f)
		draw_circle(cue.lerp(ball, clampf(roll_t / 0.4, 0.0, 1.0)), 10, Color.WHITE)
	else:
		draw_circle(cue, 10, Color.WHITE)
		var aim_v := lock_aim if phase == "power" else aim
		draw_line(cue, cue + (ball - cue).normalized().rotated(aim_v * 0.5) * 220, Color(1, 1, 1, 0.5), 2.0)
	if not (phase == "roll" and last_ok and roll_t > 0.8):
		draw_circle(pos, 10, Color("111"))
	var bar := Rect2(r.position + Vector2(80, 390), Vector2(r.size.x - 160, 26))
	draw_rect(bar, Color("2a2420"))
	if phase == "aim":
		draw_rect(Rect2(bar.position.x + bar.size.x * 0.4, bar.position.y, bar.size.x * 0.2, bar.size.y), Color(Retro.GREEN, 0.5))
		draw_rect(Rect2(bar.position.x + bar.size.x * (0.5 + aim * 0.5) - 4, bar.position.y - 6, 8, 38), Retro.CREAM)
	else:
		draw_rect(Rect2(bar.position.x + bar.size.x * 0.58, bar.position.y, bar.size.x * 0.28, bar.size.y), Color(Retro.GREEN, 0.5))
		draw_rect(Rect2(bar.position.x + bar.size.x * (power if phase == "power" else 0.0) - 4, bar.position.y - 6, 8, 38), Retro.CREAM)
	txt("%s   Shot %d / 5   Sunk %d" % [log_line if phase == "roll" else ("AIM" if phase == "aim" else "POWER"), mini(shot + 1, 5), sunk], r.position + Vector2(80, 450), 22)
