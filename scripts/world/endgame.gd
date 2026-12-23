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
	"skyline": {"title": "The Skyline", "need": "Open your tower with at least 4 floors let.",
		"text": "Your name is in steel on the 40th storey. Tenants pay rent to a family that used to wash dishes. The mayor cuts the ribbon himself and doesn't look you in the eye. Down on the street, a kid points up."},
	"city_hall": {"title": "Own City Hall", "need": "Get your candidate elected mayor, twice.",
		"text": "Two elections, two wins. Permits, patrols, contracts: nothing moves in this city without a phone call to you first. The mayor says it's a partnership. You let him say it."},
	"nightlife": {"title": "Nightlife Empire", "need": "Own all three clubs in the city.",
		"text": "Three doors, three velvet ropes, one name on every guest list. DJs fight to play your rooms, and the Friday queue wraps three blocks. The old bosses never saw it coming: you took the nights, and the nights pay the days."},
	"escape": {"title": "Gone", "need": "Get raided twice, then have $400,000 to vanish with.",
		"text": "A new name, a one-way ticket, a beach where nobody knows your face. You'll never go home. But you're free."},
	"bankrupt": {"title": "Bankrupt", "need": "",
		"text": "Three weeks with nothing in the till. The trailer goes back to the landlord, the car to the bank. Kee hands you a bus ticket and a sandwich. Maybe the next time you start smaller."},
	"taken_down": {"title": "Taken Down", "need": "",
		"text": "The cuffs are cold. The detective reads you your rights like she's enjoying it. The papers will call it the end of an era. Your crew will call it something else."},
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
	if Nightclub.mine(b).size() >= Nightclub.CLUBS.size():
		out.append("nightlife")
	if tower_floors(b) >= 4 and bool(Tower.tw(b).open):
		out.append("skyline")
	if int(Politics.pol(b).wins) >= 2 and bool(Politics.pol(b).office):
		out.append("city_hall")
	return out


static func tower_floors(b: Dictionary) -> int:
	return Tower.tw(b).floors.size()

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


## Santo Perro closing cards: one per ending, then the legacy score.
const STORY_CARDS := {
	"the_terrace_saint": ["The terrace is a school now. Kids learn to read on the roof.", "Nobody remembers who paid. Everybody remembers who stayed."],
	"the_king_of_the_perro": ["Rents go up. So do the flags with your name.", "The leash is gold now. It still holds."],
	"the_ghost": ["A postcard from somewhere warm. No return address.", "The block says you never existed. It says it lovingly."],
	"the_bookkeeper": ["Every number balances. Every number is yours.", "The books are the only thing that never lie."],
}

static func story_cards(game: Node) -> Array:
	var id := str(Missions.flag("ending"))
	var out: Array = STORY_CARDS.get(id, []).duplicate()
	out.append("Legacy score: %d / 100." % legacy(game.facts.get("biz", {}), game))
	return out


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
		"Cash: $%s of $1,000,000 to retire (needs no open case)." % Retro.fmt(int(game.money)),
		"Tower: %s, %d of 4 floors let for The Skyline." % [Tower.stage_name(b), tower_floors(b)],
		"Nightlife: %d of %d clubs owned for the Nightlife Empire." % [Nightclub.mine(b).size(), Nightclub.CLUBS.size()],
		"City Hall: %d of 2 elections won (your mayor in office: %s)." % [int(Politics.pol(b).wins), "yes" if bool(Politics.pol(b).office) else "no"]]


## One concrete next step toward the closest ending. Shown on the report so Part 2 always has a visible target.
static func next_step(b: Dictionary, game: Node) -> String:
	if b.has("ending"):
		return ""
	if not available(b, game).is_empty():
		return "An ending is open to you. Take it on the Weekly report tab, or keep building."
	var m := Campaign.metrics(b, game)
	var best := ""
	var best_f := -1.0
	for o in Campaign.OBJECTIVES:
		if not o.has("path") or Campaign.met(o.need, m):
			continue
		var f := 0.0
		var n := 0
		for k in o.need:
			n += 1
			f += minf(float(m.get(k, 0)) / float(o.need[k]), 1.0) if k != "clean" else float(m.clean)
		f /= maxf(n, 1)
		if f > best_f:
			best_f = f
			best = "Closest ending: %s (%d%%). %s" % [PATHS[o.path].title, roundi(f * 100.0), o.desc]
	return best
