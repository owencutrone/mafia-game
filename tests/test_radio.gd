extends Node
## Radio test: run as a Driver autoload in a copy of the repo (like test_gigs.gd).
var ok := true

func check(c: bool, what: String) -> void:
	if not c:
		ok = false
		print("FAIL: ", what)

func _ready() -> void:
	await get_tree().process_frame
	Game.new_game("romano", "")
	var rng := RandomNumberGenerator.new()
	check(Radio.line(Game, rng) == "", "off by default")
	var n := Radio.stations().size()
	check(n >= 3, "stations loaded")
	for i in n:
		check(Radio.tune(Game).begins_with("Radio:"), "tune %d" % i)
		check(Radio.line(Game, rng) != "", "station %d speaks" % i)
	check(Radio.tune(Game) == "Radio off.", "cycles off")
	Game.facts["radio"] = n - 1
	Game.facts["press"] = ["Test Headline"]
	var seen := false
	for i in 40:
		if "Test Headline" in Radio.line(Game, rng): seen = true
	check(seen, "news reads real press")
	print("RADIO OK" if ok else "RADIO FAILED")
	get_tree().quit(0 if ok else 1)
