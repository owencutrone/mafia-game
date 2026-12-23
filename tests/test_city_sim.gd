extends Node
## Long city simulation: hours of traffic, cops and street moments on the real map, 400 days of storyteller cards,
## pull-overs, evidence and rumors. Looks for NaNs, cops off their roads, event pile-ups, repeats and errors.
## Run as a Driver autoload in a copy of the repo.
var fails := 0

func check(c: bool, msg: String) -> void:
	if not c:
		fails += 1
		if fails < 20: print("FAIL: ", msg)

func _ready() -> void:
	await get_tree().process_frame
	var rng := RandomNumberGenerator.new()
	rng.seed = 11
	var city := City.new()
	var view: Node2D = load("res://scripts/view/city_view.gd").new()
	view.city = city
	var segs: Array = view._road_segments()
	check(segs.size() > 20, "road segments exist")
	var tr := CityTraffic.new()
	tr.setup(segs, 7)
	var player := Vector2(60 * 48.0, 40 * 48.0)
	var vr := Rect2(player - Vector2(600, 400), Vector2(1200, 800))
	var worst_events := 0
	for i in 108000:   # 3 hours at 10 steps a second
		var sg: Dictionary = segs[(i / 600) % segs.size()]
		var tgt := Vector2(sg.lo + (sg.hi - sg.lo) * 0.5, sg.line * 48.0 + 24.0) if sg.h else Vector2(sg.line * 48.0 + 24.0, sg.lo + (sg.hi - sg.lo) * 0.5)
		player = player.move_toward(tgt, 40.0)   # drive between roads like a player would
		vr.position = player - vr.size / 2.0
		var stars := 0 if (i / 3000) % 3 == 0 else ((i / 3000) % 6)
		tr.update(0.1, player, mini(stars, 5), vr)
		worst_events = maxi(worst_events, tr.events.size())
		if i % 1000 == 0:
			for c in tr.cops:
				var p := tr.cop_pos(c)
				check(is_finite(p.x) and is_finite(p.y), "cop position finite")
				check(c.at >= c.seg.lo - 1.0 and c.at <= c.seg.hi + 1.0, "cop stays on its segment")
	check(worst_events <= 2, "street moments never pile up (%d)" % worst_events)
	check(tr.history.size() > 100, "street moments keep coming: %d" % tr.history.size())
	for i in range(1, tr.history.size()):
		if tr.history[i] == tr.history[i - 1]:
			check(false, "moment repeated back to back at %d" % i)
			break
	# a chase must not strand cops far away forever
	tr.update(0.1, player, 4, vr)
	for k in 400:
		tr.update(0.1, player, 4, vr)
	var near := 0
	for i in tr.active_cops(4):
		if tr.cop_pos(tr.cops[i]).distance_to(player) < 2500.0: near += 1
	# rail cops only patrol now (the chase itself is Pursuit), so how many happen to be near is luck of their random routes: just require one
	check(near >= 1, "patrol cops stay on the map near the player (%d near)" % near)

	# 400 days of storyteller, pull-overs, evidence, rumors
	Game.new_game("romano", "")
	Game.money = 3000
	Game._start_outfit(false)
	Game.story = 4
	var b: Dictionary = Game.facts.biz
	var last_day := {}
	var cards := 0
	var pulls := 0
	for d in 400:
		Game.day += 1
		b.heat = rng.randf_range(0.0, 90.0)
		for blk in 30:
			if Director.roll(Game, ["downtown", "docks", "suburbs"][rng.randi() % 3], rng):
				var id: String = Director.st(Game).queued.id
				check(Game.day - int(last_day.get(id, -99)) >= Director.COOLDOWN, "card %s repeated inside cooldown" % id)
				last_day[id] = Game.day
				Director.open_queued(Game)
				cards += 1
				var ch: Array = Game.facts.event_card.get("choices", [])
				check(not ch.is_empty(), "card %s has choices" % id)
				Game.money = maxi(Game.money, rng.randi_range(0, 400))
				Director.resolve(Game, rng.randi() % maxi(1, ch.size()))
				Game.facts.erase("event_card")
		if rng.randf() < 0.3 and Director.pullover(Game, rng):
			pulls += 1
			Game.money = rng.randi_range(0, 300)
			var n: int = Game.facts.event_card.choices.size()
			var line := Director.resolve(Game, rng.randi() % n)
			check(line != "", "pull-over choice gives a result")
			Game.facts.erase("event_card")
		if rng.randf() < 0.25:
			Evidence.crime(Game, ["heist", "torch", "hit", "cheat"][rng.randi() % 4], rng.randf() < 0.5)
		Evidence.end_day(Game)
		Chatter.note(Game, ["death", "betrayal", "big_win"][rng.randi() % 3], ["sal", "paulie", "nicky"][rng.randi() % 3]) if rng.randf() < 0.1 else null
		Gossip.line(["lucia", "vince", "han"][rng.randi() % 3], Game, rng)
		check(Evidence.count(Game) <= 10, "evidence board capped")
		check(is_finite(float(b.heat)) and float(b.heat) >= 0.0, "heat finite and non-negative (%s)" % str(b.heat))
		check(is_finite(float(Game.money)), "money finite")
	check(cards > 20, "storyteller produced cards: %d" % cards)
	check(pulls > 20, "pull-overs happened: %d" % pulls)
	check(Gossip._st(Game)["facts"].size() <= 60, "gossip facts capped")
	# gossip survives a JSON save/load (ints come back as floats)
	var snap: Dictionary = JSON.parse_string(JSON.stringify(Game.facts))
	var keep: Dictionary = Game.facts
	Game.facts = snap
	Game.day += 3
	for id in ["lucia", "sal", "joey", "nicky"]:
		Gossip.line(id, Game, rng)
	Gossip.record(Game, "death", "dom", "lucia")
	check(Gossip.bubble(Game, 3) is String, "bubble works after load")
	Game.facts = keep
	print("city sim: cards=%d pulls=%d moments=%d fails=%d" % [cards, pulls, tr.history.size(), fails])
	get_tree().quit(fails)
