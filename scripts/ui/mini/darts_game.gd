class_name DartsGame
extends MiniGame
## Three darts. The crosshair wobbles; SPACE throws where it is. It wobbles harder after every throw.

var darts: Array = [] # {pos, pts}
var total := 0
var wob := 1.0
var cross := Vector2.ZERO
const BOARD := 150.0


func setup() -> void:
	title = "Darts"
	hint = "SPACE to throw. Bull = 50, inner ring 25. Three darts."


func _center(r: Rect2) -> Vector2:
	return r.position + Vector2(r.size.x / 2.0, 300)


func step(_d: float) -> void:
	var a := BOARD * 0.55 * wob
	cross = Vector2(sin(t * 2.1) * a + sin(t * 5.3) * a * 0.3, cos(t * 1.7) * a + cos(t * 4.1) * a * 0.3)


func key(k: int) -> void:
	if not k in ACT:
		return
	var d := cross.length()
	var pts := 50 if d < 9.0 else (25 if d < 22.0 else (15 if d < 70.0 else (10 if d < 100.0 else (5 if d < BOARD else 0))))
	darts.append({"pos": cross, "pts": pts})
	total += pts
	wob += 0.25
	if darts.size() >= 3:
		var s := clampf(total / 90.0, 0.0, 1.0)
		finish(s, "%d points. %s" % [total, "The bar goes quiet. Nice." if s >= 0.5 else "Pay the man."])


func paint(r: Rect2) -> void:
	var c := _center(r)
	for i in 5:
		var rad: float = [BOARD, 100.0, 70.0, 22.0, 9.0][i]
		draw_circle(c, rad, [Color("1c1c1c"), Color("b33a30"), Color("e6dcc0"), Color("2f7a4a"), Color("b33a30")][i])
	for dt in darts:
		draw_circle(c + dt.pos, 5, Retro.EDGE)
	if state == "play":
		draw_arc(c + cross, 14, 0, TAU, 20, Retro.CREAM, 2.0)
		draw_line(c + cross - Vector2(20, 0), c + cross + Vector2(20, 0), Retro.CREAM, 1.5)
		draw_line(c + cross - Vector2(0, 20), c + cross + Vector2(0, 20), Retro.CREAM, 1.5)
	txt("Score %d   Darts left %d" % [total, 3 - darts.size()], r.position + Vector2(22, 90), 22)
