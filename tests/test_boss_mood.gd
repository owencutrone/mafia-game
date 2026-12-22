extends Node
var ok := true
func check(c: bool, what: String) -> void:
	if not c:
		ok = false
		print("FAIL: ", what)
func _ready() -> void:
	await get_tree().process_frame
	var rng := RandomNumberGenerator.new()
	rng.seed = 9
	Game.new_game("romano", "")
	Game.money = 500
	Game._start_outfit(false)
	var b: Dictionary = Game.facts.biz
	check(BossMood.season_name(0) == "Spring" and BossMood.season_name(28) == "Summer", "seasons turn every 28 days")
	check(BossMood.demand(28 * 3, "fakes") > BossMood.demand(0, "fakes"), "winter fakes demand higher")
	print(BossMood.forecast(10))
	for i in 12:
		var lines := BossMood.week(b, Game, rng)
		if i < 2:
			print(lines)
	for g in RivalAI.gangs(Game):
		check(BossMood.state(b).has(g), "intent set for " + g)
		check(BossMood.mood_line(b, Game, g) != "", "mood line")
	for i in 30:
		Game.sleep()
	print("ok" if ok else "FAILED")
	get_tree().quit(0 if ok else 1)
