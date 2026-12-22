class_name Surveillance
extends RefCounted
## The detective's van: from case stage 2 an unmarked "PLUMBING" van parks near your apartment and the case grows
## faster. Phone > Services > Van gives three ways to deal with it. State: Game.facts.van = {gone_until: day}.

const STAGE := 2
const CASE_BONUS := 1.25
const OPTS := [
	{"id": "chatter", "name": "Feed it fake conversations", "desc": "Boring talk about a nephew's recital. The case cools a bit.", "cost": 0, "risk": "Low"},
	{"id": "coffee", "name": "Send the agents coffee and a note", "desc": "'From a concerned neighbor.' They still watch, but are rattled.", "cost": 25, "risk": ""},
	{"id": "sabotage", "name": "Cut its power cable at night", "desc": "The van leaves for 3 days. If you are seen, the heat is real.", "cost": 150, "risk": "Medium"},
]


static func active(game: Node) -> bool:
	if not game.facts.has("biz") or HeatCase.stage(game.facts.biz) < STAGE:
		return false
	return game.day >= int(game.facts.get("van", {}).get("gone_until", -1))


## Multiplier on the case's daily growth while the van is outside.
static func case_mult(game: Node) -> float:
	return CASE_BONUS if active(game) else 1.0


static func use(game: Node, oid: String, rng: RandomNumberGenerator) -> String:
	if not active(game):
		return "There is no van outside right now."
	var b: Dictionary = game.facts.biz
	var o := {}
	for x in OPTS:
		if x.id == oid:
			o = x
	if o.is_empty():
		return ""
	if game.money < int(o.cost):
		return "That costs $%s." % Retro.fmt(int(o.cost))
	if int(o.cost) > 0:
		game._cash(-int(o.cost), "Surveillance van: " + str(o.name))
	match oid:
		"chatter":
			if rng.randf() < 0.2:
				HeatCase.add(b, 4.0)
				return "You overdo it. Nobody talks about a nephew's recital that long. The agents get curious."
			HeatCase.add(b, -3.0)
			return "Forty minutes on a recital and a cousin's gallbladder. Two agents fall asleep."
		"coffee":
			HeatCase.add(b, -1.5)
			game.facts.van = {"gone_until": game.facts.get("van", {}).get("gone_until", -1)}
			return "A cup each and a note: 'Stay warm.' One of them waves. The other writes it down."
		"sabotage":
			if rng.randf() < 0.3:
				b.heat = float(b.heat) + 8.0
				HeatCase.add(b, 3.0)
				return "A flashlight, a shout. You run. They have your height and your coat."
			game.facts.van = {"gone_until": game.day + 3}
			return Perro.t("A snip in the dark. By morning a tow truck hauls the van away. Detective Brennan is not amused.")
	return ""
