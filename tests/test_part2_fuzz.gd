extends Node
## Random-action fuzz of the whole Part 2 loop over 90 days, three money styles. Fails on bad invariants;
## script errors show up as SCRIPT ERROR lines in the output.
var ok := true
func check(c: bool, what: String) -> void:
	if not c:
		ok = false
		print("FAIL: ", what)

func _run(style: String, seed_: int) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_
	Game.new_game("romano", "")
	Game.money = {"greedy": 20000, "cautious": 2500, "broke": 0}[style]
	Game._start_outfit(style != "broke")
	Game.crew = Crew.new()
	Game.crew.hire_known("tony"); Game.crew.hire_known("vince")
	var goods: Array = Business.GOODS.keys()
	var peak := 0
	for day in 90:
		var b: Dictionary = Game.facts.biz
		for n in rng.randi_range(1, 6):
			var d: String = Business.MARKETS[rng.randi() % Business.MARKETS.size()]
			var g: String = goods[rng.randi() % goods.size()]
			var man: String = ["tony", "vince"][rng.randi() % 2]
			match rng.randi() % 22:
				0, 1: Business.buy(b, Game, g, ["cheap", "solid"][rng.randi() % 2], rng)
				2, 3, 4: Business.sell(b, Game, d, g, rng.randi_range(1, 8))
				5: Business.upgrade(b, Game)
				6: Business.repay(b, Game)
				7: Production.setup(b, Game, Production.PRODUCTS.keys()[rng.randi() % Production.PRODUCTS.size()])
				8, 9, 10:
					var nl: int = Production.lines(b).size()
					if nl > 0:
						var li := rng.randi() % nl
						match rng.randi() % 3:
							0: Production.assign(b, Game, li, man)
							1: Production.tend(b, Game, li)
							2: Production.harvest(b, Game, li, rng)
				11: Delivery.buy_van(b, Game)
				12: Delivery.start(b, Game, g, d, Delivery.ROUTES.keys()[rng.randi() % Delivery.ROUTES.size()], man)
				13: Turf.push(b, Game, d, [man], rng)
				14: Turf.buy_in(b, Game, d)
				15: Turf.deal(b, Game, RivalAI.gangs(Game)[rng.randi() % RivalAI.gangs(Game).size()], ["truce", "protection"][rng.randi() % 2])
				16: Shakedown.press(b, Game, d + ":" + str(rng.randi() % 3), ["up", "down", "gift"][rng.randi() % 3])
				17: House.toggle(b, House.LAWS.keys()[rng.randi() % House.LAWS.size()])
				18: House.answer(b, Game, rng.randi() % 3, rng.randi() % 3)
				19: BizOptions.stash(b, g, rng.randi_range(1, 5), BizOptions.STASHES.keys()[rng.randi() % BizOptions.STASHES.size()])
				20: BizOptions.payoff_captain(b, Game)
				21: BizOptions.dodge_benny(b)
		Game.sleep()
		b = Game.facts.biz
		peak = maxi(peak, Game.money)
		check(Game.money >= 0, "%s: money >= 0 day %d" % [style, day])
		check(Business.stock(b) >= 0, "%s: stock >= 0" % style)
		for l in b.lots:
			check(int(l.qty) > 0, "%s: no empty lots" % style)
		check(int(b.debt) >= 0, "%s: debt >= 0" % style)
		check(float(b.heat) >= 0.0, "%s: heat >= 0" % style)
		check(Business.stock(b) <= int(Business.storage(b).cap) + 120, "%s: stock within reason" % style)
		if day == 45:
			Game.save_game()
			check(Game.load_game(), "%s: reload" % style)
	print("%s: day 90 money $%d peak $%d debt $%d stock %d" % [style, Game.money, peak, int(Game.facts.biz.debt), Business.stock(Game.facts.biz)])

func _ready() -> void:
	await get_tree().process_frame
	for s in ["greedy", "cautious", "broke"]:
		for sd in [1, 2]:
			_run(s, sd)
	print("ok" if ok else "FAILED")
	get_tree().quit(0 if ok else 1)
