class_name PickpocketGame
extends MiniGame
## Hold SPACE to ease the wallet out. Let go the moment the mark glances back (the eye turns red).

var progress := 0.0
var phase := "away" # away, warn, look
var phase_t := 0.0
var next_look := 1.5
var rng := RandomNumberGenerator.new()
const LIMIT := 16.0


func setup() -> void:
	title = "Pickpocket"
	hint = "HOLD SPACE to lift the wallet. Release when the eye flashes. Caught while holding = busted."
	rng.randomize()


func begin() -> void:
	next_look = rng.randf_range(1.2, 2.4)


func step(d: float) -> void:
	phase_t += d
	match phase:
		"away":
			if phase_t >= next_look:
				phase = "warn"
				phase_t = 0.0
		"warn":
			if phase_t >= 0.45:
				phase = "look"
				phase_t = 0.0
		"look":
			if held:
				finish(0.0, "\"HEY!\" He grabs your wrist. Run.")
				return
			if phase_t >= 0.7:
				phase = "away"
				phase_t = 0.0
				next_look = rng.randf_range(1.0, 2.6)
	if held and phase != "look":
		progress += d * 0.3
	if progress >= 1.0:
		finish(grade(true, 1.0 - t / LIMIT), "Smooth. He never felt a thing.")
	elif t >= LIMIT:
		finish(grade(false, 0.0, progress), "He walks off with his wallet.")


func paint(r: Rect2) -> void:
	var c := r.position + Vector2(r.size.x / 2.0, 330)
	draw_rect(Rect2(c + Vector2(-50, -60), Vector2(100, 150)), Color("4a4a58"))
	draw_circle(c + Vector2(0, -100), 40, Color("e0b090"))
	var eye := Retro.HOT if phase == "look" else (Retro.EDGE if phase == "warn" and fmod(t, 0.2) < 0.1 else Color("2a2420"))
	draw_circle(c + Vector2(-14, -104), 8, eye)
	draw_circle(c + Vector2(14, -104), 8, eye)
	draw_rect(Rect2(c + Vector2(20, 10), Vector2(24, 30)), Color("2a2a2e"))
	var hand := c + Vector2(80 - (60 if held else 0) - 20, 60)
	draw_circle(hand, 16, Color("f0c8a8"))
	var bar := Rect2(r.position + Vector2(80, 470), Vector2(r.size.x - 160, 22))
	draw_rect(bar, Color("2a2420"))
	draw_rect(Rect2(bar.position, Vector2(bar.size.x * progress, bar.size.y)), Retro.GREEN)
	mid("Time: %d" % ceili(LIMIT - t), r.position.y + 90, 20, Retro.DIM)
