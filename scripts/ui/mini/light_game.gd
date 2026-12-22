class_name LightGame
extends MiniGame
## Lighter etiquette: the boss leans in. Strike the flint (SPACE) just as the flame shows, three times.

var n := 0
var tgt := 1.2
var flame_t := -1.0
var hits := 0.0
var rng := RandomNumberGenerator.new()
var msg := ""


func setup() -> void:
	title = "A light for the don"
	hint = "Press SPACE the moment the flame window opens (the gold bar). Too early is rude, too late is worse."
	rng.randomize()


func begin() -> void:
	tgt = rng.randf_range(1.0, 2.0)


func step(d: float) -> void:
	flame_t += d if flame_t >= 0.0 else 0.0
	if t > tgt + 0.9:
		_miss()


func _miss() -> void:
	msg = "Too slow. He lights his own."
	_next(0.0)


func _next(h: float) -> void:
	hits += h
	n += 1
	t = 0.0
	tgt = rng.randf_range(1.0, 2.0)
	if n >= 3:
		var s := hits / 3.0
		finish(grade(s >= 0.6, (s - 0.6) / 0.4, s), "He nods. \"Good manners.\"" if s >= 0.6 else "He shakes his head. Sloppy.")


func key(k: int) -> void:
	if not k in ACT:
		return
	var off := absf(t - (tgt + 0.3))
	if off < 0.3:
		msg = "Perfect."
		_next(1.0 - off)
	else:
		msg = "Too early." if t < tgt else "Fumbled."
		_next(0.0)


func paint(r: Rect2) -> void:
	var bar := Rect2(r.position + Vector2(100, 250), Vector2(r.size.x - 200, 40))
	draw_rect(bar, Color("2a2420"))
	var w := bar.size.x / 2.6
	draw_rect(Rect2(bar.position.x + (tgt) / 2.6 * bar.size.x, bar.position.y, 0.6 / 2.6 * bar.size.x, bar.size.y), Color(Retro.EDGE, 0.8))
	draw_rect(Rect2(bar.position.x + t / 2.6 * bar.size.x - 3, bar.position.y - 10, 6, 60), Retro.CREAM)
	txt("Lights: %d / 3   %s" % [n, msg], r.position + Vector2(100, 350), 22)
