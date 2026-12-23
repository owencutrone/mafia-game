class_name Poker
extends RefCounted
## Texas hold'em against four regulars with personalities and tells. Pure rules;
## table state lives in Game.facts.poker (JSON-safe). Cards are ints 0-51:
## rank = c % 13 + 2 (2..14, 14 = ace), suit = c / 13.
## Modes: floor (blinds 10/20), back (100/200), benny (Fat Benny's debt game:
## every dollar you take off the table clears two dollars of what you owe him).

const SUITS := ["c", "d", "h", "s"]
const RANKS := "23456789TJQKA"
const CATS := ["High card", "Pair", "Two pair", "Three of a kind", "Straight", "Flush", "Full house", "Four of a kind", "Straight flush"]
const MODES := {
	"floor": {"name": "Main floor table", "sb": 10, "bb": 20, "buyin": 400},
	"back": {"name": "Back room game", "sb": 100, "bb": 200, "buyin": 4000},
	"benny": {"name": "Fat Benny's game", "sb": 50, "bb": 100, "buyin": 1000},
	"tourney": {"name": "Friday tournament", "sb": 25, "bb": 50, "buyin": 500, "chips": 1500},
}
const TOURNEY_LEVEL := 6          # hands per blind level; blinds double each level
const TOURNEY_PRIZE := [0.6, 0.3, 0.1]   # share of the 5 x buy-in pool for 1st, 2nd, 3rd
## style: tight plays few hands; loose plays many; bluffer raises with nothing;
## nervous plays honestly but can't hide it. tell: [when strong, when weak, how often true].
const REGULARS := [
	{"id": "whitfield", "name": "Dr. Whitfield", "style": "tight",
		"tell": ["Whitfield sits very still.", "Whitfield checks his watch.", 0.75]},
	{"id": "carla", "name": "Carla Coins", "style": "loose",
		"tell": ["Carla hums a little tune.", "Carla hums a little tune.", 0.5]},
	{"id": "eddie", "name": "Slick Eddie", "style": "bluffer",
		"tell": ["Eddie yawns.", "Eddie stares you down.", 0.65]},
	{"id": "norman", "name": "Nervous Norman", "style": "nervous",
		"tell": ["Norman's hands are shaking.", "Norman keeps looking at the door.", 0.85]},
]
const STYLE := {   # [play threshold vs fair share, raise when equity above, bluff chance, fold-to-pressure]
	"tight": [1.25, 0.65, 0.02, 0.9],
	"loose": [0.7, 0.55, 0.08, 0.4],
	"bluffer": [0.9, 0.6, 0.3, 0.6],
	"nervous": [1.0, 0.6, 0.03, 0.8],
}


static func card_name(c: int) -> String:
	return RANKS[c % 13] + SUITS[c / 13]

static func cards_text(cs: Array) -> String:
	return " ".join(cs.map(func(c): return card_name(int(c))))


# ---------- hand evaluation ----------

## Score of exactly five cards; higher is better. category * 15^5 + tiebreakers.
static func score5(cs: Array) -> int:
	var ranks: Array = cs.map(func(c): return int(c) % 13 + 2)
	ranks.sort()
	ranks.reverse()
	var flush := true
	for c in cs:
		if int(c) / 13 != int(cs[0]) / 13:
			flush = false
	var uniq := []
	for r in ranks:
		if not r in uniq:
			uniq.append(r)
	var straight_hi := 0
	if uniq.size() == 5:
		if int(uniq[0]) - int(uniq[4]) == 4:
			straight_hi = uniq[0]
		elif uniq == [14, 5, 4, 3, 2]:
			straight_hi = 5
	var groups := []   # [count, rank], biggest first
	for r in uniq:
		groups.append([ranks.count(r), r])
	groups.sort_custom(func(a, b): return a[0] > b[0] or (a[0] == b[0] and a[1] > b[1]))
	var cat := 0
	if straight_hi > 0 and flush: cat = 8
	elif groups[0][0] == 4: cat = 7
	elif groups[0][0] == 3 and groups.size() == 2: cat = 6
	elif flush: cat = 5
	elif straight_hi > 0: cat = 4
	elif groups[0][0] == 3: cat = 3
	elif groups[0][0] == 2 and groups[1][0] == 2: cat = 2
	elif groups[0][0] == 2: cat = 1
	var v := cat
	if straight_hi > 0 and (cat == 4 or cat == 8):
		return v * 759375 + straight_hi
	for gi in 5:
		v = v * 15 + (int(groups[gi][1]) if gi < groups.size() else 0)
	return v

## Best five of 5-7 cards.
static func best(cs: Array) -> int:
	if cs.size() <= 5:
		return score5(cs)
	var top := 0
	var n := cs.size()
	for a in n:
		for b in range(a + 1, n):
			var five := []
			for i in n:
				if i != a and i != b:
					five.append(cs[i])
			top = maxi(top, score5(five))
	return top

static func category(score: int) -> String:
	return CATS[clampi(score / 759375, 0, 8)]

## Monte Carlo chance that `hole` beats `opponents` random hands, given the board.
static func equity(hole: Array, board: Array, opponents: int, rng: RandomNumberGenerator, samples := 24) -> float:
	var known := hole + board
	var wins := 0.0
	for s in samples:
		var deck := []
		for c in 52:
			if not c in known:
				deck.append(c)
		var draw := func() -> int:
			var i: int = rng.randi() % deck.size()
			var c: int = deck[i]
			deck.remove_at(i)
			return c
		var bd := board.duplicate()
		while bd.size() < 5:
			bd.append(draw.call())
		var mine := best(hole + bd)
		var beat := true
		var tie := false
		for o in opponents:
			var their := best([draw.call(), draw.call()] + bd)
			if their > mine:
				beat = false
				break
			if their == mine:
				tie = true
		if beat:
			wins += 0.5 if tie else 1.0
	return wins / samples


# ---------- table ----------

## [small blind, big blind] now. Tournament blinds double every few hands.
static func blinds(tb: Dictionary) -> Array:
	var m: Dictionary = MODES[tb.mode]
	var k := 1
	if tb.mode == "tourney":
		k = 1 << mini(6, maxi(0, int(tb.get("hands", 1)) - 1) / TOURNEY_LEVEL)
	return [int(m.sb) * k, int(m.bb) * k]

static func t(game: Node) -> Dictionary:
	return game.facts.get("poker", {})

static func sit(game: Node, mode: String) -> String:
	var m: Dictionary = MODES[mode]
	if game.money < int(m.buyin):
		return "%s needs $%s to sit down." % [m.name, Retro.fmt(int(m.buyin))]
	game._cash(-int(m.buyin), "Bought in: " + m.name)
	var chips := int(m.get("chips", m.buyin))
	var seats := [{"id": "you", "name": "You", "style": "you", "stack": chips}]
	for r in REGULARS:
		seats.append({"id": r.id, "name": r.name, "style": r.style, "stack": chips})
	if mode == "benny":
		seats[4] = {"id": "benny", "name": "Fat Benny", "style": "loose", "stack": int(m.buyin) * 3}
	game.facts.poker = {"mode": mode, "seats": seats, "dealer": 0, "board": [], "deck": [], "street": "done",
		"log": [], "bet": 0, "turn": -1, "start": chips, "benny_start": int(m.buyin) * 3, "hands": 0}
	return "You sit down at %s with $%s." % [m.name, Retro.fmt(int(m.buyin))]

static func _live(tb: Dictionary) -> Array:
	var out := []
	for i in tb.seats.size():
		var s: Dictionary = tb.seats[i]
		if not s.get("folded", true) and int(s.stack) >= 0:
			out.append(i)
	return out

## "Eddie folds." but "You fold."
static func _v(s: Dictionary, verb: String) -> String:
	return "%s %s" % [s.name, verb if s.id == "you" else verb + ("es" if verb.ends_with("h") else "s")]

static func _say(tb: Dictionary, text: String) -> void:
	tb.log.append(text)
	if tb.log.size() > 12:
		tb.log.pop_front()

## Deal a new hand. Returns the log after the AI acts up to your turn.
static func deal(game: Node, rng: RandomNumberGenerator) -> String:
	var tb := t(game)
	if tb.is_empty():
		return "Sit down first."
	if int(tb.seats[0].stack) <= 0:
		return "You're out of chips."
	var m: Dictionary = MODES[tb.mode]
	tb.deck = range(52)
	tb.deck.shuffle()
	tb.board = []
	tb.log = []
	tb.hands = int(tb.hands) + 1
	for s in tb.seats:
		s.cards = []
		s.folded = int(s.stack) <= 0
		s.put = 0       # chips in this street
		s.total = 0     # chips in this hand
		s.acted = false
		s.tell = ""
	for k in 2:
		for s in tb.seats:
			if not s.folded:
				s.cards.append(tb.deck.pop_back())
	tb.dealer = _next(tb, int(tb.dealer))
	var sb := _next(tb, int(tb.dealer))
	var bb := _next(tb, sb)
	var bl := blinds(tb)
	_put(tb, sb, int(bl[0]))
	_put(tb, bb, int(bl[1]))
	tb.bet = int(bl[1])
	tb.street = "preflop"
	tb.turn = _next(tb, bb)
	_say(tb, "New hand. Blinds $%s/$%s." % [Retro.fmt(int(bl[0])), Retro.fmt(int(bl[1]))])
	_tells(tb, rng)
	_run_ai(game, rng)
	return "\n".join(tb.log)

static func _next(tb: Dictionary, i: int) -> int:
	for k in tb.seats.size():
		i = (i + 1) % tb.seats.size()
		if not tb.seats[i].get("folded", false) and int(tb.seats[i].stack) > 0:
			return i
	return i

static func _put(tb: Dictionary, i: int, amount: int) -> void:
	var s: Dictionary = tb.seats[i]
	amount = mini(amount, int(s.stack))
	s.stack = int(s.stack) - amount
	s.put = int(s.put) + amount
	s.total = int(s.total) + amount

static func pot(tb: Dictionary) -> int:
	var p := 0
	for s in tb.seats:
		p += int(s.get("total", 0))
	return p

static func to_call(tb: Dictionary, i: int) -> int:
	return maxi(0, int(tb.bet) - int(tb.seats[i].put))

## Tells: each opponent may show one, true `how often` of the time.
static func _tells(tb: Dictionary, rng: RandomNumberGenerator) -> void:
	for r in REGULARS:
		for s in tb.seats:
			if s.id == r.id and not s.folded and rng.randf() < 0.5:
				var hi0: int = int(s.cards[0]) % 13
				var hi1: int = int(s.cards[1]) % 13
				var strong: bool = (hi0 == hi1 or (hi0 >= 8 and hi1 >= 8)) if tb.board.is_empty() \
					else best(s.cards + tb.board) >= 759375 * 2   # two pair or better
				var honest := rng.randf() < float(r.tell[2])
				s.tell = r.tell[0] if strong == honest else r.tell[1]

## Your move: fold | check | call | raise (amount = raise to this total bet).
static func act(game: Node, action: String, amount: int, rng: RandomNumberGenerator) -> String:
	var tb := t(game)
	if tb.is_empty() or tb.street == "done" or int(tb.turn) != 0:
		return "Not your turn."
	_do(tb, 0, action, amount)
	_run_ai(game, rng)
	return "\n".join(tb.log)

static func _do(tb: Dictionary, i: int, action: String, amount: int) -> void:
	var s: Dictionary = tb.seats[i]
	var need := to_call(tb, i)
	match action:
		"fold":
			s.folded = true
			_say(tb, _v(s, "fold") + ".")
		"check", "call":
			if need == 0:
				_say(tb, _v(s, "check") + ".")
			else:
				_put(tb, i, need)
				_say(tb, "%s $%s.%s" % [_v(s, "call"), Retro.fmt(int(need)), " All in!" if int(s.stack) == 0 else ""])
		"raise":
			var m: Dictionary = MODES[tb.mode]
			var to := maxi(amount, int(tb.bet) + int(blinds(tb)[1]))
			_put(tb, i, to - int(s.put))
			if int(s.put) > int(tb.bet):
				tb.bet = int(s.put)
				for o in tb.seats:   # everyone else must answer the raise
					if o != s:
						o.acted = false
			_say(tb, "%s to $%s.%s" % [_v(s, "raise"), Retro.fmt(int(s.put)), " All in!" if int(s.stack) == 0 else ""])
	s.acted = true

## The AI decides by equity, style, pot odds and pressure.
static func _ai(tb: Dictionary, i: int, rng: RandomNumberGenerator) -> Array:
	var s: Dictionary = tb.seats[i]
	var st: Array = STYLE[s.style]
	var opp := _live(tb).size() - 1
	var eq := equity(s.cards, tb.board, clampi(opp, 1, 2), rng, 24 if tb.mode == "floor" else 70)   # high-stakes regulars read the board better
	if opp > 2:
		eq = pow(eq, float(opp) / 2.0)   # cheap stand-in for more opponents
	var fair := 1.0 / float(maxi(2, opp + 1))
	var need := to_call(tb, i)
	var p := pot(tb)
	var odds := float(need) / float(maxi(1, p + need))
	var m: Dictionary = MODES[tb.mode]
	var pressure := float(need) / float(maxi(1, int(s.stack) + need))   # big bets scare the cautious
	if rng.randf() < float(st[2]):
		return ["raise", int(tb.bet) + maxi(int(blinds(tb)[1]) * 2, p / 2)]   # bluff
	if eq >= float(st[1]) and eq > fair * 1.2:
		return ["raise", int(tb.bet) + maxi(int(blinds(tb)[1]) * 2, p * 2 / 3)]
	if need == 0:
		return ["check", 0]
	if eq < odds or (eq < fair * float(st[0]) and pressure * float(st[3]) > 0.15) or eq < fair * float(st[0]) * 0.6:
		return ["fold", 0]
	return ["call", 0]

static func _run_ai(game: Node, rng: RandomNumberGenerator) -> void:
	var tb := t(game)
	var guard := 0
	while tb.street != "done" and guard < 200:
		guard += 1
		var live := _live(tb)
		if live.size() == 1:
			_win(game, [live[0]], rng)
			return
		var can_act := live.filter(func(k): return int(tb.seats[k].stack) > 0)
		var round_done := true
		for k in can_act:
			if not tb.seats[k].acted or to_call(tb, k) > 0:
				round_done = false
		if round_done:
			_next_street(game, rng)
			continue
		var i := int(tb.turn)
		var s: Dictionary = tb.seats[i]
		if s.folded or int(s.stack) == 0 or (s.acted and to_call(tb, i) == 0):
			tb.turn = _next(tb, i)
			continue
		if i == 0:
			return   # your turn
		var d: Array = _ai(tb, i, rng)
		_do(tb, i, d[0], int(d[1]))
		tb.turn = _next(tb, i)

static func _next_street(game: Node, rng: RandomNumberGenerator) -> void:
	var tb := t(game)
	for s in tb.seats:
		s.put = 0
		s.acted = false
	tb.bet = 0
	match tb.street:
		"preflop":
			tb.street = "flop"
			for k in 3: tb.board.append(tb.deck.pop_back())
		"flop":
			tb.street = "turn"
			tb.board.append(tb.deck.pop_back())
		"turn":
			tb.street = "river"
			tb.board.append(tb.deck.pop_back())
		"river":
			_showdown(game, rng)
			return
	_say(tb, "%s: %s" % [tb.street.capitalize(), cards_text(tb.board)])
	_tells(tb, rng)
	tb.turn = _next(tb, int(tb.dealer))

static func _showdown(game: Node, rng: RandomNumberGenerator) -> void:
	var tb := t(game)
	var live := _live(tb)
	for i in live:
		var s: Dictionary = tb.seats[i]
		_say(tb, "%s %s: %s." % [_v(s, "show"), cards_text(s.cards), category(best(s.cards + tb.board))])
	_win(game, live, rng)

## Pays the pot with side pots: each layer goes to the best hand among those who paid into it.
static func _win(game: Node, live: Array, _rng: RandomNumberGenerator) -> void:
	var tb := t(game)
	var levels := []
	for s in tb.seats:
		if int(s.total) > 0 and not int(s.total) in levels:
			levels.append(int(s.total))
	levels.sort()
	var prev := 0
	for lv in levels:
		var layer := 0
		for s in tb.seats:
			layer += clampi(int(s.total) - prev, 0, lv - prev)
		var eligible: Array = live.filter(func(i): return int(tb.seats[i].total) >= lv)
		if eligible.is_empty():
			eligible = live
		var top := -1
		var winners := []
		for i in eligible:
			var sc := best(tb.seats[i].cards + tb.board) if live.size() > 1 else 0
			if sc > top:
				top = sc
				winners = [i]
			elif sc == top:
				winners.append(i)
		var share: int = layer / winners.size()
		var odd: int = layer - share * winners.size()  # odd chips go to the first winners so none vanish
		for k in winners.size():
			tb.seats[winners[k]].stack = int(tb.seats[winners[k]].stack) + share + (1 if k < odd else 0)
		if layer > 0:
			if winners.size() == 1:
				_say(tb, "%s $%s." % [_v(tb.seats[winners[0]], "take"), Retro.fmt(int(layer))])
			else:
				_say(tb, "%s split $%s." % [" and ".join(winners.map(func(w): return tb.seats[w].name)), Retro.fmt(int(layer))])
		prev = lv
	for s in tb.seats:
		s.total = 0
	tb.street = "done"
	tb.turn = -1

## Cash out. In Benny's game, chips won off the table clear double their value in debt.
static func leave(game: Node) -> String:
	var tb := t(game)
	if tb.is_empty():
		return ""
	if tb.street != "done":
		return "Finish the hand first."
	if tb.mode == "tourney":
		return _tourney_end(game, tb)
	var chips := int(tb.seats[0].stack)
	if chips > 0:
		game._cash(chips, "Cashed out: " + MODES[tb.mode].name)
	var net := chips - int(tb.start)
	var msg := "You cash out $%s (%s$%s)." % [Retro.fmt(int(chips)), "+" if net >= 0 else "-", Retro.fmt(int(absi(net)))]
	if tb.mode == "benny" and net > 0 and game.facts.has("biz"):
		var b: Dictionary = game.facts.biz
		var cleared := mini(int(b.debt), net * 2)
		b.debt = int(b.debt) - cleared
		msg += " Benny grunts and knocks $%s off what you owe." % Retro.fmt(int(cleared))
		game.remember("Beat Fat Benny at his own poker game. He knocked $%s off the debt." % Retro.fmt(int(cleared)))
	game.facts.erase("poker")
	return msg


## Tournament payout by finishing place (alive opponents decide it). Chips are not cash.
static func _tourney_end(game: Node, tb: Dictionary) -> String:
	var alive := 0
	for i in range(1, tb.seats.size()):
		if int(tb.seats[i].stack) > 0:
			alive += 1
	var place := alive + 1 if int(tb.seats[0].stack) <= 0 else (1 if alive == 0 else 5)   # walking away mid-tournament forfeits
	var pool: int = int(MODES.tourney.buyin) * tb.seats.size()
	var prize := 0
	if place <= TOURNEY_PRIZE.size():
		prize = roundi(pool * float(TOURNEY_PRIZE[place - 1]))
	if prize > 0:
		game._cash(prize, "Poker tournament prize")
	game.facts.erase("poker")
	if place == 1:
		game.remember("Won the Friday poker tournament at the Golden Horseshoe: $%s." % Retro.fmt(int(prize)))
	return "You finish %s in the tournament. %s" % [["1st", "2nd", "3rd", "4th", "5th"][mini(place - 1, 4)], "Prize $%d." % prize if prize > 0 else "No prize."]
