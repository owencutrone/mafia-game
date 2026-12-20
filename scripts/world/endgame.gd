class_name Endgame
extends RefCounted
## Part 2 endings. Checked weekly; the player chooses when to take one (none are forced
## except getting taken down). State: biz.ending = path id once chosen.

const PATHS := {
	"top_family": {"title": "Top of the City", "need": "Rank first among all families for 4 weeks running.",
		"text": "The other bosses come to you now. They kiss the ring at your table, and the city runs on your word. Somewhere a kid is washing dishes, watching. You remember being him."},
	"kingpin": {"title": "Kingpin", "need": "Control 6 districts.",
		"text": "Six districts, one name. Every corner, every truck, every envelope. You built an empire out of a borrowed pizza car."},
	"retire": {"title": "The Quiet Life", "need": "Have $100,000 and no open case on you.",
		"text": "You sell the business to someone younger and hungrier. A house by the water, tomatoes in the garden. Nobody calls. Some nights, you miss it."},
	"escape": {"title": "Gone", "need": "Get raided twice, then have $40,000 to vanish with.",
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
	if game.money >= 100000 and HeatCase.stage(b) == 0:
		out.append("retire")
	if int(HeatCase.case(b).raids) >= 2 and game.money >= 40000:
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

## Lines for the report: progress toward each ending.
static func progress(b: Dictionary, game: Node) -> Array:
	var st := RivalAI.standings(b, game)
	var place := 1
	for i in st.size():
		if st[i][0] == "you":
			place = i + 1
	return ["Standing: #%d of %d families (%d weeks on top)." % [place, st.size(), int(b.get("top_weeks", 0))],
		"Turf: %d of 6 districts for Kingpin." % Turf.yours(b).size(),
		"Cash: $%d of $100,000 to retire (needs no open case)." % game.money]
