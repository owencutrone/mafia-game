class_name Missions
extends RefCounted
## Santo Perro mission runner (rules only, no drawing; scripts/world/mission_driver.gd plays the steps on screen).
## One file per mission: content/perro/m01.json ... (side missions: any id with "side": true, started with start()).
##
## MISSION  {"id", "chapter", "title", "story_day", "requires": [ids], "side": false, "on_fail": "retry_step",
##           "scenes": {"pudge_table": [Cutscene shots]}, "steps": [...]}
##           Any shot in a scene can carry [if], so one scene can say different things to different players.
## STEPS    go     {place, text, [room], [person], [title]}  arrive at the door; with room: walk in; with room + person: talk to them there
##          scene  {id}                      shots from this file's "scenes" (Cutscene format; "say": "you" is Shawn)
##          choice {options: [{text, style, hint, goto, if, value, + effects}], [prompt: {say, text}], [key: "pudge_solution"]}
##                 key remembers the pick for good: flag("pudge_solution") is the option's value, or its style.
##                 [timer: 60, timeout: "label"]  running out of time jumps to the label (the choice card draws the clock)
##          fight / stealth / chase {cfg, [text]}   mini {game, cfg}
##          ride   {driver, to, [lines: [["d"|"y", text]]]}
##          biz    {unlock: "goods" | [..]}
##          set    {effects}
## ANY step [label] a name goto can jump to, [goto] where to go after it ("end" finishes), [if] {flag: value | {min} | {max}}, else skipped.
## Action steps also take win {effects, goto}, lose {effects, goto}, on_fail "retry_step" | "continue" (losing is part of the story).
## EFFECTS  flags {}, style "force|finesse|heart", cash, label, rel {id: n}, rep {gang: n}, gossip "", remember "", proof "",
##          text [from, words], call [from, words], hours, sleep true, day n (story day), kill id, know [district letters], vehicle, at {place, [room]}
##
## The flag "away_<id>": true takes a person out of their usual rooms and off the street until it is set to false.
##
## State is Game.facts.perro and is saved at every step. JSON turns ints into floats, so read numbers through int().

## Changes are announced on Game.story_event(kind, data).

const DIR := "res://content/perro/"
## The three proofs, in Owen's words. Two of the three are enough.
const PROOFS := {
	"clipping": {"title": "The Clipping", "text": "Gianni DeLuca near the ambush site, 2001."},
	"silence": {"title": "The Silence", "text": "Gianni said something only the killer would know."},
	"ball": {"title": "The Ball", "text": "The signed football, dated the week of the murder."},
}
const PROOFS_NEEDED := 2
## Reputation is a title and a sentence, never a number.
const REPUTATION := {
	"unknown": {"title": "Who?", "text": "The corner store still doesn't know your name."},
	"moss_new_guy": {"title": "Moss's new guy", "text": "People are starting to say your name."},
	"known": {"title": "Shawn Price. The one who...", "text": "The city whispers when you walk past."},
	"saint": {"title": "The Terrace Saint", "text": "The whole city knows you now."},
}
const STYLES := ["force", "finesse", "heart"]
const ACTIONS := ["fight", "stealth", "chase", "mini"]
const KINDS := ["go", "scene", "choice", "fight", "stealth", "chase", "ride", "mini", "biz", "set"]
const SKIP_AFTER := 3 ## losses before "Skip this" is offered
## Scenes that play an action. One is live once its script has `const PERRO := true`; until then the step wins itself.
## The scene reads Missions.cfg(), then calls Missions.finish_action(ok, {"why": "..."}) and Missions.leave(get_tree()).
const ACTION_SCENES := {
	"fight": ["res://scenes/street_fight.tscn", "res://scripts/street_fight.gd"],
	"stealth": ["res://scenes/heist.tscn", "res://scripts/heist.gd"],
	"chase": ["res://scenes/chase.tscn", "res://scripts/chase.gd"],
}
## A mini-game is live once scripts/ui/mini/<game>.gd has `static func play_mission(parent, cfg) -> Dictionary` ({ok, why, flags}).
const MINI_DIR := "res://scripts/ui/mini/"

static var _files := {} # id -> mission, read once
static var _test := {} # missions given by use(); replaces the files
static var _live := false # an action has been launched and not finished
static var _moved := false # an "at" effect moved the player: the driver reloads the right scene


# ---------- content ----------
static func all() -> Dictionary:
	if not _test.is_empty():
		return _test
	if _files.is_empty() and DirAccess.dir_exists_absolute(DIR):
		var re := RegEx.create_from_string("^[ms]\\d+\\w*\\.json$")
		for f in DirAccess.get_files_at(DIR):
			if re.search(f) == null:
				continue
			var m = JSON.parse_string(FileAccess.get_file_as_string(DIR + f))
			if m is Dictionary and m.has("id"):
				_files[str(m.id)] = m
			else:
				push_error("Missions: %s is not a valid mission file" % f)
	return _files


## Tests: play these missions instead of the files. use([]) goes back to the files.
static func use(list: Array) -> void:
	_test = {}
	for m: Dictionary in list:
		_test[str(m.id)] = m


static func mission(id := "") -> Dictionary:
	return all().get(id if id != "" else str(st().mission), {})


static func title_of(id: String) -> String:
	return str(all().get(id, {}).get("title", ""))


# ---------- state ----------
static func st() -> Dictionary:
	if not Game.facts.has("perro"):
		Game.facts.perro = {"mission": "", "step": 0, "done": [], "style": {"force": 0, "finesse": 0, "heart": 0}, "proofs": [], "flags": {},
			"fails": 0, "lost": "", "unlocked": [], "gossip": [], "story_day": 1, "parked": {}, "carded": "", "ended": false}
	return Game.facts.perro


static func reset() -> void:
	_live = false
	_moved = false


## The step the player is on, {} between missions.
static func step() -> Dictionary:
	var steps: Array = mission().get("steps", [])
	var i := int(st().step)
	return steps[i] if i >= 0 and i < steps.size() else {}


## Story memory. Plain names are flags (missing = false). Also: "style.force", "style" (most used), "proofs" (count),
## "proof.x", "done.m03", "rel.kee", "alive.tre".
static func flag(k: String):
	var s := st()
	var tail := k.get_slice(".", 1)
	match k.get_slice(".", 0):
		"proofs": return s.proofs.size()
		"style":
			if tail != k:
				return int(s.style.get(tail, 0))
			var best := "force"
			for x in STYLES:
				if int(s.style[x]) > int(s.style[best]):
					best = x
			return best
		"proof": return tail in s.proofs
		"done": return tail in s.done
		"rel": return int(Game.people.get(tail, {}).get("rel", 0))
		"alive": return bool(Game.people.get(tail, {}).get("alive", false))
	return s.flags.get(k, false)


## {id, title, text}: what the city calls you now. A mission can force one with the flag "reputation".
static func reputation() -> Dictionary:
	var id := str(flag("reputation"))
	if not REPUTATION.has(id):
		var picks := 0
		for x in STYLES:
			picks += int(st().style[x])
		match Game.chapter():
			1: id = "moss_new_guy" if picks >= 2 else "unknown"
			2: id = "moss_new_guy"
			3: id = "known"
			_: id = "saint"
	return {"id": id}.merged(REPUTATION[id])


static func _check_reputation() -> void:
	var r := reputation()
	if str(st().get("rep_shown", "unknown")) != r.id:
		st().rep_shown = r.id
		Game.story_event.emit("reputation", r)


static func enough_proof() -> bool:
	return st().proofs.size() >= PROOFS_NEEDED


static func passes(cond: Dictionary) -> bool:
	for k: String in cond:
		var have = flag(k)
		var want = cond[k]
		if want is Dictionary:
			var n := float(have) if (have is int or have is float or have is bool) else 0.0
			if n < float(want.get("min", -INF)) or n > float(want.get("max", INF)):
				return false
		elif (have is int or have is float) and (want is int or want is float):
			if float(have) != float(want):
				return false
		elif typeof(have) != typeof(want) or have != want:
			return false
	return true


## "DAY 9 OF 14" follows the missions, not the clock. Once the flag "edie_dead" is set it counts up from the fire.
static func day_label() -> String:
	var n := int(st().story_day)
	return "DAY %d SINCE THE FIRE" % maxi(0, n - 14) if flag("edie_dead") else "DAY %d OF 14" % n


static func unlocked(feature: String) -> bool:
	return feature in st().unlocked


# ---------- moving through a mission ----------
## Begin a mission. A side mission parks the main one and hands back to it when it ends.
static func start(id: String) -> bool:
	var m := mission(id)
	if m.is_empty() or id == "":
		return false
	var s := st()
	if m.get("side", false) and s.mission != "" and s.parked.is_empty():
		s.parked = {"mission": s.mission, "step": s.step, "fails": s.fails, "lost": s.lost}
	s.mission = id
	s.ended = false
	s.erase("end_card")
	if not m.get("side", false):
		Game.facts.chapter = int(m.get("chapter", 1))
		Game.facts.card_shown = Game.facts.chapter # the old chapter cards stay out of it
		s.story_day = int(m.get("story_day", s.story_day))
	Game.story_event.emit("mission_started", {"id": id, "title": str(m.get("title", ""))})
	_check_reputation()
	_goto(0)
	if not m.get("side", false):
		PerroKeep.on_start(id)
	return true


## Main mission waiting to be started ("" = none left).
static func next_main() -> String:
	var ids := all().keys()
	ids.sort()
	for id: String in ids:
		var m: Dictionary = all()[id]
		if not m.get("side", false) and not id in st().done and _open(m):
			return id
	return ""


static func sides() -> Array:
	return all().keys().filter(func(id): return all()[id].get("side", false) and not id in st().done and _open(all()[id]))


static func _open(m: Dictionary) -> bool:
	return m.get("requires", []).all(func(r): return r in st().done)


## Called when a scene opens: pick up the story where the save left it.
static func ensure() -> void:
	var s := st()
	if mission().is_empty(): # nothing running, or its file is gone
		s.mission = ""
		if s.get("ended", false) and next_main() == "":
			return # story over (Part 2): keep the job card the Part 2 start wrote, do not reset it to "Free roam" on every load
		_next_mission()
	else:
		_goto(int(s.step), false) # the file may have changed since the save


## Finish the current step and move to the next one.
static func advance() -> void:
	if not step().is_empty():
		_goto(_after(step()))


static func _after(d: Dictionary) -> int:
	var to := str(d.get("goto", ""))
	return label_at(mission(), to) if to != "" else int(st().step) + 1


static func label_at(m: Dictionary, label: String) -> int:
	var steps: Array = m.get("steps", [])
	if label == "end":
		return steps.size()
	for i in steps.size():
		if str(steps[i].get("label", "")) == label:
			return i
	push_error("Missions: %s has no label '%s'" % [m.get("id", "?"), label])
	return int(st().step) + 1


## Land on step i. Skipped (if) steps, set and biz run through here, so the state always rests on something the player does.
static func _goto(i: int, fresh := true) -> void:
	var s := st()
	s.step = i
	_live = false
	if fresh:
		s.fails = 0
		s.lost = ""
	var guard := 0
	while not step().is_empty():
		guard += 1
		if guard > 500:
			push_error("Missions: %s loops forever at step %d" % [s.mission, int(s.step)])
			break
		var d := step()
		if d.has("if") and not passes(d["if"]):
			s.step = int(s.step) + 1
			continue
		if d.do == "set":
			apply(d)
		elif d.do == "biz":
			var u = d.unlock
			for f in (u if u is Array else [u]):
				if not f in s.unlocked:
					s.unlocked.append(f)
					PerroBiz.on_unlock(str(f)) # the business opens with the first feature
		else:
			break
		s.step = _after(d)
	if step().is_empty():
		_finish()
		return
	_sync()
	Game.save_game()


static func _finish() -> void:
	var s := st()
	var id := str(s.mission)
	if not id in s.done:
		s.done.append(id)
	s.mission = ""
	s.step = 0
	Game.remember("%s: done." % title_of(id))
	Game.story_event.emit("mission_done", {"id": id, "title": title_of(id)})
	SideContent.after_done(id)
	if not s.parked.is_empty():
		var p: Dictionary = s.parked
		s.parked = {}
		s.mission = str(p.mission)
		s.step = int(p.step)
		s.fails = int(p.fails)
		s.lost = str(p.lost)
		_sync()
		Game.save_game()
		return
	_next_mission()


static func _next_mission() -> void:
	var nxt := next_main()
	if nxt != "":
		start(nxt)
		return
	st().ended = true
	_sync()
	Game.save_game()


## What the HUD job card and the waypoint show. Everything else in the game already reads Game.job.
static func objective() -> Dictionary:
	var s := st()
	if s.mission == "":
		return {"title": "Free roam", "text": "", "place": "", "person": "", "day": int(s.story_day)}
	var d := step()
	var place := str(d.get("place", "")) if d.get("do", "") == "go" else ""
	return {"title": str(d.get("title", mission().get("title", ""))), "text": str(d.get("text", "")),
		"place": place if City.PLACE_DEFS.has(place) else "", "person": str(d.get("person", "")) if room_of(d) != "" else "", "day": int(s.story_day)}


static func _sync() -> void:
	var o := objective()
	if o.place != "": # you were told where it is, so the map shows it
		var c := Waypoint.shared_city()
		if c.places.has(o.place):
			var t: Vector2i = c.places[o.place].door
			_know(c.district_key(Vector2i(clampi(t.x / City.BLOCK, 0, City.BW - 1), clampi(t.y / City.BLOCK, 0, City.BH - 1))))
	Game._set_job(o.title, o.text, o.place, o.person, {"perro": true})


static func _know(key: String) -> void:
	if not Game.knows_district(key):
		Game.facts.known.append(key)


# ---------- go ----------
static func room_of(d: Dictionary) -> String:
	var r := str(d.get("room", ""))
	return r if Interiors.ROOMS.has(r) else ""


## The person a go step wants you to talk to, "" if arriving is enough.
static func wanted() -> String:
	var d := step()
	var p := str(d.get("person", ""))
	return p if d.get("do", "") == "go" and room_of(d) != "" and Game.people.has(p) else ""


## The player opened this place on the map. True = the mission used it (Game.location is set if they go inside).
static func on_place(pid: String) -> bool:
	var d := step()
	if d.get("do", "") != "go" or str(d.get("place", "")) != pid:
		return false
	if room_of(d) != "":
		Game.location = room_of(d)
	else:
		advance()
	return true


## The player is standing in this room, or at this door with no room asked for: does that finish the go step?
static func arrived(place: String, room := "") -> bool:
	var d := step()
	if d.get("do", "") != "go" or wanted() != "":
		return false
	var there: bool = room == room_of(d) if room_of(d) != "" else (place != "" and place == str(d.get("place", "")))
	if there or (room_of(d) == "" and not City.PLACE_DEFS.has(str(d.get("place", "")))): # a place that is not built never blocks
		advance()
		return true
	return false


static func on_talk(id: String) -> bool:
	if id == "" or id != wanted() or room_of(step()) != Game.location:
		return false
	Game.meet(id)
	advance()
	return true


## Gone from their usual spots, indoors and on the street: the flag "away_<id>" (Moss in the hospital).
## A step that asks for them by name still finds them in its room.
static func away(id: String) -> bool:
	return Game.is_perro() and bool(flag("away_" + id))


## Where they stand, counted from the door: the first straight ahead, the rest around the room.
const SEATS := [Vector2i(0, -2), Vector2i(-6, -4), Vector2i(5, -4), Vector2i(-2, -5), Vector2i(3, -6)]

## Puts the people the mission needs in the room, whatever their schedule says, and keeps the other campaign's people out.
static func place_people(room: Dictionary, room_id: String) -> void:
	var who := wanted() if room_of(step()) == room_id else ""
	for id: String in room.people.keys():
		if Game.dormant(id) or (away(id) and id != who):
			room.people.erase(id)
	if mission().is_empty() or room_of(step()) != room_id:
		return
	var used := {}
	for id: String in room.people:
		used[room.people[id]] = true
	var seats := SEATS.duplicate()
	for d: Dictionary in mission().steps.slice(int(st().step)): # everyone the mission talks to before it leaves this room
		if d.do == "go" and room_of(d) != room_id:
			break
		var guest := str(d.get("person", ""))
		if d.do != "go" or not Game.people.has(guest) or room.people.has(guest):
			continue
		Game.people[guest].alive = true
		var t := Schedule._free_tile(room, room.spawn + (seats.pop_front() if not seats.is_empty() else Vector2i(0, -2)), used)
		room.people[guest] = t
		used[t] = true


## The room behind a door on the map. Mama Edie's kitchen is gone after the fire.
static func interior_of(place: String, usual: String) -> String:
	return "burning_walkup" if place == "edie" and Game.is_perro() and flag("edie_dead") else usual


## Small talk with anyone the mission is not about: "lines" in their cast row (plain text, or {text, if}), then fresh gossip.
static func talk(id: String, choice := "") -> Dictionary:
	var pool: Array = []
	for l in Game.PEOPLE[id].get("lines", []):
		if l is String:
			pool.append(l)
		elif passes(l.get("if", {})):
			pool.append(l.text)
	for g: Dictionary in st().gossip.slice(-3):
		if Game.day - int(g.day) <= 3:
			pool.append(g.text)
	if randf() < 0.4:
		pool.append_array(PerroBarks.gossip_for_talk())
	return SideContent.talk(id, choice, {"name": Game.person_name(id), "text": pool.pick_random() if not pool.is_empty() else "Not now.", "options": []})


# ---------- choice ----------
## The options on offer right now (those whose "if" passes).
static func options() -> Array:
	return step().get("options", []).filter(func(o): return passes(o.get("if", {})))


## Pick option i of options().
static func choose(i: int) -> void:
	var opts := options()
	if step().get("do", "") != "choice" or i < 0 or i >= opts.size():
		return
	var o: Dictionary = opts[i]
	apply(o)
	if step().has("key"):
		st().flags[str(step().key)] = o.get("value", o.get("style", str(i)))
	if o.get("style", "") in STYLES:
		st().flags["%s_style" % st().mission] = o.style # "m02_style": what the vote and the city remember
	Game.story_event.emit("choice", {"mission": st().mission, "key": str(step().get("key", "")), "style": str(o.get("style", "")), "text": str(o.get("text", ""))})
	_check_reputation()
	_goto(_after(o if o.has("goto") else step()))


## A timed choice ran out.
static func time_out() -> void:
	if step().get("do", "") == "choice" and step().has("timeout"):
		_goto(label_at(mission(), str(step().timeout)))


# ---------- actions ----------
## Starts the action step. Returns the scene to load, "mini" for a mini-game, or "" when it was a stub and won itself.
static func launch() -> String:
	var kind := str(step().get("do", ""))
	if not kind in ACTIONS:
		return ""
	_live = true
	st().lost = ""
	if kind == "mini":
		if mini_script() != null:
			return "mini"
	else:
		var a: Array = ACTION_SCENES[kind]
		if ResourceLoader.exists(a[0]) and load(a[1]).get_script_constant_map().get("PERRO", false):
			return a[0]
	finish_action(true, {"stub": true})
	return ""


static func mini_script() -> Script:
	var p := MINI_DIR + str(step().get("game", "")) + ".gd"
	if not ResourceLoader.exists(p):
		return null
	var s: Script = load(p)
	return s if s.get_script_method_list().any(func(m): return m.name == "play_mission") else null


## For the fight, stealth and chase scenes: this step's cfg, {} when the scene was not opened by a mission.
static func cfg() -> Dictionary:
	if not _live:
		return {}
	var out: Dictionary = step().get("cfg", {}).duplicate(true)
	out.merge({"mission": st().mission, "kind": step().do})
	return out


## An action ended. result: {"why": shown on the retry card, "flags": {}}. Ignored unless one was launched.
static func finish_action(ok: bool, result := {}) -> void:
	if not _live:
		return
	_live = false
	var s := st()
	var d := step()
	s.flags.merge(result.get("flags", {}), true)
	if ok or str(d.get("on_fail", mission().get("on_fail", "retry_step"))) == "continue":
		var fx: Dictionary = d.get("win" if ok else "lose", {})
		apply(fx)
		_goto(_after(fx if fx.has("goto") else d))
		return
	s.fails = int(s.fails) + 1
	s.lost = str(result.get("why", "You lost."))
	if s.lost == "":
		s.lost = "You lost."
	Game.story_event.emit("failed", {"mission": s.mission, "why": s.lost, "times": s.fails})
	Game.save_game()


static func can_skip() -> bool:
	return int(st().fails) >= SKIP_AFTER


## "Skip this fight": counts as a win, and the story remembers it was skipped.
static func skip_action() -> void:
	if step().get("do", "") in ACTIONS and can_skip():
		_live = true
		finish_action(true, {"flags": {"%s_skipped" % st().mission: true}})


## Back to where the player was standing.
static func leave(tree: SceneTree) -> void:
	tree.change_scene_to_file("res://scenes/interior.tscn" if Game.location != "" else "res://scenes/city.tscn")


# ---------- effects ----------
static func apply(d: Dictionary) -> void:
	var s := st()
	s.flags.merge(d.get("flags", {}), true)
	if d.get("style", "") in STYLES:
		s.style[d.style] = int(s.style[d.style]) + 1
	if d.has("cash"):
		Game._cash(int(d.cash), str(d.get("label", mission().get("title", ""))))
	for id: String in d.get("rel", {}):
		if Game.people.has(id):
			Game._rel(id, int(d.rel[id]))
	for g: String in d.get("rep", {}):
		if Game.reps.has(g):
			Game._rep(g, int(d.rep[g]))
	if d.has("gossip"):
		s.gossip.append({"day": Game.day, "text": str(d.gossip)})
		if s.gossip.size() > 30:
			s.gossip.pop_front()
	if d.has("remember"):
		Game.remember(str(d.remember))
	if d.has("proof") and not d.proof in s.proofs:
		s.proofs.append(d.proof)
		Game.story_event.emit("proof", {"id": d.proof, "count": s.proofs.size()}.merged(PROOFS.get(d.proof, {})))
	if d.has("text"):
		if d.text is Array: # on a choice or go step "text" is its wording
			Game.send_text(str(d.text[0]), str(d.text[1]))
	if d.has("call"):
		Game.send_call(str(d.call[0]), str(d.call[1]))
	if d.has("hours"):
		Game.pass_time(float(d.hours))
	if d.get("sleep", false):
		Game.sleep()
	if d.has("day"):
		s.story_day = int(d.day)
	if d.has("kill") and Game.people.has(str(d.kill)):
		Game.people[str(d.kill)].alive = false
	for k in d.get("know", []):
		_know(str(k))
	if d.has("vehicle"):
		Game.vehicle = str(d.vehicle)
		if Cars.CARS.has(Game.vehicle) and not Game.vehicle in Cars.garage(Game):
			Cars.garage(Game).append(Game.vehicle) # the Boat goes in the garage too
	if d.has("at"):
		var c := Waypoint.shared_city()
		if c.places.has(d.at.get("place", "")):
			Game.player_tile = c.places[d.at.place].door
		Game.location = room_of(d.at)
		_moved = true


## True once after an "at" effect.
static func take_move() -> bool:
	var m := _moved
	_moved = false
	return m


# ---------- scenes ----------
## Cutscene shots for a scene step ("you" is Shawn, whatever the old cutscene code calls the hero).
static func shots(id: String) -> Array:
	var out: Array = mission().get("scenes", {}).get(id, []).filter(func(x): return passes(x.get("if", {}))).duplicate(true)
	for sh: Dictionary in out:
		_name_hero(sh)
		for o: Dictionary in sh.get("ask", []):
			for l: Dictionary in o.get("reply", []):
				_name_hero(l)
	return out


static func _name_hero(l: Dictionary) -> void:
	if l.get("say", "") == "you" and not l.has("name"):
		l["name"] = "SHAWN"


## The painted room the last scene before this step ended in, so a choice keeps the same picture.
static func backdrop() -> Dictionary:
	var steps: Array = mission().get("steps", [])
	for i in range(mini(int(st().step), steps.size()) - 1, -1, -1):
		if steps[i].do == "go" or steps[i].do in ACTIONS:
			break
		if steps[i].do == "scene":
			var list := shots(str(steps[i].id))
			list.reverse()
			for sh: Dictionary in list:
				if sh.has("place"):
					return {"place": sh.place, "tod": sh.get("tod", ""), "stage": sh.get("stage", ["you"])}
			break
	return {"bg": "black"}


# ---------- for the bot and the tests ----------
## Plays the current step with no screen: arrives, watches, picks (pick, or random when -1), wins (or loses with win = false).
## Returns the kind of step it played, "" when the story is over.
static func sim_step(pick := -1, win := true) -> String:
	var d := step()
	if d.is_empty():
		return ""
	match str(d.do):
		"choice":
			choose(pick if pick >= 0 and pick < options().size() else randi() % maxi(1, options().size()))
		"fight", "stealth", "chase", "mini":
			_live = true
			finish_action(win, {"why": "The bot lost on purpose."})
		"ride":
			_ride_done(d)
		_:
			advance()
	return str(d.do)


static func _ride_done(d: Dictionary) -> void:
	var c := Waypoint.shared_city()
	if c.places.has(d.get("to", "")):
		Game.player_tile = c.places[d.to].door
		Game.location = ""
	advance()


## Problems in a mission file, as plain sentences. Empty = good. World names are checked against the loaded pack.
static func problems(m: Dictionary) -> Array:
	var out: Array = []
	var id := str(m.get("id", "?"))
	var steps: Array = m.get("steps", [])
	if steps.is_empty():
		out.append("%s has no steps" % id)
	if str(m.get("title", "")) == "":
		out.append("%s has no title" % id)
	for r in m.get("requires", []):
		if not all().has(r):
			out.append("%s requires %s, which does not exist" % [id, r])
	var labels: Array = ["end"]
	for d: Dictionary in steps:
		if d.has("label"):
			if d.label in labels:
				out.append("%s uses the label %s twice" % [id, d.label])
			labels.append(d.label)
	for i in steps.size():
		var d: Dictionary = steps[i]
		var at := "%s step %d" % [id, i]
		var kind := str(d.get("do", ""))
		if not kind in KINDS:
			out.append("%s: unknown step kind '%s'" % [at, kind])
			continue
		var jumps: Array = [d, d.get("win", {}), d.get("lose", {})]
		match kind:
			"go":
				if not City.PLACE_DEFS.has(d.get("place", "")):
					out.append("%s: no place '%s'" % [at, d.get("place", "")])
				if d.has("room") and not Interiors.ROOMS.has(d.room):
					out.append("%s: no room '%s'" % [at, d.room])
				if d.has("person") and not Game.PEOPLE.has(d.person):
					out.append("%s: no person '%s'" % [at, d.person])
				if str(d.get("text", "")) == "":
					out.append("%s: no objective text" % at)
			"scene":
				if m.get("scenes", {}).get(d.get("id", ""), []).is_empty():
					out.append("%s: no scene '%s'" % [at, d.get("id", "")])
			"choice":
				jumps.append_array(d.get("options", []))
				if d.has("timer") and not d.has("timeout"):
					out.append("%s: a timer needs a timeout label" % at)
				if d.has("timeout"):
					jumps.append({"goto": d.timeout})
				if not d.get("options", []).any(func(o): return not o.has("if")):
					out.append("%s: every option has a condition, so the player could be stuck" % at)
				for o: Dictionary in d.get("options", []):
					if str(o.get("text", "")) == "":
						out.append("%s: an option has no text" % at)
					if o.has("style") and not o.style in STYLES:
						out.append("%s: unknown style '%s'" % [at, o.style])
			"ride":
				if not City.PLACE_DEFS.has(d.get("to", "")):
					out.append("%s: no place '%s'" % [at, d.get("to", "")])
			"biz":
				if not d.has("unlock"):
					out.append("%s: nothing to unlock" % at)
			"mini":
				if str(d.get("game", "")) == "":
					out.append("%s: no game" % at)
		for j: Dictionary in jumps:
			if j.has("proof") and not PROOFS.has(j.proof):
				out.append("%s: no proof called '%s'" % [at, j.proof])
			if j.has("goto") and not j.goto in labels:
				out.append("%s: goto '%s' has no such label" % [at, j.goto])
	return out
