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
				p._btn(col, "Enter the %s: $%s buy-in, %d chips each, blinds double every %d hands. Top 3 paid." % [m.name, Retro.fmt(int(m.buyin)), int(m.chips), Poker.TOURNEY_LEVEL],
					func(): p.msg = Poker.sit(Game, mm), 560)
				continue
			p._btn(col, "Sit at %s: buy-in $%s, blinds $%s/$%s" % [m.name, Retro.fmt(int(m.buyin)), Retro.fmt(int(m.sb)), Retro.fmt(int(m.bb))],
				func(): p.msg = Poker.sit(Game, mm), 560, "Fat Benny's game: every dollar you win clears two dollars of your debt." if mode == "benny" else "")
		return
	col.add_child(Retro.label("%s  ·  Pot $%s" % [Poker.MODES[tb.mode].name, Retro.fmt(int(Poker.pot(tb)))], 16, Retro.EDGE))
	var bd := HBoxContainer.new() # the board: five card slots
	bd.add_theme_constant_override("separation", 8)
	bd.alignment = BoxContainer.ALIGNMENT_CENTER
	for k in 5:
		bd.add_child(_card(int(tb.board[k]) if k < tb.board.size() else -1))
	col.add_child(bd)
	if tb.mode == "tourney":
		var bl := Poker.blinds(tb)
		col.add_child(Retro.label("Blinds %d/%d  ·  Hand %d  ·  stacks are tournament chips, not cash" % [int(bl[0]), int(bl[1]), int(tb.hands)], 14, Retro.DIM))
	var seats := HFlowContainer.new()
	seats.add_theme_constant_override("h_separation", 8)
	seats.add_theme_constant_override("v_separation", 8)
	col.add_child(seats)
	for i in tb.seats.size():
		var s: Dictionary = tb.seats[i]
		var folded: bool = s.get("folded", false) or (int(s.stack) <= 0 and int(s.get("total", 0)) == 0)
		var pc := PanelContainer.new()
		var st := Retro.box(Color(1, 1, 1, 0.1) if int(tb.turn) != i else Color(Retro.EDGE, 0.25), Retro.EDGE if int(tb.turn) == i else Color.WHITE, 14, 8)
		st.shadow_size = 0
		pc.add_theme_stylebox_override("panel", st)
		pc.modulate.a = 0.45 if folded else 1.0
		pc.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
		pc.custom_minimum_size = Vector2(150, 0)
		seats.add_child(pc)
		var v := VBoxContainer.new()
		v.add_theme_constant_override("separation", 2)
		pc.add_child(v)
		v.add_child(Retro.row_label(s.name + (" (you)" if i == 0 else ""), 15, 130, Retro.TEXT))
		v.add_child(Retro.row_label("$%s%s" % [Retro.fmt(int(s.stack)), "  folded" if folded else ""], 14, 130, Retro.GREEN if not folded else Retro.DIM))
		if i == 0 and s.has("cards"):
			var h := HBoxContainer.new()
			h.add_theme_constant_override("separation", 4)
			for c in s.cards:
				h.add_child(_card(int(c), 0.7))
			v.add_child(h)
		elif s.get("tell", "") != "" and not folded:
			var tl := Retro.label(s.tell, 12, Retro.EDGE)
			tl.custom_minimum_size.x = 130
			v.add_child(tl)
	for l in tb.log.slice(maxi(0, tb.log.size() - 4)):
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
		p._btn(row, "Check" if need == 0 else "Call $%s" % Retro.fmt(int(need)), func(): Poker.act(Game, "call", 0, rng), 150)
		p._btn(row, "Raise to $%d" % (int(tb.bet) + bb * 2), func(): Poker.act(Game, "raise", int(tb.bet) + bb * 2, rng), 190)
		p._btn(row, "Pot-size bluff", func(): Poker.act(Game, "raise", int(tb.bet) + Poker.pot(tb), rng), 180, "Big bets make careful players fold. Bluffers call.")


## One playing card as a white rounded tile (c = -1 for an empty slot).
static func _card(c: int, scale := 1.0) -> Control:
	var p := PanelContainer.new()
	p.custom_minimum_size = Vector2(54, 76) * scale
	var sb := StyleBoxFlat.new()
	sb.set_corner_radius_all(8)
	sb.anti_aliasing = true
	if c < 0:
		sb.bg_color = Color(1, 1, 1, 0.06)
		sb.set_border_width_all(1)
		sb.border_color = Color(1, 1, 1, 0.2)
		p.add_theme_stylebox_override("panel", sb)
		return p
	sb.bg_color = Color("f6f1e4")
	sb.shadow_color = Color(0, 0, 0, 0.4)
	sb.shadow_size = 4
	p.add_theme_stylebox_override("panel", sb)
	var suit: String = Poker.SUITS[c / 13]
	var red := suit == "h" or suit == "d"
	var l := MenuStyle.label(Poker.RANKS[c % 13].replace("T", "10") + {"c": "♣", "d": "♦", "h": "♥", "s": "♠"}[suit], int(26 * scale), Color("c8281f") if red else Color("14100d"), true)
	l.autowrap_mode = TextServer.AUTOWRAP_OFF
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	p.add_child(l)
	return p
