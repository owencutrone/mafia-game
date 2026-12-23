class_name CasinoPanel
extends Slab
## The Golden Horseshoe screen. Rules in scripts/world/casino.gd. Add as a child of a CanvasLayer
## and call open() when the player walks in (or clicks the casino on the map).
## Layout, always the same: title + cash + Leave on top, game tabs, a felt stage with ONE game on it,
## one message line, and a bet bar along the bottom (chips on the left, actions on the right).
## Tabs: lobby, floor (blackjack), roulette, craps (dice), slots, poker, back (high stakes), lou (office / your casino).

var tab := "lobby"
var bet := 25
var msg := ""
var cheat := false
var pick := 17          # the number for a straight-up roulette bet
var hi_game := "blackjack"   # which game the high-stakes room shows
var rng := RandomNumberGenerator.new()
var bar_left: HBoxContainer    # chips and bet total: the views fill these
var bar_right: HBoxContainer   # the action buttons
var stage: VBoxContainer
var last_dice := [0, 0]
var _dim: ColorRect


func _ready() -> void:
	fill = Color(0.05, 0.06, 0.055, 0.98)
	edge = Color(Retro.EDGE, 0.9)
	rng.randomize()
	mouse_filter = Control.MOUSE_FILTER_STOP
	visible = false
	visibility_changed.connect(_sync_dim)
	get_viewport().size_changed.connect(func(): if visible: _build())


func _exit_tree() -> void:
	Audio.casino_off()
	if is_instance_valid(_dim):
		_dim.queue_free()


func _sync_dim() -> void:
	if _dim != null and is_instance_valid(_dim):
		_dim.visible = visible


func open(to_tab := "") -> void:
	if to_tab != "":
		tab = to_tab
	if tab == "own":
		tab = "lou"
	if _dim == null and get_parent() != null: # a dark curtain hides the game's HUD behind the casino
		_dim = ColorRect.new()
		_dim.color = Color(0.02, 0.02, 0.02, 0.82)
		_dim.set_anchors_preset(Control.PRESET_FULL_RECT)
		_dim.mouse_filter = Control.MOUSE_FILTER_STOP
		get_parent().add_child(_dim)
		get_parent().move_child(_dim, get_index())
	visible = true
	msg = Casino.owner_line(Game)
	_build()
	Audio.ui_open()
	Audio.casino_on()


## A button in the current container. Every action refreshes the screen and adds the staff's reaction line.
func _btn(col: Control, text: String, f: Callable, wide := 200, tip := "") -> Button:
	var b := Retro.button(text, wide)
	b.tooltip_text = tip
	b.pressed.connect(func():
		var before: int = int(Casino.state(Game).won)
		var m0 := msg
		f.call()
		if msg != m0 and tab in ["floor", "roulette", "craps", "back"] and msg != "" and not msg.begins_with("Lou") and not CasinoOwn.owned(Game):
			var extra := CasinoExtra.staff_line(int(Casino.state(Game).won) - before, rng)
			if extra != "":
				msg += "\n" + extra
		if visible:
			_build())
	col.add_child(b)
	return b


func _close() -> void:
	if int(Casino.slot_state(Game).gamble) > 0:
		Casino.slot_collect(Game)   # never walk out with a win left on the machine
	visible = false
	Audio.casino_off()


func _small() -> bool:
	return get_viewport_rect().size.y < 640.0


func _row(col: Control) -> HBoxContainer:
	var r := HBoxContainer.new()
	r.add_theme_constant_override("separation", 8)
	col.add_child(r)
	return r


func _center(col: Control) -> HBoxContainer:
	var r := _row(col)
	r.alignment = BoxContainer.ALIGNMENT_CENTER
	return r


# ---------- chrome ----------

const TABS := [["lobby", "Lobby"], ["floor", "Blackjack"], ["roulette", "Roulette"], ["craps", "Dice"], ["slots", "Slots"], ["poker", "Poker"], ["back", "High stakes"], ["lou", "Office"]]


func _build() -> void:
	for c in get_children():
		remove_child(c)
		c.queue_free()
	var vp := get_viewport_rect().size
	var w := minf(1120.0, vp.x - 36.0)
	var h := minf(680.0, vp.y - 28.0)
	custom_minimum_size = Vector2(w, h)
	size = Vector2(w, h)
	position = ((vp - size) / 2.0).floor()
	var back := tab == "back"
	bet = mini(bet, Casino.limit(Game, back))
	var root := VBoxContainer.new()
	root.add_theme_constant_override("separation", 8)
	add_child(root)
	# top line: name, cash, leave
	var top := _row(root)
	var ttl := MenuStyle.label("THE GOLDEN HORSESHOE", 30, Retro.EDGE, true)
	ttl.autowrap_mode = TextServer.AUTOWRAP_OFF
	ttl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	ttl.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	top.add_child(ttl)
	var cash := Retro.money(Game.money, 26)
	cash.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	top.add_child(cash)
	var close := Retro.button("Leave", 120)
	close.pressed.connect(func():
		if not Poker.t(Game).is_empty() and Poker.t(Game).street == "done":
			msg = Poker.leave(Game)   # never walk out with chips on the table
		_close())
	top.add_child(close)
	# game tabs
	var tabs := HFlowContainer.new()
	tabs.add_theme_constant_override("h_separation", 6)
	tabs.add_theme_constant_override("v_separation", 6)
	root.add_child(tabs)
	for t in TABS:
		var tid: String = t[0]
		var label: String = str(t[1])
		if tid == "lou" and CasinoOwn.owned(Game):
			label = "Your casino"
		if tid == "back" and not Casino.back_room_open(Game):
			label += " (locked)"
		var tb := _btn(tabs, ("> " if tab == tid else "") + label.to_upper(), func():
			tab = tid
			if tid != "lou":
				msg = ""
			, 0)
		tb.custom_minimum_size = Vector2(0, 40)
	# the felt stage
	var felt := CasinoKit.felt()
	felt.size_flags_vertical = Control.SIZE_EXPAND_FILL
	root.add_child(felt)
	var sc := ScrollContainer.new()
	sc.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	felt.add_child(sc)
	stage = VBoxContainer.new()
	stage.add_theme_constant_override("separation", 10)
	stage.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	stage.alignment = BoxContainer.ALIGNMENT_CENTER
	sc.add_child(stage)
	# one message line, then the bet bar
	var ml := Retro.label(msg if msg != "" else " ", 17, Retro.EDGE)
	ml.custom_minimum_size = Vector2(0, 44)
	ml.max_lines_visible = 2
	ml.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	root.add_child(ml)
	var bar := _row(root)
	bar.custom_minimum_size = Vector2(0, 66)
	bar.name = "BetBar"
	bar_left = HBoxContainer.new()
	bar_left.add_theme_constant_override("separation", 8)
	bar_left.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	bar.add_child(bar_left)
	bar_right = HBoxContainer.new()
	bar_right.add_theme_constant_override("separation", 8)
	bar_right.alignment = BoxContainer.ALIGNMENT_END
	bar.add_child(bar_right)
	# the game
	match tab:
		"lobby":
			_lobby()
		"floor":
			_blackjack(false)
		"roulette":
			_roulette(false)
		"craps":
			_craps()
		"slots":
			SlotsView.build(self, stage, rng)
		"poker":
			PokerView.build(self, stage, rng)
		"back":
			_high_stakes()
		"lou":
			_office()
		_:
			_lobby()
	if bar_left.get_child_count() == 0 and bar_right.get_child_count() == 0:
		bar.visible = false # lobby and office have no bets


# ---------- bet bar pieces ----------

func _chips(values: Array) -> void:
	for v in values:
		var vv: int = v
		bar_left.add_child(CasinoKit.chip(vv, bet == vv, func():
			bet = vv
			_build()))
	var t := Retro.money(bet, 24)
	t.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	bar_left.add_child(CasinoKit.cap("  BET", Retro.DIM, 13))
	bar_left.add_child(t)
	bar_left.add_child(Retro.row_label("limit $%s" % Retro.fmt(Casino.limit(Game, tab == "back")), 13, 0, Retro.DIM))


func _cheat_toggle() -> void:
	if CasinoOwn.owned(Game):
		return # it's your house
	var cb := Retro.button(("[x] " if cheat else "[ ] ") + "Cheat", 0)
	cb.tooltip_text = "Better odds. The eye in the sky is watching."
	cb.pressed.connect(func():
		cheat = not cheat
		_build())
	bar_right.add_child(cb)


# ---------- lobby ----------

func _lobby() -> void:
	stage.add_child(CasinoKit.big("Pick a game", 30, Retro.CREAM))
	var tl := Retro.label(" ", 14, Retro.DIM)
	tl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	tl.text = "Table limit $%s  ·  VIP %s  ·  %d comp points" % [Retro.fmt(CasinoExtra.floor_limit(Game)), CasinoExtra.tier_name(Game), CasinoExtra.points(Game)]
	stage.add_child(tl)
	var g := GridContainer.new()
	g.columns = 3
	g.add_theme_constant_override("h_separation", 12)
	g.add_theme_constant_override("v_separation", 12)
	g.size_flags_vertical = Control.SIZE_EXPAND_FILL
	stage.add_child(g)
	var go := func(t: String): return func():
		tab = t
		msg = ""
		_build()
	g.add_child(CasinoKit.tile("Blackjack", "Beat the dealer to 21. Pays 3:2.", Color("2f9a5a"), go.call("floor")))
	g.add_child(CasinoKit.tile("Roulette", "Red, black or your lucky number.", Color("c8382e"), go.call("roulette")))
	g.add_child(CasinoKit.tile("Dice", "Craps and cee-lo.", Color("d8a02a"), go.call("craps")))
	g.add_child(CasinoKit.tile("Slots", "The Lucky Horseshoe. Free spins.", Color("8a52b8"), go.call("slots")))
	g.add_child(CasinoKit.tile("Poker", "Hold'em against four regulars.", Color("3d86c8"), go.call("poker")))
	var open := Casino.back_room_open(Game)
	g.add_child(CasinoKit.tile("High stakes", "Bets up to $%s." % Retro.fmt(Casino.BACK_MAX) if open else "Friends of Lou only. Locked.", Color("e0a526"), go.call("back"), not open))
	var own := CasinoOwn.owned(Game)
	var sub := "Comps, laundering, and the offer to buy the place."
	if own:
		sub = "Forecast tonight: %s$%s. Manage staff, security and rivals." % ["-" if int(CasinoOwn.forecast(Game).net) < 0 else "", Retro.fmt(absi(int(CasinoOwn.forecast(Game).net)))]
	var ot := CasinoKit.tile("Your casino" if own else "Lou's office", sub, Color("e0a526"), go.call("lou"))
	ot.custom_minimum_size = Vector2(0, 86)
	stage.add_child(ot)


# ---------- blackjack ----------

const SUITS := ["♠", "♥", "♣", "♦"]


func _hand_row(cs: Array, hide_hole: bool, sc: float) -> void:
	var r := _center(stage)
	for i in cs.size():
		var v := int(cs[i])
		r.add_child(CasinoKit.card("A" if v == 11 else str(v), SUITS[(i * 3 + v + cs.size()) % 4], hide_hole and i == 1, sc))


func _blackjack(back: bool) -> void:
	var sc := 0.78 if _small() else 1.1
	var h: Dictionary = Casino.hand(Game)
	var live: bool = not h.is_empty() and not h.get("done", true)
	if h.is_empty():
		stage.add_child(CasinoKit.big("BLACKJACK", 34, Retro.EDGE))
		var l := Retro.label("Pick your chip, then press DEAL. Blackjack pays 3:2, the dealer stands on 17.", 17, Retro.DIM)
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		stage.add_child(l)
	else:
		stage.add_child(CasinoKit.cap("Dealer" + ("" if live else "  ·  %d" % Casino.total(h.dealer)), Retro.CREAM, 15))
		_hand_row(h.dealer, live, sc)
		stage.add_child(CasinoKit.cap("You  ·  %d  ·  bet $%s" % [Casino.total(h.player), Retro.fmt(int(h.bet))], Retro.EDGE, 15))
		_hand_row(h.player, false, sc)
	_chips([5, 25, 100, 200] if not back else [250, 500, 1000, 2000])
	_cheat_toggle()
	if h.is_empty() or h.get("done", true):
		var d := _btn(bar_right, "Deal $%s" % Retro.fmt(int(bet)), func(): Audio.card_deal(); msg = Casino.bj_deal(Game, bet, rng, back, cheat), 190, "Pays 3:2 on blackjack. Cheat = count cards.")
		d.custom_minimum_size.y = 54
	else:
		_btn(bar_right, "Hit", func(): Audio.card_deal(); msg = Casino.bj_hit(Game, rng), 120).custom_minimum_size.y = 54
		_btn(bar_right, "Stand", func(): Audio.chips(); msg = Casino.bj_stand(Game, rng), 120).custom_minimum_size.y = 54
		if h.player.size() == 2:
			_btn(bar_right, "Double", func(): Audio.chips(); msg = Casino.bj_double(Game, rng), 130, "Double the bet, one more card.").custom_minimum_size.y = 54


# ---------- roulette ----------

func _roulette(back: bool) -> void:
	var spins: Array = Casino.state(Game).get("spins", [])
	var head := _center(stage)
	if spins.is_empty():
		head.add_child(CasinoKit.big("ROULETTE", 34, Retro.EDGE))
	else:
		var n := int(spins[-1])
		var col := Color("2f9a5a") if n == 0 else (Color("c8382e") if n in Casino.RED else Color("25211d"))
		var ball := Retro.plate(str(n), col, Color.WHITE, 44, 10)
		head.add_child(CasinoKit.cap("Last number  ", Retro.DIM, 14))
		head.add_child(ball)
		var hist := spins.slice(maxi(0, spins.size() - 9), spins.size() - 1)
		hist.reverse()
		for hn in hist:
			var hh := int(hn)
			head.add_child(Retro.plate(str(hh), (Color("2f9a5a") if hh == 0 else (Color("c8382e") if hh in Casino.RED else Color("25211d"))).darkened(0.1), Color(1, 1, 1, 0.8), 16, 4))
	var hint := Retro.label("Press a bet to spin. Each press stakes $%s." % Retro.fmt(bet), 16, Retro.DIM)
	hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	stage.add_child(hint)
	var spin := func(kind: String):
		return func():
			Audio.roulette()
			msg = Casino.roulette(Game, bet, kind, pick, rng, back, cheat)
	stage.add_child(CasinoKit.cap("Even money  ·  pays 1:1"))
	var r1 := _center(stage)
	r1.add_child(CasinoKit.spot("RED", "Pays 1:1", Color("c8382e"), _wrap(spin.call("red"))))
	r1.add_child(CasinoKit.spot("BLACK", "Pays 1:1", Color("25211d"), _wrap(spin.call("black"))))
	for k in [["odd", "ODD"], ["even", "EVEN"], ["low", "1-18"], ["high", "19-36"]]:
		r1.add_child(CasinoKit.spot(k[1], "Pays 1:1", Color("1f5a3a"), _wrap(spin.call(k[0])), 110))
	stage.add_child(CasinoKit.cap("Dozens  ·  pays 2:1     ·     Single number  ·  pays 35:1"))
	var r2 := _center(stage)
	for k in [["dozen1", "1-12"], ["dozen2", "13-24"], ["dozen3", "25-36"]]:
		r2.add_child(CasinoKit.spot(k[1], "Pays 2:1", Color("1f5a3a"), _wrap(spin.call(k[0])), 110))
	r2.add_child(CasinoKit.spot("-", "Lower the number", Color("3a3530"), func(): pick = (pick + 36) % 37; _build(), 54))
	r2.add_child(CasinoKit.spot("No. %d" % pick, "Pays 35:1. Use - and + to choose (0-36).", Color("b8801c"), _wrap(spin.call("number")), 130))
	r2.add_child(CasinoKit.spot("+", "Raise the number", Color("3a3530"), func(): pick = (pick + 1) % 37; _build(), 54))
	_chips([5, 25, 100, 200] if not back else [250, 500, 1000, 2000])
	_cheat_toggle()


## Wraps a stage button action so it refreshes the screen and adds the staff line like _btn does.
func _wrap(f: Callable) -> Callable:
	return func():
		var before: int = int(Casino.state(Game).won)
		var cash0: int = Game.money
		f.call()
		var won: int = Game.money - cash0
		if won > 0: # chips clatter into the tray; a big win rings the jackpot bells
			Audio.jackpot_bells() if won >= 5000 else Audio.coin_payout()
		if msg != "" and not CasinoOwn.owned(Game):
			var extra := CasinoExtra.staff_line(int(Casino.state(Game).won) - before, rng)
			if extra != "":
				msg += "\n" + extra
		if visible:
			_build()


# ---------- high stakes ----------

func _high_stakes() -> void:
	if not Casino.back_room_open(Game):
		stage.add_child(CasinoKit.big("FRIENDS OF LOU ONLY", 34, Retro.EDGE))
		var l := Retro.label("A big man stands at the curtain. To get in you need Lou's trust %d (you: %d) or street respect %d (you: %d). Losing money on the floor earns Lou's trust." % [Casino.BACK_ROOM_REL, int(Casino.state(Game).rel), Casino.BACK_ROOM_RESPECT, Game.respect], 17, Retro.DIM)
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		stage.add_child(l)
		return
	var sw := _center(stage)
	for g in [["blackjack", "Blackjack"], ["roulette", "Roulette"]]:
		var gid: String = g[0]
		_btn(sw, ("> " if hi_game == gid else "") + str(g[1]).to_upper(), func(): hi_game = gid, 0)
	if hi_game == "roulette":
		_roulette(true)
	else:
		_blackjack(true)


# ---------- dice ----------

func _craps() -> void:
	var sc := 0.8 if _small() else 1.0
	var line := CasinoExtra.craps_line(Game)
	var dr := _center(stage)
	dr.add_theme_constant_override("separation", 16)
	var d1: int = clampi(int(last_dice[0]), 1, 6) if int(last_dice[0]) > 0 else 5
	var d2: int = clampi(int(last_dice[1]), 1, 6) if int(last_dice[1]) > 0 else 2
	dr.add_child(CasinoKit.die(d1, 84 * sc))
	dr.add_child(CasinoKit.die(d2, 84 * sc))
	var cap_text := "Come-out roll. Choose a bet." if line == "" else line
	var cl := Retro.label(cap_text, 18, Retro.EDGE, true)
	cl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	stage.add_child(cl)
	var roll := func(kind: String): return func(): Audio.dice_roll(); msg = CasinoExtra.craps(Game, kind, bet, rng); _read_dice()
	if line != "":
		var r := _center(stage)
		r.add_child(CasinoKit.spot("ROLL THE DICE", "Roll for the point", Color("b8801c"), _wrap(roll.call("pass")), 260))
	else:
		stage.add_child(CasinoKit.cap("Line bets ride until they resolve"))
		var r1 := _center(stage)
		r1.add_child(CasinoKit.spot("PASS LINE", "Wins on 7 or 11, loses on 2, 3, 12", Color("2f9a5a"), _wrap(roll.call("pass")), 200))
		r1.add_child(CasinoKit.spot("DON'T PASS", "The reverse of the pass line", Color("c8382e"), _wrap(roll.call("dont")), 200))
		stage.add_child(CasinoKit.cap("One-roll bets"))
		var r2 := _center(stage)
		r2.add_child(CasinoKit.spot("FIELD", "Wins on 3,4,9,10,11 (2 and 12 pay double)", Color("1f5a3a"), _wrap(roll.call("field")), 130))
		r2.add_child(CasinoKit.spot("ANY SEVEN 4:1", "Pays 4:1", Color("1f5a3a"), _wrap(roll.call("seven")), 190))
		r2.add_child(CasinoKit.spot("HARD 8 9:1", "Needs two fours. Pays 9:1.", Color("1f5a3a"), _wrap(roll.call("hard8")), 160))
		var r3 := _center(stage)
		r3.add_child(CasinoKit.spot("CEE-LO", "Three dice against the banker. 4-5-6 wins, 1-2-3 loses. Even money.", Color("3d5a7a"), _wrap(func(): msg = CasinoExtra.cee_lo(Game, bet, rng)), 160))
	_chips([5, 25, 100, 200])


func _read_dice() -> void:
	var m := RegEx.new()
	m.compile("Dice: (\\d) \\+ (\\d) =")
	var r := m.search(msg)
	if r != null:
		last_dice = [int(r.get_string(1)), int(r.get_string(2))]


# ---------- office ----------

func _office() -> void:
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 10)
	col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	stage.alignment = BoxContainer.ALIGNMENT_BEGIN
	stage.add_child(col)
	if CasinoOwn.owned(Game):
		CasinoOwnPanel.build(self, col)
		return
	var v: Dictionary = CasinoExtra._st(Game)
	col.add_child(Retro.section("Your player card"))
	col.add_child(Retro.chips([["VIP", CasinoExtra.tier_name(Game), Color("b8801c")], ["COMP POINTS", str(CasinoExtra.points(Game)), Color("3d7a4a")],
		["TABLE LIMIT", "$" + Retro.fmt(int(CasinoExtra.floor_limit(Game))), Color("3d5a7a")]]))
	for c in CasinoExtra.COMPS:
		var id: String = c[0]
		_btn(col, c[1], func(): msg = CasinoExtra.redeem(Game, id), 0)
	col.add_child(Retro.section("Money"))
	_btn(col, "Launder $10,000 through Lou's books (15% fee)", func(): msg = Casino.launder_books(Game, 10000), 0, "Safe. Weekly limit. Cools business heat.")
	_btn(col, "Wash $5,000 through the chips yourself (5% lost)", func(): msg = Casino.launder_chips(Game, 5000, rng), 0, "Cheap, but the floor boss gets suspicious.")
	col.add_child(Retro.section("Lou's side of the table"))
	if not v.stake:
		_btn(col, "Buy 10%% of the Horseshoe ($%s, Gold VIP)" % Retro.fmt(CasinoExtra.STAKE_COST), func(): msg = CasinoExtra.buy_stake(Game), 0, "Pays a cut every Sunday.")
	else:
		_btn(col, "Skim the count room ($%s, 1 in 4 you're caught)" % Retro.fmt(CasinoExtra.SKIM_AMOUNT), func(): msg = CasinoExtra.skim(Game, rng), 0, "Three clean skims open a casino heist.")
	CasinoOwnPanel.offer(self, col)
