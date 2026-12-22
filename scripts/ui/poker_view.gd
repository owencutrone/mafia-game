class_name PokerView
extends RefCounted
## The poker table inside the casino panel. Rules in scripts/world/poker.gd.

static func build(p, col: VBoxContainer, rng: RandomNumberGenerator) -> void:
	var tb := Poker.t(Game)
	if tb.is_empty():
		col.add_child(Retro.label("Texas hold'em with the regulars: tight Dr. Whitfield, loose Carla Coins, Slick Eddie the bluffer, and Nervous Norman. Watch for tells.", 15, Retro.DIM))
		for mode in Poker.MODES:
			var mm: String = mode
			var m: Dictionary = Poker.MODES[mode]
			if mode == "back" and not Casino.back_room_open(Game):
				continue
			if mode == "benny" and int(Game.facts.get("biz", {}).get("debt", 0)) <= 0:
				continue
			if mode == "tourney":
				p._btn(col, "Enter the %s: $%d buy-in, %d chips each, blinds double every %d hands. Top 3 paid." % [m.name, int(m.buyin), int(m.chips), Poker.TOURNEY_LEVEL],
					func(): p.msg = Poker.sit(Game, mm), 560)
				continue
			p._btn(col, "Sit at %s: buy-in $%d, blinds $%d/$%d" % [m.name, int(m.buyin), int(m.sb), int(m.bb)],
				func(): p.msg = Poker.sit(Game, mm), 560, "Fat Benny's game: every dollar you win clears two dollars of your debt." if mode == "benny" else "")
		return
	var board: String = Poker.cards_text(tb.board) if not tb.board.is_empty() else "(no cards yet)"
	col.add_child(Retro.label("%s  ·  Pot $%d  ·  Board: %s" % [Poker.MODES[tb.mode].name, Poker.pot(tb), board], 16, Retro.EDGE))
	if tb.mode == "tourney":
		var bl := Poker.blinds(tb)
		col.add_child(Retro.label("Blinds %d/%d  ·  Hand %d  ·  stacks are tournament chips, not cash" % [int(bl[0]), int(bl[1]), int(tb.hands)], 14, Retro.DIM))
	for i in tb.seats.size():
		var s: Dictionary = tb.seats[i]
		var cards := ""
		if i == 0 and s.has("cards"):
			cards = "  [%s]" % Poker.cards_text(s.cards)
		var status := "out" if int(s.stack) <= 0 and int(s.get("total", 0)) == 0 else ("folded" if s.get("folded", false) else "")
		var line := "%s%s: $%d%s%s%s" % ["> " if int(tb.turn) == i else "  ", s.name, int(s.stack), cards,
			"  (%s)" % status if status != "" else "", "   " + s.tell if s.get("tell", "") != "" and not s.get("folded", false) else ""]
		col.add_child(Retro.label(line, 15, Retro.TEXT if i == 0 else Retro.DIM))
	for l in tb.log.slice(maxi(0, tb.log.size() - 6)):
		col.add_child(Retro.label(l, 14, Retro.DIM))
	var row := HBoxContainer.new()
	col.add_child(row)
	if tb.street == "done":
		p._btn(row, "Deal next hand", func(): p.msg = ""; Poker.deal(Game, rng), 220)
		p._btn(row, "Cash out", func(): p.msg = Poker.leave(Game), 160)
	elif int(tb.turn) == 0:
		var need := Poker.to_call(tb, 0)
		var bb: int = int(Poker.blinds(tb)[1])
		p._btn(row, "Fold", func(): Poker.act(Game, "fold", 0, rng), 110)
		p._btn(row, "Check" if need == 0 else "Call $%d" % need, func(): Poker.act(Game, "call", 0, rng), 150)
		p._btn(row, "Raise to $%d" % (int(tb.bet) + bb * 2), func(): Poker.act(Game, "raise", int(tb.bet) + bb * 2, rng), 190)
		p._btn(row, "Pot-size bluff", func(): Poker.act(Game, "raise", int(tb.bet) + Poker.pot(tb), rng), 180, "Big bets make careful players fold. Bluffers call.")
