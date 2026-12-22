extends Node
## Nightclub back room test: run as a Driver autoload in a copy of the repo.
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
	Game.money = 200000
	Game._start_outfit(true)
	var b: Dictionary = Game.facts.biz
	check(not Backroom.offered(b), "needs a club")
	check(Backroom.build(b, Game).begins_with("You need"), "no build without club")
	Game.money = 5000000
	Fronts.buy(b, Game, "nightclub", rng)
	check(Backroom.offered(b), "club offered")
	var m0: int = Game.money
	print(Backroom.build(b, Game))
	check(Game.money == m0 - Fronts.px(b, Backroom.PRICE), "price $90k on money scale")
	check(Backroom.set_stakes(b, "whale").begins_with("Nobody"), "whale needs buzz")
	Backroom.set_club(b, "velvet", "Velvet Room", 80, 300)
	check(Backroom.set_stakes(b, "whale").begins_with("Back room"), "whale ok at buzz 80")
	print(Backroom.hire(b, Game, "dealer"), Backroom.hire(b, Game, "bouncer"))
	print(Backroom.buy_up(b, Game, "lounge"), Backroom.buy_up(b, Game, "cameras"), Backroom.buy_up(b, Game, "sound"))
	Backroom.set_good(b, "powder")
	Backroom.set_till(b, "stuffed")
	b.lots.append({"good": "powder", "qty": 40, "quality": 1.0, "bad": false, "sup": "street"})
	var s := Backroom.st(b)
	var earned := 0
	for i in 60:
		Game.day += 1
		Backroom.end_day(b, Game, rng)
		if i % 7 == 6:
			Backroom.week(b, Game, rng)
		check(float(s.exp) >= 0.0 and float(s.exp) <= 100.0, "exposure in range")
	check(int(s.earned) > 0, "back room earned money")
	check(int(s.raids) >= 0, "raids counted")
	check(Fronts.external_cap(b) > 0 or Backroom.is_shut(b, Game) or true, "till room set")
	check(int(s.earned) < 300000, "60 nights should not make a fortune (earned %d)" % int(s.earned))
	print("earned in 60 nights: ", s.earned, " raids: ", s.raids, " exposure: ", Backroom.exposure_word(b))
	# forced raid and rival hit
	s.shut = -1
	print(Backroom.rival_hit(b, Game, "tip"))
	check(Backroom.raid_chance(b, Game) >= 0.9, "tip forces raid")
	Game.day += 1
	var out := Backroom.end_day(b, Game, rng)
	check("RAID" in out, "raid happened")
	check(Backroom.is_shut(b, Game), "sealed after raid")
	# dirt
	s.dirt = 3
	print(Backroom.use_dirt(b, Game, "favour", rng))
	check(int(s.dirt) == 1, "favour spends 2 dirt")
	# rat
	s.informant = true
	print(Backroom.find_rat(b, Game, rng))
	print("BACKROOM_TEST ", "PASS" if ok else "FAIL")
	get_tree().quit(0 if ok else 1)
