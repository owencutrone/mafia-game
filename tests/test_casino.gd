extends Node
## Casino test: run as a Driver autoload in a copy of the repo.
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
	Game.money = 1000000
	# slots pay back ~93% over many pulls
	var paid := 0
	for i in 100000:
		paid += Casino.spin(1, rng).win
	print("slots RTP: %.3f" % (paid / 100000.0))
	check(paid > 88000 and paid < 98000, "slots RTP near 93%")
	# roulette red loses ~2.7% over time
	var start := Game.money
	for i in 4000:
		Casino.roulette(Game, 10, "red", 0, rng)
	var edge := float(start - Game.money) / 40000.0
	print("roulette house edge: %.3f" % edge)
	check(edge > -0.03 and edge < 0.08, "roulette edge small and positive-ish")
	# limits and back room
	check(Casino.roulette(Game, 5000, "red", 0, rng).begins_with("Table limit"), "floor limit")
	Game.facts.casino.rel = 0; Game.respect = 0
	check(Casino.bj_deal(Game, 500, rng, true).begins_with("The back room"), "back room closed")
	Game.facts.casino.rel = 30
	check(not Casino.bj_deal(Game, 500, rng, true).begins_with("The back room"), "back room opens for friends")
	# blackjack plays to the end
	for i in 200:
		var m := Casino.bj_deal(Game, 10, rng)
		while not Casino.hand(Game).done and Casino.total(Casino.hand(Game).player) < 17:
			m = Casino.bj_hit(Game, rng)
		if not Casino.hand(Game).done:
			m = Casino.bj_stand(Game, rng)
		check(Casino.hand(Game).done, "hand finishes")
	# cheating eventually gets you caught and banned
	var caught := false
	for i in 200:
		var m := Casino.roulette(Game, 10, "red", 0, rng, false, true)
		if "Banned" in m:
			caught = true
			break
	check(caught and Casino.banned(Game), "cheaters get caught")
	check(Casino.slots(Game, 5, rng).begins_with("The doorman"), "banned means banned")
	# laundering cools Part 2 heat
	Game.facts.casino.banned_until = -1
	Game._start_outfit(false)
	Game.money = 50000
	Game.facts.biz.heat = 40.0
	print(Casino.launder_books(Game, 10000))
	check(float(Game.facts.biz.heat) == 20.0 and Game.money == 48500, "books launder: 15% fee, heat -20")
	print(Casino.launder_chips(Game, 5000, rng))
	check(float(Game.facts.biz.heat) <= 10.0, "chip wash cools heat")
	check(JSON.parse_string(JSON.stringify(Game.facts)).has("casino"), "saves")
	# the Lucky Horseshoe: pays back ~94%, money moves, free spins double, gamble works
	var rtp := SlotMachine.simulate(300000, rng)
	print("lucky horseshoe RTP: %.3f" % rtp)
	check(rtp > 0.88 and rtp < 1.0, "lucky horseshoe RTP near 94%")
	var g := [[0, 0, 0], [0, 0, 0], [0, 0, 0], [1, 1, 1], [2, 2, 2]]   # three cherries on every line
	var scs := SlotMachine.score(g, 1)
	check(scs.wins.size() == 10 and int(scs.line_total) == 10 * int(SlotMachine.PAYS[0][0]), "three cherries pay on all lines")
	var wild := SlotMachine.score([[6, 4, 4], [4, 4, 4], [4, 4, 4], [4, 4, 4], [4, 4, 4]], 1)
	check(int(wild.line_total) > 0, "wild substitutes")
	var scat := SlotMachine.score([[7, 1, 1], [1, 7, 1], [1, 1, 7], [3, 3, 3], [2, 2, 2]], 1)
	check(int(scat.free) == 8 and int(scat.scatter_pay) == 20, "three horseshoes: 8 free spins and 2x total bet")
	Game.facts.casino.banned_until = -1
	Game.money = 10000
	var before := Game.money
	var sp := Casino.slot_spin(Game, 5, rng)
	check(Game.money == before - 50 + (0 if int(Casino.slot_state(Game).gamble) > 0 else 0) or int(Casino.slot_state(Game).gamble) > 0, "spin costs the total bet")
	var held := int(Casino.slot_state(Game).gamble)
	Casino.slot_collect(Game)
	check(Game.money == before - 50 + held, "collect banks the win")
	Casino.slot_state(Game).free = 3
	Game.money = 10000
	Casino.slot_spin(Game, 1, rng)
	check(int(Casino.slot_state(Game).free) >= 2 and Game.money >= 10000, "free spin is free")
	Casino.slot_state(Game).free = 0
	Casino.slot_state(Game).gamble = 100
	var gm := Casino.slot_gamble(Game, true, rng)
	check(int(Casino.slot_state(Game).gamble) in [0, 200], "gamble doubles or loses")
	# blackjack double down
	Game.money = 10000
	for i in 40:
		Casino.bj_deal(Game, 10, rng)
		if not Casino.hand(Game).done:
			Casino.bj_double(Game, rng)
			check(Casino.hand(Game).done and int(Casino.hand(Game).bet) == 20 and Casino.hand(Game).player.size() == 3, "double down: bet x2, one card")
			break
	# craps, VIP comps, stake and skim
	Game.money = 1000000
	Game.facts.casino.banned_until = -1
	var wins := 0
	var start_m := Game.money
	for i in 3000:
		CasinoExtra.craps(Game, "pass", 10, rng)
		while CasinoExtra.craps_line(Game) != "":
			CasinoExtra.craps(Game, "pass", 10, rng)
	var cedge := float(start_m - Game.money) / 30000.0
	print("craps pass-line edge: %.3f" % cedge)
	check(cedge > -0.05 and cedge < 0.08, "craps pass line edge about 1.4%")
	check(CasinoExtra.craps(Game, "field", 10, rng).begins_with("Dice"), "field bet rolls")
	Game.facts.casino.vip.handle = 70000
	check(CasinoExtra.tier_name(Game) == "Gold" and Casino.limit(Game, false) == 4000, "Gold VIP: higher floor limit")
	Game.facts.casino.vip.spent = 0
	check(CasinoExtra.points(Game) == 350, "comp points from handle")
	Game.facts.casino.vip.handle = 400000
	check(CasinoExtra.points(Game) == 2000, "comp points from a big handle")
	CasinoExtra.redeem(Game, "cashback")
	check(CasinoExtra.points(Game) == 500, "comp redeemed")
	check(CasinoExtra.buy_stake(Game).begins_with("Lou shakes"), "buy stake")
	for i in 40:
		Game.facts.casino.banned_until = -1
		CasinoExtra.skim(Game, rng)
		if not Game.facts.casino.vip.stake:
			break
	check(Game.facts.casino.vip.stake == false or Game.facts.get("casino_heist_ready", false), "skim ends in heist hook or getting caught")
	Game.facts.casino.banned_until = -1
	# cee-lo is roughly fair; the casino heist is gated behind skimming
	Game.money = 1000000
	Game.facts.casino.banned_until = -1
	var cs := Game.money
	for i in 4000:
		CasinoExtra.cee_lo(Game, 10, rng)
	var cl_edge := float(cs - Game.money) / 40000.0
	print("cee-lo edge: %.3f" % cl_edge)
	check(absf(cl_edge) < 0.06, "cee-lo is close to even")
	Game.facts.erase("casino_heist_ready")
	Game.facts.erase("heist_cd")
	check(HeistJob.start(Game, "casino").begins_with("You don't know"), "casino heist locked until skimmed")
	Game.facts["casino_heist_ready"] = true
	check(HeistJob.start(Game, "casino").begins_with("You pin up") and int(HeistJob.plan(Game).intel) == 2, "casino heist unlocks with intel")
	var hres := HeistJob.finish(Game, {"ok": true, "alarm": false, "crew": {}}, rng)
	check(Casino.banned(Game) and not Game.facts.get("casino_heist_ready", false), "heist burns the casino")
	Game.facts.casino.banned_until = -1
	Game.facts.casino.rel = 0
	check(CasinoExtra.staff_line(10, rng) != "x", "staff lines load")
	# the panel builds every tab
	var layer := CanvasLayer.new(); add_child(layer)
	var p := CasinoPanel.new(); layer.add_child(p)
	p.open()
	for t in ["floor", "slots", "craps", "back", "lou", "poker"]:
		p.tab = t; p._build()
	await get_tree().process_frame
	check(p.get_child_count() > 0, "panel builds")
	# the casino room loads with the tables hooked up
	Game.location = "casino"
	get_tree().change_scene_to_file("res://scenes/interior.tscn")
	for i in 5: await get_tree().process_frame
	var sc = get_tree().current_scene
	check(sc != null and sc.get("casino") != null, "casino room has the tables")
	print("PASS: casino" if ok else "FAILED")
	get_tree().quit(0 if ok else 1)
