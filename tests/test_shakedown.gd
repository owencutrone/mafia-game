extends Node
var ok := true
func check(c: bool, what: String) -> void:
	if not c:
		ok = false
		print("FAIL: ", what)
func _ready() -> void:
	await get_tree().process_frame
	var rng := RandomNumberGenerator.new()
	rng.seed = 3
	Game.new_game("romano", "")
	Game.money = 500
	Game._start_outfit(false)
	var b: Dictionary = Game.facts.biz
	var free := ""
	for d in Business.MARKETS:
		if Shakedown.blocked_by(b, Game, d) == "":
			free = d
	check(free != "", "a free market exists")
	if free != "":
		for i in 3:
			Shakedown.press(b, Game, free + ":0", "up")
		check(int(Shakedown.shop(b, free + ":0").p) == 3, "ladder tops at 3")
		check(Shakedown.weekly_income(b, free) >= 90, "squeeze pays")
		var m := Game.money
		var lines := Shakedown.week(b, Game, rng)
		check(Game.money != m, "week moves cash")
		print(lines)
	check(Shakedown.tag_mult("H", "guns") > 1.0 and Shakedown.tag_mult("H", "weed") == 1.0, "tags")
	Game.money = 0
	b.day = 20
	for k in Shakedown.state(b).shops:
		Shakedown.state(b).shops[k].p = 0
	Shakedown.week(b, Game, rng)
	check(int(Shakedown.state(b).tribute_missed) >= 1, "missed tribute tracked")
	for i in 10:
		Game.sleep()
	print("ok" if ok else "FAILED")
	get_tree().quit(0 if ok else 1)
