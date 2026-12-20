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
	check(Business.stock_of(b, "weed") == before + int(Production.PRODUCTS.weed.yield), "harvest adds stock")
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
	# GTA loop: supplies burn, resupply, equipment, contracts, security
	Production.lines(b)[0].supplies = 0.1
	Production.lines(b)[0].progress = 0.5
	print(Production.resupply(b, Game, 0, "buy", "", rng))
	check(float(Production.lines(b)[0].supplies) == 1.0, "bought supplies")
	Production.lines(b)[0].supplies = 0.0
	check("OUT OF SUPPLIES" in Production.tick(b, Game), "no supplies stalls")
	Game.money = 20000
	print(Production.equip(b, Game, 0))
	check(int(Production.lines(b)[0].equip) == 1, "equipment bought")
	print(Business.security_upgrade(b, Game))
	check(int(b.security) == 1, "security bought")
	b.lots.append({"good": "weed", "qty": 12, "quality": 4, "bad": false, "sup": "own"})
	b.contract = {"good": "weed", "qty": 10, "mult": 1.5, "days": 3, "buyer": "test buyer"}
	check(Contracts.risk(Game, "meet", "") == "Low", "meet is low risk")
	var m0: int = Game.money
	print(Contracts.fulfil(b, Game, "meet", "", rng))
	check(Game.money > m0 and not b.has("contract"), "contract paid")
	# sites, staff, lay low, guards
	b.heat = 40.0
	print(Sites.buy(b, Game, "cellar"))
	check(Business.capacity(b) == int(Business.storage(b).cap) + 20, "site adds room")
	print(Production.add_station(b, Game, 0))
	check(int(Production.lines(b)[0].staff) == 1, "work station")
	print(Sites.laylow(b, Game, "bribe", "", rng))
	check(float(b.heat) == 25.0, "bribe lowers heat")
	print(Sites.hire_guards(b, Game))
	check(b.raid_guard, "guards posted")
	print(Production.setup(b, Game, "weed", "cellar"))
	check(Production.at_site(b, "cellar").size() == 1, "line at cellar")
	check(ProductionFloor.from_biz(b, "cellar").product == "weed", "cellar floor state")
	check(Production.at_site(b, "").size() == 1 and ProductionFloor.from_biz(b, "").workers.size() >= 0, "main unaffected")
	for r in ["site_cellar", "site_garage", "site_farm", "site_penthouse"]:
		check(Interiors.ROOMS.has(r) and Interiors.ROOMS[r].has("production"), r)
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
