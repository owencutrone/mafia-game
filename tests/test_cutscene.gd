extends Node
## Cutscene system: content is valid, choices change relationships, skipping changes nothing but still moves time,
## and lifts progress through a friend's conversations. Run as a Driver autoload in a copy of the repo.
var ok := true

func check(c: bool, what: String) -> void:
	if not c:
		ok = false
		print("FAIL: ", what)

const KEYS := ["name", "who", "place", "tod", "caption", "stage", "bg", "cast", "say", "text", "ask", "title", "sub", "fade", "time", "sfx"]

func validate(shots: Array, where: String) -> void:
	for s: Dictionary in shots:
		for k: String in s:
			check(k in KEYS, "%s: unknown shot key %s" % [where, k])
		if s.has("say"):
			check(s.say == "" or s.say == "cab" or s.say == "you" or Game.PEOPLE.has(s.say), "%s: unknown speaker %s" % [where, s.say])
			check(s.has("text"), where + ": say without text")
		for id: String in s.get("cast", []):
			check(id == "cab" or Game.PEOPLE.has(id), "%s: unknown cast %s" % [where, id])
		for o: Dictionary in s.get("ask", []):
			for id: String in o.get("rel", {}):
				check(Game.PEOPLE.has(id), "%s: unknown rel id %s" % [where, id])
			validate(o.get("reply", []), where + " reply")

func _ready() -> void:
	await get_tree().process_frame
	Settings.text_speed = 0
	var d: Dictionary = Game.content.cutscenes
	check(not d.is_empty(), "content/cutscenes.json loaded")
	for id: String in d.rides:
		check(Game.PEOPLE.has(id), "ride person exists: " + id)
		for i in d.rides[id].size():
			validate(d.rides[id][i], "ride %s %d" % [id, i])
	for i in d.cab.size(): validate(d.cab[i], "cab %d" % i)
	for i in d.transit.size(): validate(d.transit[i], "transit %d" % i)
	for g: String in d.moments:
		for k: String in d.moments[g]:
			validate(d.moments[g][k], "moment %s.%s" % [g, k])
	for g: String in ["romano", "kim", "hernandez"]:
		check(d.moments.heist_start.has(g), "heist_start for " + g)
		check(not d.rides.is_empty(), "rides")
	for p: String in ["top_family", "kingpin", "retire", "escape"]:
		check(d.moments.ending.has(p), "ending scene " + p)

	Game.new_game("romano", "wheelman")
	# 1) pick the first option: Tony likes you more, time is reported
	var rel0: int = Game.people.tony.rel
	var shots: Array = d.rides.tony[0].duplicate(true)
	shots.append({"time": 0.5})
	var holder := {}
	var run := func(): holder.res = await Cutscene.play(self, shots, {"to": "Pier 9"})
	run.call()
	await _drive(false)
	check(holder.has("res"), "scene finished")
	check(not holder.res.skipped, "not skipped")
	check(is_equal_approx(holder.res.hours, 0.5), "time reported")
	check(Game.people.tony.rel != rel0, "choice changed Tony's feelings")
	# 2) skip right away: nothing changes, time still reported
	holder.clear()
	rel0 = Game.people.tony.rel
	run.call()
	await get_tree().process_frame
	await get_tree().process_frame
	get_tree().get_first_node_in_group("cutscene").skip()
	var until := Time.get_ticks_msec() + 4000 # the fade-out is a timed tween, so wait in real time, not frames
	while not holder.has("res") and Time.get_ticks_msec() < until:
		await get_tree().process_frame
	check(holder.has("res") and holder.res.skipped, "skip ends the scene")
	check(Game.people.tony.rel == rel0, "skipping applies no choice")
	check(is_equal_approx(holder.res.hours, 0.5), "skip still reports the time")
	# 3) lifts: needs a met friend of your gang, advance through conversations, one per day
	for id: String in Game.people:
		Game.people[id].met = false
	check(Rides.lift_candidates(Game).is_empty(), "nobody you haven't met gives lifts")
	Game.people.tony.met = true
	check(Rides.lift_candidates(Game) == ["tony"], "met friend can give a lift")
	var r := await _lift()
	check(int(Game.facts.rides.get("tony", 0)) == 1, "first lift counted: " + str(Game.facts.get("rides")))
	check(Rides.lift_candidates(Game).is_empty(), "only one lift a day")
	Game.day += 1
	await _lift()
	check(int(Game.facts.rides.tony) == 2, "second lift counted")
	Game.day += 1
	check(Rides.lift_candidates(Game).is_empty(), "no conversations left")
	# 4) a moment plays once when asked to
	var pl := {"v": false}
	var m := func(): pl.v = await Rides.play_moment(Game, self, "boss_intro", "sal", "intro_sal")
	m.call()
	await _drive(false)
	check(pl.v, "boss intro played")
	var again: bool = await Rides.play_moment(Game, self, "boss_intro", "sal", "intro_sal")
	check(not again, "boss intro plays once")
	print("PASS: cutscenes" if ok else "FAILED")
	get_tree().quit(0 if ok else 1)

## Plays a lift using the real picker with a fixed roll, advancing lines and picking option 0.
func _lift() -> Dictionary:
	var holder := {}
	var f := func(): holder.res = await Rides.play_ride(Game, self, "taxi", "Pier 9")
	# the 60% roll is random: retry until the friend shows up (cab scenes are skipped immediately)
	for attempt in 40:
		holder.clear()
		f.call()
		await _drive(false)
		if holder.get("res", {}).get("who", "") != "":
			return holder.res
		Game.facts.erase("ride_day")
	return {}

func _drive(skip_it: bool) -> void:
	for i in 400:
		await get_tree().process_frame
		var cs: Cutscene = get_tree().get_first_node_in_group("cutscene")
		if cs == null:
			if i > 5: return
			continue
		if cs._asking:
			cs.pick(0)
		else:
			cs.advance()
