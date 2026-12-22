extends Node
## Evidence board, weekly payoffs, storyteller cards and the cop pull-over. Run as a Driver autoload.
var ok := true

func check(c: bool, what: String) -> void:
	if not c:
		ok = false
		print("FAIL: ", what)

func _ready() -> void:
	await get_tree().process_frame
	var rng := RandomNumberGenerator.new()
	rng.seed = 7
	Game.new_game("romano", "")
	Game.money = 5000
	Game._start_outfit(false)
	Game.story = 5
	var b: Dictionary = Game.facts.biz
	# evidence
	check(Evidence.count(Game) == 0, "board starts empty")
	var h0 := float(b.heat)
	Evidence.crime(Game, "heist", true)
	check(Evidence.count(Game) == 4, "loud heist leaves 4 tokens")
	check(float(b.heat) > h0, "evidence raises heat")
	check(Evidence.pressure(Game) >= 2, "pressure from 4 tokens")
	var m := Evidence.remove(Game, 0, "wolf", rng)
	check(m != "", "removal gives a message")
	for i in 40:
		Game.day += 1
		Evidence.end_day(Game)
	check(Evidence.count(Game) == 0, "old files close")
	# payoffs
	check(Payoffs.price(Game, "cops") >= 80, "payoff price")
	Game.money = 1000
	Payoffs.toggle(Game, "cops")
	check(Payoffs.paid(Game, "cops"), "payoff on")
	check(Payoffs.ledger_lines(Game).size() == 1, "ledger line")
	Game.money = 0
	var msg := Business.week(b, Game, rng)
	check(not Payoffs.paid(Game, "cops"), "unpaid payoff lapses: " + msg)
	# storyteller
	check(Director.cards(Game).size() >= 8, "cards loaded")
	var got := false
	for i in 4000:
		Director.st(Game).cd.clear()
		if Director.roll(Game, "D", rng):
			got = true
			break
	check(got, "director queues a card")
	check(Director.open_queued(Game) and Game.facts.has("event_card"), "card opens")
	Game.money = 100
	
	
	check(Director.resolve(Game, 0) != "", "card resolves")
	check(not Game.facts.has("event_card"), "card closed")
	# pull-over
	check(Director.pullover(Game, rng), "pull-over builds")
	check(Game.facts.event_card.choices.size() == 5, "5 pull-over choices")
	Director.resolve(Game, 3)
	print("RESULT: ", "PASS" if ok else "FAIL")
	get_tree().quit(0 if ok else 1)
