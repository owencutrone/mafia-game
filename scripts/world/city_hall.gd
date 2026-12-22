class_name CityHall
extends RefCounted
## Part 2 city politics: an election every 8 weeks (back a candidate with cash), and inflation
## (costs creep up 1% a week). The mayor sets how hard the cops lean on you and how heavy taxes are.
## State is in biz.fx (mayor, election, favors, hostile, infl). Panel: Law & officials tab.

const ELECTION_EVERY := 56
const CAMPAIGN_DAYS := 14
const TIERS := [5000, 15000, 30000]
const POOL := [
	{"name": "Frank Delaney", "kind": "law-and-order", "strict": 1.4, "tax": 0.9, "line": "\"I'll put every crook in the city behind bars!\""},
	{"name": "Rita Okafor", "kind": "reformer", "strict": 1.1, "tax": 1.15, "line": "\"Clean books, clean streets, clean ballot boxes.\""},
	{"name": "Big Jim Colletti", "kind": "machine boss", "strict": 0.6, "tax": 1.0, "line": "\"Everybody eats in my city.\""},
	{"name": "Dr. Priya Nair", "kind": "good-government", "strict": 1.2, "tax": 1.0, "line": "\"I have a twelve-point plan and a spreadsheet.\""},
	{"name": "Wally Pruitt", "kind": "used-car dealer", "strict": 0.8, "tax": 0.85, "line": "\"Taxes? I'll cut 'em. Also, I got a great deal on this Buick.\""},
]


static func _s(b: Dictionary) -> Dictionary:
	return Fronts.st(b)


static func mayor(b: Dictionary) -> Dictionary:
	return _s(b).mayor


static func tax_mult(b: Dictionary) -> float:
	return float(mayor(b).tax)


static func strict_word(b: Dictionary) -> String:
	var v: float = float(mayor(b).strict)
	return "Lax" if v < 0.8 else ("Fair" if v < 1.2 else "Tough")


static func days_to_election(game: Node) -> int:
	return ELECTION_EVERY - (game.day % ELECTION_EVERY)


static func campaigning(game: Node) -> bool:
	return days_to_election(game) <= CAMPAIGN_DAYS


static func _ensure(b: Dictionary, game: Node, rng: RandomNumberGenerator) -> void:
	var s := _s(b)
	var due: int = game.day + days_to_election(game)
	if int(s.election.get("day", -1)) == due:
		return
	var idx: Array = range(POOL.size())
	var cands: Array = []
	for i in 2:
		var k: int = idx[rng.randi() % idx.size()]
		idx.erase(k)
		cands.append(POOL[k].duplicate())
	s.election = {"day": due, "cands": cands, "backed": [0, 0]}
	game.press("price", "Mayoral Race Heats Up: %s vs %s" % [cands[0].name, cands[1].name])


static func candidates(b: Dictionary, game: Node, rng: RandomNumberGenerator) -> Array:
	if not campaigning(game):
		return []
	_ensure(b, game, rng)
	return _s(b).election.cands


## Candidates for the next election at any time (a full campaign starts early).
static func candidates_any(b: Dictionary, game: Node, rng: RandomNumberGenerator) -> Array:
	_ensure(b, game, rng)
	return _s(b).election.cands


static func back(b: Dictionary, game: Node, ci: int, tier: int, rng: RandomNumberGenerator) -> String:
	var cands := candidates(b, game, rng)
	if cands.is_empty():
		return "There's no campaign right now."
	var amt: int = Fronts.px(b, TIERS[tier])
	if game.money < amt:
		return "A donation like that is $%s." % Retro.fmt(int(amt))
	game._cash(-amt, "Campaign donation: " + cands[ci].name)
	_s(b).election.backed[ci] = int(_s(b).election.backed[ci]) + amt
	_s(b).scr = maxf(0.0, float(_s(b).scr) - 2.0)
	return "You hand %s's campaign manager an envelope marked \"donation\". %s" % [cands[ci].name, cands[ci].line]


static func odds_word(b: Dictionary, ci: int) -> String:
	var bk: Array = _s(b).election.backed
	var w0: float = 1.0 + float(bk[0]) / 1500.0
	var w1: float = 1.0 + float(bk[1]) / 1500.0
	var p: float = (w0 if ci == 0 else w1) / (w0 + w1)
	return "Long shot" if p < 0.3 else ("Even race" if p < 0.55 else "Front-runner")


static func favor(b: Dictionary, game: Node) -> String:
	var s := _s(b)
	if int(s.favors) <= 0:
		return "You have no favors owed. Back the winning candidate."
	s.favors = int(s.favors) - 1
	s.scr = maxf(0.0, float(s.scr) - 35.0)
	HeatCase.add(b, -30.0)
	return "You call a favor from the mayor's office. A file goes missing. The taxman and the detective both shrug. (Scrutiny -35, case -30)"


static func end_day(b: Dictionary, game: Node, rng: RandomNumberGenerator) -> String:
	var s := _s(b)
	var m: Dictionary = s.mayor
	# the mayor's police lean on you (or don't)
	b.heat = maxf(0.0, float(b.heat) + (float(m.strict) - 1.0) * 2.0)
	if int(s.hostile) >= game.day:
		b.heat = float(b.heat) + 0.6
	if campaigning(game):
		_ensure(b, game, rng)
	if game.day % ELECTION_EVERY != 0 or s.election.is_empty() or int(s.election.day) != game.day:
		return ""
	var el: Dictionary = s.election
	var w0: float = 1.0 + float(el.backed[0]) / 1500.0
	var w1: float = 1.0 + float(el.backed[1]) / 1500.0
	var win: int = 0 if rng.randf() < w0 / (w0 + w1) else 1
	var pw: int = Politics.winner(b, game, rng) # a full campaign overrides the donation odds
	if pw >= 0:
		win = pw
	var c: Dictionary = el.cands[win]
	s.mayor = {"name": "Mayor " + c.name, "kind": c.kind, "strict": c.strict, "tax": c.tax}
	var msg := "ELECTION: %s (%s) wins. Cops are now %s, taxes %s." % [c.name, c.kind, strict_word(b).to_lower(), "lower" if float(c.tax) < 1.0 else ("higher" if float(c.tax) > 1.0 else "the same")]
	var mine: int = int(el.backed[win])
	var other: int = int(el.backed[1 - win])
	if mine > 0 and mine >= other:
		s.favors = int(s.favors) + 1
		msg += " You backed the winner: they owe you a favor."
	elif other > mine:
		s.hostile = game.day + 28
		msg += " You backed the loser. The new mayor's cops lean on you for four weeks."
	var pmsg := Politics.resolve(b, game, win)
	if pmsg != "":
		msg += "\n" + pmsg
	s.election = {}
	game.press("price", "%s Wins the Mayor's Race" % c.name)
	game.remember("%s was elected mayor." % c.name)
	return msg


static func week(b: Dictionary, game: Node) -> String:
	var s := _s(b)
	s.infl = float(s.infl) * 1.004
	if game.day % 28 < 7 and float(s.infl) > 1.02:
		return "\nPrices are up %d%% since you started. Cash in a mattress is losing value: put it into property or fronts." % roundi((float(s.infl) - 1.0) * 100.0)
	return ""
