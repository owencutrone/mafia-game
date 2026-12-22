extends Node
## Turf test: run as a Driver autoload in a copy of the repo (like test_business.gd).
var ok := true

func check(c: bool, what: String) -> void:
	if not c:
		ok = false
		print("FAIL: ", what)

func _ready() -> void:
	await get_tree().process_frame
	var rng := RandomNumberGenerator.new()
	rng.seed = 5
	Game.new_game("romano", "")
	Game.money = 30000
	Game._start_outfit(false)
	var b: Dictionary = Game.facts.biz
	Game.crew = Crew.new()
	Game.crew.hire_known("tony"); Game.crew.hire_known("paulie"); Game.crew.hire_known("vince")
	check(Turf.owner(b, "X") == "hernandez" and Turf.owner(b, "S") == "", "seeded from the map")

	print(Turf.buy_in(b, Game, "S"))
	check(Turf.owner(b, "S") == "you", "bought the suburbs")
	check(Turf.buy_in(b, Game, "X").begins_with("Somebody"), "can't buy owned turf")

	for i in 6:
		Game.crew.members.tony.hurt_until_day = -1
		Game.crew.members.tony.alive = true
		print(Turf.push(b, Game, "X", ["tony"], rng))
	check(Turf.owner(b, "X") == "you" or Turf.feeling(b, "hernandez") <= -40, "pushing angers hernandez")

	Game.crew.members.tony.alive = true
	Game.crew.members.tony.hurt_until_day = -1
	var cash := Game.money
	print(Turf.hit(b, Game, "kim", "street", "tony", rng))
	check(Turf.feeling(b, "kim") < 0, "a hit angers them")

	print(Turf.deal(b, Game, "santos", "partnership"))
	check(Turf.has_deal(b, Game, "santos", "partnership"), "partnership")
	print(Turf.deal(b, Game, "kim", "truce"))
	check(Turf.has_deal(b, Game, "kim", "truce"), "truce bought")
	Game.crew.members.tony.hurt_until_day = -1
	check(Turf.hit(b, Game, "kim", "street", "tony", rng).begins_with("You have a deal"), "truce blocks hits")

	# rivals strike back over a few weeks
	Game.crew = Crew.new(); Game.crew.hire("vince", 2, 3)
	var hits := 0
	for w in 12:
		Game.day += 7
		var s := Turf.week(b, Game, rng)
		if s != "": hits += 1
	check(hits > 0, "rivals attack (%d weeks with news)" % hits)

	var rep := Turf.report(b, Game)
	print("\n".join(rep))
	check(rep.size() > 4 and "Heat" in "\n".join(rep), "report")
	check(JSON.parse_string(JSON.stringify(b)) is Dictionary, "saves")
	# the panel tabs build
	var panel := BusinessPanel.new()
	add_child(panel)
	panel.tab = "turf"; panel.visible = true; panel._build()
	panel.tab = "report"; panel._build()
	await get_tree().process_frame
	check(panel.get_child_count() > 0, "panel builds")
	print("PASS: turf" if ok else "FAILED")
	get_tree().quit(0 if ok else 1)
