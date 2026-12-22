class_name BoxingGame
extends MiniGame
## Back-room fight. When he winds up, press the arrow he shows (A or D). When he drops his guard (OPEN!), SPACE to hit.
## Three hits and you are out; land four and he is.

var hp := 3
var enemy := 4
var event := "rest" # rest, attack, open
var side := 0 # -1 left, 1 right
var ev_t := 0.0
var handled := false
var rng := RandomNumberGenerator.new()
var msg := ""


func setup() -> void:
	title = "Fight club"
	hint = "Wind-up arrow: press A or D to match. OPEN!: press SPACE. Four hits drops him."
	rng.randomize()


func step(d: float) -> void:
	ev_t += d
	match event:
		"rest":
			if ev_t > 0.6:
				event = "attack" if rng.randf() < 0.6 else "open"
				side = -1 if rng.randf() < 0.5 else 1
				ev_t = 0.0
				handled = false
		"attack":
			if ev_t > 0.75 and not handled:
				handled = true
				hp -= 1
				msg = "He lands one. Ow."
			if ev_t > 1.0:
				event = "rest"
				ev_t = 0.0
		"open":
			if ev_t > 0.7:
				event = "rest"
				ev_t = 0.0
				if not handled:
					msg = "Too slow."
	if hp <= 0:
		finish(grade(false, 0.0, (4 - enemy) / 4.0), "Lights out. You wake up on a crate.")
	elif enemy <= 0:
		finish(grade(true, hp / 3.0), "He's down. The room roars.")


func key(k: int) -> void:
	if event == "attack" and not handled and (k == KEY_A or k == KEY_LEFT or k == KEY_D or k == KEY_RIGHT):
		var dir := -1 if k == KEY_A or k == KEY_LEFT else 1
		handled = true
		if dir == side:
			msg = "Slipped it."
		else:
			hp -= 1
			msg = "Wrong way!"
	elif event == "open" and not handled and k in ACT:
		handled = true
		enemy -= 1
		msg = "HIT!"
	elif k in ACT and event != "open":
		msg = "Whiff."


func paint(r: Rect2) -> void:
	var c := r.position + Vector2(r.size.x / 2.0, 340)
	draw_rect(Rect2(c + Vector2(-45, -60), Vector2(90, 150)), Color("6a4a3a"))
	draw_circle(c + Vector2(0, -95), 38, Color("d0a080"))
	if event == "attack":
		var wob := side * 70.0 * clampf(ev_t / 0.5, 0.0, 1.0)
		draw_circle(c + Vector2(wob, -20), 26, Retro.HOT)
		txt("<<<" if side < 0 else ">>>", c + Vector2(-40, -170), 44, Retro.HOT)
	elif event == "open":
		txt("OPEN!", c + Vector2(-60, -170), 48, Retro.GREEN)
	txt("You: " + "♥".repeat(maxi(hp, 0)), r.position + Vector2(40, 100), 28, Retro.CREAM)
	txt("Him: " + "♥".repeat(maxi(enemy, 0)), r.position + Vector2(r.size.x - 220, 100), 28, Retro.HOT)
	txt(msg, r.position + Vector2(40, 480), 22, Retro.EDGE)
