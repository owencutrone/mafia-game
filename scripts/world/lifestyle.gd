class_name Lifestyle
extends RefCounted
## Spending your business profits on your own life (phone app "Life"). Every buy has a real payoff, not just a number.
## State: Game.facts.life = {owned [ids], last {id: day}, stress 0-100, later [{day, text, resp, cash}]}.
## Item keys: price, desc, once (buy one time) or cd (days before it can be bought again), upkeep (daily cost),
##   resp (respect), heat (heat removed now), loy (crew loyalty to everyone), stress (stress change now),
##   perk_heat / perk_stress (daily change while owned), hp (heist hit point), cash_day (daily income), later [days, text, resp, cash_day].
## Part 2 only (needs the business). No map places: Life is a phone app so it works on any map.

const CATS := {
	"homes": "Homes", "wheels": "Cars", "style": "Style", "night": "Nightlife", "art": "Art",
	"sea": "Yacht", "give": "Giving", "family": "Family", "rest": "Rest", "guard": "Security",
}
const STRESS_HIGH := 70

const ITEMS := {
	"beach_house": {"cat": "homes", "name": "Beach house, Cape May", "price": 450000, "upkeep": 600, "once": true, "resp": 3, "perk_stress": 3,
		"desc": "A vacation home with a porch. Stress melts away every day you own it. The seagulls know nothing."},
	"mansion": {"cat": "homes", "name": "Hilltop mansion", "price": 4500000, "upkeep": 3000, "once": true, "resp": 10, "loy": 6, "perk_heat": 2, "perk_stress": 2,
		"desc": "Gates, hedges, a driveway longer than your childhood. Cops hate gates: heat drops daily. The crew is proud to work for you."},
	"garage_collector": {"cat": "wheels", "name": "Collector's garage", "price": 280000, "upkeep": 300, "once": true, "resp": 3,
		"desc": "Climate-controlled. Park your whole collection. Men who own one are called 'sir' by mechanics."},
	"classic_car": {"cat": "wheels", "name": "'58 Eldorado, mint", "price": 380000, "once": true, "resp": 6, "loy": 2,
		"desc": "Chrome you can shave in. Buys respect on any block. The boys ask to wash it."},
	"suit_bespoke": {"cat": "style", "name": "Bespoke three-piece, Savile Row", "price": 9000, "once": true, "resp": 3,
		"desc": "Fitted over three visits. Rivals notice before you speak."},
	"watch": {"cat": "style", "name": "Gold wristwatch", "price": 45000, "once": true, "resp": 4,
		"desc": "Heavy. Says you never need to check the time, because everyone waits for you."},
	"dinner_crew": {"cat": "night", "name": "Dinner for the crew, Alfredo's", "price": 3000, "cd": 3, "loy": 4, "stress": -4,
		"desc": "Red sauce, a long table, everyone laughs. Crew loyalty up. Repeatable every 3 days."},
	"velvet_room": {"cat": "night", "name": "Table at the Velvet Room", "price": 8000, "cd": 4, "resp": 2, "stress": -8,
		"desc": "Champagne, a singer, a few handshakes. People will say they saw you there."},
	"open_bar": {"cat": "night", "name": "Open bar night for the crew", "price": 25000, "cd": 7, "loy": 9, "resp": 1, "stress": -8,
		"desc": "Somebody ends up in the fountain. Nobody will say who. Big loyalty boost."},
	"painting": {"cat": "art", "name": "Oil painting, 'Harbor at Dusk'", "price": 60000, "once": true, "resp": 2, "heat": 8,
		"desc": "Paid cash through a gallery, which looks great on paper. Respect and a little heat gone."},
	"sculpture": {"cat": "art", "name": "Bronze sculpture, 'The Wrestlers'", "price": 400000, "once": true, "resp": 5, "heat": 16,
		"desc": "A fine place to park dirty money. Shows you have taste, or know someone who does."},
	"stradivarius": {"cat": "art", "name": "Antique violin", "price": 1500000, "once": true, "resp": 9, "heat": 25,
		"desc": "Nobody in the family plays. Everybody looks at it. Serious collectors visit, then respect you."},
	"yacht": {"cat": "sea", "name": "Yacht, 'Sweet Cannoli'", "price": 6500000, "upkeep": 4000, "once": true, "resp": 14, "loy": 6, "perk_heat": 3, "perk_stress": 3,
		"desc": "Cops can't wiretap the ocean. Heat bleeds off daily. The crew will never shut up about it."},
	"yacht_party": {"cat": "sea", "name": "Party on the yacht", "price": 60000, "cd": 10, "need": "yacht", "resp": 4, "loy": 6, "stress": -15,
		"desc": "Judges, singers and one very confused priest. A night they remember."},
	"church_plate": {"cat": "give", "name": "Church collection plate", "price": 2000, "cd": 2, "heat": 6, "resp": 1,
		"desc": "Father Mike sleeps better. The neighborhood talks kindly. A little heat gone."},
	"soup_kitchen": {"cat": "give", "name": "Fund the soup kitchen", "price": 12000, "cd": 5, "heat": 14, "resp": 2, "stress": -5,
		"desc": "A hot meal for two hundred. The block starts watching your back, and the cops' tips dry up."},
	"hospital_wing": {"cat": "give", "name": "Name a hospital wing", "price": 900000, "once": true, "heat": 30, "resp": 8, "perk_heat": 1,
		"desc": "Your name on a brass plaque. The mayor shakes your hand. Heat drops now and a little more every day."},
	"nonna_gift": {"cat": "family", "name": "Gift for Grandma and Mama", "price": 1500, "cd": 3, "loy": 1, "stress": -3,
		"desc": "Flowers, a new shawl. Grandma says it was too much. She wears it everywhere."},
	"wedding": {"cat": "family", "name": "Pay for the cousin's wedding", "price": 90000, "once": true, "resp": 5, "loy": 8, "stress": -10,
		"desc": "Two hundred guests, a six-piece band, one punch-up. The family will talk about this for twenty years."},
	"school_fund": {"cat": "family", "name": "Send your nephew to college", "price": 120000, "once": true, "resp": 2,
		"later": [14, "Your nephew calls. He made the dean's list and wants you to know he's doing the books for the family. \"Don't worry, Zio, everything adds up.\"", 3, 800],
		"desc": "He'll be the first honest man in the family. In two weeks he starts doing your books and saves you money."},
	"vacation": {"cat": "rest", "name": "Weekend in Miami", "price": 12000, "cd": 6, "stress": -60, "heat": 20,
		"desc": "Sun, a pool, no phone. Stress gone, and the heat forgets your face for a bit."},
	"vacation_long": {"cat": "rest", "name": "Two weeks in Italy", "price": 70000, "cd": 20, "stress": -100, "heat": 40, "loy": 3,
		"desc": "Visit the old village. Everybody there knows your name already. Stress gone, heat cools off hard."},
	"bodyguard": {"cat": "guard", "name": "Personal bodyguard, Big Lou", "price": 40000, "upkeep": 1200, "once": true, "hp": 1, "resp": 1,
		"desc": "Takes a bullet in a heist so you take one less. Eats like three men."},
	"armored_car": {"cat": "guard", "name": "Armored Cadillac plating", "price": 250000, "once": true, "hp": 1, "perk_heat": 1,
		"desc": "The doors weigh as much as a horse. Extra heist hit point, and cops pull over fewer armored cars."},
}


static func st(game: Node) -> Dictionary:
	if not game.facts.has("life"):
		game.facts.life = {}
	# facts.life is shared with Medals (earned), so fill in any missing defaults
	var d: Dictionary = game.facts.life
	for k in ["owned", "later"]:
		if not d.has(k):
			d[k] = []
	if not d.has("last"):
		d["last"] = {}
	if not d.has("stress"):
		d["stress"] = 0
	return d


static func available(game: Node) -> bool:
	return game.facts.has("biz")


static func owned(game: Node, id: String) -> bool:
	return id in st(game).owned


static func stress(game: Node) -> int:
	return int(st(game).stress)


static func rows(game: Node, cat: String) -> Array:
	var out: Array = []
	var s: Dictionary = st(game)
	for id in ITEMS:
		var it: Dictionary = ITEMS[id]
		if it.cat != cat:
			continue
		var state := "buy"
		if bool(it.get("once", false)) and id in s.owned:
			state = "owned"
		var desc: String = it.desc
		if int(it.get("upkeep", 0)) > 0:
			desc += "  Upkeep $%s a day." % Retro.fmt(int(it.upkeep))
		if it.has("cd") and int(s.last.get(id, -999)) + int(it.cd) > game.day:
			desc += "  (Again in %d days.)" % (int(s.last[id]) + int(it.cd) - game.day)
		out.append({"id": id, "name": it.name, "price": it.price, "desc": desc, "state": state})
	return out


static func buy(game: Node, id: String) -> String:
	var it: Dictionary = ITEMS[id]
	var s: Dictionary = st(game)
	if bool(it.get("once", false)) and id in s.owned:
		return "You already have that."
	if it.has("need") and not owned(game, str(it.need)):
		return "You need the %s first." % str(ITEMS[it.need].name).split(",")[0].to_lower()
	if it.has("cd") and int(s.last.get(id, -999)) + int(it.cd) > game.day:
		return "Too soon. Give it a few days, it means more that way."
	if game.money < int(it.price):
		return "$%s. Not yet. Money well spent still has to be money you have." % Retro.fmt(int(it.price))
	game._cash(-int(it.price), "Life: " + str(it.name))
	s.last[id] = game.day
	if bool(it.get("once", false)):
		s.owned.append(id)
	var gains: Array = []
	if int(it.get("resp", 0)) != 0:
		game.respect += int(it.resp)
		gains.append("+%d respect" % int(it.resp))
	if int(it.get("heat", 0)) > 0 and game.facts.has("biz"):
		game.facts.biz.heat = maxf(0.0, float(game.facts.biz.heat) - float(it.heat))
		gains.append("-%d heat" % int(it.heat))
	if int(it.get("loy", 0)) > 0 and game.crew != null:
		for mid in game.crew.members:
			var m: Dictionary = game.crew.members[mid]
			if m.get("alive", true):
				m["loyalty"] = clampi(int(m["loyalty"]) + int(it.loy), 0, 100)
		gains.append("crew +%d loyalty" % int(it.loy))
	if it.has("stress"):
		s.stress = clampi(int(s.stress) + int(it.stress), 0, 100)
		gains.append("%d stress" % int(it.stress))
	if it.has("later"):
		var l: Array = it.later
		s.later.append({"day": game.day + int(l[0]), "text": l[1], "resp": int(l[2]), "cash": int(l[3])})
	game.remember("Spent $%s: %s." % [Retro.fmt(int(it.price)), it.name])
	game.changed.emit()
	return "%s%s" % [str(it.name), "  (" + ", ".join(gains) + ")" if not gains.is_empty() else ""]


## Called from Game.sleep(): upkeep, daily perks, stress and any delayed story moments. Returns a news block or "".
static func morning(game: Node) -> String:
	if not available(game):
		return ""
	var s: Dictionary = st(game)
	var lines: Array = []
	var upkeep := 0
	var heat_off := 0.0
	var stress_off := 0
	var cash_in := 0
	for id in s.owned:
		var it: Dictionary = ITEMS.get(id, {})
		upkeep += int(it.get("upkeep", 0))
		heat_off += float(it.get("perk_heat", 0))
		stress_off += int(it.get("perk_stress", 0))
	for l in s.later.duplicate():
		if int(l.day) <= game.day:
			s.later.erase(l)
			s.owned.append("grad_" + str(l.day))
			lines.append(str(l.text))
			game.respect += int(l.resp)
	for id in s.owned:
		if str(id).begins_with("grad_"):
			cash_in += 800
	if upkeep > 0:
		game._cash(-upkeep, "Upkeep: houses, boat, staff")
		lines.append("Upkeep paid: $%s." % Retro.fmt(int(upkeep)))
	if cash_in > 0:
		game._cash(cash_in, "Your nephew's bookkeeping")
	var heat: float = float(game.facts.biz.heat)
	s.stress = clampi(int(s.stress) + 1 + int(heat / 25.0) - stress_off, 0, 100)
	if heat_off > 0.0:
		game.facts.biz.heat = maxf(0.0, heat - heat_off)
	if int(s.stress) >= STRESS_HIGH and game.crew != null:
		for mid in game.crew.members:
			var m: Dictionary = game.crew.members[mid]
			m["loyalty"] = clampi(int(m["loyalty"]) - 2, 0, 100)
		lines.append("You are running on fumes. You snapped at the crew again (stress %d, loyalty slipping). Take a night out or a vacation." % int(s.stress))
	return "\n".join(lines)


## Heist hook: extra hit points from your bodyguard and armored car.
static func hp_bonus(game: Node) -> int:
	var n := 0
	for id in st(game).owned:
		n += int(ITEMS.get(id, {}).get("hp", 0))
	return n


static func summary(game: Node) -> String:
	var s: Dictionary = st(game)
	var homes := 0
	for id in s.owned:
		if ITEMS.has(id) and ITEMS[id].cat in ["homes", "wheels", "art", "sea"]:
			homes += 1
	return "Stress %d/100%s. Status items: %d." % [int(s.stress), " (burnt out)" if int(s.stress) >= STRESS_HIGH else "", homes]
