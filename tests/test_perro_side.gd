extends Node
## Santo Perro side content: the 11 side missions play through the real runner (all styles), are offered by their giver,
## return to the story step they interrupted, and pay the flags the main story reads. Also Tre's texts, voicemails, the
## five radio stations, the street barks and the new audio files.
## Run: tools/run_tests.sh perro_side
const SIDES := ["s01", "s02", "s03", "s04", "s05", "s06", "s07", "s08", "s09", "s10", "s11"]
const PAYOFF := {"s01": "pudge_driver", "s02": "edie_last_memory", "s03": "rec_open", "s04": "side_dice", "s05": "soup_restaurant", "s06": "sweetheart",
	"s07": "club_vip", "s08": "dbo_generous", "s09": "nellie_trust", "s10": "side_vaughn", "s11": "lowrider"}
var ok := true


func check(c: bool, what: String) -> void:
	if not c:
		ok = false
		print("FAIL: ", what)


func _ready() -> void:
	_run.call_deferred()


func _fresh() -> void:
	Game.save_slot = 3
	Game.new_game("jackson", "", false, "perro")
	Missions.ensure()


## Mark every main mission the side mission waits for as done (they are other threads' files, so the ids may not exist yet).
func _unlock(id: String) -> void:
	for a: String in Missions.all()[id].get("after", []):
		if not a in Missions.st().done:
			Missions.st().done.append(a)


func _run() -> void:
	_files()
	_play()
	_offers()
	_texts()
	_radio()
	_barks()
	_audio()
	Game.delete_slot(3)
	print("PERRO SIDE TEST ", "PASS" if ok else "FAIL")
	get_tree().quit(0 if ok else 1)


func _files() -> void:
	_fresh()
	check(SideContent.ids() == SIDES, "all eleven side missions exist: %s" % [SideContent.ids()])
	for id in SIDES:
		var m: Dictionary = Missions.all().get(id, {})
		check(Missions.problems(m).is_empty(), "%s: %s" % [id, Missions.problems(m)])
		check(m.get("side", false) and Game.PEOPLE.has(str(m.get("giver", ""))), "%s has a giver" % id)
		check(str(m.get("ask", "")) != "" and str(m.get("offer", "")) != "", "%s has an ask and an offer" % id)
		check(m.get("after", []).all(func(a): return (a as String).length() == 3 and a.begins_with("m")), "%s waits for main missions only" % id)
		var home := false # a player can only start it by talking to the giver, so the giver must stand in some place
		for pid: String in Waypoint.shared_city().places:
			if str(m.giver) in Waypoint.shared_city().places[pid].people:
				home = true
		check(home, "%s: giver %s stands in no place, so the mission can never be started" % [id, m.giver])
		var used: Array = m.steps.filter(func(s): return s.do == "scene").map(func(s): return s.id)
		for s: String in m.scenes:
			check(s in used, "%s never shows the scene %s" % [id, s])
			for sh: Dictionary in m.scenes[s]:
				check(not sh.has("say") or str(sh.get("text", "")).strip_edges() != "", "%s %s has an empty line" % [id, s])
				check(not sh.has("say") or sh.say in ["", "you"] or Game.PEOPLE.has(sh.say), "%s %s: nobody called %s" % [id, s, sh.get("say", "")])
				for who in sh.get("stage", []):
					check(who == "you" or Game.PEOPLE.has(who), "%s %s: nobody called %s on stage" % [id, s, who])
		for st: Dictionary in m.steps:
			if st.do == "mini":
				var p := "res://scripts/ui/mini/%s.gd" % st.game
				check(ResourceLoader.exists(p) and load(p).get_script_method_list().any(func(x): return x.name == "play_mission"), "%s: mini-game %s is live" % [id, st.game])
		check(m.steps.any(func(s): return s.do == "choice" and s.options.size() == 3), "%s has a three-way choice" % id)
		check(Perro.leaks(JSON.stringify(m)).is_empty(), "%s names the old family: %s" % [id, Perro.leaks(JSON.stringify(m))])


func _play() -> void:
	for style in ["force", "finesse", "heart", "random"]:
		for id in SIDES:
			_fresh()
			_unlock(id)
			var main := str(Missions.st().mission)
			var step_before := int(Missions.st().step)
			var cash := Game.money
			check(Missions.start(id), "%s starts" % id)
			check(Missions.st().parked.mission == main, "%s parks the story" % id)
			var guard := 0
			while Missions.st().mission == id and guard < 200:
				guard += 1
				var d := Missions.step()
				var pick := -1
				if d.do == "choice" and style != "random":
					for i in Missions.options().size():
						if Missions.options()[i].get("style", "") == style:
							pick = i
				Missions.sim_step(pick)
			check(id in Missions.st().done, "%s finishes (%s)" % [id, style])
			check(Missions.st().mission == main and int(Missions.st().step) == step_before, "%s hands back the story at step %d" % [id, step_before])
			check(Missions.flag(PAYOFF[id]), "%s pays %s" % [id, PAYOFF[id]])
			check(Game.money - cash <= 600 and Game.money - cash >= -200, "%s keeps to the money scale (%d)" % [id, Game.money - cash])
	_fresh()
	_unlock("s10")
	Missions.start("s10")
	for i in 40:
		var d := Missions.step()
		if d.is_empty():
			break
		var pick := -1
		if d.do == "choice":
			for j in Missions.options().size():
				if Missions.options()[j].get("style", "") == "heart":
					pick = j
		Missions.sim_step(pick)
	check(Missions.flag("vaughn_file") == "all", "Vaughn's file remembers what you told him")


func _offers() -> void:
	_fresh()
	check(SideContent.offers("pudge").is_empty(), "nothing is offered before its story has happened")
	Missions.st().done.append_array(["m01", "m02", "m03"])
	check(SideContent.offers("pudge") == ["s01"], "Pudge offers his girl's surgery")
	var r := Game.talk("pudge")
	check(r.options.any(func(o): return o[1] == "side:s01"), "the offer is on his talk menu")
	check(not SideContent.offers("edie").is_empty() and not SideContent.offers("rayray").is_empty(), "Edie and Ray-Ray offer too")
	var go := Game.talk("pudge", "side:s01")
	check(Missions.st().mission == "s01" and go.text != "", "picking it starts the mission and Pudge says why")
	check(SideContent.busy() and SideContent.offers("rayray").is_empty(), "one side mission at a time")
	_fresh()
	Missions.st().done.append("m01")
	check(SideContent.offers("edie") == ["s02"], "Edie's card game is open in chapter one")
	Missions.st().flags["edie_dead"] = true
	check(SideContent.offers("edie").is_empty(), "and gone once she is")
	_fresh()
	Missions.st().done.append_array(["m01", "m02", "m03"])
	Game.people.pudge.alive = false
	check(SideContent.offers("pudge").is_empty(), "nobody offers from the grave")


func _texts() -> void:
	_fresh()
	var before := Game.text_log.size()
	Missions.st().done.append("m01")
	SideContent.after_done("m01")
	var sent := Game.text_log.slice(before)
	check(sent.any(func(t): return t.id == "tre") and sent.any(func(t): return t.id == "edie" and str(t.text).begins_with("VOICEMAIL")), "Tre texts and Edie leaves a voicemail after mission 1")
	SideContent.after_done("m01")
	check(Game.text_log.size() == before + sent.size(), "each text is sent once")
	for t: Dictionary in SideContent.texts():
		check(Game.PEOPLE.has(t.from), "text %s is from a cast member" % t.id)
		check(t.text == t.text.to_ascii_buffer().get_string_from_ascii(), "%s is plain ASCII (the phone font has no emoji)" % t.id)
		if t.from == "tre":
			check(t.text == t.text.to_upper(), "%s is ALL CAPS" % t.id)
		check(Perro.leaks(str(t.text)).is_empty(), "%s names the old family" % t.id)
	var tre := SideContent.texts().filter(func(t): return t.from == "tre")
	check(tre.size() >= 15, "Tre texts all through the story (%d)" % tre.size())
	Game.people.tre.alive = false
	before = Game.text_log.size()
	SideContent.after_done("m02")
	check(Game.text_log.size() == before or not Game.text_log.slice(before).any(func(t): return t.id == "tre"), "the dead do not text")
	_fresh()
	_unlock("s01")
	before = Game.text_log.size()
	Missions.st().done.append("m03")
	SideContent.after_done("m03")
	check(Game.text_log.slice(before).any(func(t): return t.id == "pudge" and str(t.text).begins_with("Come by")), "Pudge texts when his side mission opens")


func _radio() -> void:
	_fresh()
	var st := Radio.stations()
	check(st.size() == 5, "five Santo Perro stations")
	var rng := RandomNumberGenerator.new()
	rng.seed = 5
	Game.facts["radio"] = -1
	for i in 5:
		check(Radio.tune(Game).begins_with("Radio:"), "tune %d" % i)
		for k in 30:
			var l := Radio.line(Game, rng)
			check(l != "" and Perro.leaks(l).is_empty(), "station %d speaks clean: %s" % [i, l])
	check(Radio.tune(Game) == "Radio off.", "cycles off")
	Game.facts["radio"] = 4
	check(Radio.name_of(st[4]) != "THE BOOKKEEPER", "the static has no name before The Glades")
	Missions.st().done.append("m21")
	check(Radio.name_of(st[4]) == "THE BOOKKEEPER", "and is named after it")
	Game.facts["radio"] = -1
	Audio.radio_station("")


func _barks() -> void:
	_fresh()
	var rng := RandomNumberGenerator.new()
	rng.seed = 9
	check(PerroBarks.remembered().is_empty(), "nobody has heard of you yet")
	for f in ["jackson", "hernandez", "kim", "ocampo", "romano", ""]:
		for i in 12:
			var l := PerroBarks.street(f, "The Terrace", rng)
			check(l != "" and Perro.leaks(l).is_empty(), "street bark for '%s': %s" % [f, l])
	Missions.st().style = {"force": 3, "finesse": 0, "heart": 0}
	check(PerroBarks.remembered().size() >= 5, "the street talks about a Force player")
	Missions.st().style = {"force": 0, "finesse": 0, "heart": 4}
	check(PerroBarks.remembered().any(func(l): return "Pudge" in l or "plate" in l), "and a Heart player")
	Missions.st().flags["pudge_solution"] = "force"
	check(PerroBarks.remembered().any(func(l): return "leaned on Pudge" in l), "and what you did to Pudge")
	check(Perro.leaks(JSON.stringify(PerroBarks.data())).is_empty(), "barks name the old family")
	check(Perro.leaks(JSON.stringify(Perro.load_json("radio"))).is_empty(), "radio names the old family")


func _audio() -> void:
	for f in ["radio_wave", "radio_calle", "radio_reef", "radio_reverend", "radio_static", "feast_song", "edie_motif"]:
		check(ResourceLoader.exists("res://assets/audio/music/%s.ogg" % f), "%s.ogg is imported" % f)
	check(Audio.has_method("edie_motif") and Audio.has_method("feast_song") and Audio.has_method("radio_station"), "Audio has the new calls")
	Audio.radio_station("wave")
	check(Audio.radio_on(), "a station plays")
	Audio.radio_station("")
	check(not Audio.radio_on(), "and stops")
	Audio.feast_song()
	Audio.feast_song_stop()
