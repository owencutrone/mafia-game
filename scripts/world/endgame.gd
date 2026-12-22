class_name Endgame
extends RefCounted
## Part 2 endings. Checked weekly; the player chooses when to take one (none are forced
## except getting taken down). State: biz.ending = path id once chosen.

const PATHS := {
	"top_family": {"title": "Top of the City", "need": "Rank first among all families for 4 weeks running.",
		"text": "The other bosses come to you now. They kiss the ring at your table, and the city runs on your word. Somewhere a kid is washing dishes, watching. You remember being him."},
	"kingpin": {"title": "Kingpin", "need": "Control 6 districts.",
		"text": "Six districts, one name. Every corner, every truck, every envelope. You built an empire out of a borrowed pizza car."},
	"retire": {"title": "The Quiet Life", "need": "Have $1,000,000 and no open case on you.",
		"text": "You sell the business to someone younger and hungrier. A house by the water, tomatoes in the garden. Nobody calls. Some nights, you miss it."},
	"escape": {"title": "Gone", "need": "Get raided twice, then have $400,000 to vanish with.",
		"text": "A new name, a one-way ticket, a beach where nobody knows your face. You'll never go home. But you're free."},
	"taken_down": {"title": "Taken Down", "need": "",
		"text": "The cuffs are cold. Detective Brennan reads you your rights like she's enjoying it. The papers will call it the end of an era. Your crew will call it something else."},
}


## Which endings the player can take now: [path ids].
static func available(b: Dictionary, game: Node) -> Array:
	var out := []
	var st := RivalAI.standings(b, game)
	if int(b.get("top_weeks", 0)) >= 4:
		out.append("top_family")
	if Turf.yours(b).size() >= 6:
		out.append("kingpin")
	if game.money >= 1000000 and HeatCase.stage(b) == 0:
		out.append("retire")
	if int(HeatCase.case(b).raids) >= 2 and game.money >= 400000:
		out.append("escape")
	return out

## Weekly: track how long you've been on top; three raids takes you down.
static func week(b: Dictionary, game: Node) -> String:
	var st := RivalAI.standings(b, game)
	b.top_weeks = int(b.get("top_weeks", 0)) + 1 if st[0][0] == "you" else 0
	if int(HeatCase.case(b).raids) >= 3 and not b.has("ending"):
		b.ending = "taken_down"
		game.record_finish(PATHS.taken_down.title)
		return "ENDING: Taken Down."
	var av := available(b, game)
	if not av.is_empty() and not b.get("ending_told", false):
		b.ending_told = true
		return "You could end it now: %s. (Weekly report tab.)" % ", ".join(av.map(func(p): return PATHS[p].title))
	return ""

static func take(b: Dictionary, game: Node, path: String) -> String:
	if path != "taken_down" and not path in available(b, game):
		return "Not yet. " + PATHS[path].need
	b.ending = path
	game.record_finish(PATHS[path].title)
	game.remember("The end: " + PATHS[path].title + ".")
	return PATHS[path].title

## Legacy score 0-100 from what you built, who you kept, and how clean you stayed.
static func legacy(b: Dictionary, game: Node) -> int:
	var met := 0
	var kept := 0
	for id in game.people:
		if game.people[id].met:
			met += 1
			if game.people[id].alive:
				kept += 1
	var s := 0.0
	s += minf(game.money / 1000000.0, 1.0) * 25.0
	s += minf(Turf.yours(b).size() / 6.0, 1.0) * 25.0
	s += (float(kept) / maxi(met, 1)) * 25.0
	s += minf(Medals.earned(game).size() / 18.0, 1.0) * 15.0
	s += 10.0 if HeatCase.stage(b) == 0 else 0.0
	return clampi(roundi(s), 0, 100)


## "What happened to everyone": a line per person you met, from how they ended up with you.
static func epilogue(b: Dictionary, game: Node) -> Array:
	var out := []
	for id in game.people:
		var p: Dictionary = game.people[id]
		if not p.met:
			continue
		var n: String = game.person_name(id)
		if not p.alive:
			out.append("%s is gone. You still say the name at Sunday dinner." % n)
		elif int(p.rel) >= 40:
			out.append("%s never left your side. They still tell the story wrong, and you let them." % n)
		elif int(p.rel) <= -30:
			out.append("%s never forgave you. You hear they cross the street when your car goes by." % n)
		else:
			out.append("%s went on with life. A card at Christmas, sometimes." % n)
	return out


## Lines for the report: progress toward each ending.
static func progress(b: Dictionary, game: Node) -> Array:
	var st := RivalAI.standings(b, game)
	var place := 1
	for i in st.size():
		if st[i][0] == "you":
			place = i + 1
	return ["Standing: #%d of %d families (%d weeks on top)." % [place, st.size(), int(b.get("top_weeks", 0))],
		"Turf: %d of 6 districts for Kingpin." % Turf.yours(b).size(),
		"Cash: $%s of $1,000,000 to retire (needs no open case)." % Retro.fmt(int(game.money))]
