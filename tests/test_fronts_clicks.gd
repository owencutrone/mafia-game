extends Node
## Presses real panel buttons at random on every Fronts & Law sub-tab, with the tower built and a campaign through both a win and a loss.
var ok := true

func check(c: bool, what: String) -> void:
	if not c:
		ok = false
		print("FAIL: ", what)

func _buttons(n: Node, out: Array) -> void:
	if n is Button and not (n as Button).disabled and (n as Button).visible:
		out.append(n)
	for c in n.get_children():
		_buttons(c, out)

func _ready() -> void:
	await get_tree().process_frame
	var rng := RandomNumberGenerator.new()
	rng.seed = 5
	Game.new_game("romano", "")
	Game.money = 60000000
	Game._start_outfit(true)
	Game.crew = Crew.new()
	Game.crew.hire_known("tony"); Game.crew.hire_known("vince")
	var b: Dictionary = Game.facts.biz
	for id in ["laundromat", "pizzeria", "nightclub"]:
		Fronts.buy(b, Game, id, rng)
	for i in 3:
		Fronts._roll_listings(b, rng)
		Fronts.buy_prop(b, Game, 0)
	Tower.buy_lot(b, Game); Tower.start_permit(b, Game)
	for i in 15: Game.day += 1; Tower.end_day(b, Game, rng)
	Tower.start_frame(b, Game, rng)
	for i in 29: Game.day += 1; Tower.end_day(b, Game, rng)
	for k in Tower.FLOORS.keys():
		Tower.add_floor(b, Game, k, rng)
		for i in 12: Game.day += 1; Tower.end_day(b, Game, rng)
	Tower.open_doors(b, Game)
	var panel := BusinessPanel.new()
	add_child(panel)
	panel.open()
	panel.tab = "fronts"
	Politics.setup_pac(b, Game)
	var presses := 0
	for round in 2: # round 0: candidate wins, round 1: loses
		print(Politics.start(b, Game, 0, rng))
		for step in 120:
			var subs: Array = ["fronts", "wash", "law", "prop", "money", "trade", "tower", "politics", "rival"]
			if step % 3 == 0:
				panel.fsub = subs[rng.randi() % subs.size()]
			panel.tab = "fronts"
			panel._build()
			await get_tree().process_frame
			var btns: Array = []
			_buttons(panel, btns)
			if btns.is_empty():
				continue
			var btn: Button = btns[rng.randi() % btns.size()]
			btn.pressed.emit()
			presses += 1
			await get_tree().process_frame
			Game.money = maxi(Game.money, 20000000)
			if step % 4 == 3:
				Game.sleep()
		Politics.pol(b).polls = [95.0, 5.0] if round == 0 else [5.0, 95.0]
		Politics.pol(b).scandal = 0.0
		for i in 70:
			if not Politics.pol(b).active:
				break
			Game.sleep()
		check(not Politics.pol(b).active, "campaign resolved")
	check(int(Politics.pol(b).wins) + int(Politics.pol(b).losses) == 2, "both elections counted")
	print("presses ", presses, " wins ", Politics.pol(b).wins, " losses ", Politics.pol(b).losses)
	print("PASS clicks" if ok else "FAIL clicks")
	get_tree().quit()
