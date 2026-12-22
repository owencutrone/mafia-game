extends Node
## Smoke: the phone's Evidence, Payoffs and Van pages draw without script errors, with and without content.
var ok := true

func check(c: bool, what: String) -> void:
	if not c:
		ok = false
		print("FAIL: ", what)

func _ready() -> void:
	await get_tree().process_frame
	Game.new_game("romano", "")
	Game.money = 5000
	Game._start_outfit(false)
	Game.story = 5
	var ph := PhoneScreen.new()
	add_child(ph)
	await get_tree().process_frame
	ph.open()
	var rng := RandomNumberGenerator.new()
	rng.seed = 3
	for with_stuff in [false, true]:
		if with_stuff:
			Evidence.crime(Game, "heist", true)
			Payoffs.toggle(Game, "cops")
			HeatCase.add(Game.facts.biz, 60.0)
		for sid in ["evidence", "payoffs", "van"]:
			ph._app = "services"
			ph._svc = sid
			ph._draw()
			await get_tree().process_frame
	ph._svc = "evidence"
	ph._msg = Evidence.remove(Game, 0, "wolf", rng)
	ph._draw()
	check(ph._msg != "", "evidence removal message")
	print("HEAT PAGES ", "PASS" if ok else "FAIL")
	get_tree().quit()
