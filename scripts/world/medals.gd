class_name Medals
extends RefCounted
## Medals: pins for things you did. No difficulty, no grind: each is a fact about your story.
## Earned ids live in Game.facts.medals (saved) and are mirrored to the meta file, so the
## Medals app can show a collection that outlives one save. Lifetime counters: facts.life.

const SETS := ["Story", "Soldier", "Earner", "Diplomat", "Ghost", "Legend"]

## id -> {set, name, line (funny), need (plain), test: Callable(game, biz) -> bool}
static func defs() -> Array:
	return story_defs() + [
		{"id": "first_week", "set": "Soldier", "name": "Fresh Off the Boat", "need": "Survive your first week.",
			"line": "Nobody died. Mostly.", "t": func(g, b): return g.day >= 8},
		{"id": "capo", "set": "Soldier", "name": "Made", "need": "Reach rank 3.",
			"line": "Mom can finally brag at church.", "t": func(g, b): return not g.is_perro() and g.rank_index() >= 2},
		{"id": "top_rank", "set": "Soldier", "name": "Top of the Ladder", "need": "Reach the highest rank.",
			"line": "The chair is warm. Somebody used to sit here.", "t": func(g, b): return not g.is_perro() and g.next_rank().is_empty()},
		{"id": "own_gang", "set": "Soldier", "name": "Own Boss", "need": "Run your own outfit.",
			"line": "Now the problems are yours too.", "t": func(g, b): return g.owns_gang},
		{"id": "crew3", "set": "Soldier", "name": "Three's a Crew", "need": "Have 3 people on your crew.",
			"line": "Enough for a card game or a heist.", "t": func(g, b): return g.crew != null and g.crew.alive_ids().size() >= 3},
		{"id": "cash_1k", "set": "Earner", "name": "Folding Money", "need": "Hold $10,000.",
			"line": "Your wallet no longer rattles.", "t": func(g, b): return g.money >= 10000},
		{"id": "cash_25k", "set": "Earner", "name": "Mattress Millionaire (ish)", "need": "Hold $250,000.",
			"line": "The mattress is getting lumpy.", "t": func(g, b): return g.money >= 250000},
		{"id": "cash_100k", "set": "Earner", "name": "Six Figures", "need": "Hold $1,000,000.",
			"line": "Your accountant stopped crying.", "t": func(g, b): return g.money >= 1000000},
		{"id": "earned_50k", "set": "Earner", "name": "Honest Day's Dishonest Work", "need": "Earn $500,000 in total.",
			"line": "Lifetime earnings, not what's left.", "t": func(g, b): return int(life(g).get("earned", 0)) >= 50000},
		{"id": "front", "set": "Earner", "name": "Legit-ish", "need": "Own a front business.",
			"line": "The sign says Laundromat. The sign is lying.", "t": func(g, b): return not Fronts.owned(b).is_empty()},
		{"id": "turf3", "set": "Diplomat", "name": "Neighbourhood Watch", "need": "Hold 3 districts.",
			"line": "Everybody knows whose block this is.", "t": func(g, b): return Turf.yours(b).size() >= 3},
		{"id": "met20", "set": "Diplomat", "name": "Knows a Guy", "need": "Meet 20 people.",
			"line": "And that guy knows a guy.", "t": func(g, b): return _met(g) >= 20},
		{"id": "favours5", "set": "Diplomat", "name": "Good Neighbour", "need": "Finish 5 favours.",
			"line": "Strange for a mobster, but nice.", "t": func(g, b): return (g.facts.get("side_done", []) as Array).size() >= 5},
		{"id": "clean_case", "set": "Ghost", "name": "Spotless", "need": "Reach Part Two with no open case.",
			"line": "The detective is bored.", "t": func(g, b): return int(g.facts.get("chapter", 1)) >= 5 and HeatCase.stage(b) == 0},
		{"id": "raided", "set": "Ghost", "name": "Door Kicked In", "need": "Survive a police raid.",
			"line": "They took the cash. Not the cannoli.", "t": func(g, b): return int(HeatCase.case(b).raids) >= 1},
		{"id": "end_any", "set": "Legend", "name": "The End", "need": "Reach any ending.",
			"line": "Every story stops somewhere.", "t": func(g, b): return b.has("ending")},
		{"id": "end_top", "set": "Legend", "name": "Top of the City", "need": "Take the Top of the City ending.",
			"line": "", "t": func(g, b): return b.get("ending", "") == "top_family"},
		{"id": "end_quiet", "set": "Legend", "name": "Tomatoes", "need": "Take the Quiet Life ending.",
			"line": "Best sauce in the county.", "t": func(g, b): return b.get("ending", "") == "retire"},
		{"id": "end_king", "set": "Legend", "name": "Kingpin", "need": "Take the Kingpin ending.",
			"line": "Six districts, one name.", "t": func(g, b): return b.get("ending", "") == "kingpin"},
		{"id": "end_sky", "set": "Legend", "name": "Head in the Clouds", "need": "Take The Skyline ending.",
			"line": "Your name, forty storeys up.", "t": func(g, b): return b.get("ending", "") == "skyline"},
		{"id": "end_hall", "set": "Legend", "name": "Honorable Mayor's Friend", "need": "Take the Own City Hall ending.",
			"line": "It's a partnership. He says so.", "t": func(g, b): return b.get("ending", "") == "city_hall"},
		{"id": "end_night", "set": "Legend", "name": "Last Call", "need": "Take the Nightlife Empire ending.",
			"line": "Three doors, one guest list.", "t": func(g, b): return b.get("ending", "") == "nightlife"},
	]


## Santo Perro story medals: chapters, proofs, the voice you used, the four endings.
static func story_defs() -> Array:
	var out := []
	var names := ["", "Two Weeks", "The Offer", "The War", "The Peace Payment"]
	for n in range(1, 5):
		out.append({"id": "story_ch%d" % n, "set": "Story", "name": "Chapter %d: %s" % [n, names[n]], "need": "Finish every main mission of chapter %d." % n,
			"line": "", "t": func(g, b): return _chapter_done(g, n)})
	out.append({"id": "story_proofs", "set": "Story", "name": "Evidence Locker", "need": "Collect all three proofs.",
		"line": "The Clipping, the Silence, the Ball.", "t": func(g, b): return g.is_perro() and Missions.st().proofs.size() >= 3})
	for k in ["force", "finesse", "heart"]:
		out.append({"id": "style_" + k, "set": "Story", "name": k.capitalize() + " First", "need": "Pick %s four times in the story." % k,
			"line": "", "t": func(g, b): return g.is_perro() and int(Missions.st().style.get(k, 0)) >= 4})
	var ends := {"the_terrace_saint": "The Terrace Saint", "the_king_of_the_perro": "The King of the Perro", "the_ghost": "The Ghost", "the_bookkeeper": "The Bookkeeper"}
	for k in ends:
		out.append({"id": "story_" + k, "set": "Story", "name": ends[k], "need": "Reach the %s ending." % ends[k],
			"line": "", "t": func(g, b): return g.is_perro() and Missions.st().get("ended", false) and str(Missions.flag("ending")) == k})
	return out


static func _chapter_done(g, n: int) -> bool:
	if not g.is_perro():
		return false
	var done: Array = Missions.st().done
	var any := false
	for id in Missions.all():
		var m: Dictionary = Missions.all()[id]
		if m.get("side", false) or int(m.get("chapter", 0)) != n:
			continue
		any = true
		if not id in done:
			return false
	return any


static func _met(g) -> int:
	var n := 0
	for id in g.people:
		if g.people[id].met:
			n += 1
	return n


static func life(g) -> Dictionary:
	if not g.facts.has("life"):
		g.facts.life = {}
	if not g.facts.life.has("earned"):
		g.facts.life["earned"] = 0
	return g.facts.life


static func earned(g) -> Array:
	return g.facts.get("medals", [])


## Award anything newly met. Returns the new medal defs (the caller shows toasts).
static func check(g) -> Array:
	var b: Dictionary = g.facts.get("biz", {})
	var have: Array = g.facts.get("medals", [])
	var fresh := []
	for d in defs():
		if d.id in have:
			continue
		if d.t.call(g, b):
			have.append(d.id)
			fresh.append(d)
	if not fresh.is_empty():
		g.facts.medals = have
		save_meta(have)
	return fresh


## Collection across every save.
static func meta_ids() -> Array:
	if not FileAccess.file_exists(Game.META_PATH):
		return []
	var d = JSON.parse_string(FileAccess.get_file_as_string(Game.META_PATH))
	return d.get("medals", []) if typeof(d) == TYPE_DICTIONARY else []


static func save_meta(ids: Array) -> void:
	var d = {}
	if FileAccess.file_exists(Game.META_PATH):
		var p = JSON.parse_string(FileAccess.get_file_as_string(Game.META_PATH))
		if typeof(p) == TYPE_DICTIONARY:
			d = p
	var all: Array = d.get("medals", [])
	for i in ids:
		if not i in all:
			all.append(i)
	d.medals = all
	var f := FileAccess.open(Game.META_PATH, FileAccess.WRITE)
	if f != null:
		f.store_string(JSON.stringify(d))
