class_name RivalWar
extends RefCounted
## Part 2: rival gangs as real opponents. Each boss runs a racket (income that feeds their power),
## remembers how you treated them (grudge), makes offers and ultimatums (tribute, truce, alliance,
## give-back), and retaliates with fire, theft and van hits you can SEE: a rival van on the map and
## a burned hideout floor. Every choice has several options labelled Low/Medium/High (Crew.risk_word),
## never percentages, and crew death risk stays capped at Crew.MAX_DEATH (40%).
## State: Turf.state(b).war = {rackets, grudge, offers, vans, next_id}; b.burned while your hideout is torched.

const OFFER_DAYS := 10
const BURN_REPAIR := 5000
const VAN_DAYS := 3
const KINDS := ["tribute", "truce", "alliance", "giveback"]

static var _content: Dictionary = {}


static func content() -> Dictionary:
	if _content.is_empty():
		var f := FileAccess.open("res://content/rival_bosses.json", FileAccess.READ)
		if f != null:
			var d: Variant = JSON.parse_string(f.get_as_text())
			if d is Dictionary:
				_content = d
	return _content

static func boss(gang: String) -> Dictionary:
	return content().get(gang, {"racket": "a racket", "income": 3000, "aggression": 0.4, "lines": {}})

static func say(gang: String, key: String) -> String:
	return str(boss(gang).get("lines", {}).get(key, ""))

static func war(b: Dictionary) -> Dictionary:
	var t: Dictionary = Turf.state(b)
	if not t.has("war"):
		t["war"] = {"rackets": {}, "grudge": {}, "offers": [], "vans": [], "next_id": 1}
	return t["war"]

static func _name(game: Node, gang: String) -> String:
	return str(game.FACTIONS[gang].name) if game.FACTIONS.has(gang) else gang

static func _leader(game: Node, gang: String) -> String:
	return str(game.FACTIONS[gang].leader) if game.FACTIONS.has(gang) else gang

static func risk(p: float) -> String:
	return Crew.risk_word(clampf(p, 0.0, Crew.MAX_DEATH))


# ---------- grudges and rackets ----------

## Called whenever you wrong a gang (Turf._change with a negative amount).
static func wrong(b: Dictionary, gang: String, amount: int) -> void:
	var w: Dictionary = war(b)
	w.grudge[gang] = clampi(int(w.grudge.get(gang, 0)) + amount, 0, 150)

static func grudge(b: Dictionary, gang: String) -> int:
	return int(war(b).grudge.get(gang, 0))

static func racket_health(b: Dictionary, gang: String) -> int:
	return int(war(b).rackets.get(gang, 100))

## One line per rival for the panel: what they run and how healthy it is.
static func racket_line(b: Dictionary, gang: String) -> String:
	var h: int = racket_health(b, gang)
	return "%s (%s)" % [boss(gang).racket, "thriving" if h >= 80 else ("hurting" if h >= 40 else "wrecked")]

static func rivals(game: Node) -> Array:
	return game.FACTIONS.keys().filter(func(g: String) -> bool: return g != game.gang)

## Hit a rival's business. how: "torch" (High risk, big), "tipoff" (Low, small, anonymous), "bribe" (Medium, costs cash).
static func sabotage(b: Dictionary, game: Node, gang: String, how: String, id: String, rng: RandomNumberGenerator) -> String:
	var w: Dictionary = war(b)
	var gname: String = _name(game, gang)
	var rn: String = str(boss(gang).racket)
	match how:
		"tipoff":
			b.heat = maxf(0.0, float(b.heat) - 2.0)
			w.rackets[gang] = maxi(0, racket_health(b, gang) - 15)
			if rng.randf() < 0.15:
				wrong(b, gang, 10)
				return "You tipped the cops about %s. Somebody saw you near the phone booth." % rn
			return "An anonymous tip about %s. The cops raid it. Nobody knows it was you." % rn
		"bribe":
			if game.money < 3000:
				return "A bribe to their driver costs $3000."
			game._cash(-3000, "Bribed %s's driver" % gname)
			w.rackets[gang] = maxi(0, racket_health(b, gang) - 25)
			wrong(b, gang, rng.randi_range(0, 15))
			return "Their driver 'lost' a truckload of %s's goods. $3000 well spent." % rn
		_:
			if game.crew == null or not game.crew.is_available(id, game.day):
				return "Nobody free to send."
			var out: Dictionary = Turf._send(game, [id], clampi(4 + int(power_of(b, gang) / 40), 3, 8), rng, ["fight"])
			var res: String = Turf._best(out)
			b.heat = float(b.heat) + 6.0
			Evidence.crime(game, "torch", true)
			wrong(b, gang, 25)
			if res == "success" or res == "partial":
				w.rackets[gang] = maxi(0, racket_health(b, gang) - (50 if res == "success" else 25))
				Turf._log(b, game, "%s torched %s's %s." % [game._short(id), gname, rn])
				return "%s set fire to %s. %s will want an answer." % [game._short(id), rn, _leader(game, gang)]
			return "The torch job on %s went wrong.%s" % [rn, " He didn't come back." if res == "death" else ""]

static func power_of(b: Dictionary, gang: String) -> int:
	return RivalAI.power(b, gang)

## Odds label for sending crew against a gang, from their hidden death chance.
static func fight_risk(game: Node, id: String, gang: String, b: Dictionary) -> String:
	if game.crew == null or id == "" or not game.crew.members.has(id):
		return "High"
	return risk(game.crew.death_chance(id, clampi(4 + int(power_of(b, gang) / 40), 3, 8), game.day, ["fight"]))


# ---------- the weekly turn ----------

static func _push_offer(b: Dictionary, game: Node, gang: String, kind: String, amount: int, extra: Dictionary = {}) -> Dictionary:
	var w: Dictionary = war(b)
	for o in w.offers:
		if o.gang == gang:
			return {}    # one thing at a time from each boss
	var o := {"id": int(w.next_id), "gang": gang, "kind": kind, "amount": amount, "day": game.day, "until": game.day + OFFER_DAYS}
	o.merge(extra)
	w.next_id = int(w.next_id) + 1
	w.offers.append(o)
	Audio.play_sfx("offer_in")
	return o

static func _van(b: Dictionary, game: Node, gang: String, district: String, kind: String) -> void:
	var w: Dictionary = war(b)
	w.vans.append({"gang": gang, "district": district, "kind": kind, "until": game.day + VAN_DAYS})
	Audio.play_sfx("arson_fire" if kind == "arson" else "van_arrive", 0.0, -4.0)

static func _shield(b: Dictionary, game: Node, gang: String) -> bool:
	return Turf.has_deal(b, game, gang, "truce") or Turf.has_deal(b, game, gang, "partnership") or Turf.has_deal(b, game, gang, "protection")

## Called from Turf.week. Returns news lines.
static func week(b: Dictionary, game: Node, rng: RandomNumberGenerator) -> Array:
	var news: Array = []
	var w: Dictionary = war(b)
	w.vans = w.vans.filter(func(v: Dictionary) -> bool: return int(v.until) >= game.day)
	# unanswered offers expire as a refusal
	var live: Array = []
	for o in w.offers:
		if int(o.until) < game.day:
			news.append("You never answered %s. He takes the silence as a no." % _leader(game, o.gang))
			wrong(b, o.gang, 15)
			Turf._change(b, o.gang, -10)
		else:
			live.append(o)
	w.offers = live
	for gang in rivals(game):
		var bs: Dictionary = boss(gang)
		var aggr: float = float(bs.get("aggression", 0.4))
		var h: int = racket_health(b, gang)
		# their racket earns: stronger gangs, and it heals
		RivalAI._set_power(b, gang, RivalAI.power(b, gang) + int(float(bs.get("income", 300)) / 200.0 * h / 100.0))
		w.rackets[gang] = mini(100, h + 8)
		var g: int = grudge(b, gang)
		var feel: int = Turf.feeling(b, gang)
		w.grudge[gang] = maxi(0, g - 3)
		if _shield(b, game, gang):
			continue
		var gname: String = _name(game, gang)
		var power: int = RivalAI.power(b, gang)
		# 1) retaliation: how you treated them decides how hard and how soon
		if (feel <= -30 or g >= 25) and rng.randf() < clampf(0.1 + g / 200.0 + aggr * 0.2, 0.0, 0.6):
			var line: String = _retaliate(b, game, gang, aggr, rng)
			if line != "":
				news.append(line)
				w.grudge[gang] = g / 2     # score partly settled
				continue
		# 2) offers and ultimatums, in their voice
		if w.offers.size() >= 2 or rng.randf() > 0.3:
			continue
		var made: Dictionary = {}
		if g >= 25 and feel <= -20 and not Turf.yours(b).is_empty() and rng.randf() < 0.5:
			var mine: Array = Turf.yours(b)
			made = _push_offer(b, game, gang, "giveback", 400 + power * 4, {"district": mine[rng.randi() % mine.size()]})
		elif feel >= 30:
			made = _push_offer(b, game, gang, "alliance", 0)
		elif feel <= -40 and rng.randf() < 0.5:
			made = _push_offer(b, game, gang, "truce", 250)
		elif feel < 20 and power >= RivalAI.power(b, game.gang) and game.day > 10:
			made = _push_offer(b, game, gang, "tribute", 150 + power * 3)
		if not made.is_empty():
			news.append("%s sends word: %s wants your answer." % [_leader(game, gang), KINDS_NAME[made.kind]])
			if rng.randf() < 0.6:
				var cities: Array = Turf.state(b).districts.keys()
				_van(b, game, gang, str(cities[rng.randi() % cities.size()]), "envoy")
	return news

const KINDS_NAME := {"tribute": "a tribute demand", "truce": "a truce", "alliance": "an alliance", "giveback": "an ultimatum"}

static func _retaliate(b: Dictionary, game: Node, gang: String, aggr: float, rng: RandomNumberGenerator) -> String:
	var gname: String = _name(game, gang)
	var who: String = _leader(game, gang)
	var kinds: Array = ["theft", "muscle"]
	if aggr >= 0.45 or grudge(b, gang) >= 60:
		kinds.append("arson")
	if b.has("van"):
		kinds.append("van")
	var k: String = kinds[rng.randi() % kinds.size()]
	var districts: Array = Turf.state(b).districts.keys()
	var at: String = str(districts[rng.randi() % districts.size()])
	var protect: float = 0.5 if HeatCase.has(b, "security") else 1.0
	if k != "muscle" and rng.randf() > protect:
		return "%s's guys came for your place and found the security. They left." % gname
	match k:
		"arson":
			if Business.storage(b).hidden:
				k = "theft"
			else:
				var lost: int = Business.stock(b) * 6 / 10
				for l in b.lots:
					l.qty = int(l.qty) - int(l.qty) * 6 / 10
				b.lots = b.lots.filter(func(x: Dictionary) -> bool: return int(x.qty) > 0)
				b["burned"] = {"day": game.day, "by": gang}
				if not b.has("floor_events"):
					b.floor_events = []
				b.floor_events.append({"type": "arson", "day": game.day, "by": gang})
				b.floor_events = b.floor_events.slice(-5)
				_van(b, game, gang, at, "arson")
				game.press("raid", "Warehouse Fire on the Waterfront")
				return "%s: \"%s\" Your hideout burned.%s Production is stopped until you repair it ($%s)." % [who, say(gang, "raid"), " %d boxes gone." % lost if lost > 0 else "", Retro.fmt(int(BURN_REPAIR))]
		"van":
			var v: Dictionary = b.van
			b.erase("van")
			_van(b, game, gang, str(v.get("to", at)), "ambush")
			return "%s's guys ran your delivery van off the road. The load is gone. %s" % [gname, say(gang, "revenge")]
		"muscle":
			var mine: Array = Turf.yours(b)
			if not mine.is_empty():
				var d: String = str(mine[rng.randi() % mine.size()])
				var t: Dictionary = Turf.state(b).districts[d]
				t.hold = int(t.hold) - 25
				_van(b, game, gang, d, "muscle")
				if int(t.hold) <= 0:
					t.owner = gang
					t.hold = 30
					return "%s took %s from you. \"%s\"" % [gname, City.DISTRICTS[d].name, say(gang, "revenge")]
				return "%s's muscle leaned on your corners in %s (hold %d)." % [gname, City.DISTRICTS[d].name, int(t.hold)]
			k = "theft"
	if k == "theft" and Business.stock(b) > 0:
		var l: Dictionary = b.lots[rng.randi() % b.lots.size()]
		var n: int = maxi(1, int(l.qty) / 2)
		l.qty = int(l.qty) - n
		b.lots = b.lots.filter(func(x: Dictionary) -> bool: return int(x.qty) > 0)
		_van(b, game, gang, at, "theft")
		return "%s's van backed up to your stash and left with %d boxes." % [gname, n]
	return ""

static func burned(b: Dictionary) -> bool:
	return b.has("burned")

static func repair(b: Dictionary, game: Node) -> String:
	if not burned(b):
		return "Nothing to repair."
	if game.money < BURN_REPAIR:
		return "Repairs cost $%s." % Retro.fmt(int(BURN_REPAIR))
	game._cash(-BURN_REPAIR, "Repaired the burned hideout")
	b.erase("burned")
	return "Contractors patch the burned floor. Production can restart."


# ---------- offers and what you can answer ----------

static func offer(b: Dictionary, id: int) -> Dictionary:
	for o in war(b).offers:
		if int(o.id) == id:
			return o
	return {}

## [{id, label, risk, tip}] for one offer. Always several choices, each with a risk word.
static func options(b: Dictionary, game: Node, o: Dictionary, crew_id: String = "") -> Array:
	var gang: String = o.gang
	var amt: int = int(o.amount)
	var strong: float = float(RivalAI.power(b, gang)) / 200.0
	var fight: String = fight_risk(game, crew_id, gang, b)
	match str(o.kind):
		"tribute":
			return [
				{"id": "pay", "label": "Pay $%s" % Retro.fmt(int(amt)), "risk": "Low", "tip": "Safe. They leave you alone for three weeks."},
				{"id": "haggle", "label": "Haggle", "risk": risk(0.12 + strong * 0.2), "tip": "Might cut it in half. A bad try insults him."},
				{"id": "refuse", "label": "Refuse", "risk": risk(0.2 + strong * 0.3), "tip": "They will come for your place."},
				{"id": "fight", "label": "Send your man to answer", "risk": fight, "tip": "Hurts their power if it works."},
			]
		"truce":
			return [
				{"id": "accept", "label": "Accept the truce", "risk": "Low", "tip": "Two weeks of peace."},
				{"id": "demand", "label": "Accept, but demand $%s" % Retro.fmt(int(amt)), "risk": risk(0.14), "tip": "Might insult him, might get paid."},
				{"id": "refuse", "label": "Refuse", "risk": risk(0.18 + strong * 0.2), "tip": "The war goes on."},
			]
		"alliance":
			return [
				{"id": "accept", "label": "Accept", "risk": "Low", "tip": "A partnership. Their rivals hear about it."},
				{"id": "joint", "label": "Join a raid on their rival", "risk": fight, "tip": "Pays well, but it costs you with their enemy."},
				{"id": "decline", "label": "Decline politely", "risk": "Low", "tip": "They'll understand. Mostly."},
			]
		_:
			return [
				{"id": "yield", "label": "Hand back %s" % City.DISTRICTS[o.district].name, "risk": "Low", "tip": "Lose the district, keep the peace."},
				{"id": "pay", "label": "Pay $%s to keep it" % Retro.fmt(int(amt)), "risk": risk(0.1 + strong * 0.15), "tip": "A fee instead of the turf."},
				{"id": "refuse", "label": "Refuse", "risk": risk(0.25 + strong * 0.3), "tip": "That means war."},
			]

static func respond(b: Dictionary, game: Node, id: int, choice: String, crew_id: String, rng: RandomNumberGenerator) -> String:
	var o: Dictionary = offer(b, id)
	if o.is_empty():
		return "That offer is gone."
	var gang: String = o.gang
	var amt: int = int(o.amount)
	var w: Dictionary = war(b)
	var res := ""
	var done := true
	match str(o.kind) + ":" + choice:
		"tribute:pay", "giveback:pay":
			if game.money < amt:
				return "That costs $%s." % Retro.fmt(int(amt))
			game._cash(-amt, "Paid %s" % _name(game, gang))
			Turf.state(b).deals[gang] = {"kind": "truce", "until": game.day + 21}
			Turf._change(b, gang, 8)
			res = say(gang, "thanks") + " (Peace for three weeks.)"
		"tribute:haggle":
			if rng.randf() < 0.55:
				var half: int = amt / 2
				game._cash(-mini(half, game.money), "Haggled with %s" % _name(game, gang))
				Turf.state(b).deals[gang] = {"kind": "truce", "until": game.day + 14}
				res = "%s grumbles and takes $%s. Two weeks of peace." % [_leader(game, gang), Retro.fmt(int(half))]
			else:
				Turf._change(b, gang, -10)
				wrong(b, gang, 10)
				res = "%s: \"%s\" The price stays $%s and he is insulted." % [_leader(game, gang), say(gang, "insult"), Retro.fmt(int(amt))]
				done = false
				o.amount = amt
				o.until = game.day + 3
		"tribute:refuse", "giveback:refuse", "truce:refuse":
			Turf._change(b, gang, -15)
			wrong(b, gang, 30)
			res = "%s: \"%s\" Expect trouble." % [_leader(game, gang), say(gang, "insult")]
		"tribute:fight":
			if crew_id == "" or game.crew == null or not game.crew.is_available(crew_id, game.day):
				return "Nobody free to send."
			var out: Dictionary = Turf._send(game, [crew_id], clampi(4 + RivalAI.power(b, gang) / 40, 3, 8), rng, ["fight"])
			var r: String = Turf._best(out)
			Turf._change(b, gang, -25)
			wrong(b, gang, 25)
			if r == "success" or r == "partial":
				RivalAI._set_power(b, gang, RivalAI.power(b, gang) - 15)
				res = "Your man made the collectors regret the trip. %s's power drops." % _name(game, gang)
			else:
				res = "Your man got the worst of it.%s" % (" He's dead." if r == "death" else "")
		"truce:accept":
			Turf.state(b).deals[gang] = {"kind": "truce", "until": game.day + 14}
			Turf._change(b, gang, 20)
			res = say(gang, "thanks") + " (Truce for two weeks.)"
		"truce:demand":
			if rng.randf() < 0.5:
				game._gain(amt, 0, "Truce payment from %s" % _name(game, gang))
				Turf.state(b).deals[gang] = {"kind": "truce", "until": game.day + 14}
				Turf._change(b, gang, 5)
				res = "%s pays $%s and signs. Grudgingly." % [_leader(game, gang), Retro.fmt(int(amt))]
			else:
				Turf._change(b, gang, -12)
				res = "%s: \"%s\" No truce." % [_leader(game, gang), say(gang, "insult")]
		"alliance:accept":
			Turf.state(b).deals[gang] = {"kind": "partnership", "until": game.day + 28}
			Turf._change(b, gang, 15)
			var g: GangRelations = Turf.rel(b)
			for other in game.FACTIONS:
				if other != gang and other != game.gang and g.is_rival(gang, other):
					g.change("you", other, -10)
			Turf._save_rel(b, g)
			res = say(gang, "thanks") + " (Partnership, four weeks.)"
		"alliance:joint":
			if crew_id == "" or game.crew == null or not game.crew.is_available(crew_id, game.day):
				return "Nobody free to send."
			var out2: Dictionary = Turf._send(game, [crew_id], clampi(4 + RivalAI.power(b, gang) / 50, 3, 7), rng, ["fight"])
			var r2: String = Turf._best(out2)
			if r2 == "success" or r2 == "partial":
				game._gain(4000, 3, "Joint raid with %s" % _name(game, gang))
				Turf._change(b, gang, 18)
				res = "The raid went well. $4000 and %s owes you." % _leader(game, gang)
			else:
				Turf._change(b, gang, 4)
				res = "The raid went sideways.%s" % (" Your man didn't make it." if r2 == "death" else " He got out.")
		"alliance:decline":
			Turf._change(b, gang, -3)
			res = "%s takes it well. Mostly." % _leader(game, gang)
		"giveback:yield":
			var d: String = str(o.get("district", ""))
			if Turf.owner(b, d) == "you":
				Turf.state(b).districts[d].owner = gang
				Turf.state(b).districts[d].hold = 40
			Turf._change(b, gang, 15)
			res = "You hand back %s. %s nods." % [City.DISTRICTS.get(d, {}).get("name", "the corner"), _leader(game, gang)]
		_:
			return "He didn't understand that."
	if done:
		w.offers = w.offers.filter(func(x: Dictionary) -> bool: return int(x.id) != id)
	Turf._log(b, game, "%s: %s" % [_leader(game, gang), KINDS_NAME[o.kind]])
	return res


# ---------- what the map shows ----------

## Vans on the streets: [{gang, district, kind, color}] for the city view.
static func map_vans(b: Dictionary, game: Node) -> Array:
	var out: Array = []
	if not b.has("turf"):
		return out
	for v in war(b).vans:
		if int(v.until) >= game.day:
			var c: String = str(game.FACTIONS.get(v.gang, {}).get("color", "888888"))
			out.append({"gang": v.gang, "district": v.district, "kind": v.kind, "color": c})
	return out
