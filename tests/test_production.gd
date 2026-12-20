extends Node
## Production test: run as a Driver autoload in a copy of the repo (like test_opening.gd).
var ok := true

func check(c: bool, what: String) -> void:
	if not c:
		ok = false
		print("FAIL: ", what)

func _ready() -> void:
	await get_tree().process_frame
	var rng := RandomNumberGenerator.new()
	rng.seed = 3
	Game.new_game("romano", "")
	Game._start_outfit(false)
	var b: Dictionary = Game.facts.biz
	Game.money = 10000
	check(Production.setup(b, Game, "weed").begins_with("A weed grow needs"), "trailer too small")
	Business.upgrade(b, Game)
	print(Production.setup(b, Game, "weed"))
	check(Production.lines(b).size() == 1, "line set up")
	Game.money = 10000
	Hiring.hire(Game, "frankie")
	print(Production.assign(b, Game, 0, "frankie"))
	check(Production.busy(b) == ["frankie"], "worker assigned")
	Production.tend(b, Game, 0)
	for d in 6:
		print(Game.sleep().split("\n")[-1])
	check(float(Production.lines(b)[0].progress) >= 1.0, "grown in 6 days with a worker")
	var before := Business.stock_of(b, "weed")
	print(Production.harvest(b, Game, 0, rng))
	check(Business.stock_of(b, "weed") == before + 10, "harvest adds stock")
	print(Business.sell(b, Game, "D", "weed", 3))
	Game.money = 5000
	print(Delivery.buy_van(b, Game))
	b.lots.append({"good": "booze", "qty": 12, "quality": 3, "bad": false, "sup": "solid"})
	print(Delivery.start(b, Game, "booze", "D", "main", ""))
	check(b.has("van") and int(b.van.qty) == 12, "van loaded")
	var vr := RandomNumberGenerator.new()
	vr.seed = 11
	print(Delivery.resolve(b, Game, vr))
	check(not b.has("van"), "van run resolved")
	var panel := BusinessPanel.new()
	add_child(panel)
	panel.open()
	panel.tab = "make"
	panel._build()
	await get_tree().process_frame
	panel.tab = "van"
	panel._build()
	await get_tree().process_frame
	check(panel.get_child_count() > 0, "production tab builds")
	print("PRODUCTION TEST ", "PASS" if ok else "FAIL")
	get_tree().quit()
