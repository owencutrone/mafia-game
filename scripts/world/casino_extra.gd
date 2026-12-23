class_name CasinoExtra
extends RefCounted
## Golden Horseshoe extras: the craps table, VIP comps (tiers by money wagered), a stake in the
## casino that pays weekly, and skimming the count room (risky, and it leads to a heist).
## State lives in Game.facts.casino (JSON-safe). Rules only; the panel is scripts/ui/casino_panel.gd.

const TIERS := [["Regular", 0], ["Silver", 15000], ["Gold", 60000], ["Platinum", 200000]]
const STAKE_COST := 200000
const SKIM_AMOUNT := 30000
const SKIM_CATCH := 0.25
const HEIST_SKIMS := 3

static func _st(game: Node) -> Dictionary:
	var st := Casino.state(game)
	if not st.has("vip"):
		st.vip = {"handle": 0, "spent": 0, "stake": false, "skims": 0, "craps": {"point": 0, "bet": 0, "dont": false}}
	return st.vip


# ---------- VIP tiers and comps ----------

static func add_handle(game: Node, amount: int) -> void:
	var v := _st(game)
	v.handle = int(v.handle) + absi(amount)

static func tier(game: Node) -> int:
	var h := int(_st(game).handle)
	var t := 0
	for i in TIERS.size():
		if h >= int(TIERS[i][1]):
			t = i
	return t

static func tier_name(game: Node) -> String:
	return TIERS[tier(game)][0]

## Comp points are one per $200 wagered, minus what you spent.
static func points(game: Node) -> int:
	var v := _st(game)
	return int(v.handle) / 200 - int(v.spent)

## Platinum and Gold members get a higher table limit on the main floor.
static func floor_limit(game: Node) -> int:
	return Casino.FLOOR_MAX + 1000 * tier(game)

const COMPS := [
	["dinner", "Steak dinner with Lou (80 pts): Lou likes you more, the floor boss relaxes", 80],
	["suite", "A night in the suite (150 pts): sleep it off, heal, and the day passes", 150],
	["cashback", "Chips on the house (1500 pts): $1,500 in your pocket", 1500], # 0.5% of $300k wagered: always under any table's house edge
]

static func redeem(game: Node, id: String) -> String:
	var v := _st(game)
	var cost := 0
	for c in COMPS:
		if c[0] == id:
			cost = int(c[2])
	if cost == 0 or points(game) < cost:
		return "Not enough comp points."
	if Casino.banned(game):
		return "Lou isn't taking your calls this week."
	v.spent = int(v.spent) + cost
	var st := Casino.state(game)
	match id:
		"dinner":
			st.rel = mini(100, int(st.rel) + 6)
			st.suspicion = maxf(0.0, float(st.suspicion) - 20.0)
			return "Lou orders for both of you. \"Trust is a steak, my friend. Medium rare.\" (Lou +6, suspicion down)"
		"suite":
			game.day += 1
			if game.get("health") != null:
				game.health = maxi(int(game.health), 3)
			return "You sleep like a man with free sheets. A day passes."
		"cashback":
			game._cash(1500, "Casino: comp chips")
			return "The cage hands you $1,500 in chips and cashes them out with a wink."
	return ""


# ---------- craps ----------

## One roll of two dice. kind: pass | dont (line bets that ride the point) | field | seven | hard8 (one roll).
## Returns the message. A line bet stays on the table until it resolves (state.vip.craps).
static func craps(game: Node, kind: String, bet: int, rng: RandomNumberGenerator, back := false) -> String:
	var cr: Dictionary = _st(game).craps
	var line_live: bool = int(cr.bet) > 0
	var d1 := rng.randi_range(1, 6)
	var d2 := rng.randi_range(1, 6)
	var n := d1 + d2
	var roll := "Dice: %d + %d = %d." % [d1, d2, n]
	if kind in ["pass", "dont"] and not line_live:
		var why := Casino._check(game, bet, back)
		if why != "":
			return why
		cr.bet = bet
		cr.dont = kind == "dont"
		cr.point = 0
		add_handle(game, bet)
		if n in [7, 11]:
			return roll + " " + _line_done(game, not cr.dont, bet)
		if n in [2, 3, 12]:
			return roll + " " + _line_done(game, cr.dont and n != 12, bet, n == 12 and cr.dont)
		cr.point = n
		return roll + " The point is %d. Roll again to hit the point before a seven." % n
	if line_live:   # any button rolls the dice for the open line bet
		var pt := int(cr.point)
		var b := int(cr.bet)
		if n == pt:
			return roll + " The point! " + _line_done(game, not cr.dont, b)
		if n == 7:
			return roll + " Seven out. " + _line_done(game, cr.dont, b)
		return roll + " No decision. The point is still %d." % pt
	var why2 := Casino._check(game, bet, back)
	if why2 != "":
		return why2
	var net := -bet
	match kind:
		"field": net = bet if n in [3, 4, 9, 10, 11] else (bet * 2 if n in [2, 12] else -bet)
		"seven": net = bet * 4 if n == 7 else -bet
		"hard8": net = bet * 9 if d1 == 4 and d2 == 4 else -bet
	add_handle(game, bet)
	Casino._settle(game, net, "craps")
	return roll + (" You win $%d." % net if net > 0 else " You lose $%d." % -net)

static func _line_done(game: Node, win: bool, bet: int, push := false) -> String:
	var cr: Dictionary = _st(game).craps
	cr.bet = 0
	cr.point = 0
	if push:
		return "Bar twelve: push."
	Casino._settle(game, bet if win else -bet, "craps")
	return "You win $%d." % bet if win else "You lose $%s." % Retro.fmt(int(bet))

static func craps_line(game: Node) -> String:
	var cr: Dictionary = _st(game).craps
	if int(cr.bet) <= 0:
		return ""
	return "%s bet $%s, %s" % ["Don't pass" if cr.dont else "Pass line", Retro.fmt(int(cr.bet)), "point %d" % int(cr.point) if int(cr.point) > 0 else "come-out roll"]


# ---------- owning a piece of the Horseshoe, and skimming it ----------

static func buy_stake(game: Node) -> String:
	var v := _st(game)
	if v.stake:
		return "You already own a piece of the place."
	if tier(game) < 2:
		return "Lou: \"Come back when you're Gold. I don't sell to tourists.\""
	if game.money < STAKE_COST:
		return "A piece of the Horseshoe costs $%s." % Retro.fmt(int(STAKE_COST))
	game._cash(-STAKE_COST, "Casino: bought a stake")
	v.stake = true
	Casino.state(game).rel = mini(100, int(Casino.state(game).rel) + 10)
	game.remember("Bought a 10 percent stake in the Golden Horseshoe from Lou Castellano.")
	return "Lou shakes on it. You own 10 percent of the Golden Horseshoe and get a cut every Sunday."

## Weekly cut, called from the morning routine on Sundays (day % 7 == 0).
static func weekly(game: Node, rng: RandomNumberGenerator) -> String:
	var v := _st(game)
	if not v.stake or Casino.banned(game):
		return ""
	var cut := rng.randi_range(400, 1400)
	game._cash(cut, "Casino: your share of the house")
	return "Your share of the Golden Horseshoe's week: $%s." % Retro.fmt(int(cut))

## Skim the count room. Big cash, 25% Lou's accountants notice. Three clean skims open the heist.
static func skim(game: Node, rng: RandomNumberGenerator) -> String:
	var v := _st(game)
	if not v.stake:
		return "Only partners get near the count room."
	if Casino.banned(game):
		return "Lou isn't taking your calls this week."
	if rng.randf() < SKIM_CATCH:
		var st := Casino.state(game)
		st.banned_until = game.day + Casino.BAN_DAYS
		st.rel = maxi(-100, int(st.rel) - 40)
		v.stake = false
		game.remember("Lou caught me skimming the count room. Lost my stake in the Horseshoe.")
		return "Lou's accountants find the gap. He takes your stake back and has you walked out. Banned for a week."
	game._cash(SKIM_AMOUNT, "Casino: skim")
	v.skims = int(v.skims) + 1
	if int(v.skims) == HEIST_SKIMS:
		game.facts["casino_heist_ready"] = true
		game.remember("Three skims in and I know the vault schedule at the Horseshoe. A real score is possible.")
		return "You pocket $%s. Three skims in, you know exactly when the vault is fullest. A casino heist is possible now." % Retro.fmt(int(SKIM_AMOUNT))
	return "You skim $%s from the count room. Nobody blinks." % Retro.fmt(int(SKIM_AMOUNT))


# ---------- cee-lo (the pool hall dice game, brought inside) ----------

## Three dice. 4-5-6 wins at once, 1-2-3 loses at once, a triple beats any point, a pair leaves the odd die as the
## point, anything else rolls again (up to three tries, then it counts as nothing).
static func _celo_roll(rng: RandomNumberGenerator) -> Dictionary:
	var trace := []
	for tries in 3:
		var d := [rng.randi_range(1, 6), rng.randi_range(1, 6), rng.randi_range(1, 6)]
		d.sort()
		trace.append("%d-%d-%d" % [d[0], d[1], d[2]])
		if d == [4, 5, 6]:
			return {"score": 100, "text": " > ".join(trace) + " (4-5-6!)"}
		if d == [1, 2, 3]:
			return {"score": -1, "text": " > ".join(trace) + " (1-2-3)"}
		if d[0] == d[2]:
			return {"score": 50 + d[0], "text": " > ".join(trace) + " (trips)"}
		if d[0] == d[1]:
			return {"score": d[2], "text": " > ".join(trace) + " (point %d)" % d[2]}
		if d[1] == d[2]:
			return {"score": d[0], "text": " > ".join(trace) + " (point %d)" % d[0]}
	return {"score": 0, "text": " > ".join(trace) + " (nothing)"}

static func cee_lo(game: Node, bet: int, rng: RandomNumberGenerator, back := false) -> String:
	var why := Casino._check(game, bet, back)
	if why != "":
		return why
	var you := _celo_roll(rng)
	var house := _celo_roll(rng)
	var net := 0
	if int(you.score) > int(house.score):
		net = bet
	elif int(you.score) < int(house.score):
		net = -bet
	add_handle(game, bet)
	Casino._settle(game, net, "cee-lo")
	return "You: %s\nBanker: %s\n%s" % [you.text, house.text, "You win $%d." % net if net > 0 else ("Push." if net == 0 else "You lose $%d." % -net)]


# ---------- staff talk ----------

## A line from dealer Nina or the floor, to sit under a result. net: what the last play did to your cash.
static func staff_line(net: int, rng: RandomNumberGenerator) -> String:
	var d := _content()
	if d.is_empty():
		return ""
	var r := rng.randf()
	if r < 0.55:
		var pool: Array = d.dealer.win if net > 0 else (d.dealer.lose if net < 0 else d.dealer.lines)
		return "Nina: \"%s\"" % pool[rng.randi() % pool.size()]
	if r < 0.8:
		return "Overheard: \"%s\"" % d.overheard[rng.randi() % d.overheard.size()]
	return ""

static var _cache := {}
static func _content() -> Dictionary:
	if _cache.is_empty():
		var f := FileAccess.open("res://content/casino.json", FileAccess.READ)
		if f != null:
			var j: Variant = JSON.parse_string(f.get_as_text())
			if j is Dictionary:
				_cache = j
	return _cache
