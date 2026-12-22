extends Node
## Gossip: rumors spread along relationships, are told once in each person's voice, relationships drift. Needs the Driver autoload.
var fails := 0

func check(cond: bool, msg: String) -> void:
	if not cond:
		fails += 1
		print("FAIL: ", msg)

func _ready() -> void:
	Game.new_game("romano", "wheelman")
	Game.day = 5
	Gossip.record(Game, "beat_up", "nicky", "paulie")
	check(Gossip.line("paulie", Game) != "" and Gossip.line("paulie", Game) == "", "told once, then nothing new")
	check(Gossip.line("nicky", Game) == "", "nobody gossips to a person about themselves")
	Game.day = 12
	var knowers := 0
	for id in Game.PEOPLE:
		if Gossip._st(Game)["facts"][0]["known"].has(id): knowers += 1
	check(Gossip._st(Game)["facts"][0]["known"].size() == 1, "no spread before tick")
	Gossip.tick(Game)
	knowers = Gossip._st(Game)["facts"][0]["known"].size()
	check(knowers > 2, "rumor spread to others (%d)" % knowers)
	Gossip.tick(Game); Gossip.tick(Game)
	check(Gossip._st(Game)["last_day"] == 12, "tick is idempotent")
	# voices differ
	var lines := {}
	for id in ["lucia", "sal", "joey", "angie", "vince", "ray"]:
		Gossip.record(Game, "death", "dom", id)
		lines[id] = Gossip.line(id, Game)
		check(lines[id] != "" and "Father Dom is dead" in lines[id], "%s repeats the news" % id)
	check(lines["lucia"] != lines["sal"], "voices differ")
	# chatter events import; wealth starts a rumor
	Chatter.note(Game, "betrayal", "vince")
	Game.money = 500000
	Gossip.tick(Game)
	var kinds := []
	for f in Gossip._st(Game)["facts"]: kinds.append(f["kind"])
	check("betrayal" in kinds and "rich" in kinds, "events and wealth become rumors: %s" % str(kinds))
	check(Gossip.mood("nicky", Game) in Gossip.MOODS, "mood is valid")
	# relationships drift over a long time, and make rumors
	var before: String = Gossip._st(Game)["rels"]["danny|sujin"]
	Game.day = 400
	Gossip.tick(Game)
	Game.day = 414
	Gossip.tick(Game)
	check(Gossip._st(Game)["facts"].size() <= 60, "fact list capped")
	# passers-by mutter about your money, stable per walker and day
	Game.reps = {"kim": 0}
	var said := 0
	for w in 60:
		var b := Gossip.bubble(Game, w)
		check(b == Gossip.bubble(Game, w), "bubble stable")
		if b != "": said += 1
	check(said > 5 and said < 45, "some but not all walkers talk (%d)" % said)
	# frame budget: a frame of bubbles for 200 walkers, and a 14-day catch-up, stay cheap
	var t0 := Time.get_ticks_usec()
	for frame in 60:
		for w in 200:
			Gossip.bubble(Game, w)
	var per_frame := float(Time.get_ticks_usec() - t0) / 60.0
	check(per_frame < 1500.0, "bubbles cost %.0f us per frame" % per_frame)
	Game.day += 14
	t0 = Time.get_ticks_usec()
	Gossip.tick(Game)
	check(Time.get_ticks_usec() - t0 < 60000, "14-day catch-up under 60 ms (%d us)" % (Time.get_ticks_usec() - t0))
	print("gossip: ", before, " -> ", Gossip._st(Game)["rels"]["danny|sujin"], " fails=", fails)
	get_tree().quit(fails)
