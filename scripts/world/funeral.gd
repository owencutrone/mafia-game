class_name Funeral
extends RefCounted
## Every death hits in proportion to how close that person was to the hero. bond() scores it 0..100:
## relationship, how well you know them, jobs done together, right-hand man, story role.
## Tiers: < MID a footnote (stays in the funeral home list); MID.. a short service; FULL.. a staged church funeral with
## a eulogy you choose, mourners, the family's reaction, lasting grief, an empty seat and a Wall of the Fallen entry.
## Scenes are click-to-advance only, and the map plays them only when you have stopped (city.gd can_interrupt).

const MID := 35 # content/deaths.json tiers: <35 light, 35-70 medium, 71+ heavy
const FULL := 71
const STORY := ["nicky", "vince"] # scripted deaths: always at least a full service
const MOURNERS := ["sal", "donna", "tony", "paulie", "vince", "gino", "frankie", "joey", "angie"]


static func bond(game: Node, id: String) -> int:
	var p: Dictionary = game.people.get(id, {})
	var m: Dictionary = {}
	if game.crew != null:
		m = game.crew.members.get(id, {})
	var s := maxf(0.0, float(p.get("rel", 0))) * 0.3 + float(p.get("know", 0)) * 6.0
	s += minf(20.0, float(m.get("jobs_done", 0)) * 2.0)
	s += maxf(0.0, float(m.get("loyalty", 0)) - 50.0) * 0.2
	if m.get("was_rh", false) or (game.crew != null and game.crew.right_hand == id):
		s = maxf(s + 40.0, float(FULL))
	if id in STORY:
		s = maxf(s + 40.0, float(FULL))
	return clampi(int(s), 0, 100)


static func tier(game: Node, id: String) -> String:
	var b := bond(game, id)
	return "full" if b >= FULL else ("mid" if b >= MID else "minor")


## The next dead person owed a service, or "". The first sighting sets a day (the day after) so it never lands the moment they die.
static func due(game: Node) -> String:
	if not game.facts.get("mourn", []).is_empty():
		return ""
	var sched: Dictionary = game.facts.get_or_add("funeral_day", {})
	for id: String in Rites.unburied(game):
		if tier(game, id) == "minor":
			continue
		if id == "vince" and game.facts.get("vince_mourned", false) and not StoryScenes.seen("p2_vince_funeral"):
			continue # Nonna's table comes first (the night after); the church service follows it
		if not sched.has(id):
			sched[id] = game.day + 1
		if game.day >= int(sched[id]):
			return id
	return ""


static func mourners(game: Node, id: String) -> Array:
	var out: Array = ["you"]
	for m: String in MOURNERS:
		if m != id and game.people.has(m) and game.people[m].alive and game.people[m].get("met", false) and out.size() < 5:
			out.append(m)
	return out


## The beats for this death from content/deaths.json (funeral.<id> for Vince/Nicky, else by tier), as Cutscene shots.
static func beats(game: Node, id: String) -> Array:
	var fun: Dictionary = game.content.get("deaths", {}).get("funeral", {})
	var t := tier(game, id)
	var list: Array = fun.get(id, fun.get({"full": "heavy", "mid": "medium"}.get(t, "light"), []))
	var n: String = game.person_name(id)
	var out: Array = []
	for b: Dictionary in list:
		var txt: String = str(b.text).replace("{name}", n).replace("{short}", n.split(" ")[0]).replace("{hero}", "Rocco")
		var who: String = StoryScenes.IDS.get(str(b.speaker), "")
		if b.has("choices"):
			var opts: Array = []
			for c: Dictionary in b.choices:
				opts.append({"text": c.text, "tone": c.get("tone", ""), "reply": [{"say": "", "text": c.reply}]})
			out.append({"say": who, "text": txt})
			out.append({"ask": opts})
		else:
			out.append({"say": who, "text": txt})
	return out


static func shots(game: Node, id: String) -> Array:
	var n: String = game.person_name(id)
	var fam: String = game.FAMILY.get(id, "their family").capitalize()
	var out: Array = [{"fade": "out"}, {"place": "church", "tod": "dusk", "caption": "St. Anthony's, the funeral of %s" % n, "stage": mourners(game, id)}]
	out.append_array(beats(game, id))
	var lt: String = str(game.facts.get("letter_" + id, ""))
	out.append({"say": "", "text": {"truth": "%s sit in the front row. They know the truth. They came anyway." % fam,
		"lie": "%s sit in the front row, holding your kind letter. You can't look at them." % fam,
		"pay": "%s sit in the front row. The money helped. It didn't help enough." % fam}.get(lt, "%s sit in the front row." % fam)})
	out.append({"ask": [
		{"text": "Lay a flower on the coffin and say goodbye.", "reply": [{"say": "", "text": "You stay a moment longer than you meant to."}]},
		{"text": "Slip an envelope to the family ($3000).", "reply": [{"say": "", "text": "A hand squeezes yours. Nobody says what it's for."}]},
		{"text": "Stand with the crew and say nothing.", "reply": [{"say": "", "text": "Shoulder to shoulder. It's enough."}]}]})
	out.append({"say": "", "text": "Afterwards you drive past his usual corner. You catch yourself looking for him."})
	return out


## Plays the service, then settles everything. Skipping (Esc) still buries him but skips the extras.
static func play(parent: Node, game: Node, id: String) -> void:
	var t := tier(game, id)
	var res: Dictionary = await Cutscene.play(parent, shots(game, id))
	settle(game, id, res.get("picks", []), bool(res.get("skipped", false)))


static func settle(game: Node, id: String, picks: Array, skipped: bool) -> String:
	var n: String = game.person_name(id)
	var full: bool = tier(game, id) == "full"
	var b := bond(game, id)
	var proper: bool = not game.owns_gang or game.money >= Rites.PROPER
	Rites.funeral(game, id, proper)
	game.facts.get_or_add("funeral_day", {}).erase(id)
	var note: String = "Went to %s's funeral." % n
	if not skipped and not picks.is_empty():
		var tail: int = int(picks[-1])
		var tone := ""
		for sh: Dictionary in shots(game, id):
			if sh.has("ask") and sh.ask[0].has("tone"): # the eulogy choice, when this funeral has one
				tone = str(sh.ask[clampi(int(picks[0]), 0, sh.ask.size() - 1)].get("tone", "")) if picks.size() >= 2 else ""
				break
		if tone == "joke":
			_crew_loyalty(game, 4)
		elif tone != "":
			game.respect += 2
		if tail == 1 and game.money >= 3000:
			game._cash(-3000, "For %s's family" % n)
			game.respect += 3
			for fid in ["sal", "donna"]:
				if game.people.has(fid) and game.people[fid].alive:
					game._rel(fid, 1)
		elif tail == 0:
			game.respect += 1
	# grief scales with how close they were: the crew drags for days, an empty seat stays
	if game.crew != null and full:
		for m in game.crew.alive_ids():
			game.crew.members[m]["grief_until_day"] = game.day + int(b / 10)
	if full:
		game.facts.get_or_add("empty_seat", []).append({"id": id, "name": n, "day": game.day})
	if game.facts.has("fallen") and not game.facts.fallen.is_empty():
		game.facts.fallen[-1]["bond"] = b
	game.remember(note)
	game.changed.emit()
	return note


static func _crew_loyalty(game: Node, n: int) -> void:
	if game.crew == null:
		return
	for m in game.crew.alive_ids():
		game.crew.members[m]["loyalty"] = clampi(int(game.crew.members[m].get("loyalty", 50)) + n, 0, 100)
