class_name StoryScenes
extends RefCounted
## Rocco Santoro's story scenes (content/story_scenes.json) played through Cutscene.
## Each scene plays once (facts.scenes_seen, saved with the game), is skippable (Esc/Tab), and runs on the map when its
## beat is reached. Only the Santoro (romano) story uses them. One scene per day after chapter 1.

## Play order. cond: story step, lessons done, or chapter events (see ready()).
const ORDER := [
	"c1_dish_pit", "c1_pier9_handoff", "c1_meet_nicky", "c1_vince_and_paulie", "c1_dom_envelope", "c1_last_run", "c1_alley",
	"c2_napkin_map", "c2_ray_diner", "c2_rosa", "c2_pastel_bathhouse", "c2_mateo_border", "c2_sal_fight", "c2_nonna_night",
	"c2_uncle_frankie", "c2_cousin_joey", "c2_cousin_angie",
	"c3_donna_books", "c3_tony_risk", "c3_sitdown_dooho", "c3_gun_range", "c3_sunday_dinner", "c3_offer", "c3_night_walk", "c3_leave_goodbye",
	"c4_planning", "c4_ray_tip", "c4_gino_gear", "c4_briefing_watch", "c4_heist_crash", "c4_dawn_ending"]
## Scenes played by other hooks, not by the map check.
const HOOKED := ["c4_briefing_watch"]

const IDS := {"Tony": "tony", "Vince": "vince", "Paulie": "paulie", "Gino": "gino", "Nicky": "nicky", "Sal": "sal", "Donna": "donna",
	"Donna Santoro": "donna", "Father Dom": "dom", "Nonna Lucia": "lucia", "Detective Ray Walsh": "ray", "Rosa Santos": "rosa",
	"Tal Pastel": "tal", "Dooho Kim": "dooho", "Mateo Hernandez": "mateo", "Rocco": "you", "Narrator": "",
	"Uncle Frankie": "frankie", "Sarge": "sarge", "Cousin Joey": "joey", "Cousin Angie": "angie"}
const LABELS := {"frankie": "FRANKIE", "joey": "JOEY", "angie": "ANGIE"} # relatives without a portrait yet: name only


static func scenes() -> Dictionary:
	return Game.content.get("story_scenes", {}).get("scenes", {})


static func seen(id: String) -> bool:
	return Game.facts.get("scenes_seen", {}).has("story_" + id)


## Turns a scene's beats into Cutscene shots.
static func shots(id: String) -> Array:
	var sc: Dictionary = scenes().get(id, {})
	var out: Array = [{"bg": {"street": "city", "car": "car"}.get(sc.get("place", ""), "black")}]
	var cast: Array = []
	for b: Dictionary in sc.get("beats", []):
		var who: String = IDS.get(b.speaker, "")
		if who != "" and who != "you" and Game.PEOPLE.has(who) and not who in cast:
			cast.push_front(who)
			cast = cast.slice(0, 2)
			out.append({"cast": cast.duplicate()})
		var line := {"say": who if (Game.PEOPLE.has(who) or who in ["", "you"]) else "", "text": b.text}
		if LABELS.has(who):
			line["name"] = LABELS[who]
		out.append(line)
		if b.has("choices"):
			var opts: Array = []
			for c: Dictionary in b.choices:
				var reply := {"say": line.say, "text": c.reply}
				if line.has("name"):
					reply["name"] = line.name
				var o := {"text": c.text, "fact": "tone_%s_%s" % [id, c.get("tone", "")], "reply": [reply]}
				if Game.PEOPLE.has(who):
					o["rel"] = {who: 1}
				opts.append(o)
			out.append({"ask": opts})
	return out


## Plays a scene once. Skipping still counts as seen. Finishing warms the cast a little.
static func play(parent: Node, id: String) -> bool:
	if not scenes().has(id) or seen(id):
		return false
	Game.facts.get_or_add("scenes_seen", {})["story_" + id] = true
	Game.facts["story_day"] = Game.day
	var res: Dictionary = await Cutscene.play(parent, shots(id), {"hero": "Rocco", "quirk": ""})
	if id == "c3_gun_range":
		await GunRange.run(parent) # the lanes, Sarge, Frankie's talk, the gun (scripts/world/gun_range.gd)
	if not res.skipped:
		for p: String in scenes()[id].get("cast", []):
			if Game.people.has(p):
				Game._rel(p, 1)
	Game.remember("Story: %s." % id)
	Game.facts["story_" + id] = true
	Game.changed.emit()
	return true


static func _lesson(ch: int, i: int) -> bool:
	return Game.facts.has("lesson_%d_%d" % [ch, i])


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
		"c3_offer": return f.has("choice_ready") or ch >= 4
		"c3_night_walk": return ch >= 4
		"c4_planning": return ch == 4 or (ch >= 5 and stayed)
		"c4_ray_tip", "c4_gino_gear": return ch == 4 or (ch >= 5 and stayed)
		"c4_heist_crash": return ch >= 5 and stayed
		"c4_dawn_ending": return ch >= 5 and stayed
		"c3_leave_goodbye": return ch >= 5 and not stayed
	return false


## The next scene due now, or "" (one per day after chapter 1, always in ORDER).
static func next() -> String:
	if Game.gang != "romano" or Game.facts.get("card_shown", 0) < Game.chapter():
		return ""
	for id: String in ORDER:
		if seen(id) or id in HOOKED or id == "c1_dish_pit":
			continue
		if not ready(id):
			if id.begins_with("c4_") and Game.chapter() >= 5 and Game.facts.get("hideout", "") != "warehouse":
				continue # you left before the big job: its scenes never happen
			return ""
		if not id.begins_with("c1_") and Game.facts.get("story_day", -1) == Game.day:
			return ""
		return id
	return ""
