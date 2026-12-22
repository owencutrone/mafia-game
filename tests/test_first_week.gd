extends Node
## Part 2 handoff test: every family enters Part 2 (stay and leave), and the first-week guide walks its steps in order.
## Run as a Driver autoload in a copy of the repo (like test_chapters.gd).
var ok := true

func check(c: bool, what: String) -> void:
	if not c:
		ok = false
		print("FAIL: ", what)

func _ready() -> void:
	await get_tree().process_frame
	var rng := RandomNumberGenerator.new()
	rng.seed = 5
	for g in ["romano", "kim", "hernandez"]:
		for stay in [false, true]:
			Game.new_game(g, "wheelman")
			Game._start_outfit(stay)
			var tag: String = g + (" stay" if stay else " leave")
			check(Game.chapter() == 5 and Game.facts.has("biz") and Game.owns_gang, tag + " enters part 2")
			check(Game.job.get("title", "") == "Your own outfit", tag + " has the outfit job")
			var p2: Dictionary = Game.content.chapters[g].get("part2", {})
			check(p2.has("dawn") and p2.has("stay") and p2.has("leave"), tag + " has part 2 text")
			var b: Dictionary = Game.facts.biz
			check(FirstWeek.hint(b, Game) == "", tag + " week waits for first day")
	Game.new_game("kim", "")
	Game._start_outfit(true)
	var b: Dictionary = Game.facts.biz
	b.guide = 4
	Game.money = 400000
	var order := []
	for n in 12:
		var i := FirstWeek.step(b, Game)
		if i >= FirstWeek.STEPS.size():
			break
		var id: String = FirstWeek.STEPS[i][0]
		order.append(id)
		check(FirstWeek.hint(b, Game) != "", id + " has a hint")
		match id:
			"make": Production.setup(b, Game, "weed", "")
			"supply":
				Production.lines(b)[0].supplies = 0.1
				Production.resupply(b, Game, 0, "buy", "", rng)
			"van": Delivery.buy_van(b, Game)
			"prop": Property.buy(Game, "bakery")
			"shop": Shops.state(Game).owned.append("x")
			"heat": FirstWeek.see(b, "heat")
			"rivals": FirstWeek.see(b, "turf")
			"hire": FirstWeek.see(b, "hire")
			"front": FirstWeek.see(b, "fronts")
	check(order == ["make", "supply", "van", "prop", "shop", "heat", "rivals", "hire"] or order == ["make", "supply", "van", "prop", "shop", "heat", "rivals", "hire", "front"], "steps in order: " + str(order))
	FirstWeek.sync(b, Game)
	check(FirstWeek.step(b, Game) == FirstWeek.STEPS.size() and b.get("week_done", false), "week completes")
	print("FIRST WEEK TEST ", "PASS" if ok else "FAIL")
	get_tree().quit()
