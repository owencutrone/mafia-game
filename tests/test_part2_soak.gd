extends Node
## 60-day soak: runs the Part 2 systems, saves/loads in the middle, builds every business tab, checks sanity.
var ok := true
func check(c: bool, what: String) -> void:
	if not c:
		ok = false
		print("FAIL: ", what)
func _ready() -> void:
	await get_tree().process_frame
	var rng := RandomNumberGenerator.new()
	rng.seed = 21
	Game.new_game("romano", "")
	Game.money = 3000
	Game._start_outfit(false)
	Game.crew = Crew.new()
	Game.crew.hire_known("tony"); Game.crew.hire_known("vince")
	var b: Dictionary = Game.facts.biz
	House.toggle(b, "family_first"); House.toggle(b, "crew_cut")
	for d in Business.MARKETS:
		if Shakedown.blocked_by(b, Game, d) == "":
			Shakedown.press(b, Game, d + ":0", "up")
			Shakedown.press(b, Game, d + ":1", "up")
	for day in 60:
		if Business.stock(b) < 5:
			Business.buy(b, Game, "cigarettes", "solid", rng)
		Business.sell(b, Game, "D", "cigarettes", 3)
		Game.sleep()
		b = Game.facts.biz
		check(Game.money >= 0, "money never negative (day %d)" % day)
		check(float(b.heat) >= 0.0 and float(b.heat) < 1000.0, "heat sane")
		check(Game.money < 200000, "no runaway money (day %d: $%d)" % [day, Game.money])
		for k in b.rep:
			check(float(b.rep[k]) >= 0.0 and float(b.rep[k]) <= 100.0, "rep in range")
		if day == 30:
			Game.save_game()
			var m := Game.money
			check(Game.load_game(), "load works")
			b = Game.facts.biz
			check(Game.money == m, "money survives load")
			check(b.has("house") and b.has("shake") and b.has("boss"), "new state survives load")
			check(House.has_law(b, "family_first"), "laws survive load")
	var panel := BusinessPanel.new(); add_child(panel)
	panel.visible = true
	Game.day = 60
	for t in ["sell", "buy", "home", "turf", "empire", "report", "hire", "make", "van", "shake", "house", "heat"]:
		panel.tab = t
		panel._build()
		await get_tree().process_frame
		check(panel.get_child_count() > 0, "tab builds: " + t)
	print("ok $%d" % Game.money if ok else "FAILED")
	get_tree().quit(0 if ok else 1)
