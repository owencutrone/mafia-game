class_name LockpickGame
extends MiniGame
## Set three pins: stop the sliding pick inside the bright notch. Four picks; a miss snaps one.

const PINS := 3
var pin := 0
var picks := 4
var zone := 0.5
var width := 0.16
var pos := 0.0
var flash := 0.0
var rng := RandomNumberGenerator.new()


func setup() -> void:
	title = "Lockpick"
	hint = "Tap SPACE when the pick sits in the bright notch. Three pins, four picks."
	rng.randomize()


func begin() -> void:
	_roll()


func _roll() -> void:
	width = 0.17 - 0.03 * pin
	zone = rng.randf_range(0.15, 0.85)


func step(d: float) -> void:
	flash = maxf(0.0, flash - d)
	pos = 0.5 + 0.5 * sin(t * (2.0 + pin * 0.7))


func key(k: int) -> void:
	if not k in ACT:
		return
	if absf(pos - zone) <= width / 2.0:
		pin += 1
		flash = 0.0
		if pin >= PINS:
			finish(grade(true, picks / 4.0), "Click. The door swings open.")
			return
		_roll()
	else:
		picks -= 1
		flash = 0.35
		if picks <= 0:
			finish(grade(false, 0.0, pin / float(PINS)), "The last pick snaps. Time to leave.")
		else:
			_roll()


func paint(r: Rect2) -> void:
	var bar := Rect2(r.position + Vector2(80, 230), Vector2(r.size.x - 160, 46))
	draw_rect(bar, Color("2a2420"))
	draw_rect(Rect2(bar.position + Vector2((zone - width / 2.0) * bar.size.x, 0), Vector2(width * bar.size.x, bar.size.y)), Color(Retro.EDGE, 0.85))
	draw_rect(Rect2(bar.position + Vector2(pos * bar.size.x - 4, -14), Vector2(8, bar.size.y + 28)), Retro.HOT if flash > 0.0 else Retro.CREAM)
	for i in PINS:
		var c := r.position + Vector2(r.size.x / 2.0 - 120 + i * 120, 120)
		draw_rect(Rect2(c + Vector2(-16, -30 if i < pin else 0), Vector2(32, 60)), Retro.GREEN if i < pin else Color("6a5a4a"))
	txt("Picks: " + "|".repeat(maxi(picks, 0)), r.position + Vector2(80, 340), 22)
