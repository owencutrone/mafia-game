class_name ReloadGame
extends MiniGame
## Reload drill: tap the keys as they appear, in order, before the timer drains. Four reloads.

const KEYS := [KEY_A, KEY_S, KEY_D, KEY_W]
const NAMES := ["A", "S", "D", "W"]
var seq: Array = []
var pos := 0
var round_n := 0
var left := 3.0
var done_t := 0.0
var rng := RandomNumberGenerator.new()


func setup() -> void:
	title = "Reload drill"
	hint = "Tap the keys shown, in order, fast. Four reloads, three seconds each."
	rng.randomize()


func begin() -> void:
	_new()


func _new() -> void:
	seq = []
	for i in 3:
		seq.append(rng.randi_range(0, 3))
	pos = 0
	left = 3.0


func step(d: float) -> void:
	left -= d
	if left <= 0.0:
		finish(grade(false, 0.0, round_n / 4.0), "Click. Click. You're dead.")


func key(k: int) -> void:
	var i := KEYS.find(k)
	if i < 0:
		return
	if i == seq[pos]:
		pos += 1
		if pos >= seq.size():
			done_t += left
			round_n += 1
			if round_n >= 4:
				finish(grade(true, done_t / 12.0), "Smooth as silk.")
			else:
				_new()
	else:
		left -= 0.6


func paint(r: Rect2) -> void:
	for i in seq.size():
		txt(NAMES[seq[i]], r.position + Vector2(260 + i * 120, 280), 80, Retro.GREEN if i < pos else Retro.CREAM)
	draw_rect(Rect2(r.position + Vector2(100, 360), Vector2((r.size.x - 200) * clampf(left / 3.0, 0.0, 1.0), 20)), Retro.HOT)
	txt("Reload %d / 4" % (round_n + 1), r.position + Vector2(100, 110), 24)
