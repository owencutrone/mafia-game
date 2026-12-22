extends Node
## Street vignettes: fit the place/hour/rep, cooldown, resolve applies cash and gang rep. Driver autoload.
var fails := 0
func check(c: bool, m: String) -> void:
	if not c:
		fails += 1
		print("FAIL: ", m)

func _ready() -> void:
	await get_tree().process_frame
	var rng := RandomNumberGenerator.new()
	rng.seed = 7
	Game.new_game("romano", "wheelman")
	Game.facts["hour"] = 14.0
	var ids: Array = StreetEvents.pool(Game, "jackson").map(func(e): return e.id)
	check("jackson_hoops" in ids and not "hernandez_shop" in ids and not "night_wallet" in ids, "pool fits faction and hour: %s" % [ids])
	Game.reps["jackson"] = -50
	ids = StreetEvents.pool(Game, "jackson").map(func(e): return e.id)
	check(not "jackson_hoops" in ids and "jackson_cold" in ids, "rep gates events")
	Game.reps["jackson"] = 0
	Game.facts["hour"] = 23.0
	check(StreetEvents.pool(Game, "").any(func(e): return e.id == "night_wallet"), "night events at night")
	Game.facts["hour"] = 14.0
	Game.reps["hernandez"] = 0
	var got := false
	for i in 30:
		Game.facts.erase("event_card")
		Game.facts.erase("street_ev")
		if StreetEvents.roll(Game, "hernandez", "X", rng) and Game.facts.event_card.id == "street_hernandez_shop":
			got = true
			break
	check(got, "roll can produce the hernandez vignette")
	Game.money = 100
	var ch: Array = Game.facts.event_card.choices
	Director.resolve(Game, 0)
	check(Game.money == 85 and Game.reps["hernandez"] == 2, "cash and gang rep applied (%d, %d)" % [Game.money, Game.reps["hernandez"]])
	check(not Game.facts.has("event_card"), "card closed")
	check(not StreetEvents.pool(Game, "hernandez").any(func(e): return e.id == "hernandez_shop"), "cooldown")
	check(StreetEvents.hour_line(9.0, rng) != "" and StreetEvents.hour_line(23.0, rng) != "", "hour lines")
	print("street events fails=", fails)
	get_tree().quit(1 if fails else 0)
