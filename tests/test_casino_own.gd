extends Node
## Casino ownership: gating, money rules, no exploits, raids, rivals. Run as a Driver autoload.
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
	Game._start_outfit(true)
	var b: Dictionary = Game.facts.biz
	Game.money = 5000000
	Game.respect = 0
	check(CasinoOwn.why_not(Game) != "", "Lou won't sell to a nobody")
	check(CasinoOwn.buy(Game) != "" and not CasinoOwn.owned(Game), "buy refused")
	Game.respect = 100
	Casino.state(Game).rel = 30
	check(CasinoOwn.why_not(Game) == CasinoOwn.REASONS.vip, "needs VIP tier")
	CasinoExtra._st(Game).handle = 20000
	check(CasinoOwn.why_not(Game) == "", "offer opens")
	Game.money = 1000
	check(not CasinoOwn.owned(Game) and CasinoOwn.buy(Game).contains("wants"), "too poor")
	Game.money = 5000000
	var m0: int = Game.money
	CasinoOwn.buy(Game)
	check(CasinoOwn.owned(Game) and Game.money == m0 - CasinoOwn.price(Game), "bought for the price")
	# sell back always loses money
	var m1: int = Game.money
	CasinoOwn.sell(Game)
	check(Game.money - m1 < CasinoOwn.price(Game), "selling back loses money")
	check(Game.money - m1 == roundi(CasinoOwn.price(Game) * CasinoOwn.SELL_BACK), "sell back is half the price")
	CasinoOwn.buy(Game)
	# nightly sim per level: no runaway income
	for lvl in 4:
		var o := CasinoOwn.own(Game)
		o.lvl = lvl
		o.rep = 50.0; o.sec = 1; o.acct = 1; o.dealers = 2; o.pending = {}; o.shut = -1
		var tot := 0
		var worst := 0
		var n := 300
		for i in n:
			Game.day += 1
			o.pending = {}
			Fronts.st(b).scr = 10.0
			var before := Game.money
			var inc_pre: int = int(Game.get("income_today") if Game.get("income_today") != null else 0)
			CasinoOwn.end_day(b, Game, rng)
			var d := Game.money - before
			tot += d
			worst = mini(worst, d)
		var f := CasinoOwn.forecast(Game)
		print("lvl %d forecast net %d/day, sim avg %d/day, worst night %d" % [lvl, int(f.net), tot / n, worst])
		check(tot / n < 16000, "casino income per day stays sane (lvl %d)" % lvl)
	# raid: unanswered goes the hard way, bribe works
	var o2 := CasinoOwn.own(Game)
	o2.lvl = 1; o2.shut = -1
	o2.pending = {"kind": "raid", "pay": 40000, "fine": 70000}
	var mm: int = Game.money
	check(CasinoOwn.raid_decide(Game, true) != "" and Game.money == mm - 40000 and o2.pending.is_empty(), "bribe pays and clears the raid")
	o2.pending = {"kind": "raid", "pay": 40000, "fine": 70000}
	CasinoOwn.raid_decide(Game, false)
	check(int(o2.shut) > Game.day, "raid shuts the floor")
	var m3: int = Game.money
	Game.day = int(o2.shut)
	CasinoOwn.end_day(b, Game, rng)
	check(Game.money < m3, "a shut casino costs wages")
	# rivals
	o2.shut = -1
	o2.rival = {"str": 60.0, "gone": 0, "acted": -1}
	var s0 := float(o2.rival.str)
	CasinoOwn.rival_act(Game, "promo", rng)
	check(float(o2.rival.str) < s0, "promo war weakens rival")
	check(CasinoOwn.rival_act(Game, "muscle", rng).contains("already"), "one move a day")
	Game.day += 1
	check(CasinoOwn.rival_act(Game, "buyout", rng).contains("strong"), "no buyout while strong")
	o2.rival.str = 20.0
	CasinoOwn.rival_act(Game, "buyout", rng)
	check(int(o2.rival.gone) == 1, "buyout removes rival")
	# laundering room registers with Fronts
	o2.shut = -1; o2.pending = {}
	CasinoOwn.end_day(b, Game, rng)
	check(Fronts.external_cap(b) > 0, "casino adds wash room")
	CasinoOwn.sell(Game)
	check(Fronts.external_cap(b) == 0 or not Fronts.st(b).get("ext", {}).has("casino"), "selling removes wash room")
	# save round trip
	var js := JSON.stringify(Game.facts.casino)
	check(JSON.parse_string(js) is Dictionary, "casino state is JSON safe")
	print("PASS: casino_own" if ok else "FAILED")
	get_tree().quit(0 if ok else 1)
