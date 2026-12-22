class_name HeatPanel
extends RefCounted
## "Heat & hideout" tab of the business panel. Rules in scripts/world/heat_case.gd.

static func build(p, col: VBoxContainer, b: Dictionary, rng: RandomNumberGenerator) -> void:
	var c := HeatCase.case(b)
	var st := HeatCase.stage(b)
	col.add_child(Retro.label("%s's case on you: %s (%d/100)%s" % [HeatCase.detective(), HeatCase.stage_name(b), roundi(float(c.points)),
		"   ·   lying low" if HeatCase.laying_low(b, Game) else ""], 16, Retro.HOT if st >= 3 else Retro.EDGE))
	col.add_child(Retro.label("The case grows with heat and every production line, and with chip washing at the casino.", 14, Retro.DIM))
	if st >= 1:
		var row := HFlowContainer.new()
		col.add_child(row)
		p._btn(row, "Pay her off $%s" % Retro.fmt(int(HeatCase.PAYOFF[mini(st, 3)])), func(): p.msg = HeatCase.pay_off(b, Game, rng), 220, "From the wiretap on, she might log it as evidence.")
		p._btn(row, "Move the stock", func(): p.msg = HeatCase.move_stock(b, Game, p._man(), rng), 190, "Into the stashes overnight. Your man can get stopped.")
		p._btn(row, "Lay low 3 days", func(): p.msg = HeatCase.lay_low(b, Game), 190, "The case cools instead of growing.")
		var fr := HFlowContainer.new()
		col.add_child(fr)
		fr.add_child(Retro.row_label("Frame a rival:", 15, 130))
		for g in ["hernandez", "kim", "pastel", "dixon"]:
			if Game.FACTIONS.has(g) and g != Game.gang:
				var gg: String = g
				p._btn(fr, Game.FACTIONS[g].name.trim_prefix("The "), func(): p.msg = HeatCase.frame(b, Game, gg, p._man(), rng), 190, "Plant 3 boxes and tip her off. Fails = a witness.")
	col.add_child(Retro.label("Hideout upgrades (bigger rooms: Hideout & bills tab):", 16, Retro.EDGE))
	for id in HeatCase.UPGRADES:
		var u: Dictionary = HeatCase.UPGRADES[id]
		var ii: String = id
		if HeatCase.has(b, id):
			col.add_child(Retro.label("  Have: %s. %s" % [u.name, u.tip], 14, Retro.DIM))
		else:
			p._btn(col, "%s: $%s. %s" % [u.name, Retro.fmt(int(u.cost)), u.tip], func(): p.msg = HeatCase.buy(b, Game, ii), 740)
