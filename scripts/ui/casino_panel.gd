class_name CasinoPanel
extends Slab
## The Golden Horseshoe screen. Rules in scripts/world/casino.gd. Add as a child of a CanvasLayer
## and call open() when the player walks in (or clicks the casino on the map).

var tab := "floor"
var bet := 25
var msg := ""
var cheat := false
var pick := 17          # the number for a straight-up roulette bet
var rng := RandomNumberGenerator.new()


func _ready() -> void:
	fill = Color(0.04, 0.16, 0.11, 0.97) # green felt
	edge = Color(Retro.EDGE, 0.9)
	rng.randomize()
	mouse_filter = Control.MOUSE_FILTER_STOP
	visible = false


func _exit_tree() -> void:
	Audio.casino_off()


func open(to_tab := "") -> void:
	if to_tab != "":
		tab = to_tab
	visible = true
	msg = Casino.owner_line(Game)
	_build()
	Audio.ui_open()
	Audio.casino_on()


func _btn(col: Control, text: String, f: Callable, wide := 200, tip := "") -> void:
	var b := Retro.button(text, wide)
	b.tooltip_text = tip
	b.pressed.connect(func():
		var before: int = int(Casino.state(Game).won)
		var m0 := msg
		f.call()
		if msg != m0 and tab in ["floor", "craps", "back"] and msg != "" and not msg.begins_with("Lou"):
			var extra := CasinoExtra.staff_line(int(Casino.state(Game).won) - before, rng)
			if extra != "":
				msg += "\n" + extra
		if visible:
			_build())
	col.add_child(b)


func _craps(col: VBoxContainer) -> void:
	col.add_child(Retro.label("Pass line wins on 7/11, loses on 2/3/12, else the point rides until it hits or a seven. Don't pass is the reverse. One-roll bets below.", 14, Retro.DIM))
	var bm := _row(col)
	for v in [5, 25, 100, 200]:
		var vv: int = v
		_btn(bm, ("> " if bet == vv else "") + "$%s" % Retro.fmt(int(vv)), func(): bet = vv, 90)
	col.add_child(Retro.section("CEE-LO (from the pool hall)"))
	col.add_child(Retro.label("Three dice against the banker. 4-5-6 wins, 1-2-3 loses, trips beat points, a pair leaves the odd die as your point. Even money.", 14, Retro.DIM))
	_btn(col, "Roll cee-lo for $%s" % Retro.fmt(int(bet)), func(): msg = CasinoExtra.cee_lo(Game, bet, rng), 260)
	col.add_child(Retro.section("CRAPS"))
	var line := CasinoExtra.craps_line(Game)
	if line != "":
		col.add_child(Retro.label(line, 18, Retro.EDGE, true))
		_btn(col, "Roll the dice", func(): msg = CasinoExtra.craps(Game, "pass", bet, rng), 220)
		return
	var r1 := _row(col)
	_btn(r1, "Pass line", func(): msg = CasinoExtra.craps(Game, "pass", bet, rng), 150)
	_btn(r1, "Don't pass", func(): msg = CasinoExtra.craps(Game, "dont", bet, rng), 150)
	var r2 := _row(col)
	_btn(r2, "Field", func(): msg = CasinoExtra.craps(Game, "field", bet, rng), 110, "Wins on 3,4,9,10,11 (2 and 12 pay double).")
	_btn(r2, "Any seven (4:1)", func(): msg = CasinoExtra.craps(Game, "seven", bet, rng), 190)
	_btn(r2, "Hard 8 (9:1)", func(): msg = CasinoExtra.craps(Game, "hard8", bet, rng), 150, "Needs two fours.")


func _lou(col: VBoxContainer) -> void:
	var v: Dictionary = CasinoExtra._st(Game)
	col.add_child(Retro.label("VIP: %s  ·  comp points %d  ·  floor limit $%s" % [CasinoExtra.tier_name(Game), CasinoExtra.points(Game), Retro.fmt(int(CasinoExtra.floor_limit(Game)))], 16, Retro.EDGE))
	for c in CasinoExtra.COMPS:
		var id: String = c[0]
		_btn(col, c[1], func(): msg = CasinoExtra.redeem(Game, id), 640)
	if not v.stake:
		_btn(col, "Buy 10%% of the Horseshoe ($%s, Gold VIP)" % Retro.fmt(CasinoExtra.STAKE_COST), func(): msg = CasinoExtra.buy_stake(Game), 640, "Pays a cut every Sunday.")
	else:
		_btn(col, "Skim the count room ($%s, 1 in 4 you're caught)" % Retro.fmt(CasinoExtra.SKIM_AMOUNT), func(): msg = CasinoExtra.skim(Game, rng), 640, "Three clean skims open a casino heist.")


func _close() -> void:
	if int(Casino.slot_state(Game).gamble) > 0:
		Casino.slot_collect(Game)   # never walk out with a win left on the machine
	visible = false
	Audio.casino_off()


## "10 K ?" for a hand; hide the dealer's hole card while the hand is live.
func _cards(cs: Array, hide_hole: bool) -> String:
	var out := []
	for i in cs.size():
		out.append("?" if hide_hole and i == 1 else ("A" if int(cs[i]) == 11 else str(cs[i])))
	return "  ".join(out)


func _row(col: Control) -> HBoxContainer:
	var r := HBoxContainer.new()
	col.add_child(r)
	return r


func _build() -> void:
	for c in get_children():
		c.queue_free()
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 6)
	col.custom_minimum_size = Vector2(760, 0)
	add_child(col)
	var back := tab == "back"
	bet = mini(bet, Casino.limit(Game, back))
	col.add_child(Retro.header("The Golden Horseshoe", Game.money, "Lou's place. House always wins, mostly."))
	var tabs := _row(col)
	_btn(tabs, ("> " if tab == "floor" else "") + "Tables", func(): tab = "floor", 130, "Blackjack and roulette.")
	_btn(tabs, ("> " if tab == "craps" else "") + "Dice", func(): tab = "craps", 100, "Craps and cee-lo.")
	_btn(tabs, ("> " if tab == "slots" else "") + "Slots", func(): tab = "slots", 110, "The Lucky Horseshoe: 5 reels, 10 lines, free spins.")
	_btn(tabs, ("> " if back else "") + "Back room", func(): tab = "back", 150, "High stakes, up to $%s. Lou has to like you." % Retro.fmt(int(Casino.BACK_MAX)))
	_btn(tabs, ("> " if tab == "poker" else "") + "Poker", func(): tab = "poker", 110, "Texas hold'em against four regulars.")
	_btn(tabs, ("> " if tab == "lou" else "") + "Lou's office", func(): tab = "lou"; msg = Casino.owner_line(Game), 150)
	if tab == "back" and not Casino.back_room_open(Game):
		col.add_child(Retro.label("A big man at the curtain: \"Friends of Lou only.\" (Lose some money here, or earn respect on the street.)", 15, Retro.DIM))
	elif tab == "poker":
		PokerView.build(self, col, rng)
	elif tab == "slots":
		SlotsView.build(self, col, rng)
	elif tab == "craps":
		_craps(col)
	elif tab == "lou":
		_lou(col)
		_btn(col, "Launder $10,000 through Lou's books (15% fee)", func(): msg = Casino.launder_books(Game, 10000), 520, "Safe. Weekly limit. Cools business heat.")
		_btn(col, "Wash $5,000 through the chips yourself (5% lost)", func(): msg = Casino.launder_chips(Game, 5000, rng), 520, "Cheap, but the floor boss gets suspicious.")
	else:
		var br := _row(col)
		br.add_child(Retro.row_label("BET", 24, 50, Retro.EDGE, true))
		var bm := Retro.money(bet, 22)
		bm.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		br.add_child(bm)
		br.add_child(Retro.row_label("  limit $%s  " % Retro.fmt(Casino.limit(Game, back)), 14, 110, Retro.DIM))
		for v in ([5, 25, 100, 200] if not back else [250, 500, 1000, 2000]):
			var vv: int = v
			_btn(br, ("> " if bet == vv else "") + "$%s" % Retro.fmt(int(vv)), func(): bet = vv, 90)
		_btn(br, ("[x] " if cheat else "[ ] ") + "Cheat", func(): cheat = not cheat, 130, "Better odds. The eye in the sky is watching.")
		var h: Dictionary = Casino.hand(Game)
		col.add_child(Retro.section("BLACKJACK"))
		if not h.is_empty():
			var live: bool = not h.get("done", true)
			col.add_child(Retro.label("Dealer: %s" % (_cards(h.dealer, live)) + ("" if live else "  = %d" % Casino.total(h.dealer)), 20, Retro.TEXT, true))
			col.add_child(Retro.label("You:      %s  = %d%s" % [_cards(h.player, false), Casino.total(h.player), "   (bet $%s)" % Retro.fmt(int(h.bet))], 20, Retro.EDGE, true))
		var bj := _row(col)
		if h.is_empty() or h.get("done", true):
			_btn(bj, "Deal $%s" % Retro.fmt(int(bet)), func(): Audio.card_deal(); msg = Casino.bj_deal(Game, bet, rng, back, cheat), 180, "Pays 3:2 on blackjack. Cheat = count cards.")
		else:
			_btn(bj, "Hit", func(): Audio.card_deal(); msg = Casino.bj_hit(Game, rng), 110)
			_btn(bj, "Stand", func(): Audio.chips(); msg = Casino.bj_stand(Game, rng), 110)
			if h.player.size() == 2:
				_btn(bj, "Double down", func(): Audio.chips(); msg = Casino.bj_double(Game, rng), 170, "Double the bet, one more card.")
		col.add_child(Retro.section("ROULETTE"))
		var spins: Array = Casino.state(Game).get("spins", [])
		if not spins.is_empty():
			col.add_child(Retro.label("Last numbers: " + "  ".join(spins.slice(maxi(0, spins.size() - 10)).map(func(n): return "%d%s" % [int(n), "g" if int(n) == 0 else ("r" if int(n) in Casino.RED else "b")])), 15, Retro.DIM))
		var ro := _row(col)
		for k in [["red", "Red"], ["black", "Black"], ["odd", "Odd"], ["even", "Even"], ["low", "1-18"], ["high", "19-36"]]:
			var kk: String = k[0]
			_btn(ro, k[1], func(): Audio.roulette(); msg = Casino.roulette(Game, bet, kk, pick, rng, back, cheat), 92, "Pays 1:1. Cheat = past-posting.")
		var ro2 := _row(col)
		for k in [["dozen1", "1-12"], ["dozen2", "13-24"], ["dozen3", "25-36"]]:
			var kk: String = k[0]
			_btn(ro2, k[1], func(): Audio.roulette(); msg = Casino.roulette(Game, bet, kk, pick, rng, back, cheat), 92, "Pays 2:1.")
		_btn(ro2, "-", func(): pick = (pick + 36) % 37, 50)
		_btn(ro2, "Straight up on %d" % pick, func(): Audio.roulette(); msg = Casino.roulette(Game, bet, "number", pick, rng, back, cheat), 220, "Pays 35:1. Use - and + to choose the number (0-36).")
		_btn(ro2, "+", func(): pick = (pick + 1) % 37, 50)
	if msg != "":
		col.add_child(Retro.banner(msg, Retro.EDGE))
	var close := Retro.button("Leave the casino", 240)
	close.pressed.connect(func():
		if not Poker.t(Game).is_empty() and Poker.t(Game).street == "done":
			msg = Poker.leave(Game)   # never walk out with chips on the table
		_close())
	col.add_child(close)
	size = Vector2.ZERO
	await get_tree().process_frame
	size = get_combined_minimum_size()
	position = (get_viewport().get_visible_rect().size - size) / 2
