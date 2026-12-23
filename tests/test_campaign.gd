extends Node
## Campaign test (ranks, objectives, weekly goals): run as a Driver autoload in a copy of the repo.
var ok := true
var msg := ""

func _btn(c: Control, text: String, _f: Callable, _w := 0, _tip := "") -> void:
	c.add_child(Retro.button(text, 100))

func check(c: bool, what: String) -> void:
	if not c:
		ok = false
		print("FAIL: ", what)

func _ready() -> void:
	await get_tree().process_frame
	var rng := RandomNumberGenerator.new()
	rng.seed = 9
	Game.new_game("romano", "")
	Game.money = 35000
	Game._start_outfit(false)
	var b: Dictionary = Game.facts.biz
	Game.crew = Crew.new()
	Game.crew.hire_known("tony"); Game.crew.hire_known("paulie")
	check(Campaign.rank_name(b) == "Associate", "starts as Associate")
	Game.pending_texts.clear()
	Campaign.week(b, Game, rng)
	check(Campaign.rank_name(b) == "Soldier", "2 crew + $30k promotes to Soldier")
	check(not Campaign.state(b).goal_offer.is_empty(), "a weekly goal is offered")
	check(Game.pending_texts.size() >= 1, "goal arrives as a text")
	# accept and win a cash goal
	Campaign.state(b).goal_offer = {"idx": 0}
	Campaign.replied(b, Game, "goal_yes")
	check(Campaign.state(b).goal_offer.is_empty() and not Campaign.state(b).goal.is_empty(), "accepting sets the goal")
	var before: int = Game.money
	Game.money += 16000
	var lines := Campaign.week(b, Game, rng)
	check(Game.money >= before + 1600 + 400, "goal bonus paid")
	check(int(Campaign.state(b).goals_done) == 1, "goal counted")
	# a missed goal has no penalty
	Campaign.state(b).goal_offer = {"idx": 0}
	Campaign.replied(b, Game, "goal_yes")
	var cash: int = Game.money
	Campaign.week(b, Game, rng)
	check(Game.money == cash and int(Campaign.state(b).goals_missed) == 1, "missed goal costs nothing")
	# passing clears the offer
	Campaign.replied(b, Game, "goal_no")
	check(Campaign.state(b).goal_offer.is_empty(), "pass clears offer")
	# turf + property -> corner, four walls, capo
	Turf.buy_in(b, Game, "S")
	Game.money += 500000
	Property.buy(Game, "bakery")
	Game.crew.hire_known("vince")
	Campaign.state(b).cool_weeks = 3  # three earning quiet weeks already behind (idle weeks do not count)
	lines = Campaign.week(b, Game, rng)
	print(lines)
	check("corner" in Campaign.state(b).done, "First Corner done")
	check(Campaign.rank_name(b) == "Capo", "Capo after turf, prop, crew 3")
	# challenges are optional and separate
	check("ghost" in Campaign.state(b).done, "4 cool weeks completes Ghost Month")
	# dashboard builds without errors
	var col := VBoxContainer.new()
	Campaign.state(b).goal_offer = {"idx": 0}   # shows Accept/Pass buttons
	EmpirePanel.build(self, col, b)
	check(col.get_child_count() > 10, "empire tab builds")
	# every ending path referenced by an objective exists
	for o in Campaign.OBJECTIVES:
		if o.has("path"):
			check(Endgame.PATHS.has(o.path), "objective path " + o.id)
	print("CAMPAIGN TEST ", "PASS" if ok else "FAIL")
	get_tree().quit()
