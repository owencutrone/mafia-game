class_name BribeGame
extends MiniGame
## Fold the envelope: the sergeant is worth about $200. Hold SPACE to stuff bills in, let go when it feels right.
## Too thin is an insult, too fat marks you as soft.

var amount := 0.0
var want := 200.0
var rng := RandomNumberGenerator.new()


func setup() -> void:
	title = "The envelope"
	hint = "HOLD SPACE to add bills, release to hand it over. Aim for what the sergeant expects."
	rng.randomize()


func begin() -> void:
	want = float(rng.randi_range(8, 30) * 10)


func step(d: float) -> void:
	if held:
		amount += 90.0 * d
	elif amount > 0.0:
		var off := absf(amount - want) / want
		if off < 0.18:
			finish(grade(true, 1.0 - off / 0.18), "\"Pleasure doing business.\"")
		elif amount < want:
			finish(grade(false, 0.0, amount / want), "\"Is this a joke?\" He pushes it back.")
		else:
			finish(0.35, "He pockets it, grinning. You overpaid and he knows it.")


func paint(r: Rect2) -> void:
	txt("He's expecting around $%s" % Retro.fmt(int(want)), r.position + Vector2(60, 110), 24, Retro.DIM)
	var e := Rect2(r.position + Vector2(r.size.x / 2.0 - 120, 200), Vector2(240, 120 + minf(amount, 600.0) * 0.1))
	draw_rect(e, Color("d8c8a0"))
	txt("$%s" % Retro.fmt(int(amount)), r.position + Vector2(r.size.x / 2.0 - 40, 380 + minf(amount, 600.0) * 0.1), 36)
