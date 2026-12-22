class_name Mayor
extends RefCounted
## City elections every 8 weeks. The mayor sets police strictness (heat decay, payoff prices) for the term.
## Back a candidate with cash during the 7-day campaign; a bigger pot raises their odds. Back the loser and the
## cops lean on you for the term. State: Game.facts.mayor = {term: n, strict: float, name, next_vote: day, backed: id, pot: {id: $}}.

const TERM_DAYS := 56
const CAMPAIGN_DAYS := 7
const CANDIDATES := {
	"rourke": {"name": "Reform Rourke", "strict": 1.35, "tag": "Tough on crime. Wears a lot of flag pins."},
	"moretti": {"name": "Big Jim Moretti", "strict": 0.75, "tag": "Everybody eats. Mostly his cousins."},
	"whitlock": {"name": "Abigail Whitlock", "strict": 1.0, "tag": "Boring, honest, hard to read."},
}
const BACK_AMOUNTS := [200, 500, 1000]
const START := {"name": "Mayor Dolan", "strict": 1.0}


static func st(game: Node) -> Dictionary:
	if not game.facts.has("mayor"):
		game.facts.mayor = {"term": 1, "strict": 1.0, "name": START.name, "next_vote": 56, "backed": "", "pot": {}, "grudge": false}
	return game.facts.mayor


static func strict(game: Node) -> float:
	var m := st(game)
	return float(m.strict) * (1.15 if bool(m.grudge) else 1.0)


static func campaigning(game: Node) -> bool:
	var m := st(game)
	return game.day >= int(m.next_vote) - CAMPAIGN_DAYS and game.day < int(m.next_vote)


static func back(game: Node, cid: String, amount: int) -> String:
	if not campaigning(game):
		return "No election right now. The next vote is day %d." % int(st(game).next_vote)
	if not CANDIDATES.has(cid):
		return ""
	var m := st(game)
	if str(m.backed) != "" and str(m.backed) != cid:
		return "You already backed %s. Money has memory." % CANDIDATES[m.backed].name
	if game.money < amount:
		return "You don't have $%d." % amount
	game._cash(-amount, "Campaign fund: " + str(CANDIDATES[cid].name))
	m.backed = cid
	m.pot[cid] = int(m.pot.get(cid, 0)) + amount
	return "$%d in an envelope for %s. They will remember your name, for better or worse." % [amount, CANDIDATES[cid].name]


## Daily tick. Returns a line when the vote is held, or a light heat effect applied silently.
static func end_day(game: Node, rng: RandomNumberGenerator) -> String:
	if not game.facts.has("biz"):
		return ""
	var m := st(game)
	var b: Dictionary = game.facts.biz
	b.heat = maxf(0.0, float(b.heat) + (strict(game) - 1.0) * 0.8) # a strict mayor keeps heat from cooling
	if game.day < int(m.next_vote):
		return ""
	var weights := {}
	var total := 0.0
	for id in CANDIDATES:
		weights[id] = 1.0 + float(m.pot.get(id, 0)) / 500.0
		total += weights[id]
	var r := rng.randf() * total
	var win: String = CANDIDATES.keys()[0]
	for id in CANDIDATES:
		r -= weights[id]
		if r <= 0.0:
			win = id
			break
	var backed: String = str(m.backed)
	m.name = CANDIDATES[win].name
	m.strict = CANDIDATES[win].strict
	m.term = int(m.term) + 1
	m.next_vote = game.day + TERM_DAYS
	m.pot = {}
	m.backed = ""
	m.grudge = backed != "" and backed != win
	var line := "ELECTION: %s is the new mayor." % m.name
	if backed == win:
		HeatCase.add(b, -8.0)
		b.heat = maxf(0.0, float(b.heat) - 10.0)
		line += " You backed a winner. The chief hears about it, and the heat on you drops."
	elif m.grudge:
		line += " You backed the other horse. The precinct has noticed. Expect more attention this term."
	game.press("general", line)
	return line
