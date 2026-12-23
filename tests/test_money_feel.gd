extends Node
## Money-feel test: milestones fire once, the daily recap tallies, the hot streak pays a capped bonus. Driver autoload.
var ok := true

func check(c: bool, what: String) -> void:
	if not c:
		ok = false
		print("FAIL: ", what)

func _ready() -> void:
	await get_tree().process_frame
	Game.new_game("romano", "")
	Game._start_outfit(false)
	check(Game.facts.has("biz"), "business started")
	# milestones: a fresh game quietly marks nothing; reaching $1,000 fires once
	MoneyFeel.check(Game)
	Game.money = 1200
	var m := MoneyFeel.check(Game)
	check(m.size() == 1 and m[0][0] == "cash_1000", "first $1,000 fires: %s" % str(m))
	check(MoneyFeel.check(Game).is_empty(), "milestone fires only once")
	Game.facts.biz.sold_total = 1
	check(MoneyFeel.check(Game).any(func(x): return x[0] == "first_sale"), "first sale fires")
	# a save already rich announces only the biggest, marks the rest
	Game.facts.erase("juice")
	Game.facts.biz.sold_total = 0
	Game.money = 150000
	var big := MoneyFeel.check(Game)
	check(big.size() == 1 and big[0][0] == "cash_100000", "rich save announces one: %s" % str(big))
	check(MoneyFeel.check(Game).is_empty(), "rest were marked quietly")
	# daily recap
	Game.facts.erase("juice")
	Game._cash(500, "Sold stuff")
	Game._cash(-120, "Rent")
	var t := MoneyFeel.close_day(Game)
	check(int(t.net) == 380, "net 380, got %s" % str(t.get("net")))
	check(t.lines[-1][2] == "total" and t.lines[0][1] == 500, "recap lines end in a total")
	check(MoneyFeel.close_day(Game).is_empty(), "a quiet day has no recap")
	# streak: no bonus under 3 days, capped bonus after
	check(MoneyFeel.bonus_for(1000, 2) == 0, "no bonus on day 2")
	check(MoneyFeel.bonus_for(1000, 3) == 60, "3-day bonus 6%%: %d" % MoneyFeel.bonus_for(1000, 3))
	check(MoneyFeel.bonus_for(1000000, 9) == MoneyFeel.BONUS_CAP, "bonus is capped")
	check(MoneyFeel.coins_for(0) == 0 and MoneyFeel.coins_for(50) >= 3 and MoneyFeel.coins_for(10000000) <= 24, "coin counts sane")
	# sleep emits the recap
	var got := []
	Game.recap.connect(func(title, lines): got.append(lines))
	Game._cash(300, "Sold")
	Game.sleep()
	check(got.size() == 1, "sleep emits the recap")
	# staff, turf, casino milestones and growth stages
	Game.facts.erase("juice")
	Game.facts.biz.storage = 0
	MoneyFeel.check(Game) # first look: sets the baseline
	check(MoneyFeel.new_stage(Game) == -1, "a start is not a promotion")
	Warehouses.st(Game.facts.biz)["depots"] = [{"hands": 30, "foremen": 0, "manager": false}]
	var sm := MoneyFeel.check(Game)
	check(sm.any(func(x): return x[0] == "staff_25"), "25 staff fires: %s" % str(sm))
	Game.facts.biz.turf = {"districts": {"D": {"owner": "you", "hold": 50}}}
	check(MoneyFeel.check(Game).any(func(x): return x[0] == "turf_1"), "first turf fires")
	check(sm.any(func(x): return x[0] == "depot_1"), "first depot fires")
	Game.facts.biz.storage = 2
	check(MoneyFeel.new_stage(Game) == 3, "first depot is a new stage")
	check(MoneyFeel.new_stage(Game) == -1, "stage announces once")
	check(MoneyFeel.summary(Game).size() == 7, "summary has seven lines")
	print("juice test done ", ok)
	get_tree().quit(0 if ok else 1)
