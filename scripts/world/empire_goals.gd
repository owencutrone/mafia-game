class_name EmpireGoals
extends RefCounted
## Business Empire (PerroBiz ending "E") first hour: one goals ladder from $300 to the casino, always showing the next
## target (HUD job card + top of the business panel), plus tiny tips that vanish once the player has done the thing.
## State: biz.eg = {done: [goal ids], seen: [goal ids already cheered]}. Pure rules; drawn by hud.gd and business_panel.gd.

## [id, short title, what to do and where, tab to open ("" = none), progress kind]
const GOALS := [
	["buy", "Buy your first boxes", "Open Buy stock. Cigarettes are the cheapest start: Lenny sells 5 boxes for about $180.", "buy", ""],
	["sell", "Sell them on the street", "Open Sell, pick a district, press Sell. Different districts pay differently.", "sell", ""],
	["day", "End your first day", "Press End the day at the bottom of the business panel. Prices move overnight.", "sell", ""],
	["k1", "Make $1,000", "Buy, sell, end the day. Repeat. Keep a few dollars for tomorrow's stock.", "sell", "cash:1000"],
	["k5", "Make $5,000", "Try a better good (watches, whiskey, stereos) once cigarettes pay the bills.", "buy", "cash:5000"],
	["lockup", "Rent a lockup garage", "Open Hideout & bills and move up from the trailer. More room, more rent.", "home", "cash:6000"],
	["hire", "Hire your first hand", "Your lockup opens the Hire tab. Another pair of hands sells more boxes a day. Wages come due weekly.", "hire", ""],
	["k30", "Save $20,000", "A real warehouse is the next big step. Keep selling and hiring.", "sell", "cash:20000"],
	["warehouse", "Buy a warehouse", "Open Hideout & bills and move into the warehouse. It opens the depot network.", "home", ""],
	["depot", "Build your first depot", "Open Warehouses and buy the Dockside shed. Staff there sell pallets for you.", "depots", "cash:80000"],
	["staff10", "Put 10 people on the payroll", "Open Warehouses and hit Staff up. Pay them every week or they walk.", "depots", "staff:10"],
	["baron", "Become a Logistics baron", "Three depots and 90 staff. Spread your goods over more routes.", "depots", "baron"],
	["casino", "Own the casino", "The Golden Horseshoe goes up for sale when you are big enough. See the Casino tab.", "casino", ""],
]


static func active(b: Dictionary) -> bool:
	return PerroBiz.part2() == "E" and not b.is_empty() and not b.has("ending")


static func st(b: Dictionary) -> Dictionary:
	if not b.has("eg"):
		b.eg = {"done": [], "seen": []}
	return b.eg


static func _met(b: Dictionary, game: Node, id: String) -> bool:
	match id:
		"buy": return Business.stock(b) > 0 or int(b.get("sold_total", 0)) > 0
		"sell": return int(b.get("sold_total", 0)) > 0
		"day": return int(game.day) >= 2
		"k1": return game.money >= 1000
		"hire": return not game.facts.get("hires", {}).is_empty() or Warehouses.staff(b) > 0
		"k5": return game.money >= 5000
		"lockup": return int(b.get("storage", 0)) >= 1
		"k30": return game.money >= 20000
		"warehouse": return int(b.get("storage", 0)) >= 2
		"depot": return Warehouses.count(b) >= 1
		"staff10": return Warehouses.staff(b) >= 10
		"baron": return Warehouses.stage(b) >= 5
		"casino": return CasinoOwn.owned(game)
	return false


## Mark goals that are met (never un-done, so spending cash does not move you back). Returns the ids that just finished.
static func update(b: Dictionary, game: Node) -> Array:
	var s := st(b)
	var fresh: Array = []
	for g in GOALS:
		if not g[0] in s.done and _met(b, game, g[0]):
			s.done.append(g[0])
			fresh.append(g[0])
	return fresh


## Index of the first unfinished goal (GOALS.size() when all done).
static func index(b: Dictionary) -> int:
	var s := st(b)
	for i in GOALS.size():
		if not GOALS[i][0] in s.done:
			return i
	return GOALS.size()


static func title_of(id: String) -> String:
	for g in GOALS:
		if g[0] == id:
			return g[1]
	return id


## [current, target] for a goal with a number to chase, else [].
static func progress(b: Dictionary, game: Node, i: int) -> Array:
	if i >= GOALS.size():
		return []
	var k: String = GOALS[i][4]
	if k.begins_with("cash:"):
		return [mini(game.money, int(k.substr(5))), int(k.substr(5))]
	if k == "staff:10":
		return [mini(Warehouses.staff(b), 10), 10]
	if k == "baron":
		return [mini(Warehouses.staff(b), 90), 90]
	return []


static func bar(cur: int, target: int, n := 10) -> String:
	var f := clampi(roundi(float(cur) / maxf(1.0, float(target)) * n), 0, n)
	return "[" + "#".repeat(f) + "-".repeat(n - f) + "]"


## "$340 / $1,000" style numbers for the progress, or "".
static func progress_text(b: Dictionary, game: Node, i: int) -> String:
	var p := progress(b, game, i)
	if p.is_empty():
		return ""
	var k: String = GOALS[i][4]
	var money := k.begins_with("cash:")
	return "%s %s / %s" % [bar(p[0], p[1]), ("$" if money else "") + Retro.fmt(p[0]), ("$" if money else "") + Retro.fmt(p[1])]


## Keep the HUD job card on the next goal. Runs often, so it only touches Game.job when the text changes.
static func sync(b: Dictionary, game: Node) -> void:
	if not active(b):
		return
	update(b, game)
	var i := index(b)
	var title := "Business Empire"
	var text := "Every goal is done. Rule the city, or pick your ending in the Empire tab (B)."
	if i < GOALS.size():
		title = "Goal %d of %d: %s" % [i + 1, GOALS.size(), GOALS[i][1]]
		text = GOALS[i][2]
		var pt := progress_text(b, game, i)
		if pt != "":
			text = pt + "\n" + text
		text += " Press B."
	if game.job.get("text", "") != text or game.job.get("title", "") != title:
		game.job.title = title
		game.job.text = text


## Goals finished since the HUD last cheered, for a stamp and a bell. Returns titles.
static func take_cheers(b: Dictionary) -> Array:
	var s := st(b)
	var out: Array = []
	for id in s.done:
		if not id in s.seen:
			s.seen.append(id)
			out.append(title_of(id))
	return out


# ---------- tips that vanish once learned ----------

## One short line for this tab, or "" when the player has already learned it (or tips are off).
static func tip(b: Dictionary, game: Node, tab: String) -> String:
	if not active(b):
		return ""
	var sold := int(b.get("sold_total", 0))
	match tab:
		"buy":
			if sold < 5:
				return "Tip: Lenny is cheap but some batches go bad. Old Marco costs more and is safe. Start with cigarettes."
		"sell":
			if int(b.get("sold_today", 0)) >= Business.STREET_PER_DAY and int(game.day) <= 6:
				return "Tip: you hit today's street limit. End the day below. Prices recover overnight."
			if sold < 5:
				return "Tip: Fence all dumps your stock at once for less. Selling a few boxes a day in the best district pays more."
		"hire":
			if game.facts.get("hires", {}).is_empty():
				return "Tip: a hand costs a weekly wage. Hire when you sell out of boxes every day."
		"home":
			if int(game.day) <= 10:
				return "Tip: rent is due every 7 days. Check BILLS at the top so you are never caught short."
	return ""
