class_name Casino
extends RefCounted
## The Golden Horseshoe casino. Pure rules, state in Game.facts.casino (JSON-safe).
## Games use real odds: blackjack (dealer stands on 17, blackjack pays 3:2),
## single-zero roulette, and slots tuned to pay back about 93%.
## Table limits on the floor; a high-stakes back room once the owner likes you.
## Every money action has options (Owen's rule): play straight or cheat;
## launder through the owner's books or wash it through chips yourself.

const OWNER := {"id": "lou", "name": "Lou Castellano", "role": "Owns the Golden Horseshoe. Smiles with his teeth only."}
const FLOOR_MAX := 2000
const BACK_MAX := 20000
const BACK_ROOM_REL := 20          # owner's liking you need for the back room
const BACK_ROOM_RESPECT := 80      # or this much street respect
const BAN_DAYS := 7
const CHEAT_ROULETTE := 0.40         # past-posting turns this share of losing spins into wins (paid at most 2:1)
const CHEAT_SLOTS := 0.10            # the magnet trick: this share of losing spins pay Cherry x6
const LAUNDER_FEE := 0.15          # Lou's books: safe, 15%
const CHIP_FEE := 0.05             # chip washing: cheap, small amounts, raises suspicion
const CHIP_MAX := 5000
const LAUNDER_WEEK_CAP := 20000
const HEAT_PER_CLEAN := 500.0       # every $500 laundered cools business heat by 1

const RED := [1, 3, 5, 7, 9, 12, 14, 16, 18, 19, 21, 23, 25, 27, 30, 32, 34, 36]
## Slot symbols: [name, weight on each reel, pays for three of a kind (x bet)]
const SLOTS := [["Cherry", 30, 6], ["Bell", 18, 10], ["Bar", 10, 25], ["Seven", 5, 75], ["Ace", 2, 250]]
## Pays back about 93% over time (three of a kind only).


static func state(game: Node) -> Dictionary:
	if not game.facts.has("casino"):
		game.facts.casino = {"rel": 0, "suspicion": 0.0, "banned_until": -1, "laundered": 0, "launder_week": -1,
			"hand": {}, "won": 0}
	return game.facts.casino

static func banned(game: Node) -> bool:
	return int(state(game).banned_until) >= game.day

static func back_room_open(game: Node) -> bool:
	return int(state(game).rel) >= BACK_ROOM_REL or game.respect >= BACK_ROOM_RESPECT

static func limit(game: Node, back: bool) -> int:
	return BACK_MAX if back else CasinoExtra.floor_limit(game)

## Checks a bet; returns "" if fine, else why not.
static func _check(game: Node, bet: int, back: bool) -> String:
	if banned(game):
		return "The doorman shakes his head. You're not welcome here for a while."
	if back and not back_room_open(game):
		return "The back room is for friends of Lou's."
	if bet <= 0 or bet > limit(game, back):
		return "Table limit is $%s." % Retro.fmt(int(limit(game, back)))
	if game.money < bet:
		return "You don't have $%s." % Retro.fmt(int(bet))
	return ""

static func _settle(game: Node, net: int, what: String) -> void:
	if net != 0:
		game._cash(net, "Casino: " + what)
	state(game).won = int(state(game).won) + net
	CasinoExtra.add_handle(game, net)
	if net < 0:   # the house likes losers
		state(game).rel = mini(100, int(state(game).rel) + maxi(1, -net / 100))


# ---------- cheating: better odds, but the eye in the sky is watching ----------

## Raise suspicion; maybe get caught. Returns "" or the caught message (and bans you).
static func _cheat(game: Node, amount: float, rng: RandomNumberGenerator, bet: int) -> String:
	var st := state(game)
	st.suspicion = float(st.suspicion) + amount
	if rng.randf() < float(st.suspicion) / 100.0:
		st.banned_until = game.day + BAN_DAYS
		st.suspicion = 0.0
		st.rel = maxi(-100, int(st.rel) - 30)
		var fine := mini(game.money, bet)
		if fine > 0:
			game._cash(-fine, "Casino: caught cheating")
		Evidence.crime(game, "cheat", true)
		game.day += 1
		game.remember("Got caught cheating at the Golden Horseshoe. Lou's men took $%s and a day off your life." % Retro.fmt(int(fine)))
		return "Two big men take you by the elbows. Lou's men take $%s, walk you out the back, and you spend a day in bed. Banned for a week." % Retro.fmt(int(fine))
	return ""

static func cool_down(game: Node) -> void:   # call daily: suspicion fades
	var st := state(game)
	st.suspicion = maxf(0.0, float(st.suspicion) - 5.0)
	if game.day % 7 == 0:
		var line := CasinoExtra.weekly(game, RandomNumberGenerator.new())
		if line != "":
			game.remember(line)


# ---------- roulette (single zero) ----------

## kind: red | black | odd | even | low | high (1:1), dozen1-3 (2:1), number (35:1, pick 0-36).
static func roulette(game: Node, bet: int, kind: String, pick: int, rng: RandomNumberGenerator, back := false, cheat := false) -> String:
	var why := _check(game, bet, back)
	if why != "":
		return why
	var n := rng.randi_range(0, 36)
	var flipped := false
	var won := 0
	match kind:
		"red": won = bet if n in RED else -bet
		"black": won = bet if n != 0 and not n in RED else -bet
		"odd": won = bet if n != 0 and n % 2 == 1 else -bet
		"even": won = bet if n != 0 and n % 2 == 0 else -bet
		"low": won = bet if n >= 1 and n <= 18 else -bet
		"high": won = bet if n >= 19 else -bet
		"dozen1", "dozen2", "dozen3":
			var dz := int(kind.right(1))
			won = bet * 2 if n >= 1 + (dz - 1) * 12 and n <= dz * 12 else -bet
		"number": won = bet * 35 if n == pick else -bet
	if cheat and won < 0 and rng.randf() < CHEAT_ROULETTE:   # past-posting: slide your chip onto the winner after the ball drops
		won = bet if kind in ["red", "black", "odd", "even", "low", "high"] else bet * 2   # paid 2:1 at most, so a number bet can't be farmed
		flipped = true
	_settle(game, won, "roulette")
	var spins: Array = state(game).get("spins", [])
	spins.append(n)
	state(game).spins = spins.slice(maxi(0, spins.size() - 12))
	var msg := "The ball lands on %d %s. %s" % [n, "green" if n == 0 else ("red" if n in RED else "black"),
		"You win $%d." % won if won > 0 else "You lose $%d." % -won]
	if flipped:
		msg += " (Your chip slid over after the ball dropped.)"
	if cheat:
		var caught := _cheat(game, 10.0, rng, bet)
		if caught != "":
			return msg + "\n" + caught
	return msg


# ---------- slots ----------

static func _reel(rng: RandomNumberGenerator) -> int:
	var total := 0
	for s in SLOTS:
		total += int(s[1])
	var r := rng.randi_range(1, total)
	for i in SLOTS.size():
		r -= int(SLOTS[i][1])
		if r <= 0:
			return i
	return 0

## Returns {reels: [names], win: int}. Pure math, no money (for tests and the panel).
static func spin(bet: int, rng: RandomNumberGenerator) -> Dictionary:
	var r := [_reel(rng), _reel(rng), _reel(rng)]
	var win := 0
	if r[0] == r[1] and r[1] == r[2]:
		win = bet * int(SLOTS[r[0]][2])
	return {"reels": r.map(func(i): return SLOTS[i][0]), "win": win}

## cheat: a magnet trick on the old machine. Three cherries-or-better more often, high suspicion.
static func slots(game: Node, bet: int, rng: RandomNumberGenerator, cheat := false) -> String:
	var why := _check(game, bet, false)
	if why != "":
		return why
	var s := spin(bet, rng)
	if cheat and s.win == 0 and rng.randf() < CHEAT_SLOTS:
		s = {"reels": ["Cherry", "Cherry", "Cherry"], "win": bet * 6}
	_settle(game, s.win - bet, "slots")
	var msg := "%s | %s | %s. %s" % [s.reels[0], s.reels[1], s.reels[2], "Pays $%d!" % s.win if s.win > 0 else "Nothing."]
	if cheat:
		var caught := _cheat(game, 10.0, rng, bet)
		if caught != "":
			return msg + "\n" + caught
	return msg


# ---------- Lucky Horseshoe (the deep slot machine, rules in slot_machine.gd) ----------

const SLOT_COINS := [1, 2, 5, 10, 20]   # per line; ten lines, so the total bet is ten times this

static func slot_state(game: Node) -> Dictionary:
	var st := state(game)
	if not st.has("slot"):
		st.slot = {"free": 0, "line_bet": 1, "grid": [], "last": 0, "gamble": 0}
	return st.slot

## One spin. Free spins cost nothing and pay double. Returns {msg, grid, result}.
static func slot_spin(game: Node, line_bet: int, rng: RandomNumberGenerator, cheat := false) -> Dictionary:
	var sl := slot_state(game)
	var free: bool = int(sl.free) > 0
	if free:
		line_bet = int(sl.line_bet)
	var total_bet := line_bet * 10
	var why := _check(game, total_bet, false)
	if why != "":
		return {"msg": why, "grid": sl.grid, "result": {}}
	if sl.gamble > 0:   # walking away from a gamble takes the win
		slot_collect(game)
	var mult := SlotMachine.FREE_MULT if free else 1
	if free:
		sl.free = int(sl.free) - 1
	else:
		game._cash(-total_bet, "Casino: slot machine")
		sl.line_bet = line_bet
		CasinoExtra.add_handle(game, total_bet)
	var grid := SlotMachine.random_grid(rng)
	var r := SlotMachine.score(grid, line_bet, mult)
	if cheat and int(r.total) == 0 and rng.randf() < CHEAT_SLOTS:   # the magnet trick: a row of cherries
		for reel in 3:
			grid[reel][1] = SlotMachine.CHERRY
		r = SlotMachine.score(grid, line_bet, mult)
	sl.grid = grid
	sl.free = int(sl.free) + int(r.free)
	var win: int = r.total
	if win > 0:
		sl.gamble = win   # held until collected, so you can gamble it
		sl.last = win
	else:
		sl.last = 0
	state(game).won = int(state(game).won) - (0 if free else total_bet)
	if win == 0 and not free:
		state(game).rel = mini(100, int(state(game).rel) + maxi(0, total_bet / 100))
	var msg := "Nothing. The machine hums at you." if win == 0 else "WIN $%s!  %s" % [Retro.fmt(int(win)), SlotMachine.win_text(r)]
	if free:
		msg = "FREE SPIN (%d left, pays double). " % sl.free + msg
	if win >= total_bet * 50:
		game.remember("Hit a huge jackpot on the Lucky Horseshoe at the Golden Horseshoe: $%s." % Retro.fmt(int(win)))
	if cheat:
		var caught := _cheat(game, 10.0, rng, total_bet)
		if caught != "":
			sl.gamble = 0
			return {"msg": msg + "\n" + caught, "grid": grid, "result": r}
	return {"msg": msg, "grid": grid, "result": r}

## Bank the held win.
static func slot_collect(game: Node) -> String:
	var sl := slot_state(game)
	var w := int(sl.gamble)
	if w <= 0:
		return ""
	sl.gamble = 0
	game._cash(w, "Casino: slot machine win")
	state(game).won = int(state(game).won) + w
	return "Collected $%s." % Retro.fmt(int(w))

## Red/black double-or-nothing on the held win. Up to 5 doubles in a row.
static func slot_gamble(game: Node, red: bool, rng: RandomNumberGenerator) -> String:
	var sl := slot_state(game)
	if int(sl.gamble) <= 0:
		return "Nothing to gamble."
	if int(sl.gamble) > 50 * SLOT_COINS[-1]:
		return slot_collect(game) + " (That's too big to gamble.)"
	var is_red := rng.randi() % 2 == 0
	if is_red == red:
		sl.gamble = int(sl.gamble) * 2
		return "%s! Doubled to $%s." % ["Red" if is_red else "Black", Retro.fmt(int(sl.gamble))]
	var lost := int(sl.gamble)
	sl.gamble = 0
	return "%s. You lose the $%s." % ["Red" if is_red else "Black", Retro.fmt(int(lost))]


# ---------- blackjack ----------

static func _draw(h: Dictionary, rng: RandomNumberGenerator) -> int:
	if h.shoe.is_empty():
		for d in 4:
			for v in [2, 3, 4, 5, 6, 7, 8, 9, 10, 10, 10, 10, 11]:
				for s in 4:
					h.shoe.append(v)
		h.count = 0
	var i: int = rng.randi() % h.shoe.size()
	var c: int = h.shoe[i]
	h.shoe.remove_at(i)
	h.count = int(h.count) + (1 if c <= 6 else (-1 if c >= 10 else 0))   # hi-lo count, for counters
	return c

static func total(cards: Array) -> int:
	var t := 0
	var aces := 0
	for c in cards:
		t += int(c)
		if int(c) == 11:
			aces += 1
	while t > 21 and aces > 0:
		t -= 10
		aces -= 1
	return t

static func hand(game: Node) -> Dictionary:
	return state(game).hand

## Start a hand. counting: count cards (better decisions shown, raises suspicion).
static func bj_deal(game: Node, bet: int, rng: RandomNumberGenerator, back := false, counting := false) -> String:
	var why := _check(game, bet, back)
	if why != "":
		return why
	var st := state(game)
	var shoe: Array = st.hand.get("shoe", [])
	var h := {"bet": bet, "back": back, "player": [], "dealer": [], "shoe": shoe, "count": int(st.hand.get("count", 0)),
		"counting": counting, "done": false}
	st.hand = h
	h.player.append(_draw(h, rng)); h.dealer.append(_draw(h, rng))
	h.player.append(_draw(h, rng)); h.dealer.append(_draw(h, rng))
	if total(h.player) == 21:
		return _bj_finish(game, rng)
	return _bj_show(h)

static func _bj_show(h: Dictionary) -> String:
	var s := "Your cards: %s (%d). Dealer shows %d." % [str(h.player), total(h.player), int(h.dealer[0])]
	if h.counting:
		s += " The count is %+d%s." % [int(h.count), ": the deck is rich, bet big next hand" if int(h.count) >= 4 else ""]
	return s

static func bj_hit(game: Node, rng: RandomNumberGenerator) -> String:
	var h := hand(game)
	if h.is_empty() or h.done:
		return "Deal a hand first."
	h.player.append(_draw(h, rng))
	if total(h.player) > 21:
		return _bj_finish(game, rng)
	return _bj_show(h)

## Double the bet, take exactly one card, then the dealer plays. Only on the first two cards.
static func bj_double(game: Node, rng: RandomNumberGenerator) -> String:
	var h := hand(game)
	if h.is_empty() or h.done or h.player.size() != 2:
		return "You can only double on your first two cards."
	var extra: int = h.bet
	if game.money < extra * 2 or extra * 2 > limit(game, h.back):
		return "Not enough room to double."
	h.bet = extra * 2
	h.player.append(_draw(h, rng))
	return _bj_finish(game, rng)

static func bj_stand(game: Node, rng: RandomNumberGenerator) -> String:
	var h := hand(game)
	if h.is_empty() or h.done:
		return "Deal a hand first."
	return _bj_finish(game, rng)

static func _bj_finish(game: Node, rng: RandomNumberGenerator) -> String:
	var h := hand(game)
	h.done = true
	var p := total(h.player)
	var bet: int = h.bet
	var natural: bool = p == 21 and h.player.size() == 2
	if p <= 21 and not natural:
		while total(h.dealer) < 17:
			h.dealer.append(_draw(h, rng))
	var d := total(h.dealer)
	var net := 0
	if p > 21:
		net = -bet
	elif natural and not (d == 21 and h.dealer.size() == 2):
		net = bet * 3 / 2
	elif d > 21 or p > d:
		net = bet
	elif p < d:
		net = -bet
	_settle(game, net, "blackjack")
	var msg := "You %d, dealer %s (%d). %s" % [p, str(h.dealer), d,
		"Blackjack! +$%d" % net if natural and net > 0 else ("You win $%d." % net if net > 0 else ("Push." if net == 0 else "You lose $%d." % -net))]
	if h.counting:
		var caught := _cheat(game, 6.0 + (4.0 if bet >= 100 else 0.0), rng, bet)
		if caught != "":
			return msg + "\n" + caught
	return msg


# ---------- laundering ----------

## Through Lou's books: safe, 15% fee, weekly cap. Cools business heat.
static func launder_books(game: Node, amount: int) -> String:
	if banned(game):
		return "Lou isn't taking your calls this week."
	var st := state(game)
	var week := int(game.day / 7)
	if int(st.launder_week) != week:
		st.launder_week = week
		st.laundered = 0
	var cap := LAUNDER_WEEK_CAP + maxi(0, int(st.rel)) * 200
	amount = mini(amount, mini(game.money, cap - int(st.laundered)))
	if amount <= 0:
		return "Lou can't move any more for you this week."
	var fee := roundi(amount * LAUNDER_FEE)
	game._cash(-fee, "Lou's laundering fee")
	st.laundered = int(st.laundered) + amount
	st.rel = mini(100, int(st.rel) + 2)
	var cooled := _cool_heat(game, amount)
	return "Lou runs $%s through the casino books as \"winnings\". His cut: $%s.%s" % [Retro.fmt(int(amount)), Retro.fmt(int(fee)), cooled]

## Wash it yourself: buy chips, play a little, cash out. 5% lost, $5000 max a visit, suspicion rises.
static func launder_chips(game: Node, amount: int, rng: RandomNumberGenerator) -> String:
	if banned(game):
		return "The doorman shakes his head."
	amount = mini(amount, mini(game.money, CHIP_MAX))
	if amount <= 0:
		return "Nothing to wash."
	var lost := roundi(amount * CHIP_FEE)
	game._cash(-lost, "Chip washing")
	var cooled := _cool_heat(game, amount)
	var msg := "You buy $%s in chips, lose $%s at the tables to look natural, and cash out clean.%s" % [Retro.fmt(int(amount)), Retro.fmt(int(lost)), cooled]
	var caught := _cheat(game, 10.0, rng, 0)
	return msg + ("\n" + caught if caught != "" else "")

static func _cool_heat(game: Node, amount: int) -> String:
	if not game.facts.has("biz"):
		return ""
	var b: Dictionary = game.facts.biz
	HeatCase.add(b, float(amount) / 2500.0)   # big money moving through a casino gets noticed
	var drop := float(amount) / HEAT_PER_CLEAN
	b.heat = maxf(0.0, float(b.heat) - drop)
	return " Your money looks cleaner now (heat -%d)." % roundi(drop)


# ---------- the owner ----------

static func owner_line(game: Node) -> String:
	var st := state(game)
	if CasinoOwn.owned(game):
		return "Lou's old desk is yours now. The dealers call you boss."
	if banned(game):
		return "Lou: \"You've got some nerve calling me. Next week. Maybe.\""
	if int(st.won) > 1000:
		return "Lou: \"You're on a hot streak, friend. Streaks end. Usually in my parking lot.\""
	if int(st.rel) >= BACK_ROOM_REL:
		return "Lou: \"My friend! The back room is open for you. Real stakes, real people.\""
	if float(st.suspicion) >= 30.0:
		return "Lou: \"My floor boss says you're very lucky. I don't like lucky.\""
	return ["Lou: \"House always wins. That's not a threat, it's math.\"",
		"Lou: \"Drinks are free if you're losing. You look thirsty.\"",
		"Lou: \"I run a clean place. Clean-ish. Clean enough for the commissioner.\""][game.day % 3]
