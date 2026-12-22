class_name StoryScenes
extends RefCounted
## Rocco Santoro's story scenes (content/story_scenes.json) played through Cutscene.
## Each scene plays once (facts.scenes_seen, saved with the game), is skippable (Esc/Tab), and runs on the map when its
## beat is reached. Only the Santoro (romano) story uses them. One scene per day after chapter 1.

## Play order. cond: story step, lessons done, or chapter events (see ready()).
const ORDER := [
	"c1_dish_pit", "c1_pier9_handoff", "c1_meet_nicky", "c1_vince_and_paulie", "c1_dom_envelope", "c1_last_run", "c1_alley",
	"c2_uncle_frankie", "c2_cousin_joey", "c2_cousin_angie", "c2_napkin_map", "c2_ray_diner", "c2_rosa", "c2_pastel_bathhouse", "c2_mateo_border",
	"c2_sal_fight", "c2_vince_casserole", "c2_nonna_night",
	"c3_donna_books", "c3_tony_risk", "c3_sitdown_dooho", "c3_gun_range", "c3_sunday_dinner", "c3_offer", "c3_night_walk", "c3_leave_goodbye",
	"c4_planning", "c4_ray_tip", "c4_gino_gear", "c4_vince_before_heist", "c4_briefing_watch", "c4_heist_crash", "c4_dawn_ending", "p2_vince_arrives", "p2_vince_funeral",
	"stad_1", "stad_2", "stad_3", "stad_4",
	"sky_1", "sky_2", "sky_3", "sky_4", "sky_5", "pol_1", "pol_2", "pol_3", "pol_win", "pol_lose"]
## Scenes played by other hooks, not by the map check.
const HOOKED := ["c4_briefing_watch", "stad_1", "stad_2", "stad_3", "stad_4",
	"sky_1", "sky_2", "sky_3", "sky_4", "sky_5", "pol_1", "pol_2", "pol_3", "pol_win", "pol_lose"]   # stad_*: stadium_job.gd; sky_* and pol_*: endgame_chains.gd

const IDS := {"Tony": "tony", "Vince": "vince", "Paulie": "paulie", "Gino": "gino", "Nicky": "nicky", "Sal": "sal", "Donna": "donna",
	"Donna Santoro": "donna", "Father Dom": "dom", "Nonna Lucia": "lucia", "Detective Ray Walsh": "ray", "Rosa Santos": "rosa",
	"Tal Pastel": "tal", "Dooho Kim": "dooho", "Mateo Hernandez": "mateo", "Rocco": "you", "Narrator": "",
	"Uncle Frankie": "frankie", "Sarge": "sarge", "Cousin Joey": "joey", "Cousin Angie": "angie", "Dario": "dario", "Councilman Dwyer": "dwyer"}
const LABELS := {"frankie": "FRANKIE", "joey": "JOEY", "angie": "ANGIE", "dario": "DARIO", "dwyer": "DWYER"} # relatives without a portrait yet: name only


static func scenes() -> Dictionary:
	return Game.content.get("story_scenes", {}).get("scenes", {})


static func seen(id: String) -> bool:
	return Game.facts.get("scenes_seen", {}).has("story_" + id)


## Turns a scene's beats into Cutscene shots.
static func shots(id: String) -> Array:
	var sc: Dictionary = scenes().get(id, {})
	var place: String = sc.get("place", "street")
	var stage: Array = ["you"]
	for p: String in sc.get("cast", []):
		if (Game.PEOPLE.has(p) or Looks.CAST.has(p)) and not p in stage:
			stage.append(p)
	for b: Dictionary in sc.get("beats", []): # anyone who speaks is in the room
		var w: String = IDS.get(b.speaker, "")
		if w != "" and Game.PEOPLE.has(w) and not w in stage:
			stage.append(w)
	var beats: Array = sc.get("beats", [])
	var wide: int = OPEN_WIDE.get(id, 0)
	var out: Array = []
	if wide > 0: # open on the harbor at dusk with the first narration, then cut inside
		out.append({"place": "harbor", "tod": "dusk", "caption": caption_of(sc), "stage": []})
		for b: Dictionary in beats.slice(0, wide):
			out.append({"say": "", "text": b.text})
		beats = beats.slice(wide)
	out.append({"place": place if place in CutStage.PLACES else "street", "tod": tod_of(str(sc.get("time", ""))),
		"caption": str(sc.get("location", "")) if wide > 0 else caption_of(sc), "stage": stage})
	for b: Dictionary in beats:
		var who: String = IDS.get(b.speaker, "")
		var line := {"say": who if (Game.PEOPLE.has(who) or who in ["", "you"]) else "", "text": b.text}
		if who == "you":
			line["name"] = "ROCCO"
		if LABELS.has(who):
			line["name"] = LABELS[who]
		if who != "":
			line["who"] = who
		out.append(line)
		if b.has("choices"):
			var opts: Array = []
			for c: Dictionary in b.choices:
				var reply := {"say": line.say, "text": c.reply}
				if line.has("name"):
					reply["name"] = line.name
				if line.has("who"):
					reply["who"] = line.who
				var o := {"text": c.text, "fact": "tone_%s_%s" % [id, c.get("tone", "")], "reply": [reply]}
				if Game.PEOPLE.has(who):
					o["rel"] = {who: 1}
				opts.append(o)
			out.append({"ask": opts})
	return out


## "Friday night, late" -> "night". Anything unclear follows the game clock.
static func tod_of(t: String) -> String:
	t = t.to_lower()
	for k: String in ["night", "midnight", "late"]:
		if t.contains(k):
			return "night"
	for k: String in ["dusk", "evening", "sunset", "dawn"]:
		if t.contains(k):
			return "dusk"
	for k: String in ["morning", "afternoon", "noon", "day"]:
		if t.contains(k):
			return "day"
	return ""


## The establishing caption: the writer's own line, else a plain place name. "\n" splits it into a title and a smaller line.
static func caption_of(sc: Dictionary) -> String:
	var cap: String = str(sc.get("caption", ""))
	if cap == "":
		cap = str(PLACE_NAMES.get(sc.get("place", ""), ""))
		if sc.get("time", "") != "":
			cap += "\n" + str(sc.time)
	elif sc.get("time", "") != "" and not str(sc.time).to_lower() in cap.to_lower():
		cap += "\n" + str(sc.time)
	return cap


## Scenes that open on the wide harbor shot over their first N narrator beats (the opening of the game).
const OPEN_WIDE := {"c1_dish_pit": 1}
const PLACE_NAMES := {"lucia": "Nonna Lucia's, Little Harbor", "warehouse": "Pier 9", "street": "Little Harbor", "pizzeria": "Santoro's Pizza",
	"church": "St. Anthony's", "diner": "The diner", "club": "Club Santos", "bathhouse": "The bathhouse", "karaoke": "Kim's karaoke bar"}


## Plays a scene once. Skipping still counts as seen. Finishing warms the cast a little.
static func play(parent: Node, id: String) -> bool:
	if not scenes().has(id) or seen(id):
		return false
	Game.facts.get_or_add("scenes_seen", {})["story_" + id] = true
	Game.facts["story_day"] = Game.day
	var h0 := start_hour(str(scenes()[id].get("time", ""))) # the game clock matches the scene's time of day
	if h0 >= 0.0 and Game.hour() != h0 and (tod_of(str(scenes()[id].get("time", ""))) != "night" or not Game.is_dark()):
		Game.facts.hour = h0
	var res: Dictionary = await Cutscene.play(parent, shots(id), {"hero": "Rocco", "quirk": ""})
	if id == "c3_gun_range":
		await GunRange.run(parent) # the lanes, Sarge, Frankie's talk, the gun (scripts/world/gun_range.gd)
	if not res.skipped:
		for p: String in scenes()[id].get("cast", []):
			if Game.people.has(p):
				Game._rel(p, 1)
	Game.pass_time(float(res.get("hours", 0.0))) # time that passes inside a scene passes in the game
	if id in SLEEPS:
		Game.sleep() # went to bed: wake up next morning
	Game.remember("Story: %s." % id)
	Game.facts["story_" + id] = true
	Game.changed.emit()
	return true


static func _lesson(ch: int, i: int) -> bool:
	return Game.facts.has("lesson_%d_%d" % [ch, i])


## TRIGGERS: where the player must be standing (still, within NEAR tiles of that place's door) for a scene to fire,
## on top of the story conditions in ready(). Every scene has one; see design/cutscene-triggers.md.
const NEAR := 7
const AT := {
	"c1_pier9_handoff": "docks", "c1_meet_nicky": "docks", "c1_vince_and_paulie": "pizzeria", "c1_dom_envelope": "church",
	"c1_last_run": "home", "c1_alley": "docks", "c2_uncle_frankie": "lucia", "c2_cousin_joey": "lucia", "c2_cousin_angie": "lucia",
	"c2_napkin_map": "docks", "c2_ray_diner": "diner", "c2_rosa": "club", "c2_pastel_bathhouse": "bathhouse", "c2_mateo_border": "produce",
	"c2_sal_fight": "lucia", "c2_vince_casserole": "docks", "c2_nonna_night": "lucia",
	"c3_donna_books": "docks", "c3_tony_risk": "pizzeria", "c3_sitdown_dooho": "karaoke", "c3_gun_range": "lucia",
	"c3_sunday_dinner": "lucia", "c3_offer": "lucia", "c3_night_walk": "docks", "c3_leave_goodbye": "lucia",
	"c4_planning": "docks", "c4_ray_tip": "diner", "c4_gino_gear": "pizzeria", "c4_vince_before_heist": "docks",
	"c4_heist_crash": "docks", "c4_dawn_ending": "docks", "p2_vince_arrives": "home", "p2_vince_funeral": "lucia"}
## Scenes that end with Rocco going to bed: the clock runs to the next morning when they finish.
const SLEEPS := ["c1_last_run"]


## The game clock hour a scene starts at, from its "time" line (-1 = leave the clock alone).
static func start_hour(t: String) -> float:
	match tod_of(t):
		"night": return 22.0 if not t.to_lower().contains("late") else 23.5
		"dusk": return 5.5 if t.to_lower().contains("dawn") else 18.5
		"day": return 8.5 if t.to_lower().contains("morning") else (14.0 if t.to_lower().contains("afternoon") else 12.0)
	return -1.0


## Is the player standing where this scene is set? tile = player tile, c = City.
static func here(id: String, tile: Vector2i, c) -> bool:
	var pid: String = AT.get(id, "")
	if pid == "" or not c.places.has(pid):
		return true
	var d: Vector2i = c.places[pid].door
	return absi(tile.x - d.x) + absi(tile.y - d.y) <= NEAR


## A lesson's practice run is open (its scene plays when you arrive with the delivery) or already delivered.
static func _lesson_open(ch: int, i: int) -> bool:
	return Game.job.get("lesson", "") == "%d_%d" % [ch, i] or _lesson(ch, i)


## Chapter 1 scenes belong to one story step each (the job that sends you to the place); once the story moves on they are skipped.
const C1_STEP := {"c1_pier9_handoff": [1, 2], "c1_meet_nicky": [5, 6], "c1_vince_and_paulie": [6, 7], "c1_dom_envelope": [7, 8],
	"c1_last_run": [8, 8], "c1_alley": [9, 10]}
## Lesson scenes: [chapter, lesson index]. They play on arrival with the practice delivery.
const LESSON := {"c2_ray_diner": [2, 0], "c2_rosa": [2, 1], "c2_pastel_bathhouse": [2, 2],
	"c3_donna_books": [3, 0], "c3_tony_risk": [3, 1], "c3_sitdown_dooho": [3, 2], "c3_sunday_dinner": [3, 3]}

## Where the objective line points while a scene waits (no lesson or job of its own): [title, text, place, person].
const OBJ := {
	"c2_uncle_frankie": ["The wake", "The family is at Nonna's after the funeral. Go eat. Nobody leaves hungry.", "lucia", "lucia"],
	"c2_napkin_map": ["Sal wants you", "Sal has something to show you at the Pier 9 Warehouse.", "docks", "sal"],
	"c2_mateo_border": ["Mateo's warning", "Mateo Hernandez wants a word at the produce market.", "produce", "mateo"],
	"c2_sal_fight": ["Tell Sal", "You know who killed Nicky. Tell Sal, at Nonna's.", "lucia", "sal"],
	"c2_vince_casserole": ["Fresh air", "You walked out on dinner. Vince is on the dock at Pier 9.", "docks", "vince"],
	"c2_nonna_night": ["Nonna's kitchen", "Nonna is still up. Go home, to the restaurant.", "lucia", "lucia"],
	"c3_gun_range": ["Uncle Frankie's ride", "Uncle Frankie is waiting outside Nonna's with the hearse.", "lucia", "frankie"],
	"c4_vince_before_heist": ["The night before", "Vince is on the pier. Go see him.", "docks", "vince"]}


## True when the scene's moment has passed without it playing: it is skipped, never blocks the rest.
static func missed(id: String) -> bool:
	var f: Dictionary = Game.facts
	if C1_STEP.has(id):
		return Game.chapter() > 1 or Game.story > C1_STEP[id][1]
	if LESSON.has(id):
		var l: Array = LESSON[id]
		return Game.chapter() > l[0] or (Game.chapter() == l[0] and _lesson(l[0], l[1]) and id != "c3_sunday_dinner")
	return false


## Is this scene's moment reached?
static func ready(id: String) -> bool:
	var ch := Game.chapter()
	var f: Dictionary = Game.facts
	var stayed: bool = f.get("hideout", "") == "warehouse"
	if C1_STEP.has(id):
		return ch == 1 and Game.story >= C1_STEP[id][0] and Game.story <= C1_STEP[id][1]
	if LESSON.has(id):
		var l: Array = LESSON[id]
		var ok: bool = ch == l[0] and _lesson_open(l[0], l[1]) and (l[0] == 2 and seen("c2_napkin_map") or l[0] == 3 and seen("c2_nonna_night"))
		if id == "c3_sunday_dinner":
			ok = ok and seen("c3_gun_range")
		return ok
	match id:
		"c1_dish_pit": return false # played from the title screen
		"c2_uncle_frankie": return ch >= 2
		"c2_cousin_joey": return seen("c2_uncle_frankie")
		"c2_cousin_angie": return seen("c2_cousin_joey")
		"c2_napkin_map": return seen("c2_cousin_angie")
		"c2_mateo_border": return seen("c2_pastel_bathhouse")
		"c2_sal_fight": return seen("c2_mateo_border")
		"c2_vince_casserole": return seen("c2_sal_fight")
		"c2_nonna_night": return seen("c2_vince_casserole")
		"c3_gun_range": return ch >= 3 and (seen("c3_sitdown_dooho") or _lesson(3, 2)) # before the offer, the heist and every gun
		"c3_offer": return seen("c3_sunday_dinner")
		"c3_night_walk": return ch >= 4 and seen("c3_offer")
		"c3_leave_goodbye": return ch >= 5 and not stayed and seen("c3_night_walk")
		"c4_planning": return ch == 4 and seen("c3_night_walk")
		"c4_ray_tip": return ch == 4 and seen("c4_planning") and int(Game.job.get("heist", -1)) >= 0
		"c4_gino_gear": return ch == 4 and seen("c4_ray_tip") and int(Game.job.get("heist", -1)) >= 1
		"c4_vince_before_heist": return ch == 4 and seen("c4_gino_gear") and int(Game.job.get("heist", -1)) >= 2
		"c4_heist_crash": return ch >= 5 and stayed
		"c4_dawn_ending": return ch >= 5 and stayed and seen("c4_heist_crash")
		"p2_vince_arrives": return ch >= 5 and Game.facts.get("vince_comes", false) and Game.people.vince.alive
		"p2_vince_funeral": return Game.facts.get("vince_mourned", false)
	return false


## The next scene due now, or "" (always in ORDER; a scene that is due waits for the player to reach its place).
static func next(tile := Vector2i(-1, -1), c = null) -> String:
	if Game.gang != "romano" or Game.facts.get("card_shown", 0) < Game.chapter():
		return ""
	for id: String in ORDER:
		if seen(id) or id in HOOKED or id == "c1_dish_pit" or missed(id):
			continue
		if not ready(id):
			if "vince" in id and not Game.people.vince.alive and not id.begins_with("p2_"):
				continue # a dead friend has no more bonding scenes
			if id.begins_with("p2_"):
				continue # only when its moment comes
			if id.begins_with("c4_") and Game.chapter() >= 5 and Game.facts.get("hideout", "") != "warehouse":
				continue # you left before the big job: its scenes never happen
			if id == "c3_leave_goodbye" and Game.facts.get("hideout", "") == "warehouse":
				continue # you stayed
			return ""
		if c != null and not here(id, tile, c):
			return "" # due, but waits until the player is at its place
		return id
	return ""


## Points the objective line at the next scene that has no job of its own, so the player always knows where the story is.
static func guide() -> void:
	if Game.gang != "romano" or Game.chapter() > 4 or Game.job.has("lesson") or Game.job.has("heist") or Game.job.get("run", false):
		return
	var j: Dictionary = Game.job
	var own: bool = j.has("obj") and not seen(str(j.obj))
	if own or not (j.is_empty() or j.get("title", "") == "Free runs" or j.has("obj")):
		return # a job of its own, or still pointing at a scene that has not played
	for id: String in ORDER:
		if seen(id) or id in HOOKED or id == "c1_dish_pit" or missed(id):
			continue
		if OBJ.has(id) and ready(id):
			var o: Array = OBJ[id]
			Game._set_job(o[0], o[1], o[2], o[3], {"obj": id})
			return
		break
	if j.has("obj"): # that scene played: back to the boss
		Game._set_job("Free runs", "Ask Sal at Pier 9 to teach you something, or explore the city.", "docks", "sal")
