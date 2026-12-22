extends Node
## Rival war test (Driver autoload in a project copy): rackets, offers, retaliation, visible effects.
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
	Game.money = 90000
	Game._start_outfit(false)
	var b: Dictionary = Game.facts.biz
	Game.crew = Crew.new()
	Game.crew.hire_known("tony"); Game.crew.hire_known("paulie"); Game.crew.hire_known("vince")
	check(RivalWar.content().has("hernandez") and RivalWar.say("tal" if false else "pastel", "tribute") != "", "boss lines load")

	# wronging a gang builds a grudge
	Turf.hit(b, Game, "kim", "street", "tony", rng)
	check(RivalWar.grudge(b, "kim") > 0, "grudge after a hit")

	# an offer with several options, each risk-labelled with words only
	Game.day = 30
	var o: Dictionary = RivalWar._push_offer(b, Game, "hernandez", "tribute", 400)
	var opts: Array = RivalWar.options(b, Game, o, "tony")
	check(opts.size() >= 3, "several options")
	for op in opts:
		check(op.risk in ["Low", "Medium", "High", "Very high"] and not ("%" in op.risk), "risk is a word: " + op.risk)
	check(RivalWar.risk(0.9) != "", "risk capped")
	print(RivalWar.respond(b, Game, int(o.id), "pay", "tony", rng))
	check(Turf.has_deal(b, Game, "hernandez", "truce"), "paying buys peace")
	check(RivalWar.war(b).offers.is_empty(), "offer cleared")

	# fire: force arson through retaliation
	for k in 40:
		var n: Variant = RivalWar._retaliate(b, Game, "pastel", 0.9, rng)
		if RivalWar.burned(b):
			break
	check(RivalWar.burned(b), "hideout burned")
	check(b.floor_events.any(func(e: Dictionary) -> bool: return e.type == "arson"), "arson on the floor")
	check(Production.tick(b, Game).contains("burned"), "production halted")
	check(RivalWar.map_vans(b, Game).size() > 0, "rival van on the map")
	print(RivalWar.repair(b, Game))
	check(not RivalWar.burned(b), "repaired")

	# weeks pass: offers appear, rackets heal, nothing breaks
	Turf._change(b, "kim", -60)
	var seen := 0
	for w in 20:
		Game.day += 7
		var s: Array = RivalWar.week(b, Game, rng)
		seen += s.size()
		for oo in RivalWar.war(b).offers.duplicate():
			var os: Array = RivalWar.options(b, Game, oo, "tony")
			RivalWar.respond(b, Game, int(oo.id), os[0].id, "tony", rng)
		Game.crew.members.tony.alive = true
		Game.crew.members.tony.hurt_until_day = -1
	check(seen > 0, "rivals did things (%d lines)" % seen)
	# sabotage lowers a racket
	var before: int = RivalWar.racket_health(b, "kim")
	RivalWar.sabotage(b, Game, "kim", "bribe", "", rng)
	check(RivalWar.racket_health(b, "kim") < before, "bribe hurts racket")
	check(Crew.MAX_DEATH <= 0.4, "death cap")
	check(JSON.parse_string(JSON.stringify(b)) is Dictionary, "saves")
	var panel := BusinessPanel.new()
	add_child(panel)
	panel.tab = "turf"; panel.visible = true; panel._build()
	await get_tree().process_frame
	check(panel.get_child_count() > 0, "panel builds")
	print("PASS: rival war" if ok else "FAILED")
	get_tree().quit(0 if ok else 1)
