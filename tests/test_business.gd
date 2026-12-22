extends Node
## Part 2 business test: run as a Driver autoload in a copy of the repo (like test_opening.gd).
var ok := true

func check(c: bool, what: String) -> void:
	if not c:
		ok = false
		print("FAIL: ", what)

func _ready() -> void:
	await get_tree().process_frame
	var rng := RandomNumberGenerator.new()
	rng.seed = 7
	Game.new_game("romano", "")
	Game.money = 3000
	Game._start_outfit(false)
	var b: Dictionary = Game.facts.biz
	check(Business.storage(b).id == "trailer", "leave starts in the trailer")
	print(Business.buy(b, Game, "cigarettes", "cheap", rng))
	print(Business.buy(b, Game, "booze", "solid", rng))
	check(Business.stock(b) == 10, "bought 10")
	check(Business.buy(b, Game, "fakes", "cheap", rng).begins_with("No room"), "trailer is full")
	var p1 := Business.price(b, "D", "booze")
	print(Business.sell(b, Game, "D", "booze", 3))
	check(Business.price(b, "D", "booze") < p1, "dumping lowers your price")
	b.lots.append({"good": "cigarettes", "qty": 5, "quality": 1, "bad": true, "sup": "cheap"})
	b.lots = b.lots.filter(func(l): return not (l.good == "cigarettes" and not l.bad)) # only the bad lot left
	var rep := float(b.rep.H)
	var m := Business.sell(b, Game, "H", "cigarettes", 3)
	print(m)
	check(float(b.rep.H) < rep and "BAD BATCH" in m, "bad batch hurts reputation")
	Game.money = 50
	for i in 14: # two weeks: at least one weekly bill lands while the purse is empty
		Game.money = 50 # random nightly income (events, sales) must not rescue the bills
		var news := Game.sleep()
		if i == 13:
			print(news)
	check(int(b.debt) > 0 and Game.money >= 0, "short on bills -> loan shark")
	check(str(b.news) != "", "headline with a cause")
	Game.money = 10000
	print(Business.upgrade(b, Game))
	check(Business.storage(b).id == "lockup", "upgrade to lockup")
	check(Game.save_game() and Game.load_game() and Game.facts.has("biz") and Business.stock(Game.facts.biz) == Business.stock(b), "save/load business")
	Game.new_game("kim", "")
	Game._start_outfit(true)
	check(Business.storage(Game.facts.biz).id == "warehouse", "stay starts in the warehouse")
	check(Clock.night(13.0) == 0.0 and Clock.night(23.0) == 1.0 and Clock.night(18.5) > 0.0, "clock night curve")
	Game.facts.hour = 21.0
	Game.wait_until(5.5)
	for i in 400:
		await get_tree().process_frame
		if not Game.facts.has("wait_to"):
			break
	check(absf(Game.hour() - 5.5) < 0.01, "wait for dawn runs the clock (%.2f)" % Game.hour())
	var panel := BusinessPanel.new()
	add_child(panel)
	Game.facts.biz.erase("guide")
	panel.open()
	check(panel.tab == "buy" and panel.msg != "", "guided first day starts on Buy with the hideout intro")
	for t in ["sell", "buy", "home"]:
		panel.tab = t
		panel._build()
		await get_tree().process_frame
	check(panel.visible and panel.get_child_count() > 0, "business panel builds every tab")
	Game.sync_territory()
	check(Game.facts.has("territory") and Game.facts.territory.size() == City.DISTRICTS.size(), "territory feed")
	Game.facts.biz.problem = Game.content.part2_events.events[0].id
	check(not Business.problem(Game.facts.biz, Game).is_empty(), "problem on the desk")
	Game.money = 10000
	print(Business.solve(Game.facts.biz, Game, 0))
	check(not Game.facts.biz.has("problem"), "problem solved")
	Game.pending_texts.clear()
	Game.trigger_text("payday")
	check(Game.pending_texts.size() <= 1, "payday text")
	Game.facts.press = []
	Game.press("casino")
	check(Game.facts.press.size() == 1, "press headline queued")
	print("BUSINESS TEST ", "PASS" if ok else "FAIL")
	get_tree().quit()
