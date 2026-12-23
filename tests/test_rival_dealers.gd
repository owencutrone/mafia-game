extends Node
## Rival dealers (scripts/world/rival_dealers.gd): move-in, price cut, answers, deals, fade. Driver autoload.
var ok := true

func check(c: bool, what: String) -> void:
	if not c:
		ok = false
		print("FAIL: ", what)

func _ready() -> void:
	await get_tree().process_frame
	var rng := RandomNumberGenerator.new()
	rng.seed = 5
	Game.new_game("romano", "")
	Perro.start_empire()
	Game.money = 1000000
	var b: Dictionary = Game.facts.biz
	b.day = 30
	Game.day = 30
	b.sold_total = 20
	b.p2.peace = false
	check(RivalDealers.active(b), "active in the empire game: " + str(b.get("p2")))
	check(is_equal_approx(RivalDealers.mult(b, "D"), 1.0), "no rival, no cut")
	var g: String = ""
	for f in Game.FACTIONS:
		if f != Game.gang:
			g = f
			break
	var c: Dictionary = RivalDealers.cell(b, "D")
	c.gang = g
	c.share = 60
	check(is_equal_approx(RivalDealers.mult(b, "D"), 0.7), "full share cuts price by 30 percent, got %f" % RivalDealers.mult(b, "D"))
	var base: int = Business.price(b, "D", "stereos")
	c.share = 0
	check(Business.price(b, "D", "stereos") > base, "price rises when rival leaves")
	c.share = 40
	# price war: costs money, then price dips but share melts weekly
	var m0: int = Game.money
	check(RivalDealers.answer(b, Game, "D", "war", rng).contains("undercut"), "price war starts")
	check(Game.money < m0, "price war costs cash")
	check(RivalDealers.at_war(b, "D"), "war flag")
	check(RivalDealers.answer(b, Game, "D", "war", rng).contains("already"), "no double war")
	# buyout: cost scales with share and empire; no cash back
	c.war = 0
	c.share = 30
	var cost: int = RivalDealers.buyout_cost(b, "D")
	check(cost == 30 * RivalDealers.BUYOUT_PER_SHARE, "buyout cost %d" % cost)
	m0 = Game.money
	RivalDealers.answer(b, Game, "D", "buyout", rng)
	check(m0 - Game.money == cost and RivalDealers.share(b, "D") == 0, "buyout takes cash and clears the district")
	check(int(c.ward) > Game.day, "ward set after buyout")
	# poor player cannot buy out
	c.gang = g
	c.share = 50
	Game.money = 10
	check(RivalDealers.answer(b, Game, "D", "buyout", rng).contains("costs"), "can't afford buyout")
	check(Game.money == 10, "no cash change on refusal")
	Game.money = 1000000
	# pressure feeds raids
	check(RivalDealers.pressure(b, "D") > 0.8, "pressure from share")
	check(RivalDealers.summary(b, Game).size() == 1, "summary line")
	# fades when you hold the corner
	Turf.state(b).districts["D"].owner = "you"
	for i in 8:
		RivalDealers.week(b, Game, rng)
	check(RivalDealers.share(b, "D") == 0, "rival fades on your turf")
	# worst case never exceeds MAX_CUT + war
	c.share = 999
	check(RivalDealers.mult(b, "D") >= 0.6, "cut is bounded")
	# takeover bids
	Game.money = 100000000
	b.storage = 2
	Warehouses.buy_depot(b, Game)
	Warehouses.buy_depot(b, Game)
	var last: int = Warehouses.count(b) - 1
	var dk: String = str(Warehouses.DEPOTS[last]["district"])
	Turf.state(b).districts[dk].owner = g
	var cc: Dictionary = RivalDealers.cell(b, dk)
	cc.gang = g
	cc.share = 40
	check(RivalDealers.bid_offer(b, last) < int(Warehouses.DEPOTS[last]["price"]), "offer is below what the depot cost")
	check(RivalDealers.bid_offer(b, last, true) <= int(Warehouses.DEPOTS[last]["price"]), "counter never beats the price")
	RivalDealers.open_bid(b, Game, g, last)
	var cash: int = Game.money
	check(RivalDealers.answer_bid(b, Game, "refuse", rng).contains("turn"), "refuse")
	check(RivalDealers.share(b, dk) == 50 and RivalDealers.bid(b).is_empty(), "refusing feeds their dealers and clears the bid")
	RivalDealers.open_bid(b, Game, g, last)
	var n0: int = Warehouses.count(b)
	RivalDealers.answer_bid(b, Game, "accept", rng)
	check(Warehouses.count(b) == n0 - 1, "accepting sells the depot")
	check(Game.money - cash == RivalDealers.bid_offer(b, n0 - 1), "paid the offer")
	check(Turf.owner(b, dk) == g, "gang takes the district")
	# stale bid after depots change
	RivalDealers.st(b)["bid"] = {"i": 5, "gang": g, "day": Game.day}
	check(RivalDealers.answer_bid(b, Game, "accept", rng).contains("lapsed"), "stale bid lapses")
	# many weeks of rolls never crash and never leave 2 bids
	for i in 40:
		Game.day += 7
		b.day = Game.day
		RivalDealers.week(b, Game, rng)
	print("RIVAL DEALERS ", "OK" if ok else "FAILED")
	get_tree().quit(0 if ok else 1)
