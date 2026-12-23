class_name SlotsView
extends RefCounted
## The Lucky Horseshoe slot machine inside the casino panel. Rules: scripts/world/slot_machine.gd, money: Casino.slot_spin.

static var spinning := false
static var stopped := 5        # reels that have stopped; the rest show a blur while spinning
static var _flash := {}


static func _cell(sym: int, lit: bool) -> Control:
	return SlotSymbols.cell(sym, lit)


## Visual paytable: each paying symbol with its pay for 3, 4 and 5 on a line (times the line bet), then the specials.
static func _paytable(col: VBoxContainer) -> void:
	var row := HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_theme_constant_override("separation", 10)
	col.add_child(row)
	for i in range(5, -1, -1):
		var v := VBoxContainer.new()
		v.add_theme_constant_override("separation", 2)
		row.add_child(v)
		v.add_child(SlotSymbols.cell(i, false, Vector2(84, 48)))
		var pay: Array = SlotMachine.PAYS[i]
		var l := Retro.label("%d·%d·%d" % [int(pay[0]), int(pay[1]), int(pay[2])], 12, Retro.TEXT)
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		v.add_child(l)
	col.add_child(Retro.label("Pays for 3 / 4 / 5 in a row, times your bet per line. Cherries pay 1x for just two. Wild (purple star) stands in for any symbol. 3+ horseshoes = free spins at double pay.", 13, Retro.DIM))


static var show_pay := false


static func build(p, col: VBoxContainer, rng: RandomNumberGenerator) -> void:
	var sl := Casino.slot_state(Game)
	var free: int = int(sl.free)
	var cheat: bool = p.cheat
	var small: bool = p._small()
	var head: HBoxContainer = p._center(col)
	head.add_child(CasinoKit.cap("Lucky Horseshoe  ·  5 reels  ·  10 lines", Retro.EDGE, 15))
	if free > 0:
		head.add_child(Retro.chip("FREE SPINS %d  x2" % free, Retro.HOT))
	if show_pay:
		_paytable(col)
	var grid: Array = sl.grid
	var res: Dictionary = {} if grid.is_empty() else SlotMachine.score(grid, int(sl.line_bet), 1)
	var lit := {}
	if not spinning and not res.is_empty():
		for c in res.cells:
			lit[Vector2i(c[0], c[1])] = true
	var reels: HBoxContainer = p._center(col)
	reels.add_theme_constant_override("separation", 6)
	for reel in 5:
		var rc := VBoxContainer.new()
		rc.add_theme_constant_override("separation", 5)
		reels.add_child(rc)
		for row in 3:
			var sym: int
			if grid.is_empty() and not spinning:
				sym = [0, 2, 4, 5, 3][reel] if row == 1 else (6 if reel == 2 else row)
			elif spinning and reel >= stopped:
				sym = randi() % 6
			else:
				sym = int(grid[reel][row]) if not grid.is_empty() else 0
			rc.add_child(SlotSymbols.cell(sym, lit.has(Vector2i(reel, row)), Vector2(104, 58) if small else Vector2(130, 78)))
	if res.has("wins") and not spinning and res.wins.size() > 0:
		var lines := PackedStringArray()
		for w in res.wins:
			lines.append("Line %d: %d x %s" % [int(w.line) + 1, int(w.count), SlotMachine.SYMS[int(w.sym)]])
		var wl := Retro.label(", ".join(lines), 14, Retro.GREEN)
		wl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		col.add_child(wl)
	# bet bar: coin per line on the left, spin on the right
	var line_bet: int = int(sl.line_bet)
	for c in Casino.SLOT_COINS:
		var cc: int = c
		p.bar_left.add_child(CasinoKit.chip(cc, line_bet == cc, func():
			_set_bet(sl, cc, free)
			p._build()))
	p.bar_left.add_child(CasinoKit.cap("  PER LINE · TOTAL", Retro.DIM, 12))
	var tot := Retro.money(line_bet * 10, 24)
	tot.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	p.bar_left.add_child(tot)
	var held: int = int(sl.gamble)
	if held > 0 and not spinning:
		p._btn(p.bar_right, "Collect $%s" % Retro.fmt(int(held)), func(): p.msg = Casino.slot_collect(Game), 190)
		if held <= 50 * Casino.SLOT_COINS[-1]:
			p._btn(p.bar_right, "Gamble: Red", func(): p.msg = Casino.slot_gamble(Game, true, rng), 150, "Double or nothing on a coin flip.")
			p._btn(p.bar_right, "Black", func(): p.msg = Casino.slot_gamble(Game, false, rng), 100)
	else:
		p._btn(p.bar_right, "Paytable", func(): show_pay = not show_pay, 130)
		p._btn(p.bar_right, "x10", func(): _spin_many(p, line_bet, rng, cheat), 90, "Ten spins in a row. Stops on a big win.")
		p._btn(p.bar_right, "SPIN" if free <= 0 else "FREE SPIN", func(): _spin(p, line_bet, rng, cheat), 190, "Costs $%d. Space also spins." % (line_bet * 10)).custom_minimum_size.y = 54


static func _set_bet(sl: Dictionary, coin: int, free: int) -> void:
	if free <= 0 and not spinning:
		sl.line_bet = coin


static func _spin_many(p, line_bet: int, rng: RandomNumberGenerator, cheat: bool) -> void:
	for i in 10:
		var ok: bool = await _spin(p, int(Casino.slot_state(Game).line_bet), rng, cheat)
		if not ok or int(Casino.slot_state(Game).gamble) >= line_bet * 100 or not is_instance_valid(p) or not p.visible:
			break


## One spin with a reel-by-reel stop. Returns false if the bet was refused.
static func _spin(p, line_bet: int, rng: RandomNumberGenerator, cheat: bool) -> bool:
	if spinning:
		return false
	var out := Casino.slot_spin(Game, line_bet, rng, cheat)
	if out.result.is_empty():
		p.msg = out.msg
		p._build()
		return false
	spinning = true
	stopped = 0
	p.msg = "..."
	Audio.ui_open()
	for i in 5:
		p._build()
		await p.get_tree().create_timer(0.16).timeout
		if not is_instance_valid(p):
			spinning = false
			return false
		stopped += 1
	spinning = false
	p.msg = out.msg
	p._build()
	return true
