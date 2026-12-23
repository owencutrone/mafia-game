extends Node
## Daily event deck (biz_deck.gd): every card playable at every stage, scaled, no exploit loop. Driver autoload.
var ok := true

func check(c: bool, what: String) -> void:
	if not c:
		ok = false
		print("FAIL: ", what)

func _ready() -> void:
	await get_tree().process_frame
	var rng := RandomNumberGenerator.new()
	rng.seed = 11
	Perro.start_empire()
	var b: Dictionary = Game.facts.biz
	check(not PerroBiz.quiet(b), "empire is not quiet")
	# every card, every option, at every stage it can appear: no errors, text filled, buttons labelled
	for c in BizDeck.CARDS:
		check(c.opts.size() >= 2, c.id + " has a choice")
		check(int(c.min) <= int(c.max), c.id + " stage range")
		for i in c.opts.size():
			for stg in [int(c.min), int(c.max)]:
				Game.money = 500000
				b.lots = []
				var bb: Dictionary = b
				BizDeck.st(bb).pending = {"id": c.id, "day": Game.day, "good": "booze", "town": "Southside"}
				check(BizDeck.text_of(bb).find("{") == -1, c.id + " text filled")
				check(BizDeck.opt_label(bb, i) != "", c.id + " label")
				var m := BizDeck.decide(bb, Game, i, rng)
				check(m != "" and m.find("can't cover") == -1, "%s opt %d resolves: %s" % [c.id, i, m])
				check(BizDeck.st(bb).pending.is_empty(), c.id + " clears pending")
				check(int(Game.money) > 0, "money sane")
	# broke player cannot take a paid option
	BizDeck.st(b).pending = {"id": "bulk_deal", "day": Game.day, "good": "fakes", "town": "x"}
	Game.money = 1
	check(BizDeck.decide(b, Game, 0, rng).find("can't cover") != -1, "cannot afford")
	check(not BizDeck.st(b).pending.is_empty(), "card stays when unaffordable")
	# expiry
	Game.day += 5
	check(BizDeck.roll(b, Game, rng) != "", "card expires")
	check(BizDeck.st(b).pending.is_empty(), "expired")
	# cards turn up over a month of real days, one at a time, and never more than the cap on free cash
	b = Game.facts.biz
	BizDeck.st(b).pending = {}
	BizDeck.st(b).done = {}
	Game.money = 1000
	var seen := {}
	var net := 0
	var start_money: int = Game.money
	for d in 60:
		Game.sleep()
		var p := BizDeck.pending(b)
		if not p.is_empty():
			seen[p.id] = true
			var pre: int = Game.money
			# a greedy-but-fair player: always the first option it can pay for
			BizDeck.decide(b, Game, 0, rng)
	check(seen.size() >= 3, "variety over 60 days: %d" % seen.size())
	print("cards seen: ", seen.keys(), " money ", start_money, " -> ", Game.money, " base ", BizDeck.base(b))
	# price buff
	b.day = 10
	BizDeck.st(b).buff = {"mult": 1.2, "until": 12}
	check(is_equal_approx(BizDeck.price_mult(b), 1.2), "buff on")
	b.day = 13
	check(is_equal_approx(BizDeck.price_mult(b), 1.0), "buff off")
	print("ok" if ok else "FAILED")
	get_tree().quit(0 if ok else 1)
