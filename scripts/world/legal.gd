class_name Legal
extends RefCounted
## Part 2 law: bribed officials on retainer, lawyers, the accountant and taxes, and court cases.
## State lives in biz.fx (Fronts.st). Every action has options with a trade-off.

const OFFICIALS := {
	"sergeant": {"name": "Sgt. Dugan", "job": "desk sergeant", "week": 800, "heat": 3.0, "sting": 0.03,
		"tip": "Heat cools 3 extra a day. Knows when a raid is coming."},
	"inspector": {"name": "Inspector Pruitt", "job": "city inspector", "week": 700, "scr": 1.0, "sting": 0.02,
		"tip": "Health and tax inspectors look the other way: scrutiny falls 1 extra a day."},
	"detective": {"name": "The detective's partner", "job": "detective", "week": 2200, "case": -1.5, "sting": 0.08,
		"tip": "Her case against you shrinks 1.5 a day. Risky: she keeps good notes."},
	"judge": {"name": "Judge Halloran", "job": "criminal court judge", "week": 2500, "trial": 0.3, "sting": 0.04,
		"tip": "+30% to win any trial. Sleeps like a baby."},
	"editor": {"name": "Marty Kline", "job": "newspaper editor", "week": 600, "heat": 1.0, "scr": 0.5, "sting": 0.01,
		"tip": "Your name stays out of the paper: heat -1 a day, scrutiny -0.5 a day. Skip a payment and your photo runs on page one."},
	"union": {"name": "Big Lou Brandt", "job": "union boss", "week": 1200, "inc": 0.15, "sting": 0.02,
		"tip": "Cooperative workers: honest income +15% and no walkouts. Skip a payment and he calls a strike."},
	"alderman": {"name": "Alderman Reyes", "job": "city alderman", "week": 1800, "cap": 0.12, "value": 0.02, "sting": 0.03,
		"tip": "Permits fly: fronts wash 12% more, your buildings gain 2% a week."},
}
const LAWYERS := [
	{"name": "A public defender with a stack of files", "week": 0, "win": 0.0},
	{"name": "Sam \"Sleazy\" Weiss", "week": 2500, "win": 0.15},
	{"name": "Hargrove & Pike", "week": 6000, "win": 0.27},
	{"name": "Marguerite Duval, \"The Fixer\"", "week": 12000, "win": 0.38},
]
const ACCOUNTANTS := [
	{"name": "Your cousin with a calculator", "week": 0, "fee": 0.14, "tax": 0.24, "scr": 0.0},
	{"name": "Bookkeeper Dot", "week": 1500, "fee": 0.10, "tax": 0.18, "scr": 0.3},
	{"name": "CPA Murray Goldfarb", "week": 3500, "fee": 0.07, "tax": 0.13, "scr": 0.7},
	{"name": "Lars, the offshore wizard", "week": 7000, "fee": 0.05, "tax": 0.08, "scr": 1.2},
]
const FIRST_ENVELOPE_WEEKS := 3
const COURT_DAYS := 4


static func _s(b: Dictionary) -> Dictionary:
	return Fronts.st(b)


static func official(b: Dictionary, id: String) -> bool:
	return _s(b).officials.has(id)


static func _sum(b: Dictionary, key: String) -> float:
	var n := 0.0
	for id in _s(b).officials:
		n += float(OFFICIALS[id].get(key, 0.0))
	return n


static func cap_bonus(b: Dictionary) -> float:
	return _sum(b, "cap")


static func value_bonus(b: Dictionary) -> float:
	return _sum(b, "value")


static func scr_relief(b: Dictionary) -> float:
	return _sum(b, "scr") + float(ACCOUNTANTS[int(_s(b).acct)].scr)


static func fee_rate(b: Dictionary) -> float:
	return float(ACCOUNTANTS[int(_s(b).acct)].fee)


static func income_bonus(b: Dictionary) -> float:
	return _sum(b, "inc")


static func lawyer(b: Dictionary) -> Dictionary:
	return LAWYERS[int(_s(b).lawyer)]


static func official_cost(b: Dictionary, id: String) -> int:
	var o: Dictionary = _s(b).officials.get(id, {})
	var base: int = int(o.get("week", OFFICIALS[id].week))
	return Fronts.px(b, roundi(base * (1.0 + float(b.heat) / 150.0))) # the price rises with heat and inflation


# ---------- hiring ----------

static func bribe(b: Dictionary, game: Node, id: String) -> String:
	var s := _s(b)
	if s.officials.has(id):
		return "He's already on your payroll."
	var o: Dictionary = OFFICIALS[id]
	var open := int(o.week) * FIRST_ENVELOPE_WEEKS
	if game.money < open:
		return "%s wants $%s up front for the first envelope." % [o.name, Retro.fmt(int(open))]
	game._cash(-open, "First envelope: " + o.name)
	s.officials[id] = {"week": int(o.week), "weeks": 0}
	game.remember("%s, the %s, is on the payroll now." % [o.name, o.job])
	return "%s counts it twice and says nothing, which is a yes. From now on: $%s a week, %s" % [o.name, Retro.fmt(int(o.week)), o.tip]


static func drop(b: Dictionary, id: String) -> String:
	_s(b).officials.erase(id)
	return "You stop paying %s. He remembers it, but at least he's not on your books." % OFFICIALS[id].name


static func hire_lawyer(b: Dictionary, game: Node, tier: int) -> String:
	var s := _s(b)
	if tier == int(s.lawyer):
		return "That's who you already have."
	var l: Dictionary = LAWYERS[tier]
	s.lawyer = tier
	return "%s is your lawyer now (+%d%% in court), $%s a week." % [l.name, roundi(float(l.win) * 100), Retro.fmt(int(l.week))] if tier > 0 else "You let the lawyer go. Public defender it is."


static func hire_accountant(b: Dictionary, game: Node, tier: int) -> String:
	var s := _s(b)
	if tier == int(s.acct):
		return "That's who you already have."
	var a: Dictionary = ACCOUNTANTS[tier]
	s.acct = tier
	return "%s keeps your books: washing costs %d%%, tax %d%%, $%s a week." % [a.name, roundi(float(a.fee) * 100), roundi(float(a.tax) * 100), Retro.fmt(int(a.week))]


static func toggle_evade(b: Dictionary) -> String:
	var s := _s(b)
	s.evade = not s.evade
	return "Tax plan: %s." % ("hide half the honest income (cheap, risky)" if s.evade else "pay what's due")


# ---------- taxes ----------

static func tax_line(b: Dictionary, rng: RandomNumberGenerator) -> Array:
	var s := _s(b)
	var base: int = int(s.week_clean)
	if base <= 0:
		return []
	var due := roundi(base * float(ACCOUNTANTS[int(s.acct)].tax) * CityHall.tax_mult(b))
	if s.evade:
		due = roundi(due * 0.4)
		s.scr = minf(100.0, float(s.scr) + (6.0 if int(s.acct) >= 2 else 14.0))
		return ["Taxes (half the income \"lost\")", due]
	return ["Taxes on $%s honest income" % Retro.fmt(int(base)), due]


static func week_lines(b: Dictionary) -> Array:
	var s := _s(b)
	var out: Array = []
	for id in s.officials:
		out.append(["Envelope: " + OFFICIALS[id].name, official_cost(b, id)])
	if int(s.lawyer) > 0:
		out.append(["Lawyer: " + lawyer(b).name, Fronts.px(b, int(lawyer(b).week))])
	if int(s.acct) > 0:
		out.append(["Accountant: " + ACCOUNTANTS[int(s.acct)].name, Fronts.px(b, int(ACCOUNTANTS[int(s.acct)].week))])
	return out


## Couldn't pay the bills: each skipped payoff causes its own specific problem.
static func missed_payment(b: Dictionary, game: Node) -> String:
	var s := _s(b)
	var out := ""
	for id in s.officials.keys().duplicate():
		var o: Dictionary = OFFICIALS[id]
		match id:
			"sergeant":
				b.heat = float(b.heat) + 12.0
				out += " %s stopped warning you: heat +12." % o.name
			"inspector":
				s.scr = minf(100.0, float(s.scr) + 12.0)
				out += " %s sent an inspection team: scrutiny up." % o.name
			"detective":
				HeatCase.add(b, 12.0)
				out += " %s's file got thicker: case +12." % o.name
			"judge":
				out += " %s doesn't take your calls anymore." % o.name
			"alderman":
				for fid in s.fronts:
					s.fronts[fid].shut = game.day + 2
					break
				out += " %s's office pulled a permit: a front is shut two days." % o.name
			"editor":
				s.scr = minf(100.0, float(s.scr) + 10.0)
				b.heat = float(b.heat) + 8.0
				game.press("raid", "Local Businessman's Photo on Page One")
				out += " %s ran your photo on page one: scrutiny and heat up." % o.name
			"union":
				for fid in s.fronts:
					s.fronts[fid].shut = game.day + 2
				out += " %s called a strike: your fronts are shut two days." % o.name
		s.officials.erase(id)
		out += " (%s is off the payroll.)" % o.name
	return out


## Weekly: stings, price hikes.
static func week(b: Dictionary, game: Node, rng: RandomNumberGenerator) -> String:
	var s := _s(b)
	var out := ""
	for id in s.officials.keys().duplicate():
		var o: Dictionary = OFFICIALS[id]
		var rec: Dictionary = s.officials[id]
		rec.weeks = int(rec.weeks) + 1
		var risk := float(o.sting) * (0.5 if int(s.lawyer) >= 2 else 1.0)
		if rng.randf() < risk:
			s.officials.erase(id)
			s.scr = minf(100.0, float(s.scr) + 15.0)
			HeatCase.add(b, 10.0)
			out += "\nSTING: %s was wearing a wire. The envelope went into evidence. You lose the contact, the case grows, and the taxman is curious." % o.name
			game.press("raid", "Corrupt Official Arrested in Sting")
		elif int(rec.weeks) % 5 == 0:
			rec.week = roundi(int(rec.week) * 1.15)
			out += "\n%s says things cost more these days. His envelope is now $%s a week." % [o.name, Retro.fmt(int(rec.week))]
	return out


# ---------- court cases ----------

static func open_case(b: Dictionary, game: Node, title: String, sev: int, who := "") -> String:
	var s := _s(b)
	s.cases.append({"title": title, "sev": clampi(sev, 1, 3), "due": game.day + COURT_DAYS, "witness": true, "evidence": 0, "judge": false, "who": who})
	game.remember("Charged: %s." % title)
	return "COURT: you're charged with %s. Trial in %d days. Get a lawyer and work the case (Fronts & Law)." % [title.to_lower(), COURT_DAYS]


static func win_chance(b: Dictionary, c: Dictionary) -> float:
	var s := _s(b)
	var p := 0.30 + float(lawyer(b).win) - 0.12 * int(c.sev)
	if official(b, "judge"):
		p += float(OFFICIALS.judge.trial)
	if c.judge:
		p += 0.2
	if not c.witness:
		p += 0.2
	p += 0.08 * int(c.evidence) + Staff.alibi(b) + Tower.court_bonus(b)
	return clampf(p, 0.05, 0.95)


static func odds_word(p: float) -> String:
	return "Long shot" if p < 0.25 else ("Even odds" if p < 0.5 else ("Good odds" if p < 0.75 else "Very good odds"))


static func act(b: Dictionary, game: Node, ci: int, what: String, rng: RandomNumberGenerator, man := "") -> String:
	var s := _s(b)
	var c: Dictionary = s.cases[ci]
	var sev: int = int(c.sev)
	match what:
		"bribe":
			if c.judge:
				return "The judge is already taken care of."
			var cost: int = 12000 * sev / (2 if official(b, "judge") else 1)
			if game.money < cost:
				return "That costs $%s." % Retro.fmt(int(cost))
			game._cash(-cost, "Envelope for the court")
			if not official(b, "judge") and rng.randf() < 0.25:
				c.sev = mini(3, sev + 1)
				s.scr = minf(100.0, float(s.scr) + 10.0)
				return "The clerk wasn't who you thought. The bribe is now a second charge (severity up) and the taxman noticed."
			c.judge = true
			return "A folded newspaper changes hands in the courthouse parking lot. The judge is in a good mood about your case."
		"witness":
			if not c.witness:
				return "There's no witness left to worry about."
			if game.crew == null or man == "":
				return "You need a free man for that."
			var res := BizOptions._send(game, man, 4, rng, ["violence"])
			b.heat = float(b.heat) + 6.0
			if res == "success" or res == "partial":
				c.witness = false
				return "%s has a quiet talk with the witness. She suddenly remembers nothing. (Heat +6)" % game._short(man)
			HeatCase.add(b, 10.0)
			return "%s botched it. The witness called the police, and now there's a second report. (Case +10)" % game._short(man)
		"evidence":
			if int(c.evidence) >= 2:
				return "There's hardly any evidence left to lose."
			var cost2 := 4000
			if game.money < cost2:
				return "That costs $%s." % Retro.fmt(int(cost2))
			var free := Fronts.open(b, "funeral", game) or Fronts.open(b, "carwash", game)
			if not free:
				cost2 = 8000
				if game.money < cost2:
					return "Without a funeral home or car wash that costs $%s." % Retro.fmt(int(cost2))
			game._cash(-cost2, "Evidence \"lost\"")
			c.evidence = int(c.evidence) + 1
			return "The evidence goes through the %s. (Win chance up.)" % ("hand wash" if free else "back of a truck")
		"plead":
			var fine := 5000 * sev
			game._cash(-mini(fine, game.money), "Plea deal fine")
			s.cases.remove_at(ci)
			return "You plead out: a $%s fine, a stern talking-to, no jail." % Retro.fmt(int(fine))
		"skip":
			var bail := 8000 * sev
			game._cash(-mini(bail, game.money), "Bail forfeited")
			s.cases.remove_at(ci)
			HeatCase.add(b, 20.0)
			s.scr = minf(100.0, float(s.scr) + 10.0)
			return "You skip court. Bail ($%s) is gone, there's a warrant, and the case on you grows." % Retro.fmt(int(bail))
	return ""


static func end_day(b: Dictionary, game: Node, rng: RandomNumberGenerator) -> String:
	var s := _s(b)
	var out: Array = []
	# officials do their jobs
	for id in s.officials:
		var o: Dictionary = OFFICIALS[id]
		if o.has("heat"):
			b.heat = maxf(0.0, float(b.heat) - float(o.heat))
		if o.has("case"):
			HeatCase.add(b, float(o.case))
	# a new raid becomes a charge
	var raids: int = int(HeatCase.case(b).raids)
	if raids > int(s.raids_seen):
		s.raids_seen = raids
		out.append(open_case(b, game, "possession of stock and a hideout", 2))
	# a crew member picked up
	if game.crew != null and float(b.heat) >= 40.0 and rng.randf() < 0.04:
		var ids: Array = game.crew.alive_ids()
		if not ids.is_empty():
			var id: String = ids[rng.randi() % ids.size()]
			out.append(open_case(b, game, "%s: carrying a trunk of unmarked boxes" % game._short(id), 1, id))
	# trial day
	for ci in range(s.cases.size() - 1, -1, -1):
		var c: Dictionary = s.cases[ci]
		if game.day < int(c.due):
			continue
		var p := win_chance(b, c)
		s.cases.remove_at(ci)
		var sev: int = int(c.sev)
		if rng.randf() < p:
			out.append(Perro.t("VERDICT: not guilty on %s. The courthouse steps, a few photographers, and Rocco's smile.") % c.title)
			game.press("price", "Charges Dismissed Against Local Businessman")
			HeatCase.add(b, -15.0)
		else:
			var fine := 7000 * sev
			game._cash(-mini(fine, game.money), "Court fine")
			var jail := 0 if sev == 1 else sev * 2
			var m := "VERDICT: guilty of %s. Fine $%s." % [c.title, Retro.fmt(int(fine))]
			if jail > 0:
				HeatCase.case(b).low_until = game.day + jail
				m += " You do %d days locked up: no sales, no runners." % jail
			out.append(m)
			game.press("raid", "Local Man Convicted")
			Audio.bad()
	return "\n".join(out)
