extends Node
## Poker test: run as a Driver autoload in a copy of the repo.
var ok := true

func check(c: bool, what: String) -> void:
	if not c:
		ok = false
		print("FAIL: ", what)

func c(s: String) -> int: # "Ah" -> card int
	return Poker.SUITS.find(s[1]) * 13 + Poker.RANKS.find(s[0])

func hand(s: String) -> Array:
	return Array(s.split(" ")).map(func(x): return c(x))

func _ready() -> void:
	await get_tree().process_frame
	var rng := RandomNumberGenerator.new()
	rng.seed = 9
	# evaluator
	var order := ["2c 7d 9h Js Kd", "2c 2d 9h Js Kd", "2c 2d 9h 9s Kd", "2c 2d 2h Js Kd", "5c 4d 3h 2s Ad",
		"9c Td Jh Qs Kd", "2h 7h 9h Jh Kh", "2c 2d 2h Ks Kd", "2c 2d 2h 2s Kd", "9h Th Jh Qh Kh"]
	for i in order.size():
		var sc := Poker.best(hand(order[i]))
		var want: String = ["High card", "Pair", "Two pair", "Three of a kind", "Straight", "Straight", "Flush", "Full house", "Four of a kind", "Straight flush"][i]
		check(Poker.category(sc) == want, "%s is %s (got %s)" % [order[i], want, Poker.category(sc)])
		if i > 0:
			check(sc > Poker.best(hand(order[i - 1])), order[i] + " beats " + order[i - 1])
	check(Poker.best(hand("Ah Kh 2c 3d 9s 9c 4h")) > Poker.best(hand("Qh Jh 2c 3d 9s 9c 4h")), "kicker")
	check(Poker.best(hand("Ah 2c 3d 4s 5c 9h Kd")) / 759375 == 4, "wheel straight in 7 cards")
	var aa := Poker.equity(hand("Ah Ad"), [], 1, rng, 300)
	print("AA vs 1 equity: %.2f" % aa)
	check(aa > 0.75, "aces are strong")

	# play hands: chips are conserved and the hand always ends
	Game.new_game("romano", "")
	Game.money = 10000
	print(Poker.sit(Game, "floor"))
	var t0 := Time.get_ticks_msec()
	for h in 30:
		if int(Poker.t(Game).seats[0].stack) <= 0:
			break
		Poker.deal(Game, rng)
		var guard := 0
		while Poker.t(Game).street != "done" and guard < 50:
			guard += 1
			Poker.act(Game, ["call", "call", "raise", "fold"][rng.randi() % 4], 0, rng)
		check(Poker.t(Game).street == "done", "hand %d ends" % h)
		var total := 0
		for s in Poker.t(Game).seats:
			total += int(s.stack)
		check(total == 2000, "chips conserved after hand %d (%d)" % [h, total])
	print("30 hands in %d ms" % (Time.get_ticks_msec() - t0))
	print("\n".join(Poker.t(Game).log))
	var tells := 0
	for s in Poker.t(Game).seats:
		if s.get("tell", "") != "": tells += 1
	print(Poker.leave(Game))
	check(Poker.t(Game).is_empty(), "left the table")

	# Benny's debt game
	Game._start_outfit(false)
	Game.money = 5000
	Game.facts.biz.debt = 800
	Poker.sit(Game, "benny")
	Poker.t(Game).seats[0].stack = 1300   # pretend you won $300
	print(Poker.leave(Game))
	check(int(Game.facts.biz.debt) == 200, "winning at Benny's clears double")

	# tournament: blinds double, a full run pays by place
	Game.money = 5000
	Poker.sit(Game, "tourney")
	check(Game.money == 4500 and int(Poker.t(Game).seats[0].stack) == 1500, "tournament buy-in is cash, stacks are chips")
	var guard := 0
	while guard < 400:
		guard += 1
		var tb := Poker.t(Game)
		if tb.street == "done": # an empty stack mid-hand is only someone all in
			if int(tb.seats[0].stack) <= 0 or tb.seats.slice(1).all(func(x): return int(x.stack) <= 0):
				break
			Poker.deal(Game, rng)
		elif int(tb.turn) == 0:
			Poker.act(Game, "call", 0, rng)
	check(Poker.blinds({"mode": "tourney", "hands": 13})[1] == 200, "blinds double every 6 hands")
	var res := Poker.leave(Game)
	print(res)
	check(res.begins_with("You finish"), "tournament pays out by place")
	# the casino panel shows the poker room
	var layer := CanvasLayer.new(); add_child(layer)
	var p := CasinoPanel.new(); layer.add_child(p)
	p.open(); p.tab = "poker"; p._build()
	Poker.sit(Game, "floor"); Poker.deal(Game, rng); p._build()
	await get_tree().process_frame
	check(p.get_child_count() > 0, "poker table builds")
	print("PASS: poker" if ok else "FAILED")
	get_tree().quit(0 if ok else 1)
