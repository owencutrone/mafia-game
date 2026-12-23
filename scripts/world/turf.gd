class_name Turf
extends RefCounted
## Part 2: turf, crew hits, rival attacks, deals, and the weekly report.
## State lives in Game.facts.biz.turf (JSON-safe). District keys are City.DISTRICTS
## letters; owner is a gang id, "you", or "" (nobody). hold 0-100 = how firmly held.
## Gang feelings use GangRelations, stored in biz.turf.rel.
## Every action has options (Owen's rule): take turf by muscle, buy in, or share it;
## answer a rival by a hit, a truce, or paying for protection.

const START_HOLD := 60
const HIT_DANGER := {"street": 5, "lieutenant": 7, "boss_cousin": 9}
const HIT_PAY := {"street": 250, "lieutenant": 600, "boss_cousin": 1500}
const HIT_NAMES := {"street": "a street dealer", "lieutenant": "a lieutenant", "boss_cousin": "the boss's cousin"}
const DEALS := {
	"truce": {"name": "Truce", "cost": 2000, "days": 14, "rel": 15,
		"tip": "Pay $2000: no attacks from them for two weeks."},
	"protection": {"name": "Protection", "cost": 0, "weekly": 1200, "rel": 10,
		"tip": "$1200 a week: they keep their hands off you and half of everyone else's attacks fail."},
	"partnership": {"name": "Partnership", "cost": 0, "days": 28, "rel": 20, "need_rel": 0,
		"tip": "Only with friends: sell in their turf, they get a cut. Their rivals hear about it."},
}
const BUY_IN_PER_HOLD := 200       # buy a neutral corner instead of fighting for it
const TRIBUTE := 1000               # weekly protection money from the shops in each district you hold


static func state(b: Dictionary) -> Dictionary:
	if not b.has("turf"):
		var t := {"districts": {}, "deals": {}, "log": [], "rel": GangRelations.with_defaults().to_dict()}
		for k in City.DISTRICTS:
			var f: String = City.DISTRICTS[k].faction
			t.districts[k] = {"owner": f, "hold": START_HOLD if f != "" else 0}
		b.turf = t
	for k in City.DISTRICTS: # districts added after a save was made
		if not b.turf.districts.has(k):
			var f2: String = City.DISTRICTS[k].faction
			b.turf.districts[k] = {"owner": f2, "hold": START_HOLD if f2 != "" else 0}
	return b.turf

static func rel(b: Dictionary) -> GangRelations:
	return GangRelations.from_dict(state(b).rel)

static func _save_rel(b: Dictionary, g: GangRelations) -> void:
	state(b).rel = g.to_dict()

## How a gang feels about you (the player's outfit counts as "you").
static func feeling(b: Dictionary, gang: String) -> int:
	return rel(b).get_rel("you", gang)

static func _change(b: Dictionary, gang: String, amount: int) -> void:
	var g := rel(b)
	g.change("you", gang, amount)
	_save_rel(b, g)
	if amount < 0:
		RivalWar.wrong(b, gang, -amount)   # bosses remember (scripts/world/rival_war.gd)

static func owner(b: Dictionary, d: String) -> String:
	return str(state(b).districts.get(d, {}).get("owner", ""))

static func yours(b: Dictionary) -> Array:
	var out := []
	for d in state(b).districts:
		if owner(b, d) == "you":
			out.append(d)
	return out

static func _log(b: Dictionary, game: Node, text: String) -> void:
	state(b).log.append({"day": game.day, "text": text})
	if state(b).log.size() > 30:
		state(b).log.pop_front()

static func has_deal(b: Dictionary, game: Node, gang: String, kind: String) -> bool:
	var d: Dictionary = state(b).deals.get(gang, {})
	return d.get("kind", "") == kind and (int(d.get("until", 0)) >= game.day or kind == "protection")

static func _send(game: Node, ids: Array, danger: int, rng: RandomNumberGenerator, tags: Array) -> Dictionary:
	var out: Dictionary = game.crew.send(ids, danger, rng, game.day, false, tags)
	for r in out.results:
		if r.result == "death" and game.people.has(r.id):
			game.people[r.id].alive = false
			game.remember("%s died in a turf fight." % game._short(r.id))
	return out

static func _best(out: Dictionary) -> String:
	var order := ["success", "partial", "fail", "death"]
	var best := "death"
	for r in out.results:
		if order.find(r.result) < order.find(best):
			best = r.result
	return best if not out.results.is_empty() else "fail"


# ---------- taking turf: muscle, money, or a share ----------

## Send crew to push into a district. Danger grows with how firmly it's held.
static func push(b: Dictionary, game: Node, d: String, ids: Array, rng: RandomNumberGenerator) -> String:
	ids = ids.filter(func(i): return game.crew != null and game.crew.is_available(i, game.day))
	if ids.is_empty():
		return "Nobody free to send."
	var t: Dictionary = state(b).districts[d]
	if str(t.owner) != "you" and str(t.owner) != "":
		PerroBiz.attacked(b, str(t.owner)) # the Bookkeeper's peace ends with the first push
	if t.owner == "you":
		return "That's already yours."
	if t.owner != "" and has_deal(b, game, t.owner, "truce"):
		return "You have a truce with them. Breaking it would cost you everywhere."
	var danger := clampi(2 + int(t.hold) / 15 + (0 if t.owner == "" else 1), 1, 10)
	var out := _send(game, ids, danger, rng, ["fight"])
	var res := _best(out)
	var nm: String = City.DISTRICTS[d].name
	if t.owner != "":
		_change(b, t.owner, -20)
	match res:
		"success", "partial":
			t.hold = int(t.hold) - (40 if res == "success" else 20)
			if int(t.hold) <= 0:
				var prev: String = t.owner
				t.owner = "you"
				t.hold = 30
				_log(b, game, "You took %s%s." % [nm, " from " + game.FACTIONS[prev].name if prev != "" and game.FACTIONS.has(prev) else ""])
				return "%s is yours now. Hold it." % nm
			_log(b, game, "Your crew pushed into %s." % nm)
			return "Your crew pushed hard in %s. Their grip is slipping (hold %d)." % [nm, int(t.hold)]
		_:
			b.heat = float(b.heat) + 5.0
			_log(b, game, "A push into %s went bad." % nm)
			return "The push into %s went bad.%s" % [nm, " Someone didn't come back." if res == "death" else ""]

## Buy a neutral corner: no blood, just money.
static func buy_in(b: Dictionary, game: Node, d: String) -> String:
	var t: Dictionary = state(b).districts[d]
	if t.owner != "":
		return "Somebody already runs %s. You'd have to push or make a deal." % City.DISTRICTS[d].name
	var cost := 30 * BUY_IN_PER_HOLD
	if game.money < cost:
		return "Buying in costs $%s." % Retro.fmt(int(cost))
	game._cash(-cost, "Bought in: " + City.DISTRICTS[d].name)
	t.owner = "you"
	t.hold = 30
	_log(b, game, "You bought your way into %s." % City.DISTRICTS[d].name)
	return "You paid the right people $%s. A corner of %s is yours." % [Retro.fmt(int(cost)), City.DISTRICTS[d].name]


# ---------- hits for money ----------

## A contract hit on a rival: big money, big risk, and they never forget.
static func hit(b: Dictionary, game: Node, gang: String, target: String, id: String, rng: RandomNumberGenerator) -> String:
	if game.crew == null or not game.crew.is_available(id, game.day):
		return "Nobody free to send."
	if has_deal(b, game, gang, "truce") or has_deal(b, game, gang, "partnership"):
		return "You have a deal with them. A hit would blow it up."
	var out := _send(game, [id], int(HIT_DANGER[target]), rng, ["fight"])
	var res := _best(out)
	var nm: String = game._short(id)
	var gname: String = game.FACTIONS[gang].name if game.FACTIONS.has(gang) else gang
	b.heat = float(b.heat) + 8.0
	PerroBiz.attacked(b, gang)
	if res == "success":
		game._gain(int(HIT_PAY[target]), 5, "Hit on " + gname)
		_change(b, gang, -35)
		var g := rel(b)
		for other in game.FACTIONS:   # their rivals like you more
			if g.is_rival(gang, other):
				g.change("you", other, 10)
		_save_rel(b, g)
		_log(b, game, "%s took out %s of %s." % [nm, HIT_NAMES[target], gname])
		return "%s did it. $%s. %s will want blood." % [nm, Retro.fmt(int(HIT_PAY[target])), gname]
	_change(b, gang, -20)
	_log(b, game, "A hit on %s failed." % gname)
	return "%s botched it and %s knows who sent him.%s" % [nm, gname, " He's dead." if res == "death" else ""]


# ---------- deals ----------

static func deal(b: Dictionary, game: Node, gang: String, kind: String) -> String:
	var spec: Dictionary = DEALS[kind]
	if feeling(b, gang) < int(spec.get("need_rel", -100)):
		return "They don't like you enough for that."
	if game.money < int(spec.cost):
		return "That costs $%s." % Retro.fmt(int(spec.cost))
	if int(spec.cost) > 0:
		game._cash(-int(spec.cost), "%s with %s" % [spec.name, gang])
	state(b).deals[gang] = {"kind": kind, "until": game.day + int(spec.get("days", 0))}
	_change(b, gang, int(spec.rel))
	var gname: String = game.FACTIONS[gang].name if game.FACTIONS.has(gang) else gang
	var g := rel(b)
	var heard := []
	for other in game.FACTIONS:   # who will hear about this
		if other != gang and g.is_rival(gang, other):
			g.change("you", other, -10)
			heard.append(game.FACTIONS[other].name)
	_save_rel(b, g)
	_log(b, game, "%s with %s." % [spec.name, gname])
	return "%s with %s.%s" % [spec.name, gname, (" %s heard about it." % ", ".join(heard)) if not heard.is_empty() else ""]

static func end_deal(b: Dictionary, gang: String) -> String:
	state(b).deals.erase(gang)
	return "Deal's off."


# ---------- weekly: rivals strike back, fees, report ----------

## Called from BizOptions.settle_week. Rivals who hate you hit your turf or stock.
static func week(b: Dictionary, game: Node, rng: RandomNumberGenerator) -> String:
	var out := []
	var protected_by := ""
	for gang in state(b).deals.keys():
		var dl: Dictionary = state(b).deals[gang]
		if dl.kind == "protection":
			var fee: int = DEALS.protection.weekly
			if game.money >= fee:
				game._cash(-fee, "Protection for " + gang)
				protected_by = gang
			else:
				state(b).deals.erase(gang)
				_change(b, gang, -25)
				out.append("You couldn't pay %s for protection. Deal's off, and they're insulted." % gang)
		elif int(dl.until) < game.day:
			state(b).deals.erase(gang)
			out.append("Your %s with %s ran out." % [dl.kind, gang])
	var mine_now := yours(b)
	if not mine_now.is_empty():
		var pay := TRIBUTE * mine_now.size()
		game._cash(pay, "Protection money from your turf")
		out.append("The shops in your %d district%s paid $%s in protection." % [mine_now.size(), "" if mine_now.size() == 1 else "s", Retro.fmt(int(pay))])
	var guard := 0.0
	if game.crew != null:
		for id in game.crew.alive_ids():
			guard += float(game.crew.members[id].skill)
	for gang in game.FACTIONS:
		if PerroBiz.calm(b) or gang == game.gang or feeling(b, gang) > -40 or has_deal(b, game, gang, "truce") \
				or has_deal(b, game, gang, "partnership") or gang == protected_by:
			continue
		var chance := clampf(0.35 - guard / 100.0, 0.05, 0.35) * (0.5 if protected_by != "" else 1.0) \
			* (0.5 if HeatCase.has(b, "security") else 1.0)
		if rng.randf() >= chance:
			continue
		var gname: String = game.FACTIONS[gang].name
		var mine := yours(b)
		if not mine.is_empty() and rng.randf() < 0.5:
			var d: String = mine[rng.randi() % mine.size()]
			var t: Dictionary = state(b).districts[d]
			t.hold = int(t.hold) - 25
			if int(t.hold) <= 0:
				t.owner = gang
				t.hold = 30
				out.append("%s took %s from you." % [gname, City.DISTRICTS[d].name])
			else:
				out.append("%s hit your corners in %s (hold %d)." % [gname, City.DISTRICTS[d].name, int(t.hold)])
		elif Business.stock(b) > 0:
			var l: Dictionary = b.lots[rng.randi() % b.lots.size()]
			var lost := maxi(1, int(l.qty) / 2)
			l.qty = int(l.qty) - lost
			b.lots = b.lots.filter(func(x): return int(x.qty) > 0)
			out.append("%s's guys hit your stash and walked off with %d boxes." % [gname, lost])
		else:
			continue
		_log(b, game, out[-1])
	for line in ([] if PerroBiz.calm(b) else RivalWar.week(b, game, rng)):   # rackets, offers, retaliation (scripts/world/rival_war.gd)
		out.append(line)
		_log(b, game, line)
	for line in ([] if PerroBiz.calm(b) else RivalAI.week(b, game, rng)):   # the other gangs' week (scripts/world/rival_ai.gd)
		out.append(line)
		_log(b, game, line)
	for line in RivalDealers.week(b, game, rng):   # rival dealers fight for customers (rival_dealers.gd)
		out.append(line)
		_log(b, game, line)
	for line in ([] if PerroBiz.calm(b) else BossMood.week(b, game, rng)):   # rival boss personalities, telegraphed moves (boss_mood.gd)
		out.append(line)
		_log(b, game, line)
	for line in Campaign.week(b, game, rng):   # rank, objectives, weekly goal (scripts/world/campaign.gd)
		out.append(line)
		_log(b, game, line)
	var end_line := Endgame.week(b, game)
	if end_line != "":
		out.append(end_line)
	for m in Medals.check(game):
		out.append("Medal: %s." % m.name)
	return " ".join(out)

## Lines for the weekly report screen: money, crew moods, heat, turf and disputes.
static func report(b: Dictionary, game: Node) -> Array:
	var lines := ["WEEK ENDING DAY %d" % game.day, ""]
	var total := 0
	for l in b.get("ledger", []):
		lines.append("  %s: $%s" % [l[0], Retro.fmt(int(l[1]))])
		total += int(l[1])
	lines.append("Bills paid: $%d.  Cash now: $%d.%s" % [total, game.money,
		"  Owe Fat Benny $%d." % int(b.debt) if int(b.debt) > 0 else ""])
	var life = game.get("crew_life")
	if game.crew != null:
		for id in game.crew.alive_ids():
			var line := "  %s, %s" % [game._short(id), Crew.rank(game.crew.members[id].skill)]
			if life != null:
				line += ": %s. %s" % [life.band(game.crew, id, game.day), ", ".join(life.reasons(id, game.day).slice(0, 2))]
			lines.append(line)
	lines.append("Heat: %d%s.  %s's case: %s." % [roundi(float(b.heat)), "  (raid risk)" if float(b.heat) >= 45.0 else "",
		HeatCase.detective(), HeatCase.stage_name(b)])
	var mine := yours(b)
	lines.append("Your turf: %s" % (", ".join(mine.map(func(d): return City.DISTRICTS[d].name)) if not mine.is_empty() else "none yet"))
	for gang in game.FACTIONS:
		if gang != game.gang:
			var f := feeling(b, gang)
			if f <= -40 or state(b).deals.has(gang):
				lines.append("  %s: %s%s" % [game.FACTIONS[gang].name, game.stance(f),
					" (%s)" % state(b).deals[gang].kind if state(b).deals.has(gang) else ""])
	var recent: Array = state(b).log.filter(func(e): return game.day - int(e.day) <= 7)
	if not recent.is_empty():
		lines.append("This week:")
		for e in recent:
			lines.append("  Day %d: %s" % [int(e.day), e.text])
	return lines
