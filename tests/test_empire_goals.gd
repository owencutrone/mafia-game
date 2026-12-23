extends Node
## Business Empire goals ladder (scripts/world/empire_goals.gd): order, sticky progress, HUD job card text, vanishing tips,
## and the panel builds with the goal card. Driver autoload.
var ok := true

func check(c: bool, what: String) -> void:
	if not c:
		ok = false
		print("FAIL: ", what)

func _ready() -> void:
	await get_tree().process_frame
	Perro.start_empire()
	var b: Dictionary = Game.facts.biz
	check(EmpireGoals.active(b), "active in the empire start")
	EmpireGoals.sync(b, Game)
	check(EmpireGoals.index(b) == 0 and str(Game.job.title).begins_with("Goal 1 of"), "first goal is buy stock: %s" % Game.job.title)
	check(EmpireGoals.tip(b, Game, "buy") != "", "buy tip shows at the start")
	var rng := RandomNumberGenerator.new()
	rng.seed = 3
	Business.buy(b, Game, "cigarettes", "cheap", rng)
	EmpireGoals.sync(b, Game)
	check(EmpireGoals.index(b) == 1, "buying moves to selling")
	Business.sell(b, Game, "D", "cigarettes", 3)
	Game.sleep()
	EmpireGoals.sync(b, Game)
	check(EmpireGoals.index(b) == 3, "sell + day done, now the $1,000 goal: %d" % EmpireGoals.index(b))
	check(EmpireGoals.take_cheers(b).size() == 3 and EmpireGoals.take_cheers(b).is_empty(), "three cheers once")
	Game.money = 1200
	EmpireGoals.sync(b, Game)
	check(EmpireGoals.index(b) == 4, "$1,000 done")
	Game.money = 10
	EmpireGoals.sync(b, Game)
	check(EmpireGoals.index(b) == 4, "goals stay done when cash drops")
	Game.money = 100000000
	b.storage = 2
	Warehouses.buy_depot(b, Game)
	Warehouses.hire(b, Game, 0, "hand", 10)
	EmpireGoals.sync(b, Game)
	check(EmpireGoals.GOALS[EmpireGoals.index(b)][0] == "baron" or EmpireGoals.index(b) > 9, "jumped ahead to the depot goals")
	b.sold_total = 20
	check(EmpireGoals.tip(b, Game, "buy") == "", "buy tip vanishes once learned")
	var panel := BusinessPanel.new()
	add_child(panel)
	for t in ["sell", "buy", "hire", "home", "depots", "empire"]:
		panel.tab = t
		panel.open()
	check(is_instance_valid(panel), "panel builds on every tab")
	print("PASS" if ok else "FAILED")
	get_tree().quit(0 if ok else 1)
