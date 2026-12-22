class_name BizDepth
extends RefCounted
## Part 2 depth: daily books (cash in/out per day), crew traits, rival reactions to your selling,
## and small business events. Pure rules; state lives in biz.books / biz.today (JSON-safe).

const BOOK_DAYS := 14
## Each crew man gets one stable trait (from his id). Effects run at end of day / week.
const TRAITS := {
	"charmer": {"name": "Charmer", "tip": "Regulars love him: +1 reputation a day in a random market."},
	"hothead": {"name": "Hothead", "tip": "Picks fights on the corner: +1 heat a day."},
	"gambler": {"name": "Gambler", "tip": "Bets the till now and then. Sometimes comes back up."},
	"thrifty": {"name": "Thrifty", "tip": "Asks for less money: wage is 20% lower."},
	"greedy": {"name": "Greedy", "tip": "Wants a bigger envelope: wage is 30% higher, but he moves boxes."},
}
const TRAIT_IDS := ["charmer", "hothead", "gambler", "thrifty", "greedy"]
const BASE_WAGE := 250


static func trait_of(id: String) -> String:
	return TRAIT_IDS[absi(id.hash()) % TRAIT_IDS.size()]


static func wage_of(id: String) -> int:
	match trait_of(id):
		"thrifty": return roundi(BASE_WAGE * 0.8)
		"greedy": return roundi(BASE_WAGE * 1.3)
	return BASE_WAGE


static func wages(game: Node) -> int:
	var n := 0
	if game.crew != null:
		for id in game.crew.alive_ids():
			n += wage_of(str(id))
	return n


## Called from Game._cash. Tracks today's money in and out.
static func record(b: Dictionary, amount: int) -> void:
	if not b.has("today"):
		b.today = {"in": 0, "out": 0}
	if amount > 0:
		b.today["in"] = int(b.today["in"]) + amount
	else:
		b.today["out"] = int(b.today["out"]) - amount


static func close_day(b: Dictionary, day: int) -> void:
	if not b.has("books"):
		b.books = []
	var t: Dictionary = b.get("today", {"in": 0, "out": 0})
	b.books.append({"day": day, "in": int(t["in"]), "out": int(t["out"])})
	b.books = b.books.slice(-BOOK_DAYS)
	b.today = {"in": 0, "out": 0}


## Lines for the ledger screen: last days, newest first, with a profit column.
static func book_lines(b: Dictionary, n := 7) -> Array:
	var out := []
	var books: Array = b.get("books", [])
	for i in range(books.size() - 1, maxi(-1, books.size() - 1 - n), -1):
		var e: Dictionary = books[i]
		var p: int = int(e["in"]) - int(e["out"])
		out.append("Day %d: in $%s, out $%s, %s $%s" % [int(e.day), Retro.fmt(int(e["in"])), Retro.fmt(int(e["out"])), "up" if p >= 0 else "down", Retro.fmt(int(absi(p)))])
	return out


static func week_profit(b: Dictionary) -> int:
	var p := 0
	for e in b.get("books", []).slice(-7):
		p += int(e["in"]) - int(e["out"])
	return p


## Everything that happens overnight. Returns text lines (may be empty).
static func end_day(b: Dictionary, game: Node, rng: RandomNumberGenerator) -> String:
	var out: Array = []
	close_day(b, game.day)
	if game.crew != null:
		for id in game.crew.alive_ids():
			var nm: String = str(game.PEOPLE.get(id, {}).get("name", id))
			match trait_of(str(id)):
				"charmer":
					var d: String = Business.MARKETS[rng.randi() % Business.MARKETS.size()]
					b.rep[d] = minf(100.0, float(b.rep[d]) + 1.0)
				"hothead":
					b.heat = float(b.heat) + 1.0
					if rng.randf() < 0.12:
						b.heat = float(b.heat) + 4.0
						out.append("%s threw a punch at a customer who haggled. The cops heard about it." % nm)
				"gambler":
					if rng.randf() < 0.2:
						var amt := rng.randi_range(20, 60)
						if rng.randf() < 0.5 and game.money >= amt:
							game._cash(-amt, nm + " lost it at cards")
							out.append("%s lost $%s of the till at a card game. He swears it was a sure thing." % [nm, Retro.fmt(int(amt))])
						else:
							game._cash(amt, nm + " won at cards")
							out.append("%s came back $%s up from a card game and tipped the house." % [nm, Retro.fmt(int(amt))])
	if not PerroBiz.calm(b):
		out.append_array(_rival_reactions(b, game, rng))
	var ev := "" if PerroBiz.quiet(b) else _event(b, game, rng)
	if ev != "":
		out.append(ev)
	return "\n".join(out)


## Selling hard in a rival's district annoys them; a rival you're friends with may warn or tax you.
static func _rival_reactions(b: Dictionary, game: Node, rng: RandomNumberGenerator) -> Array:
	var out: Array = []
	for d in Business.MARKETS:
		var g := Turf.owner(b, d)
		if g == "" or g == "you" or not game.FACTIONS.has(g):
			continue
		var sold := 0.0
		for k in b.supply:
			if str(k).begins_with(d + ":"):
				sold += float(b.supply[k])
		if sold >= 4.0:
			Turf._change(b, g, -3)
			var gname: String = game.FACTIONS[g].name
			if rng.randf() < 0.4:
				out.append("%s noticed you moving boxes in %s. They did not like it." % [gname, Business.mname(d)])
			if Turf.feeling(b, g) <= -40 and Business.stock(b) > 0 and rng.randf() < 0.3:
				var lot: Dictionary = b.lots[rng.randi() % b.lots.size()]
				var n := mini(int(lot.qty), rng.randi_range(2, 5))
				lot.qty = int(lot.qty) - n
				b.lots = b.lots.filter(func(l): return int(l.qty) > 0)
				out.append("RETALIATION: %s's boys leaned on your runner in %s and took %d boxes of %s." % [gname, Business.mname(d), n, Business.GOODS[lot.good].name])
	return out


## A small random business event with a named cause. 25% chance a day.
static func _event(b: Dictionary, game: Node, rng: RandomNumberGenerator) -> String:
	if rng.randf() > 0.25:
		return ""
	match rng.randi() % 4:
		0:
			var tip := rng.randi_range(30, 90)
			game._cash(tip, "A grateful customer")
			return "A regular's cousin got a big deal off your goods and left $%s on the counter." % Retro.fmt(int(tip))
		1:
			b.heat = maxf(0.0, float(b.heat) - 5.0)
			return "The sergeant's nephew got a job at your front. Heat cools down a little."
		2:
			var d: String = Business.MARKETS[rng.randi() % Business.MARKETS.size()]
			b.rep[d] = minf(100.0, float(b.rep[d]) + 6.0)
			return "Word is spreading in %s that your stuff is the good stuff. Reputation up." % Business.mname(d)
		_:
			var fee := mini(game.money, rng.randi_range(20, 50))
			if fee > 0:
				game._cash(-fee, "Parking tickets")
				return "The van collected parking tickets. $%s gone." % Retro.fmt(int(fee))
	return ""
