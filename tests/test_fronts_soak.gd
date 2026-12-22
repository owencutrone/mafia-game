extends Node
## Soak: a random player runs the whole business side for 90 days with save/load every week.
var ok := true

func check(c: bool, what: String) -> void:
	if not c:
		ok = false
		print("FAIL: ", what)

func _ready() -> void:
	await get_tree().process_frame
	var rng := RandomNumberGenerator.new()
	rng.seed = 11
	Game.new_game("romano", "")
	Game.money = 30000000
	Game._start_outfit(true)
	Game.crew = Crew.new()
	Game.crew.hire_known("tony"); Game.crew.hire_known("vince")
	for day in 90:
		var b: Dictionary = Game.facts.biz
		var s: Dictionary = Fronts.st(b)
		var ids: Array = Fronts.FRONTS.keys()
		var pick: String = ids[rng.randi() % ids.size()]
		match rng.randi() % 14:
			0: Fronts.buy(b, Game, pick, rng)
			1: Fronts.upgrade(b, Game, pick)
			2: Fronts.hire_guard(b, Game, pick)
			3: Fronts.buy_prop(b, Game, 0)
			4: Fronts.sell_prop(b, Game, 0)
			5: Legal.bribe(b, Game, Legal.OFFICIALS.keys()[rng.randi() % Legal.OFFICIALS.size()])
			6: Finance.deposit(b, Game, 100000)
			7: Finance.withdraw(b, Game, 50000)
			8: Tower.buy_lot(b, Game)
			9: Tower.start_permit(b, Game)
			10: Tower.start_frame(b, Game, rng)
			11: Tower.add_floor(b, Game, Tower.FLOORS.keys()[rng.randi() % Tower.FLOORS.size()], rng)
			12: Politics.setup_pac(b, Game)
			13:
				var acts: Array = Politics.actions(Game)
				if acts.size() > 0: Politics.act(b, Game, acts[rng.randi() % acts.size()][0], rng)
		if Politics.pol(b).get("active", false) == false and rng.randi() % 20 == 0 and Politics.offered(b, Game):
			Politics.start(b, Game, rng.randi() % 2, rng)
		if FxEvents.pending(b).get("id", "") != "":
			FxEvents.decide(b, Game, rng.randi() % FxEvents.by_id(FxEvents.pending(b).id).opts.size(), rng)
		Game.sleep()
		if day % 7 == 6:
			var before: int = Game.money
			check(Game.save_game(), "save")
			check(Game.load_game(), "load")
			check(Game.money == before, "money survives save at day %d" % day)
			var b2: Dictionary = Game.facts.biz
			check(typeof(Fronts.st(b2).dirty) in [TYPE_INT, TYPE_FLOAT], "dirty type")
			check(Fronts.owned(b2).size() <= 5, "front cap")
			check(Game.money > -1000000, "money sane %d" % Game.money)
	print("end: money ", Game.money, " fronts ", Fronts.owned(Game.facts.biz).size(), " tower ", Tower.stage_name(Game.facts.biz), " pol ", Politics.pol(Game.facts.biz).get("active"))
	print("PASS soak" if ok else "FAIL soak")
	get_tree().quit()
