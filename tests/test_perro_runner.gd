extends Node
## Santo Perro runner: a fake mission with every step kind, save and load at every step, fail three times and skip,
## branches, side missions, campaign switching, then the same runner driven through the real city and a real room.
## Run: tools/run_tests.sh test_perro_runner
var ok := true

const FAKE := {"id": "m01", "chapter": 1, "title": "Two Weeks", "story_day": 1, "scenes": {
		"kitchen": [{"place": "lucia", "tod": "day", "stage": ["you"]}, {"say": "you", "text": "Morning."}],
		"after": [{"bg": "black"}, {"say": "", "text": "Later."}]},
	"steps": [
		{"do": "set", "flags": {"began": true}, "cash": 5},
		{"do": "scene", "id": "kitchen"},
		{"do": "choice", "key": "pudge_solution", "timer": 60, "timeout": "paid", "options": [
			{"text": "Pay it.", "style": "heart", "cash": -10, "goto": "paid"},
			{"text": "Then we got a problem.", "style": "force", "hint": "Shawn steps closer.", "rel": {"moss": -5}},
			{"text": "Hidden.", "if": {"nope": true}}]},
		{"do": "fight", "cfg": {"enemies": 2}, "win": {"flags": {"won_fight": true}}},
		{"do": "go", "place": "barbershop", "text": "See the barber.", "label": "paid"},
		{"do": "go", "place": "barbershop", "room": "barber", "person": "moss", "text": "Talk to him."},
		{"do": "stealth", "cfg": {}}, {"do": "chase", "cfg": {}},
		{"do": "ride", "driver": "moss", "to": "docks", "lines": [["d", "Get in."]]},
		{"do": "mini", "game": "not_built_yet"},
		{"do": "biz", "unlock": "goods"},
		{"do": "set", "if": {"style.force": {"min": 1}}, "flags": {"mean": true}},
		{"do": "set", "gossip": "The kid pays his own way.", "proof": "clipping", "rel": {"moss": 3}},
		{"do": "scene", "id": "after"}]}
const SECOND := {"id": "m02", "chapter": 2, "title": "Pudge Problems", "story_day": 4, "requires": ["m01"], "steps": [
	{"do": "go", "place": "home", "text": "Go home."}, {"do": "fight", "cfg": {}, "on_fail": "continue", "lose": {"flags": {"beaten": true}}}]}
const SIDE := {"id": "s01", "side": true, "title": "The Card Game", "requires": ["m01"], "steps": [{"do": "mini", "game": "x"}]}


func check(c: bool, what: String) -> void:
	if not c:
		ok = false
		print("FAIL: ", what)


func _ready() -> void:
	_run.call_deferred()


func _fresh(list: Array) -> void:
	Missions.use(list)
	Game.save_slot = 3
	Game.new_game("jackson", "", false, "perro")
	Missions.ensure()


func _run() -> void:
	_rules()
	_story_memory()
	_failing()
	_away()
	_switching()
	await _on_screen()
	await _every_room()
	Missions.use([])
	Game.delete_slot(3)
	print("PERRO RUNNER TEST ", "PASS" if ok else "FAIL")
	get_tree().quit(0 if ok else 1)


func _reload() -> void: # quit and continue, exactly where you were
	var before := JSON.stringify(Game.facts.perro)
	var job := JSON.stringify(Game.job)
	Game.new_game("romano")
	check(Game.load_game(3), "load")
	check(Game.campaign == "perro" and Game.gang == "jackson", "campaign survives the save")
	Missions.ensure()
	check(str(JSON.parse_string(before)) == str(JSON.parse_string(JSON.stringify(Game.facts.perro))), "same story state after loading")
	check(job == JSON.stringify(Game.job), "same objective after loading")


func _rules() -> void:
	for m in [FAKE, SECOND]:
		_fresh([FAKE, SECOND, SIDE])
		check(Missions.problems(m).is_empty(), "%s is valid: %s" % [m.id, Missions.problems(m)])
	check(Missions.problems({"id": "x", "title": "X", "steps": [{"do": "scene", "id": "no"}, {"do": "fly"}, {"do": "choice", "options": [{"text": "a", "if": {"q": 1}}]}, {"do": "set", "goto": "lost"}]}).size() == 4, "bad files are caught")
	for pick in 2:
		_fresh([FAKE, SECOND, SIDE])
		check(Game.money == 45 and Missions.flag("began"), "set runs by itself")
		var kinds: Array = []
		while Missions.st().mission == "m01" and kinds.size() < 40:
			_reload()
			check(Missions.options().size() == 2 or Missions.step().do != "choice", "hidden option stays hidden")
			kinds.append(Missions.sim_step(pick))
		var want := ["scene", "choice", "fight", "go", "go", "stealth", "chase", "ride", "mini", "scene"]
		if pick == 0:
			want.erase("fight") # goto jumped over it
		check(kinds == want, "steps played: %s" % [kinds])
		check(Missions.flag("m01_style") == ["heart", "force"][pick], "style remembered")
		check(Missions.flag("pudge_solution") == ["heart", "force"][pick] and Missions.flag("style.force") == pick, "the pick is kept under its key")
		check(Missions.flag("mean") == (pick == 1) and Missions.flag("won_fight") == (pick == 1), "if and win effects")
		check(Missions.flag("proofs") == 1 and Missions.flag("proof.clipping") and Missions.flag("done.m01"), "proof and done")
		check(Missions.unlocked("goods") and not Missions.unlocked("law"), "business unlock")
		check(Missions.st().mission == "m02" and Game.chapter() == 2 and int(Missions.st().story_day) == 4, "next mission starts, chapter and day follow")
	# a side mission parks the main one
	check(Missions.sides() == ["s01"] and Missions.start("s01") and Missions.st().mission == "s01", "side mission starts")
	_reload()
	Missions.sim_step()
	check(Missions.st().mission == "m02" and Missions.sides().is_empty(), "main mission comes back")
	Missions.sim_step()
	Missions.sim_step(-1, false)
	check(Missions.flag("beaten") and Missions.st().ended, "losing can be part of the story; then the story ends")
	check(Missions.sim_step() == "", "nothing left to play")
	_reload()


func _story_memory() -> void:
	var heard: Array = []
	var ear := func(kind: String, _d: Dictionary): heard.append(kind)
	Game.story_event.connect(ear)
	_fresh([{"id": "m01", "chapter": 1, "title": "T", "scenes": {"s": [{"say": "", "text": "Always."}, {"say": "", "text": "Only if kind.", "if": {"style": "heart"}}]},
		"steps": [{"do": "choice", "options": [{"text": "a", "style": "heart"}]}, {"do": "choice", "options": [{"text": "b", "style": "heart", "proof": "ball"}]}, {"do": "scene", "id": "s"}, {"do": "fight", "cfg": {}}]}])
	check(Missions.reputation().title == "Who?" and Missions.shots("s").size() == 1, "nobody knows you yet, and the kind line stays out")
	Missions.sim_step(0)
	Missions.sim_step(0)
	check(Missions.reputation().title == "Moss's new guy" and Missions.shots("s").size() == 2, "the city noticed, and the kind line plays")
	check(not Missions.enough_proof(), "one proof is not enough")
	Missions.apply({"proof": "silence"})
	check(Missions.enough_proof(), "two proofs are")
	Missions.sim_step()
	Missions.sim_step(-1, false)
	Game.story_event.disconnect(ear)
	check(heard == ["mission_started", "choice", "proof", "choice", "reputation", "proof", "failed"], "events: %s" % [heard])
	check(Missions.problems({"id": "m09", "title": "T", "steps": [{"do": "set", "proof": "nope"}]}).size() == 1, "unknown proof is caught")
	# the debug console
	check(not PerroConsole.allowed(), "console is off for players")
	PerroConsole.run("mission m01 2")
	check(int(Missions.st().step) == 2, "console jumps to a step")
	PerroConsole.run("choice pudge_solution heart")
	PerroConsole.run("money 1234")
	check(Missions.flag("pudge_solution") == "heart" and Game.money == 1234, "console sets things")
	for bad in ["", "mission", "mission zz", "go nowhere", "proof x", "style x 1", "banana"]:
		PerroConsole.run(bad)
	PerroConsole.run("win")
	check(int(Missions.st().step) == 3, "console plays a step")


func _failing() -> void:
	_fresh([FAKE])
	check(Missions.day_label() == "DAY 1 OF 14", "day label")
	Missions.sim_step()
	Missions.time_out()
	check(int(Missions.st().step) == 4 and not Missions.flag("pudge_solution"), "a timed choice can run out")
	Missions.apply({"flags": {"edie_dead": true}, "day": 17})
	check(Missions.day_label() == "DAY 3 SINCE THE FIRE", "day label after the fire")
	_fresh([SECOND.merged({"requires": [], "steps": [{"do": "fight", "cfg": {"enemies": 4}}, {"do": "go", "place": "home", "text": "Home."}]}, true)])
	Missions.finish_action(true)
	check(int(Missions.st().step) == 0, "a result nobody launched is ignored")
	check(Missions.cfg().is_empty(), "no cfg outside a mission fight")
	for i in 3:
		check(not Missions.can_skip(), "no skip before the third loss")
		Missions.skip_action()
		Missions.sim_step(-1, false)
		check(int(Missions.st().step) == 0 and int(Missions.st().fails) == i + 1 and Missions.st().lost != "", "loss %d restarts the step and says why" % (i + 1))
		_reload()
	check(Missions.can_skip(), "skip offered after three")
	Missions.skip_action()
	check(int(Missions.st().step) == 1 and int(Missions.st().fails) == 0 and Missions.flag("m02_skipped"), "skipped and moved on")


## "away_<id>" empties their usual spot, a step that names them still finds them, and clearing it brings them back.
func _away() -> void:
	_fresh([{"id": "m01", "chapter": 1, "title": "Gone", "steps": [
		{"do": "go", "place": "home", "text": "Go home."},
		{"do": "set", "flags": {"away_moss": true}},
		{"do": "go", "place": "home", "text": "Stay home."},
		{"do": "go", "place": "barbershop", "room": "barber", "person": "moss", "text": "See Moss."}]}])
	var here := func() -> bool:
		var room: Dictionary = Interiors.ROOMS.barber.duplicate()
		room.people = {"moss": Interiors.ROOMS.barber.people.get("moss", room.spawn)}
		Missions.place_people(room, "barber")
		return room.people.has("moss")
	check(here.call() and not Missions.away("moss"), "Moss is in his shop")
	Missions.advance()
	_reload()
	check(Missions.away("moss") and not here.call(), "away: the shop is empty, also after a load")
	Missions.advance()
	check(here.call(), "a step that asks for him still finds him")
	Missions.st().step = 0
	Missions.apply({"flags": {"away_moss": false}})
	check(here.call(), "back again")


func _switching() -> void:
	Game.new_game("romano")
	check(Game.campaign == "santoro" and not Game.is_perro() and Game.location == "kitchen" and not Game.facts.has("perro"), "the old campaign is untouched")
	Game.save_slot = 3
	Game._write_safely(Game.slot_path(3), JSON.stringify({"gang": "romano", "money": 12}))
	Game.new_game("jackson", "", false, "perro")
	check(Game.PEOPLE.moss.name != "" and Game.dormant("sal") and Game.HERO.short == "Shawn" and City.PLACE_DEFS.barbershop.name == "Moss's Barbershop", "perro cast and places are live")
	check(Game.load_game(3) and Game.campaign == "santoro" and Game.gang == "romano", "old saves are santoro")
	check(not Game.PEOPLE.has("moss") and not Game.dormant("sal") and Game.HERO.short == "Rocco" and City.PLACE_DEFS.barbershop.name != "Moss's Barbershop" and City.STREET_PEOPLE.has("nicky"), "switching back restores everything")


## The driver plays it: scene, choice, drive to the door, walk in, talk, stub fight, retry card, the end card.
func _on_screen() -> void:
	Engine.max_fps = 30 # headless runs uncapped, and the driver waits in real time
	Engine.time_scale = 4.0
	_fresh([{"id": "m01", "chapter": 1, "title": "Two Weeks", "scenes": FAKE.scenes, "steps": [
		{"do": "scene", "id": "kitchen"},
		{"do": "choice", "options": [{"text": "A", "style": "heart"}, {"text": "B", "style": "force"}]},
		{"do": "go", "place": "barbershop", "text": "See the barber."},
		{"do": "go", "place": "barbershop", "room": "barber", "person": "kee", "text": "Talk to him."},
		{"do": "fight", "cfg": {}}, {"do": "ride", "driver": "moss", "to": "docks"}, {"do": "scene", "id": "after"}]}])
	get_tree().change_scene_to_file("res://scenes/city.tscn")
	await _until(func(): return int(Missions.st().step) == 2, "scene and choice")
	check(Missions.flag("m01_style") == "force", "picked the second option")
	var city = get_tree().current_scene
	check(Game.job.place == "barbershop" and Game.job.text == "See the barber." and Game.knows_district(city.city.district_key(city.city.places.barbershop.door / City.BLOCK)), "objective points at the shop")
	city.view.player_pos = city.view.tile_center(city.city.places.barbershop.door)
	await _until(func(): return int(Missions.st().step) == 3, "arriving counts")
	city._open_place("barbershop")
	await _until(func(): return get_tree().current_scene != null and "room" in get_tree().current_scene, "walked in")
	await get_tree().process_frame
	var room = get_tree().current_scene
	check(room.room.people.has("kee"), "the person you need is there")
	room._talk("kee")
	await _until(func(): return Missions.st().ended and Missions.st().has("end_card"), "fight, ride and last scene")
	check(Game.location == "" and Missions.flag("done.m01"), "the ride took you outside and the mission is done")


## Every place you can walk into opens, shows nobody from the other campaign, and never falls over.
func _every_room() -> void:
	var done := {}
	var places: Dictionary = City.new().places
	for pid in places:
		var rid: String = places[pid].interior
		if rid == "" or done.has(rid):
			continue
		done[rid] = true
		Game.location = rid
		get_tree().change_scene_to_file("res://scenes/interior.tscn")
		await get_tree().process_frame
		await get_tree().process_frame
		var sc = get_tree().current_scene
		check(sc != null and "room" in sc and sc.room.people.keys().all(func(id): return not Game.dormant(id)), "room %s opens clean" % rid)
	check(done.size() > 10, "rooms walked: %d" % done.size())
	Game.location = ""


func _until(done: Callable, what: String) -> void:
	for i in 700:
		if done.call():
			return
		for n in get_tree().get_nodes_in_group("perro_pick"): # the Santo Perro choice and retry cards
			n.picked.emit(mini(1, n.count - 1))
		for c in get_tree().get_nodes_in_group("cutscene"):
			if c._asking:
				c.pick(mini(1, c._choices.get_child_count() - 1))
			else:
				c.advance()
		if i % 5 == 0 and get_tree().current_scene != null and Missions.step().get("do", "") == "ride":
			Input.parse_input_event(_key(KEY_SPACE, i % 10 == 0))
		await get_tree().process_frame
	check(false, "timed out: %s (step %s)" % [what, Missions.st().step])


func _key(k: Key, down: bool) -> InputEventKey:
	var e := InputEventKey.new()
	e.keycode = k
	e.physical_keycode = k
	e.pressed = down
	return e
