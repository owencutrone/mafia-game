class_name Finance
extends RefCounted
## Part 2 money games on top of fronts: shell companies (paper washing), an offshore account
## (safe from raids and robberies, can be frozen) and a small stock market with insider tips.
## State: biz.fx.fin (created on first use). Hooks: Fronts.end_day / Fronts.week.

const SHELL_PRICE := 120000
const SHELL_RENT := 4000
const SHELL_CAP := 15000          # extra washing per day per shell
const SHELL_FEE := 0.15
const SHELL_MAX := 3
const OFFSHORE_FEE := 0.05
const OFFSHORE_INTEREST := 0.0015
const FREEZE_DAYS := 10
const LOT := 10                 # shares per trade
const PORTFOLIO_CAP := 400000   # most you can hold at market value: a tip on a million dollars is not a salary
const TIP_MOVE := 0.04          # a tip adds this to each of its 3 days
const TRADE_FEE := 0.01
const SHELL_NAMES := ["Larkspur Holdings", "Blue Heron Consulting", "Quill & Marrow Trading", "Gentle Giants Staffing", "Seventh Avenue Ventures", "Pelican Point Partners",
	"Meridian Paper Co.", "Tuesday Capital", "Northgate Novelties", "Mulberry Street Imports"]
const STOCKS := {
	"HST": {"name": "Harbor Steel", "vol": 0.03, "start": 400.0},
	"DSC": {"name": "Disco Records Inc.", "vol": 0.05, "start": 220.0},
	"CLX": {"name": "Crown Casinos", "vol": 0.04, "start": 550.0},
	"PHR": {"name": "Pelham Pharma", "vol": 0.035, "start": 700.0},
	"ATL": {"name": "Atlas Airways", "vol": 0.045, "start": 300.0},
}
const NEWS_UP := ["announced a record quarter", "won a big city contract", "was praised by a TV financial host", "had a rival's factory flood"]
const NEWS_DOWN := ["got hit by a strike", "had its CEO photographed somewhere he shouldn't be", "recalled a product", "lost a big customer"]


static func fin(b: Dictionary) -> Dictionary:
	var s := Fronts.st(b)
	if not s.has("fin"):
		var prices := {}
		for k in STOCKS:
			prices[k] = float(STOCKS[k].start)
		s.fin = {"shells": [], "offshore": 0, "frozen": -1, "prices": prices, "hold": {}, "cost": {}, "tip": {}, "tipped": {}, "hist": {}, "news": ""}
	return s.fin


static func shells(b: Dictionary) -> int:
	return fin(b).shells.size()


static func extra_cap(b: Dictionary) -> int:
	return shells(b) * SHELL_CAP


# ---------- shells ----------

static func buy_shell(b: Dictionary, game: Node, rng: RandomNumberGenerator) -> String:
	var f := fin(b)
	if f.shells.size() >= SHELL_MAX:
		return "Three shells is plenty. Past that, the lawyers start tripping over them."
	var cost := Fronts.px(b, SHELL_PRICE)
	if game.money < cost:
		return "Setting up a shell company costs $%s (lawyer, mailbox, a man named Gordon)." % Retro.fmt(int(cost))
	var pool: Array = SHELL_NAMES.filter(func(n): return not n in f.shells)
	var nm: String = pool[rng.randi() % pool.size()]
	game._cash(-cost, "Shell company: " + nm)
	f.shells.append(nm)
	return "\"%s\" now exists, on paper. Its only employee is Gordon, who doesn't know your name. It washes $%s a day at %d%%, costs $%s a week, and makes auditors dizzy." % [nm, Retro.fmt(int(SHELL_CAP)), roundi(SHELL_FEE * 100), Retro.fmt(int(Fronts.px(b, SHELL_RENT)))]


static func close_shell(b: Dictionary, i: int) -> String:
	var f := fin(b)
	var nm: String = f.shells[i]
	f.shells.remove_at(i)
	return "You dissolve %s. Gordon is looking for work." % nm


# ---------- offshore ----------

static func frozen(b: Dictionary, game: Node) -> bool:
	return int(fin(b).frozen) >= game.day


static func deposit(b: Dictionary, game: Node, amt: int) -> String:
	var f := fin(b)
	amt = mini(amt, game.money)
	if amt <= 0:
		return "No cash to send."
	if frozen(b, game):
		return "The account is frozen. Nothing in or out."
	var fee := roundi(amt * OFFSHORE_FEE)
	game._cash(-amt, "To the offshore account")
	f.offshore = int(f.offshore) + amt - fee
	return "$%s goes to a man in a small island country. After his $%s fee, $%s sits there. Raids and robbers can't touch it." % [Retro.fmt(int(amt)), Retro.fmt(int(fee)), Retro.fmt(int(amt - fee))]


static func withdraw(b: Dictionary, game: Node, amt: int) -> String:
	var f := fin(b)
	amt = mini(amt, int(f.offshore))
	if amt <= 0:
		return "Nothing offshore."
	if frozen(b, game):
		return "The account is frozen for %d more days (the bank got a call)." % (int(f.frozen) - game.day + 1)
	f.offshore = int(f.offshore) - amt
	game._cash(amt, "From the offshore account")
	# it comes back as \"consulting fees\": scrutiny nudges up for big pulls
	var s := Fronts.st(b)
	s.scr = minf(100.0, float(s.scr) + float(amt) / 50000.0)
	return "$%s wired home as \"consulting fees\"." % Retro.fmt(int(amt))


# ---------- stocks ----------

static func price(b: Dictionary, k: String) -> float:
	return float(fin(b).prices[k])


static func held(b: Dictionary, k: String) -> int:
	return int(fin(b).hold.get(k, 0))


static func portfolio(b: Dictionary) -> int:
	var n := 0.0
	for k in fin(b).hold:
		n += float(fin(b).hold[k]) * price(b, k)
	return roundi(n)


static func buy_stock(b: Dictionary, game: Node, k: String) -> String:
	var f := fin(b)
	var p := price(b, k)
	var cost := roundi(p * LOT * (1.0 + TRADE_FEE))
	if portfolio(b) + roundi(p * LOT) > PORTFOLIO_CAP:
		return "The brokerage won't carry more than $%s of positions for you. Sell something first." % Retro.fmt(PORTFOLIO_CAP)
	if game.money < cost:
		return "%d shares of %s cost $%s." % [LOT, STOCKS[k].name, Retro.fmt(int(cost))]
	game._cash(-cost, "Bought %s stock" % k)
	var h := held(b, k)
	f.cost[k] = (float(f.cost.get(k, 0.0)) * h + p * LOT) / float(h + LOT)
	f.hold[k] = h + LOT
	var tipped := int(f.tip.get(k, 0)) > 0
	if tipped:
		Fronts.st(b).scr = minf(100.0, float(Fronts.st(b).scr) + 6.0)
		f.tipped[k] = true
	return "Bought %d %s at $%.2f.%s" % [LOT, k, p, " Trading on a tip: the SEC is a little curious (scrutiny +6)." if tipped else ""]


static func sell_stock(b: Dictionary, game: Node, k: String) -> String:
	var f := fin(b)
	var h := held(b, k)
	if h <= 0:
		return "You don't own any %s." % k
	var n := mini(LOT, h)
	var p := price(b, k)
	var proceeds := roundi(p * n * (1.0 - TRADE_FEE))
	var profit := roundi((p - float(f.cost.get(k, p))) * n)
	game._cash(proceeds, "Sold %s stock" % k)
	f.hold[k] = h - n
	if h - n == 0:
		f.hold.erase(k)
		f.tipped.erase(k)
	var s := Fronts.st(b)
	var msg := "Sold %d %s at $%.2f for $%s (%s$%s)." % [n, k, p, Retro.fmt(int(proceeds)), "+" if profit >= 0 else "-", Retro.fmt(int(absi(profit)))]
	if profit > 0:
		var explained := mini(int(s.dirty), profit)
		s.dirty = int(s.dirty) - explained
		if explained > 0:
			msg += " Market gains explain $%s of your cash on paper." % Retro.fmt(int(explained))
	return msg


# ---------- daily / weekly ----------

static func end_day(b: Dictionary, game: Node, rng: RandomNumberGenerator) -> String:
	var f := fin(b)
	var out: Array = []
	# prices: small random walk, news shocks, and tips come true
	f.news = ""
	for k in STOCKS:
		var move := rng.randfn(0.002, float(STOCKS[k].vol))
		if int(f.tip.get(k, 0)) > 0:
			move += TIP_MOVE
			f.tip[k] = int(f.tip[k]) - 1
			if int(f.tip[k]) == 0:
				f.tip.erase(k)
		if rng.randf() < 0.03:
			var up := rng.randf() < 0.5
			move += 0.18 if up else -0.18
			f.news = "%s %s" % [STOCKS[k].name, (NEWS_UP if up else NEWS_DOWN)[rng.randi() % 4]]
			if f.hold.has(k):
				out.append("Market: %s. (%s %s)" % [f.news, k, "UP" if up else "DOWN"])
		f.prices[k] = clampf(float(f.prices[k]) * (1.0 + move), 30.0, 4000.0)
	# a contact whispers a tip: accountant, editor or just a guy at the bar
	if f.tip.is_empty() and rng.randf() < (0.05 + 0.03 * int(Fronts.st(b).acct) + Tower.tip_bonus(b)):
		var ks: Array = STOCKS.keys()
		var k: String = ks[rng.randi() % ks.size()]
		f.tip[k] = 3
		out.append("TIP: your %s says %s is about to jump in the next 3 days. Buying on it is... not exactly legal." % ["accountant" if int(Fronts.st(b).acct) > 0 else "cousin's bartender", STOCKS[k].name])
	# frozen account: a rich shady account on a nervous bank
	if int(f.offshore) > 200000 and float(Fronts.st(b).scr) >= 50.0 and not frozen(b, game) and rng.randf() < 0.03:
		f.frozen = game.day + FREEZE_DAYS
		out.append("FROZEN: a federal request freezes your offshore account for %d days. A good lawyer helps next time." % FREEZE_DAYS)
	return "\n".join(out)


static func week_lines(b: Dictionary) -> Array:
	var out: Array = []
	for nm in fin(b).shells:
		out.append(["Shell: " + nm, Fronts.px(b, SHELL_RENT)])
	return out


static func week(b: Dictionary, game: Node) -> String:
	var f := fin(b)
	if int(f.offshore) > 0 and not frozen(b, game):
		var gain := roundi(int(f.offshore) * OFFSHORE_INTEREST)
		f.offshore = int(f.offshore) + gain
		return "\nOffshore interest: +$%s (balance $%s)." % [Retro.fmt(int(gain)), Retro.fmt(int(f.offshore))]
	return ""
