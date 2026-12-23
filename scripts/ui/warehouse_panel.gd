class_name WarehousePanel
extends RefCounted
## "Warehouses" tab of the business panel: the growth ladder (trailer to city empire), a yard picture that
## grows with every rung, and per-depot staff, shifts and payroll. Rules in scripts/world/warehouses.gd.

## The yard: one building per rung of the ladder, one dot per worker, trucks for pallets moved.
class YardView extends Control:
	var b: Dictionary = {}

	func _init(biz: Dictionary) -> void:
		b = biz
		custom_minimum_size = Vector2(720, 190)

	func _draw() -> void:
		var w: float = size.x
		draw_rect(Rect2(0, 0, w, 190), Color("2a2f3a"))
		draw_rect(Rect2(0, 150, w, 40), Color("3b3b3b")) # asphalt
		for x in range(0, int(w), 40):
			draw_rect(Rect2(x, 168, 20, 3), Color("c9b458"))
		var stage: int = Warehouses.stage(b)
		var n: int = Warehouses.count(b)
		var st: int = int(b.get("storage", 0))
		# the first rung: trailer, lockup or plain warehouse on the left
		var content: float = 80.0 + 18.0 * float(st)
		for i in n:
			content += 72.0 + float(i) * 6.0
		var sc: float = clampf((w - 24.0) / content, 1.0, 1.7)
		draw_set_transform(Vector2(0, 150.0 * (1.0 - sc)), 0.0, Vector2(sc, sc))
		var base_w: float = 54.0 + 18.0 * float(st)
		var base_h: float = 30.0 + 16.0 * float(st)
		draw_rect(Rect2(8, 150 - base_h, base_w, base_h), Color("7a6a55") if st == 0 else (Color("8a8f98") if st == 1 else Color("b05a3c")))
		draw_rect(Rect2(14, 150 - 8, 10, 8), Color("1c1c1c"))
		if st == 0:
			draw_circle(Vector2(18, 152), 5, Color("111111"))
			draw_circle(Vector2(base_w - 6, 152), 5, Color("111111"))
		var x: float = 8.0 + base_w + 14.0
		for i in n:
			var d: Dictionary = Warehouses.depots(b)[i]
			var bw: float = 62.0 + float(i) * 6.0
			var bh: float = 56.0 + float(i) * 11.0
			var lit: bool = d["shift"] != "idle"
			draw_rect(Rect2(x, 150 - bh, bw, bh), Color("5d6b7a").lerp(Color("c06a3a"), float(i) / 6.0))
			draw_rect(Rect2(x, 150 - bh, bw, 5), Color("2a2a2a"))
			for r in int(bh / 20.0):
				for c in 3:
					draw_rect(Rect2(x + 8 + c * (bw - 16) / 3.0, 150 - bh + 12 + r * 18, 9, 8), Color("ffd966") if lit and (r + c) % 2 == 0 else Color("1f2530"))
			if bool(d["manager"]):
				draw_rect(Rect2(x + bw - 6, 150 - bh - 16, 2, 16), Color("dddddd"))
				draw_rect(Rect2(x + bw - 4, 150 - bh - 16, 10, 6), Color("d63b3b"))
			# workers: one dot per 5 hands, in front of the depot
			var dots: int = int(ceil(float(int(d["hands"])) / 5.0))
			var mood: float = float(Warehouses.st(b)["morale"])
			var col: Color = Color("5ec26a") if mood >= 50.0 else (Color("e0a030") if mood >= 25.0 else Color("d63b3b"))
			for k in dots:
				draw_circle(Vector2(x + 6 + (k % 12) * 5.0, 158 + (k / 12) * 6.0), 2.0, col)
			x += bw + 10.0
		draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
		# trucks on the road: one per ~6 pallets moved last night, at most 8
		var trucks: int = mini(8, int(Warehouses.st(b)["last"].get("pallets", 0)) / 6)
		for k in trucks:
			var tx: float = fposmod(float(Game.day) * 37.0 + float(k) * w / 8.0, w - 40.0)
			draw_rect(Rect2(tx, 153, 26, 11), Color("d8d2c0"))
			draw_rect(Rect2(tx + 26, 156, 9, 8), Color("c0392b"))
			draw_circle(Vector2(tx + 6, 165), 2.5, Color("111111"))
			draw_circle(Vector2(tx + 28, 165), 2.5, Color("111111"))
		draw_string(ThemeDB.fallback_font, Vector2(8, 16), "%s  ·  %d depots  ·  %d staff" % [Warehouses.stage_name(b), n, Warehouses.staff(b)], HORIZONTAL_ALIGNMENT_LEFT, -1, 15, Color("f0e6c8"))
		if stage >= 6:
			draw_string(ThemeDB.fallback_font, Vector2(w - 190, 16), "Nothing moves without you.", HORIZONTAL_ALIGNMENT_LEFT, -1, 13, Color("e0a030"))


static func _line(col: Control, t: String, size := 15, color := Retro.DIM) -> void:
	var l: Label = Retro.label(t, size, color)
	l.autowrap_mode = TextServer.AUTOWRAP_WORD
	l.custom_minimum_size = Vector2(720, 0)
	col.add_child(l)


static func build(p, col: VBoxContainer, b: Dictionary) -> void:
	var w: Dictionary = Warehouses.st(b)
	col.add_child(Retro.label("%s" % Warehouses.stage_name(b), 24, Retro.HOT, true))
	_line(col, str(Warehouses.STAGES[Warehouses.stage(b)][1]))
	var nx: String = Warehouses.next_need(b)
	if nx != "":
		_line(col, nx)
	col.add_child(YardView.new(b))
	if not Warehouses.available(b):
		_line(col, "Move into a real warehouse (Hideout & bills) to start building a network of depots.", 16, Retro.TEXT)
		return
	var last: Dictionary = w["last"]
	var tiles := HFlowContainer.new()
	tiles.add_theme_constant_override("h_separation", 10)
	tiles.add_child(Retro.tile("STAFF", str(Warehouses.staff(b)), Color("3d5a7a")))
	tiles.add_child(Retro.tile("MORALE", "%d  %s" % [roundi(float(w["morale"])), Warehouses.mood_word(b)], Color("3d7a4a") if float(w["morale"]) >= 50.0 else Retro.HOT))
	tiles.add_child(Retro.tile("PAYROLL + RENT / WK", "$" + Retro.fmt(Warehouses.weekly_total(b)), Color("b8801c")))
	tiles.add_child(Retro.tile("LAST NIGHT", "%d pallets  $%s" % [int(last.get("pallets", 0)), Retro.fmt(int(last.get("revenue", 0)) - int(last.get("cost", 0)))], Color("3d7a4a")))
	col.add_child(tiles)
	var rd: Dictionary = Warehouses.pending(b)
	if not rd.is_empty():
		var who: String = "The police" if rd["by"] == "cops" else str(Game.FACTIONS[rd["by"]]["name"])
		col.add_child(Retro.banner("RAID at the %s: %s want $%s. Answer before tonight or it is paid for you. Fight odds: %d%%." % [str(Warehouses.DEPOTS[int(rd["i"])]["name"]).to_lower(), who, Retro.fmt(Warehouses.demand(int(rd["i"]))), roundi(Warehouses.fight_chance(b, int(rd["i"])) * 100.0)], Retro.HOT))
		var rr := HFlowContainer.new()
		col.add_child(rr)
		for o: Array in Warehouses.raid_options(b):
			var k: String = o[0]
			p._btn(rr, str(o[1]), func(): p.msg = Warehouses.answer(b, Game, k, p.rng), 330)
	var ob: Dictionary = RivalDealers.bid(b)
	if not ob.is_empty():
		var og: String = str(ob["gang"])
		col.add_child(Retro.banner("%s of %s offers $%s for your %s (counter at $%s)." % [RivalWar._leader(Game, og), str(Game.FACTIONS[og]["name"]), Retro.fmt(RivalDealers.bid_offer(b, int(ob["i"]))), str(Warehouses.DEPOTS[int(ob["i"])]["name"]).to_lower(), Retro.fmt(RivalDealers.bid_offer(b, int(ob["i"]), true))], Retro.HOT))
		var br := HFlowContainer.new()
		col.add_child(br)
		for o: Array in [["accept", "Sell it", "You get the offer and lose the depot and its staff."], ["counter", "Counter at full price", "Proud bosses say no, greedy ones may say yes."], ["refuse", "Turn them down", "Their dealers get bolder."]]:
			var ok2: String = o[0]
			p._btn(br, str(o[1]), func(): p.msg = RivalDealers.answer_bid(b, Game, ok2, p.rng), 230, str(o[2]))
	var any_rival: bool = false
	for d0: String in Business.MARKETS:
		if RivalDealers.share(b, d0) > 0:
			any_rival = true
	if any_rival:
		col.add_child(Retro.section("Rival dealers"))
		for d: String in Business.MARKETS:
			if RivalDealers.share(b, d) <= 0:
				continue
			var dk: String = d
			var rg: String = str(RivalDealers.cell(b, dk)["gang"])
			var card2 := Retro.card()
			col.add_child(card2)
			var bx: Control = card2.get_child(0)
			_line(bx, "%s: %s's dealers (%s) hold %d%%. Your price is %d%% of normal%s." % [Business.mname(dk), RivalWar._leader(Game, rg), str(Game.FACTIONS[rg]["name"]), RivalDealers.share(b, dk), roundi(RivalDealers.mult(b, dk) * 100.0), ", price war on" if RivalDealers.at_war(b, dk) else ""], 14, Retro.TEXT)
			var rr2 := HFlowContainer.new()
			bx.add_child(rr2)
			p._btn(rr2, "Price war ($%s)" % Retro.fmt(RivalDealers.war_cost(b)), func(): p.msg = RivalDealers.answer(b, Game, dk, "war", p.rng), 200, "Undercut them two weeks: your price -10%, their share melts.")
			p._btn(rr2, "Buy out ($%s)" % Retro.fmt(RivalDealers.buyout_cost(b, dk)), func(): p.msg = RivalDealers.answer(b, Game, dk, "buyout", p.rng), 220, "They leave for a month and respect the money.")
			p._btn(rr2, "Send muscle", func(): p.msg = RivalDealers.answer(b, Game, dk, "muscle", p.rng), 150, "Crew leans on them. Heat +4, bad blood, risky.")
	var row := HFlowContainer.new()
	col.add_child(row)
	if Warehouses.count(b) > 0:
		col.add_child(Retro.section("All depots"))
		var ar := HFlowContainer.new()
		col.add_child(ar)
		for sk in Warehouses.SHIFTS:
			var s2: String = sk
			p._btn(ar, "All: " + str(Warehouses.SHIFTS[s2]["name"]), func(): for j in Warehouses.count(b): Warehouses.set_shift(b, j, s2), 190, str(Warehouses.SHIFTS[s2]["tip"]))
		p._btn(ar, "Staff up every depot", func(): p.msg = "\n".join(range(Warehouses.count(b)).map(func(j: int) -> String: return Warehouses.staff_up(b, Game, j))), 260, "Manager, foremen and hands everywhere, until full or broke.")
		p._btn(ar, "Lay off 10 hands everywhere", func(): for j in Warehouses.count(b): Warehouses.fire(b, j, "hand", 10), 280)
		for j in Warehouses.count(b):
			var dd: Dictionary = Warehouses.depots(b)[j]
			_line(col, "%s: %d staff, %s, guards: %s, %.1f pallets/day" % [Warehouses.DEPOTS[j]["name"], Warehouses.slots_used(dd), str(Warehouses.SHIFTS[dd["shift"]]["name"]).to_lower(), str(Warehouses.GUARD_LEVELS[Warehouses.guards(dd)][0]).to_lower(), Warehouses.depot_pallets(b, dd)], 14)
	p._btn(row, "Buyer restocks by himself: %s" % ("ON" if bool(w["auto"]) else "off"), func(): w["auto"] = not bool(w["auto"]); p.msg = "Your buyer %s." % ("restocks when a pallet pays" if bool(w["auto"]) else "only sells what is on the shelf"), 360, "He only buys when a pallet sells for 12% over cost.")
	var n: int = Warehouses.count(b)
	if n < Warehouses.DEPOTS.size():
		var nd: Dictionary = Warehouses.DEPOTS[n]
		p._btn(col, "Buy the %s: $%s (%d boxes, %d staff, rent $%s/wk)" % [str(nd["name"]).to_lower(), Retro.fmt(int(nd["price"])), int(nd["cap"]), int(nd["staff"]), Retro.fmt(int(nd["rent"]))], func(): p.msg = Warehouses.buy_depot(b, Game), 720)
	for i in n:
		var di: int = i
		var d: Dictionary = Warehouses.depots(b)[i]
		var info: Dictionary = Warehouses.DEPOTS[i]
		col.add_child(Retro.section("%s (%s)" % [info["name"], Business.mname(info["district"])]))
		var card := Retro.card()
		col.add_child(card)
		var box: Control = card.get_child(0)
		_line(box, "%d of %d staff: %d hands, %d foremen%s. Supervision %d%%. Moving about %.1f pallets a day." % [Warehouses.slots_used(d), int(info["staff"]), int(d["hands"]), int(d["foremen"]), ", manager" if bool(d["manager"]) else ", no manager", roundi(Warehouses.supervision(d) * 100.0), Warehouses.depot_pallets(b, d)], 15, Retro.TEXT)
		var hr := HFlowContainer.new()
		box.add_child(hr)
		p._btn(hr, "Hire 10 hands", func(): p.msg = Warehouses.hire(b, Game, di, "hand", 10), 160, "$%d each up front, $%d a week." % [Warehouses.HIRE_FEE, Warehouses.WAGE_HAND])
		p._btn(hr, "Foreman", func(): p.msg = Warehouses.hire(b, Game, di, "foreman", 1), 110, "Watches %d hands. $%d a week." % [Warehouses.SPAN, Warehouses.WAGE_FOREMAN])
		if not bool(d["manager"]):
			p._btn(hr, "Manager", func(): p.msg = Warehouses.hire(b, Game, di, "manager", 1), 110, "+10%% output, keeps morale up, cuts heat. $%d a week." % Warehouses.WAGE_MANAGER)
		p._btn(hr, "Staff up", func(): p.msg = Warehouses.staff_up(b, Game, di), 120, "Manager, foremen and hands until full or broke.")
		p._btn(hr, "Lay off 10", func(): p.msg = Warehouses.fire(b, di, "hand", 10), 120, "Morale drops when people are let go.")
		var gl: int = Warehouses.guards(d)
		var nl: int = (gl + 1) % Warehouses.GUARD_LEVELS.size()
		p._btn(hr, "Guards: %s" % str(Warehouses.GUARD_LEVELS[gl][0]), func(): p.msg = Warehouses.set_guards(b, Game, di, nl), 200, "Click to change. Next: %s ($%s a week). Fewer raids, better fight odds." % [Warehouses.GUARD_LEVELS[nl][0], Retro.fmt(int(Warehouses.GUARD_LEVELS[nl][1]))])
		var sr := HFlowContainer.new()
		box.add_child(sr)
		for sk in Warehouses.SHIFTS:
			var s: String = sk
			p._btn(sr, ("> " if d["shift"] == s else "") + str(Warehouses.SHIFTS[s]["name"]), func(): Warehouses.set_shift(b, di, s), 170, str(Warehouses.SHIFTS[s]["tip"]))
	col.add_child(Retro.section("Routes"))
	_line(col, ", ".join(Warehouses.markets(b).map(func(m: Array) -> String: return str(m[1]))) + ". Dump too much in one place and the price falls (3% a pallet). Spread it out.")
