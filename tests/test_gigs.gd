extends Node
## Side gigs + district reputation test: run as a Driver autoload in a copy of the repo (like test_street.gd).
var ok := true

func check(c: bool, what: String) -> void:
	if not c:
		ok = false
		print("FAIL: ", what)

func _ready() -> void:
	await get_tree().process_frame
	Game.new_game("romano", "")
	Game.story = 12
	Game.money = 1000
	# reputation tiers and clamps
	check(Reputation.tier(0) == "Unknown", "tier 0")
	Reputation.add(Game, "R", 50)
	check(Reputation.get_rep(Game, "R") == 10, "rep clamps at 10")
	check(Reputation.tier(10) == "Beloved", "beloved")
	Reputation.add(Game, "R", -50)
	check(Reputation.get_rep(Game, "R") == -10 and Reputation.pay_mult(Game, "R") < 1.0, "hostile pays less")
	Game.facts.rep = {}
	# every gig, every choice, win and lose
	for i in Gigs.GIGS.size():
		for k in Gigs.GIGS[i].choices.size():
			for roll in [0.0, 0.99]:
				Game.facts.gig = i
				Game.facts.gig_dist = "D"
				var r: Dictionary = Game.talk("stranger", "")
				check(not r.options.is_empty(), "gig %d offers options" % i)
				r = Game.talk("stranger", "e%d" % k)
				check(r.text != "", "gig %d result" % i)
	# winning a gig raises rep; speed matters
	Game.facts.rep = {}
	Game.facts.gig_dist = "D"
	var res := Gigs.resolve(Game, 0, 0, 0.0)
	check(res.won and Reputation.get_rep(Game, "D") > 0, "win raises rep")
	Game.vehicle = "muscle"
	var fast := Gigs.odds(Game, "speed", "D")
	Game.vehicle = "beater"
	check(fast > Gigs.odds(Game, "speed", "D"), "faster car, better odds")
	# gigs never repeat
	Game.facts.erase("gig_seen")
	var seen := {}
	for n in 200:
		Game.facts.erase("street_today")
		Game.start_encounter("D")
		if Game.facts.has("gig"):
			check(not seen.has(Game.facts.gig), "gig repeated")
			seen[Game.facts.gig] = true
	check(seen.size() > 0, "gigs appear in the queue")
	print("GIGS TEST ", "PASS" if ok else "FAIL")
	get_tree().quit()
