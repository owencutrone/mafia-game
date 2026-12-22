class_name CeeloGame
extends MiniGame
## Cee-lo in the back room. SPACE shakes the dice. 4-5-6 wins, 1-2-3 loses, triples beat a point, a pair makes the odd die your point.

var mine: Array = []
var house: Array = []
var my_rank := -1
var house_rank := -1
var tries := 0
var rng := RandomNumberGenerator.new()
var shown := ""


func setup() -> void:
	title = "Cee-lo"
	hint = "SPACE shakes the dice. No pair or run? Shake again (three tries)."
	rng.randomize()


## Strength of a roll, or -1 if it has to be rolled again.
static func rank(d: Array) -> int:
	var s := d.duplicate()
	s.sort()
	if s == [4, 5, 6]:
		return 100
	if s == [1, 2, 3]:
		return 0
	if s[0] == s[2]:
		return 80 + int(s[0])
	if s[0] == s[1]:
		return 10 + int(s[2])
	if s[1] == s[2]:
		return 10 + int(s[0])
	return -1


func _shake() -> Array:
	return [rng.randi_range(1, 6), rng.randi_range(1, 6), rng.randi_range(1, 6)]


func key(k: int) -> void:
	if not k in ACT:
		return
	if my_rank < 0:
		mine = _shake()
		tries += 1
		my_rank = rank(mine)
		shown = "No point. Shake again." if my_rank < 0 and tries < 3 else ""
		if my_rank < 0 and tries >= 3:
			my_rank = 10 # three misses: a bust
		if my_rank >= 0:
			var n := 0
			while house_rank < 0 and n < 6:
				house = _shake()
				house_rank = rank(house)
				n += 1
			if house_rank < 0:
				house_rank = 10
			if my_rank > house_rank:
				finish(1.0, "You win the pot.")
			elif my_rank == house_rank:
				finish(0.5, "Push. Nobody pays.")
			else:
				finish(0.0, "House takes it. \"Next time, kid.\"")


func _die(c: Vector2, v: int) -> void:
	draw_rect(Rect2(c, Vector2(80, 80)), Color("f4ead5"))
	var pips := {1: [4], 2: [0, 8], 3: [0, 4, 8], 4: [0, 2, 6, 8], 5: [0, 2, 4, 6, 8], 6: [0, 2, 3, 5, 6, 8]}
	for p in pips[v]:
		draw_circle(c + Vector2(18 + (p % 3) * 22, 18 + (p / 3) * 22), 6, Color("111"))


func paint(r: Rect2) -> void:
	txt("YOU", r.position + Vector2(120, 130), 24, Retro.EDGE)
	txt("HOUSE", r.position + Vector2(540, 130), 24, Retro.EDGE)
	for i in mine.size():
		var v := int(mine[i]) if state != "play" or fmod(t, 0.1) > 0.0 else 1
		_die(r.position + Vector2(100 + i * 100, 160), v)
	for i in house.size():
		_die(r.position + Vector2(520 + i * 100, 160), int(house[i]))
	txt(shown, r.position + Vector2(100, 300), 22, Retro.HOT)
