extends Node
## Run as an autoload (Driver). Santo Perro business pacing: unlock order follows the story, story income stays far under the endgame prices,
## endgame items are a money paywall (buyable with cash), not a lock, and the nudge text fires once.
var ok := true

func check(c: bool, what: String) -> void:
	if not c:
		ok = false
		print("FAIL: ", what)

func _ready() -> void:
	await get_tree().process_frame
	Settings.text_speed = 0
	# schedule from the mission files: every feature opens in a fixed order, goods first and in chapter 1
	var first := {}
	for i in range(1, 27):
		var path := "res://content/perro/m%02d.json" % i
		if not FileAccess.file_exists(path):
			continue
		var txt := FileAccess.get_file_as_string(path)
		var re := RegEx.create_from_string('"do":\\s*"biz",\\s*"unlock":\\s*(\\[[^\\]]*\\]|"[^"]*")')
		for m in re.search_all(txt):
			for k in RegEx.create_from_string('"([a-z_]+)"').search_all(m.get_string(1)):
				var f: String = PerroBiz.ALIAS.get(k.get_string(1), k.get_string(1))
				if not first.has(f):
					first[f] = i
	check(first.get("goods", 99) <= 6, "the trailer hustle (goods) opens in chapter 1: m%s" % first.get("goods", "?"))
	check(first.get("hire", 99) <= 8, "crew opens early")
	check(first.get("fronts", 99) < first.get("deliveries", 99), "fronts before vans")
	check(first.get("turf", 0) >= 12, "turf is a chapter 3 thing")
	check(first.get("heat", 0) >= first.get("turf", 0), "heat page not before turf")
	# the cap sum over the whole story is a hard ceiling on business income
	var days := [14, 21, 17, 14]
	var total := 0
	for i in 4:
		total += int(PerroBiz.CAPS[i]) * int(days[i])
	check(total < 250000, "story business income ceiling $%d stays under comfortable ($250k)" % total)
	check(PerroBiz.CAPS[0] <= 200, "chapter 1 is a little something")
	for id in ["mansion", "yacht"]:
		check(int(Lifestyle.ITEMS[id].price) > total * 10, id + " is far above what the story can earn")
	# paywall, not lock: with the cash a story player can buy a mansion
	Game.new_game("jackson", "", false, "perro")
	Missions.reset()
	Missions.st().unlocked.append("goods")
	PerroBiz.on_unlock("goods")
	Game.money = 5000000
	var msg := Lifestyle.buy(Game, "mansion")
	check(Lifestyle.owned(Game, "mansion"), "a rich story player can buy the mansion: " + msg)
	Game.money = 10
	check(not Lifestyle.owned(Game, "yacht"), "yacht not owned for free")
	check(Lifestyle.buy(Game, "yacht") != "" and not Lifestyle.owned(Game, "yacht"), "a poor player cannot buy the yacht")
	# the nudge: once, two days after opening, only if unused
	Game.new_game("jackson", "", false, "perro")
	Missions.reset()
	Missions.st().unlocked.append("goods")
	PerroBiz.on_unlock("goods")
	var b: Dictionary = Game.facts.biz
	var n0: int = Game.text_log.size()
	PerroBiz._nudges(b, Game)
	Game.day += 3
	PerroBiz._nudges(b, Game)
	var n1: int = Game.text_log.size()
	PerroBiz._nudges(b, Game)
	check(Game.text_log.size() == n1, "the nudge fires once")
	check(n1 > n0 or not Game.people.has("kee"), "an unused feature gets a nudge")
	print("PASS" if ok else "FAILED")
	get_tree().quit(0 if ok else 1)
