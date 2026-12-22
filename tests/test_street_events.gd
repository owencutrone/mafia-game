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
	# gambles settle at roll time; crowds follow the hour; shops and regulars remember
	var wins := 0
	var lost := 0
	for i in 60:
		var cs := StreetEvents._settle([{"label": "x", "odds": 0.5, "win": {"cash": 20, "text": "w"}, "lose": {"cash": -20, "text": "l"}}], rng)
		check(not cs[0].has("odds") and cs[0].has("text") and cs[0].label == "x", "gamble settled")
		if int(cs[0].cash) > 0: wins += 1
		else: lost += 1
	check(wins > 10 and lost > 10, "both outcomes happen (%d/%d)" % [wins, lost])
	check(StreetEvents.crowd(3.0) < StreetEvents.crowd(12.0) and StreetEvents.crowd(12.0) == 1.0, "night streets are thin")
	check(StreetEvents.shop_line(Game, "tre") == "" and StreetEvents.shop_line(Game, "tre") == "" and StreetEvents.shop_line(Game, "tre") != "", "shop remembers by the 3rd visit")
	var perk := {}
	for i in 6:
		perk = StreetEvents.regular_perk(Game, "hotdog")
	check(int(perk.get("cash", 0)) == 10, "6th chat with a regular pays a tip")
	# real mini-games hang off choices; walkers have jobs and routines
	for e: Dictionary in StreetEvents.data().events:
		for c: Dictionary in e.choices:
			if c.has("mini"):
				check(SideGames.GAMES.has(c.mini) and SideGames.make(c.mini) != null, "mini exists: %s" % c.mini)
	Game.facts["event_card"] = {"title": "t", "text": "x", "choices": [{"label": "a", "mini": "ceelo", "text": "sit"}]}
	Director.resolve(Game, 0)
	check(Game.facts.get("pending_mini", "") == "ceelo", "choice queues the mini-game")
	var life := CityLife.new()
	var w := {"name": "Rosa", "job": "baker", "works": true}
	life.hour = 12.0
	check(life.at_work(w) and life.routine(w).ends_with("on shift"), "workers are at their post at noon")
	life.hour = 8.0
	check(not life.at_work(w) and life.routine(w).contains("rushing") and life.rush() > 1.0, "morning commute")
	life.hour = 23.0
	check(life.rush() < 1.0, "late night dawdle")
	# fares and tails on the real map
	var city := City.new()
	var from := Vector2i(city.places.values()[0].door)
	Game.facts.erase("waypoint")
	var offer := Fares.start_fare(Game, city, from, rng)
	check(offer != "" and Game.facts.has("fare") and Fares.start_fare(Game, city, from, rng) == "", "fare starts once")
	var f: Dictionary = Game.facts.fare
	check(Fares.fare_done(Game, Vector2(0, 0)) == "" or Vector2(f.tile[0], f.tile[1]).length() <= 2.0, "not there yet pays nothing")
	var m0 := Game.money
	var line := Fares.fare_done(Game, Vector2(f.tile[0], f.tile[1]))
	check(line.contains("tip") and Game.money > m0 and not Game.facts.has("fare"), "on time pays fee and tip: %s" % line)
	Fares.start_fare(Game, city, from, rng)
	Game.pass_time(10.0)
	check(Fares.fare_expire(Game) != "" and not Game.facts.has("fare"), "fare gives up when late")
	Fares.start_fare(Game, city, from, rng)
	m0 = Game.money
	Game.pass_time(5.0) # deadline passes: half fare
	var f2: Dictionary = Game.facts.fare
	check(Fares.fare_done(Game, Vector2(f2.tile[0], f2.tile[1])).contains("Half") and Game.money > m0, "late pays half")
	check(Fares.start_tail(Game, city, from, rng) != "" and Game.facts.has("tail"), "tail starts")
	var t: Dictionary = Game.facts.tail
	var res := {}
	var secs := 0.0
	while res.is_empty() and secs < 300.0: # stay on its bumper
		var tp := Vector2(t.pos[0], t.pos[1])
		res = Fares.tail_tick(Game, tp, 0.5)
		secs += 0.5
	check(res.get("done", false) and Game.facts.get("tail", {}).is_empty(), "tail paid when you keep up (%.0fs)" % secs)
	Fares.start_tail(Game, city, from, rng)
	res = {}
	for i in 100: # sit still far away
		res = Fares.tail_tick(Game, Vector2(-500, -500), 1.0)
		if not res.is_empty():
			break
	check(res.has("done") and not res.done and not Game.facts.has("tail"), "tail lost when you fall behind")
	print("street events fails=", fails)
	get_tree().quit(1 if fails else 0)
