class_name Payoffs
extends RefCounted
## Weekly payoff slots (phone Services > Payoffs). Each costs more as heat rises. Paid slots help all week;
## a slot you stop paying bites back with its own specific problem. State: Game.facts.payoffs = {id: true}.

const SLOTS := {
	"cops": {"name": "The precinct", "base": 80, "help": "Heat cools faster, and patrol cars wave you past.", "lapse": "The sergeant stops waving. A cruiser sits on your corner all week. (+8 heat)"},
	"judge": {"name": "Judge Harmon", "base": 120, "help": "Evidence and the case grow at half speed.", "lapse": "Judge Harmon signs the warrant he was sitting on. (case +10)"},
	"paper": {"name": "The Ledger newspaper", "base": 60, "help": "No front-page photos of you.", "lapse": "The Ledger prints your photo, third page, flattering angle: none. (+5 heat)"},
}


static func slots(game: Node) -> Dictionary:
	if not game.facts.has("payoffs"):
		game.facts.payoffs = {}
	return game.facts.payoffs


static func paid(game: Node, id: String) -> bool:
	return bool(slots(game).get(id, false))


static func price(game: Node, id: String) -> int:
	var heat: float = float(game.facts.biz.heat) if game.facts.has("biz") else 0.0
	return roundi(float(SLOTS[id].base) * (1.0 + heat / 40.0) / 5.0) * 5


static func toggle(game: Node, id: String) -> String:
	if not SLOTS.has(id):
		return ""
	var s := slots(game)
	s[id] = not bool(s.get(id, false))
	if s[id]:
		return "%s is on the list: $%d a week. %s" % [SLOTS[id].name, price(game, id), SLOTS[id].help]
	return "You stop paying %s. They will notice." % SLOTS[id].name


## Extra weekly-bill lines, called from Business.week before the total.
static func ledger_lines(game: Node) -> Array:
	var out: Array = []
	for id in SLOTS:
		if paid(game, id):
			out.append(["Payoff: " + SLOTS[id].name, price(game, id)])
	return out


## Called once a week: anyone you could not or would not pay bites back. `unpaid` = ids dropped for lack of cash.
static func week(game: Node, unpaid: Array) -> String:
	var b: Dictionary = game.facts.biz
	var out: Array = []
	for id in unpaid:
		slots(game)[id] = false
		match id:
			"cops": b.heat = float(b.heat) + 8.0
			"judge": HeatCase.add(b, 10.0)
			"paper": b.heat = float(b.heat) + 5.0
		out.append(SLOTS[id].lapse)
	return "\n".join(out)


## Daily: the precinct's friendship cools heat.
static func end_day(game: Node) -> void:
	if paid(game, "cops") and game.facts.has("biz"):
		game.facts.biz.heat = maxf(0.0, float(game.facts.biz.heat) - 2.0)
