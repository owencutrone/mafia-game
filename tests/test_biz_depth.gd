extends Node
## Part 2 depth test: run as a Driver autoload in a copy of the repo (like test_business.gd).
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
	Game.money = 500
	Game._start_outfit(false)
	var b: Dictionary = Game.facts.biz
	Game.crew = Crew.new()
	Game.crew.hire_known("tony"); Game.crew.hire_known("vince")
	check(BizDepth.trait_of("tony") == BizDepth.trait_of("tony"), "trait is stable")
	check(BizDepth.wages(Game) > 0, "wages computed")
	Game._cash(100, "test in")
	Game._cash(-30, "test out")
	check(int(b.today["in"]) >= 100 and int(b.today["out"]) >= 30, "books track cash")
	for i in 20:
		Game.sleep()
	check(b.books.size() <= BizDepth.BOOK_DAYS and b.books.size() > 0, "books kept, capped")
	check(BizDepth.book_lines(b).size() > 0, "book lines exist")
	print("ok" if ok else "FAILED")
	get_tree().quit(0 if ok else 1)
