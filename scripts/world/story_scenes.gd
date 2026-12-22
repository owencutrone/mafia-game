class_name StoryScenes
extends RefCounted
## Rocco Santoro's story scenes (content/story_scenes.json) played through Cutscene.
## Each scene plays once (facts.scenes_seen, saved with the game), is skippable (Esc/Tab), and runs on the map when its
## beat is reached. Only the Santoro (romano) story uses them. One scene per day after chapter 1.

## Play order. cond: story step, lessons done, or chapter events (see ready()).
const ORDER := [
	"c1_dish_pit", "c1_pier9_handoff", "c1_meet_nicky", "c1_vince_and_paulie", "c1_dom_envelope", "c1_last_run", "c1_alley",
	"c2_napkin_map", "c2_ray_diner", "c2_rosa", "c2_pastel_bathhouse", "c2_mateo_border", "c2_sal_fight", "c2_vince_casserole", "c2_nonna_night",
	"c2_uncle_frankie", "c2_cousin_joey", "c2_cousin_angie",
	"c3_donna_books", "stad_1", "stad_2", "stad_3", "stad_4", "c3_tony_risk", "c3_sitdown_dooho", "c3_gun_range", "c3_sunday_dinner", "c3_offer", "c3_night_walk", "c3_leave_goodbye",
	"c4_planning", "c4_ray_tip", "c4_gino_gear", "c4_vince_before_heist", "c4_briefing_watch", "c4_heist_crash", "c4_dawn_ending", "p2_vince_arrives", "p2_vince_funeral",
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
	"c1_pier9_handoff": "docks", "c1_meet_nicky": "lucia", "c1_vince_and_paulie": "pizzeria", "c1_dom_envelope": "church",
	"c1_last_run": "docks", "c1_alley": "docks", "c2_napkin_map": "docks", "c2_ray_diner": "diner", "c2_rosa": "club",
	"c2_pastel_bathhouse": "bathhouse", "c2_mateo_border": "produce", "c2_sal_fight": "lucia", "c2_vince_casserole": "docks",
	"c2_nonna_night": "lucia", "c2_uncle_frankie": "lucia", "c2_cousin_joey": "lucia", "c2_cousin_angie": "lucia",
	"c3_donna_books": "docks", "c3_tony_risk": "pizzeria", "c3_sitdown_dooho": "karaoke", "c3_gun_range": "lucia",
	"c3_sunday_dinner": "lucia", "c3_offer": "lucia", "c3_night_walk": "home", "c3_leave_goodbye": "lucia",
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


## Is this scene's moment reached?
static func ready(id: String) -> bool:
	var ch := Game.chapter()
	var f: Dictionary = Game.facts
	var stayed: bool = f.get("hideout", "") == "warehouse"
	match id:
		"c1_dish_pit": return false # replays the kitchen talk the player just had; skipped for now (see design/first-hour-review.md)
		"c1_pier9_handoff": return ch == 1 and Game.story >= 2 # after the player has actually met Sal
		"c1_meet_nicky": return ch == 1 and Game.story >= 3
		"c1_vince_and_paulie": return ch == 1 and Game.story >= 6 # when Paulie sends you to the pizzeria
		"c1_dom_envelope": return ch == 1 and Game.story >= 7
		"c1_last_run": return ch == 1 and Game.story >= 8
		"c1_alley": return ch == 1 and Game.story >= 9
		"c2_vince_casserole": return seen("c2_sal_fight")
		"c4_vince_before_heist": return ch == 4 and seen("c4_planning")
		"c2_napkin_map": return ch >= 2
		"c2_ray_diner": return ch >= 2 and _lesson(2, 0)
		"c2_rosa": return ch >= 2 and _lesson(2, 1)
		"c2_pastel_bathhouse", "c2_mateo_border": return ch >= 2 and _lesson(2, 2)
		"c2_sal_fight": return ch >= 3 or (ch == 2 and _lesson(2, 2) and seen("c2_mateo_border"))
		"c2_nonna_night": return ch >= 3 or (ch == 2 and seen("c2_sal_fight"))
		"c2_uncle_frankie": return ch >= 2 and Game.day >= 3
		"c2_cousin_joey": return ch >= 2 and seen("c2_uncle_frankie")
		"c2_cousin_angie": return ch >= 2 and seen("c2_cousin_joey")
		"c3_donna_books": return ch >= 3
		"c3_tony_risk": return ch >= 3 and _lesson(3, 0)
		"c3_sitdown_dooho": return ch >= 3 and _lesson(3, 1)
		"c3_gun_range": return ch >= 3 and seen("c3_sitdown_dooho") # before the offer, the heist and every gun
		"c3_sunday_dinner": return ch >= 3 and _lesson(3, 2) and seen("c3_gun_range")
		"p2_vince_arrives": return ch >= 5 and Game.facts.get("vince_comes", false) and Game.people.vince.alive
		"p2_vince_funeral": return Game.facts.get("vince_mourned", false)
		"c3_offer": return f.has("choice_ready") or ch >= 4
		"c3_night_walk": return ch >= 4
		"c4_planning": return ch == 4 or (ch >= 5 and stayed)
		"c4_ray_tip", "c4_gino_gear": return ch == 4 or (ch >= 5 and stayed)
		"c4_heist_crash": return ch >= 5 and stayed
		"c4_dawn_ending": return ch >= 5 and stayed
		"c3_leave_goodbye": return ch >= 5 and not stayed
	return false


## The next scene due now, or "" (one per day after chapter 1, always in ORDER).
static func next(tile := Vector2i(-1, -1), c = null) -> String:
	if Game.gang != "romano" or Game.facts.get("card_shown", 0) < Game.chapter():
		return ""
	for id: String in ORDER:
		if seen(id) or id in HOOKED or id == "c1_dish_pit":
			continue
		if not ready(id):
			if "vince" in id and not Game.people.vince.alive and not id.begins_with("p2_"):
				continue # a dead friend has no more bonding scenes
			if id.begins_with("p2_"):
				continue # only when its moment comes
			if id.begins_with("c4_") and Game.chapter() >= 5 and Game.facts.get("hideout", "") != "warehouse":
				continue # you left before the big job: its scenes never happen
			return ""
		if not id.begins_with("c1_") and Game.facts.get("story_day", -1) == Game.day:
			return ""
		if c != null and not here(id, tile, c):
			return "" # due, but waits until the player is at its place
		return id
	return ""
