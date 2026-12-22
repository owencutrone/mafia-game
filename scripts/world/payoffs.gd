class_name Payoffs
extends RefCounted
## Weekly payoffs, shown in the phone (Services > Payoffs). This is the phone face of the bribed officials in
## legal.gd (state in biz.fx.officials), so there is ONE system: pay an official and he helps all week; stop paying
## (or can't cover the bills) and he bites back with his own problem (Legal.missed_payment).
## Price rises with heat and inflation (Legal.official_cost). Aliases below keep older code (director, evidence) working.

const OFFICIAL := {"cops": "sergeant", "judge": "judge", "paper": "editor", "inspector": "inspector", "detective": "detective", "alderman": "alderman", "union": "union"}
const SLOTS := {
	"cops": {"name": "Sgt. Dugan, the precinct", "help": "Heat cools 3 extra a day, and patrol cars wave you past."},
	"judge": {"name": "Judge Halloran", "help": "+30% to win any trial, and evidence grows at half speed."},
	"paper": {"name": "Marty Kline at the newspaper", "help": "Heat -1 a day, scrutiny -0.5 a day. No front-page photos."},
	"inspector": {"name": "Inspector Pruitt", "help": "Scrutiny falls 1 extra a day. Imports get through customs more often."},
	"detective": {"name": "Detective Brennan's partner", "help": "The case against you shrinks 1.5 a day. Risky."},
	"alderman": {"name": "Alderman Reyes", "help": "Fronts wash 12% more, buildings gain value."},
	"union": {"name": "Big Lou Brandt, the union", "help": "Honest income +15% and no strikes."},
}


static func _b(game: Node) -> Dictionary:
	return game.facts.biz if game.facts.has("biz") else {}


static func paid(game: Node, id: String) -> bool:
	var b := _b(game)
	return not b.is_empty() and Legal.official(b, OFFICIAL[id])


static func price(game: Node, id: String) -> int:
	var b := _b(game)
	if b.is_empty():
		return int(Legal.OFFICIALS[OFFICIAL[id]].week)
	return Legal.official_cost(b, OFFICIAL[id])


static func toggle(game: Node, id: String) -> String:
	var b := _b(game)
	if not OFFICIAL.has(id) or b.is_empty():
		return ""
	if paid(game, id):
		return Legal.drop(b, OFFICIAL[id])
	return Legal.bribe(b, game, OFFICIAL[id])


## Weekly bill lines for officials, lawyer and accountant (Business.week adds them to the bills).
static func ledger_lines(game: Node) -> Array:
	var b := _b(game)
	return [] if b.is_empty() else Legal.week_lines(b)


## Can't cover the bills: every payoff lapses, each with its own problem.
static func week(game: Node, unpaid: Array) -> String:
	var b := _b(game)
	if b.is_empty() or unpaid.is_empty():
		return ""
	return "The payoffs lapse." + Legal.missed_payment(b, game)


static func end_day(_game: Node) -> void:
	pass # the officials' daily effects run in Legal.end_day
