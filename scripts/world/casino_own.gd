class_name CasinoOwn
extends RefCounted
## Owning the Golden Horseshoe (late game). Rules only; UI: scripts/ui/casino_own_panel.gd.
## State: Game.facts.casino.own (JSON-safe). Hooks: Business.end_day -> CasinoOwn.end_day, weekly -> CasinoOwn.week,
## Fronts.set_external_wash(b, "casino", cap) for laundering room.
## Money rules: house win = handle x fill x hold (blended edge), minus comps, gaming tax, wages, security, ads.
## Bad days happen (variance). Selling back loses money. Income pays through Game._gain (story cap applies), losses through _cash.

const PRICE := 900000
const SELL_BACK := 0.5                     # of the price only; floor upgrades are sunk
const LEVELS := [
	{"name": "Back-room floor", "handle": 140000, "up": 0, "wage": 400, "tables": 6},
	{"name": "Main floor", "handle": 360000, "up": 250000, "wage": 900, "tables": 14},
	{"name": "Grand floor", "handle": 760000, "up": 550000, "wage": 1800, "tables": 26},
	{"name": "High-roller palace", "handle": 1350000, "up": 1100000, "wage": 3200, "tables": 40},
]
const POLICIES := {
	"loose": {"name": "Loose", "hold": 0.024, "fill": 0.14, "blurb": "Better slot payouts and cheap drinks. Crowds love it, margins are thin."},
	"fair": {"name": "Fair", "hold": 0.035, "fill": 0.0, "blurb": "Standard odds. Steady crowd, steady money."},
	"tight": {"name": "Tight", "hold": 0.050, "fill": -0.14, "blurb": "Squeeze the players. More per head, fewer heads, a worse name."},
}
const DEALER_PAY := 220        # per day per dealer level
const DEALER_HIRE := 30000
const SECURITY_PAY := [0, 450, 1100, 2000]
const SECURITY_HIRE := [0, 40000, 110000, 250000]
const ACCOUNTANT_PAY := 250
const ACCOUNTANT_HIRE := 60000
const ADS_PAY := [0, 400, 1000]
const COMP_RATE := 0.006       # comps (free drinks, rooms) as a share of handle
const TAX_RATE := 0.08         # gaming tax on a winning night
const LICENCE_WEEK := 4000     # x (level + 1)
const WASH_RATE := 0.012       # of the night's handle can be washed through the cage
const RIVAL_NAME := "Benny Marchetti's Silver Dollar"
const REASONS := {"price": "Lou wants $%s for the Horseshoe.", "respect": "Lou only sells to someone with real weight in this city.",
	"vip": "Lou only sells to a regular. Play the floor until you are a Silver VIP.", "chapter": "Not yet. Finish the story first."}


static func own(game: Node) -> Dictionary:
	var st := Casino.state(game)
	if not st.has("own"):
		st.own = {"on": 0, "since": 0, "lvl": 0, "rep": 30.0, "policy": "fair", "dealers": 1, "sec": 0, "acct": 0, "ads": 0,
			"shut": -1, "rival": {"str": 35.0, "gone": 0, "acted": -1}, "pending": {}, "log": [], "last": {}, "net_total": 0, "week_net": 0, "wash": 0}
	return st.own


static func owned(game: Node) -> bool:
	return int(own(game).on) == 1


static func px(game: Node, n: int) -> int:
	return Fronts.px(game.facts.biz, n) if game.facts.has("biz") else n


static func price(game: Node) -> int:
	return px(game, PRICE)


## "" when Lou will sell, else why not.
static func why_not(game: Node) -> String:
	if owned(game):
		return "You already own it."
	if game.is_perro() and game.chapter() < 4 and PerroBiz.part2() == "":
		return REASONS.chapter
	if not Casino.back_room_open(game) or game.respect < 60:
		return REASONS.respect
	if CasinoExtra.tier(game) < 1:
		return REASONS.vip
	return ""


static func offered(game: Node) -> bool:
	return owned(game) or why_not(game) == ""


static func buy(game: Node) -> String:
	var why := why_not(game)
	if why != "":
		return why
	if not game.facts.has("biz"):
		return "You need a business first."
	var p := price(game)
	if game.money < p:
		return REASONS.price % Retro.fmt(p)
	game._cash(-p, "Bought the Golden Horseshoe")
	var o := own(game)
	o.on = 1
	o.since = game.day
	o.shut = -1
	o.lvl = 0
	o.rep = 35.0
	CasinoExtra._st(game).stake = false # Lou's 10 percent is part of the deal
	log_line(game, "Day %d: bought the Golden Horseshoe from Lou." % game.day)
	game.remember("Bought the Golden Horseshoe from Lou Castellano.")
	Audio.upgrade()
	return "The papers are signed. Lou hands you the keys and a postcard from Boca Raton, already written. The floor is yours. Mind the staff, the rivals and the inspectors."


static func sell(game: Node) -> String:
	if not owned(game):
		return ""
	var o := own(game)
	var back := roundi(float(price(game)) * SELL_BACK)
	game._cash(back, "Sold the Golden Horseshoe")
	o.on = 0
	o.pending = {}
	Fronts.set_external_wash(game.facts.biz, "casino", 0)
	log_line(game, "Day %d: sold the Horseshoe back for $%s." % [game.day, Retro.fmt(back)])
	return "Sold for $%s. Lou is back at his old desk, smiling with his teeth only." % Retro.fmt(back)


static func log_line(game: Node, t: String) -> void:
	var o := own(game)
	o.log.append(t)
	o.log = o.log.slice(-8)


# ---------- upgrades and staff ----------

static func level(game: Node) -> Dictionary:
	return LEVELS[clampi(int(own(game).lvl), 0, LEVELS.size() - 1)]


static func upgrade_cost(game: Node) -> int:
	var l := int(own(game).lvl)
	return px(game, int(LEVELS[l + 1].up)) if l + 1 < LEVELS.size() else 0


static func upgrade(game: Node) -> String:
	var o := own(game)
	var c := upgrade_cost(game)
	if not owned(game) or c <= 0:
		return "Nothing bigger to build."
	if game.money < c:
		return "The builders want $%s." % Retro.fmt(c)
	game._cash(-c, "Casino: " + str(LEVELS[int(o.lvl) + 1].name))
	o.lvl = int(o.lvl) + 1
	Audio.upgrade()
	return "The crew knocks out a wall. You now run a %s: %d tables." % [LEVELS[int(o.lvl)].name, int(LEVELS[int(o.lvl)].tables)]


static func set_policy(game: Node, id: String) -> void:
	if POLICIES.has(id):
		own(game).policy = id


static func hire_cost(game: Node, what: String) -> int:
	var o := own(game)
	match what:
		"dealers":
			return px(game, DEALER_HIRE * (int(o.dealers) + 1)) if int(o.dealers) < 3 else 0
		"sec":
			return px(game, int(SECURITY_HIRE[int(o.sec) + 1])) if int(o.sec) < 3 else 0
		"acct":
			return px(game, ACCOUNTANT_HIRE) if int(o.acct) < 1 else 0
	return 0


static func hire(game: Node, what: String) -> String:
	var o := own(game)
	if what == "ads":
		if int(o.ads) >= 2:
			return "The billboards are already everywhere."
		o.ads = int(o.ads) + 1
		return "New billboards go up on the highway. Costs $%s a day." % Retro.fmt(px(game, int(ADS_PAY[int(o.ads)])))
	if not what in ["dealers", "sec", "acct"]:
		return ""
	var cost := hire_cost(game, what)
	if cost <= 0:
		return "Already the best you can get."
	if game.money < cost:
		return "That costs $%s." % Retro.fmt(cost)
	game._cash(-cost, "Casino staff: " + what)
	o[what] = int(o[what]) + 1
	Audio.upgrade()
	return "Hired. (-$%s up front, wages come out of the night's take.)" % Retro.fmt(cost)


static func cut_ads(game: Node) -> void:
	own(game).ads = maxi(0, int(own(game).ads) - 1)


# ---------- the forecast ----------

static func fill_of(game: Node) -> float:
	var o := own(game)
	var f := 0.2 + 0.0075 * float(o.rep) + float(POLICIES[o.policy].fill) + 0.05 * float(o.ads)
	f -= 0.2 * rival_str(game) / 100.0
	f += 0.05 if int(o.rival.gone) == 1 else 0.0
	if Nightclub.weekend(game):
		f += 0.12
	return clampf(f, 0.12, 1.0)


## The reputation the casino settles at: good dealers, ads and a loose floor raise it, a strong rival lowers it.
static func rep_target(game: Node) -> float:
	var o := own(game)
	var pol: String = o.policy
	return clampf(30.0 + 10.0 * float(o.dealers) + (12.0 if pol == "loose" else (-12.0 if pol == "tight" else 0.0)) + 8.0 * float(o.ads) + (5.0 if int(o.sec) >= 2 else 0.0) - 0.25 * rival_str(game), 0.0, 100.0)


## A typical night with no luck in it: what the panel shows as the forecast.
static func forecast(game: Node) -> Dictionary:
	var o := own(game)
	var lv := level(game)
	var handle := float(px(game, int(lv.handle))) * fill_of(game)
	var dm := 0.94 + 0.04 * float(o.dealers)
	var win := handle * float(POLICIES[o.policy].hold) * dm
	var comps := handle * COMP_RATE
	var tax := maxf(0.0, win) * TAX_RATE
	var wages := px(game, int(lv.wage) + DEALER_PAY * int(o.dealers) + int(SECURITY_PAY[int(o.sec)]) + ACCOUNTANT_PAY * int(o.acct) + int(ADS_PAY[int(o.ads)]))
	return {"handle": roundi(handle), "win": roundi(win), "comps": roundi(comps), "tax": roundi(tax), "costs": wages,
		"net": roundi(win - comps - tax) - wages, "fill": fill_of(game), "wash": roundi(handle * WASH_RATE)}


# ---------- the nightly run ----------

static func end_day(b: Dictionary, game: Node, rng: RandomNumberGenerator) -> String:
	if not owned(game):
		return ""
	var o := own(game)
	var out: Array = []
	if not o.pending.is_empty(): # a raid left unanswered goes the hard way
		out.append(raid_decide(game, false, true))
	if int(o.shut) >= int(game.day):
		Fronts.set_external_wash(b, "casino", 0)
		var shut_cost := px(game, int(level(game).wage) / 2) # skeleton crew still gets paid
		game._cash(-shut_cost, "Casino: shut, wages")
		out.append("The Golden Horseshoe is shut. Skeleton crew costs $%s." % Retro.fmt(shut_cost))
		return "\n".join(out)
	var f := forecast(game)
	var handle: float = float(f.handle)
	var mean_win := float(f.win)
	var noise := clampf(rng.randfn(0.0, 0.55), -1.7, 2.0)
	var win := roundi(mean_win * (1.0 + noise))
	var notes: Array = []
	if rng.randf() < 0.05: # a whale: one big player swings the night either way
		var swing := roundi(handle * 0.03)
		if rng.randf() < 0.4:
			win -= swing
			notes.append("A whale hit a hot streak at the high table: -$%s." % Retro.fmt(swing))
		else:
			win += swing
			notes.append("A whale dropped $%s at the high table." % Retro.fmt(swing))
	if rng.randf() < 0.07 * (1.0 - 0.3 * float(o.sec)): # card counters
		var loss := roundi(handle * 0.012)
		win -= loss
		o.rep = maxf(0.0, float(o.rep) - 1.0)
		notes.append("A card-counting crew cleaned out a table before the pit boss caught on: -$%s." % Retro.fmt(loss))
	elif int(o.sec) >= 2 and rng.randf() < 0.07:
		o.rep = minf(100.0, float(o.rep) + 0.8)
		notes.append("Security spots a counting crew at the door and walks them out. Word gets around.")
	if int(o.acct) == 0 and rng.randf() < 0.08: # staff skimming the count room
		var theft := roundi(maxf(0.0, float(win)) * 0.04 + handle * 0.002)
		win -= theft
		notes.append("The count room is $%s short. Somebody's been skimming." % Retro.fmt(theft))
	if rng.randf() < 0.012 * (1.0 - 0.3 * float(o.sec)): # robbery
		var rob := roundi(handle * 0.06)
		game._cash(-rob, "Casino: robbery")
		o.rep = maxf(0.0, float(o.rep) - 4.0)
		notes.append("ARMED ROBBERY. Masked men hit the cage for $%s. Nobody on your payroll was brave." % Retro.fmt(rob))
	var tax := roundi(maxf(0.0, float(win)) * TAX_RATE)
	var net: int = win - int(f.comps) - tax - int(f.costs)
	if net > 0:
		game._gain(net, 0, "Casino: the night's take")
	elif net < 0:
		game._cash(net, "Casino: a bad night")
	o.net_total = int(o.net_total) + net
	o.week_net = int(o.week_net) + net
	o.last = {"net": net, "win": win, "handle": roundi(handle), "fill": float(f.fill), "day": game.day}
	o.rep = clampf(float(o.rep) + (rep_target(game) - float(o.rep)) * 0.06, 0.0, 100.0) # your name drifts toward what the house deserves
	Fronts.set_external_wash(b, "casino", int(f.wash))
	o.wash = int(f.wash)
	out.append("Golden Horseshoe: %d%% full, house won $%s, net %s$%s." % [roundi(float(f.fill) * 100.0), Retro.fmt(win), "-" if net < 0 else "", Retro.fmt(absi(net))])
	out.append_array(notes)
	var scr := float(Fronts.st(b).get("scr", 0.0)) # raids come for dirty books
	if rng.randf() < 0.004 + scr / 100.0 * 0.02:
		var bribe := px(game, 30000 + 15000 * int(o.lvl))
		o.pending = {"kind": "raid", "pay": bribe, "fine": px(game, 50000 + 25000 * int(o.lvl))}
		out.append("INSPECTORS at the door with a warrant and a photographer. The man in charge hints he's open to a conversation. (Decide in the casino office.)")
	return "\n".join(out)


static func raid_decide(game: Node, pay: bool, auto := false) -> String:
	var o := own(game)
	if o.pending.is_empty():
		return ""
	var p: Dictionary = o.pending
	o.pending = {}
	var b: Dictionary = game.facts.biz
	if pay:
		if game.money < int(p.pay):
			o.pending = p
			return "You don't have $%s." % Retro.fmt(int(p.pay))
		game._cash(-int(p.pay), "Casino: the inspector's envelope")
		Fronts.add_scrutiny(b, -6.0)
		log_line(game, "Day %d: paid off a raid." % game.day)
		return "The inspector pockets the envelope and finds nothing wrong. Scrutiny -6."
	game._cash(-mini(game.money, int(p.fine)), "Casino: raid fine")
	o.shut = game.day + 4
	o.rep = maxf(0.0, float(o.rep) - 10.0)
	Fronts.add_scrutiny(b, 6.0)
	log_line(game, "Day %d: raided, shut four days, fined $%s." % [game.day, Retro.fmt(int(p.fine))])
	return ("You let it play out." if not auto else "Nobody answered the inspectors.") + " Fined $%s, floor shut four days, your name takes a hit." % Retro.fmt(int(p.fine))


# ---------- rivals ----------

static func rival_str(game: Node) -> float:
	var r: Dictionary = own(game).rival
	return 0.0 if int(r.gone) == 1 else float(r.str)


static func rival_cost(game: Node, how: String) -> int:
	return px(game, {"promo": 25000, "muscle": 15000, "buyout": 700000}.get(how, 0))


static func rival_act(game: Node, how: String, rng: RandomNumberGenerator) -> String:
	var o := own(game)
	var r: Dictionary = o.rival
	if int(r.gone) == 1:
		return "Benny is out of the picture."
	if int(r.acted) == game.day:
		return "You already made your move today."
	var b: Dictionary = game.facts.biz
	if not how in ["promo", "muscle", "buyout"]:
		return ""
	if how == "buyout" and float(r.str) > 25.0:
		return "Benny won't sell while he's this strong. Beat him down below 25 first."
	var cost := rival_cost(game, how)
	if game.money < cost:
		return "That costs $%s." % Retro.fmt(cost)
	game._cash(-cost, "Casino: vs " + RIVAL_NAME)
	r.acted = game.day
	match how:
		"promo":
			r.str = maxf(0.0, float(r.str) - 10.0)
			return "A promo war: free steak dinners and double comps for a week. Benny loses ground. (Strength %d)" % roundi(float(r.str))
		"muscle":
			r.str = maxf(0.0, float(r.str) - 18.0)
			b.heat = float(b.get("heat", 0.0)) + 4.0
			Fronts.add_scrutiny(b, 2.0)
			if rng.randf() < 0.2:
				o.rep = maxf(0.0, float(o.rep) - 4.0)
				return "Your boys lean on Benny's floor. It turns ugly in front of customers. Strength %d, but your name suffers. Heat +4." % roundi(float(r.str))
			return "Your boys have a quiet word with Benny's dealers. Strength %d. Heat +4." % roundi(float(r.str))
	r.gone = 1
	r.str = 0.0
	log_line(game, "Day %d: bought out Benny Marchetti." % game.day)
	return "You buy the Silver Dollar and close it. The high rollers have one place left to go."


# ---------- weekly ----------

static func week(b: Dictionary, game: Node, rng: RandomNumberGenerator) -> String:
	if not owned(game):
		return ""
	var o := own(game)
	var lines: Array = []
	var lic := px(game, LICENCE_WEEK * (int(o.lvl) + 1))
	game._cash(-lic, "Casino: gaming licence")
	lines.append("Gaming licence renewed: -$%s." % Retro.fmt(lic))
	var r: Dictionary = o.rival
	if int(r.gone) == 0:
		r.str = clampf(float(r.str) + rng.randf_range(0.0, 7.0) - 2.0 * float(o.ads), 0.0, 100.0)
		if float(r.str) >= 70.0 and rng.randf() < 0.5:
			var dmg := px(game, 20000)
			game._cash(-dmg, "Casino: sabotage")
			o.rep = maxf(0.0, float(o.rep) - 6.0)
			lines.append("%s's people smashed your slot machines overnight: -$%s." % [RIVAL_NAME, Retro.fmt(dmg)])
		else:
			lines.append("%s: strength %d (steals about %d%% of your crowd)." % [RIVAL_NAME, roundi(float(r.str)), roundi(float(r.str) * 0.2)])
	lines.append("This week: %s$%s net." % ["-" if int(o.week_net) < 0 else "", Retro.fmt(absi(int(o.week_net)))])
	o.week_net = 0
	return "\n".join(lines)
