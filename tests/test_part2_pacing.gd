extends Node
## Pacing probe: plays 60 Part 2 days from two starts with a greedy buyer, prints money by week,
## counts "dead" days (no money change and no news) and fails if income is wildly off money-scale.md.
var ok := true
func check(c: bool, what: String) -> void:
	if not c:
		ok = false
		print("FAIL: ", what)

func _run(start_cash: int, label: String) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 33
	Game.new_game("romano", "")
	Game.money = start_cash
	Game._start_outfit(false)
	Game.crew = Crew.new()
	Game.crew.hire_known("tony"); Game.crew.hire_known("vince")
	var b: Dictionary = Game.facts.biz
	var dead := 0
	var line := []
	var prev_day_end := Game.money
	for day in 60:
		b = Game.facts.biz
		while Business.stock(b) < 10 and Game.money > 600 and Business.stock(b) + Business.BUY_LOT <= Business.capacity(b):
			Business.buy(b, Game, "cigarettes", "solid", rng)
		var sm := Business.sell(b, Game, "D", "cigarettes", 20)
		if sm == "":
			print("empty sell message")
		if day % 7 == 3 and Game.money > 60000:
			for id in Fronts.FRONTS:
				if Fronts.owned(b).size() < 2 and not (id in Fronts.owned(b)) and Fronts.front_price(b, id) < Game.money * 0.5:
					print(label, " buys front ", id, " ", Fronts.buy(b, Game, id, rng))
					break
		var before := Game.money
		Game.sleep()
		if Game.money <= prev_day_end:
			dead += 1 # a day with no net gain over the previous morning
		prev_day_end = Game.money
		if day % 7 == 6:
			line.append(Game.money)
	var sums := {}
	for e in Game.ledger:
		var k: String = str(e.label).substr(0, 28)
		if k.begins_with("Sold"):
			k = "Sold (all)"
		sums[k] = int(sums.get(k, 0)) + int(e.amount)
	var keys := sums.keys()
	keys.sort_custom(func(a, c): return abs(sums[a]) > abs(sums[c]))
	for k in keys.slice(0, 8):
		print(label, " ledger ", k, ": ", sums[k])
	print(label, " weekly money: ", line, " dead days: ", dead, " fronts: ", Fronts.owned(Game.facts.biz))
	check(Game.money < 600000, label + ": 60 days stays under $600k (got %d)" % Game.money)
	check(dead < 30, label + ": fewer than 30 no-gain days (%d)" % dead)

func _ready() -> void:
	await get_tree().process_frame
	_run(3000, "small")
	_run(60000, "rich")
	print("ok" if ok else "FAILED")
	get_tree().quit(0 if ok else 1)
