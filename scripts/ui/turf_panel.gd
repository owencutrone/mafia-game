class_name TurfPanel
extends RefCounted
## "Turf & rivals" and "Weekly report" tabs of the business panel. Rules in scripts/world/turf.gd.

static func _man(p) -> String:
	return p._man()

static func build(p, col: VBoxContainer, b: Dictionary, tab: String, rng: RandomNumberGenerator) -> void:
	if tab == "report":
		for line in Turf.report(b, Game):
			col.add_child(Retro.label(line, 15, Retro.EDGE if line.begins_with("WEEK") else Retro.DIM))
		return
	col.add_child(Retro.label("Districts. Push in with your crew, buy a quiet corner, or leave it alone.", 15, Retro.DIM))
	for d in City.DISTRICTS:
		var t: Dictionary = Turf.state(b).districts[d]
		var who: String = "you" if t.owner == "you" else (Game.FACTIONS[t.owner].name if Game.FACTIONS.has(t.owner) else "nobody")
		var row := HBoxContainer.new()
		col.add_child(row)
		row.add_child(Retro.label("%s: %s (hold %d)" % [City.DISTRICTS[d].name, who, int(t.hold)], 14))
		if t.owner == "you":
			continue
		var dd: String = d
		p._btn(row, "Push in", func(): p.msg = Turf.push(b, Game, dd, [_man(p)], rng), 130, "Send your free man. Danger grows with their hold.")
		if t.owner == "":
			p._btn(row, "Buy in $%d" % (30 * Turf.BUY_IN_PER_HOLD), func(): p.msg = Turf.buy_in(b, Game, dd), 150, "No blood, just money.")
	col.add_child(Retro.label("Rival gangs. Hit them for money, or make a deal.", 15, Retro.DIM))
	for gang in Game.FACTIONS:
		if gang == Game.gang:
			continue
		var gg: String = gang
		var row := HBoxContainer.new()
		col.add_child(row)
		var dl: Dictionary = Turf.state(b).deals.get(gang, {})
		row.add_child(Retro.label("%s: %s%s" % [Game.FACTIONS[gang].name, Game.stance(Turf.feeling(b, gang)),
			" [%s]" % dl.kind if not dl.is_empty() else ""], 14))
		for target in Turf.HIT_DANGER:
			var tt: String = target
			p._btn(row, "Hit %s $%d" % [Turf.HIT_NAMES[tt].trim_prefix("a ").trim_prefix("the "), int(Turf.HIT_PAY[tt])],
				func(): p.msg = Turf.hit(b, Game, gg, tt, _man(p), rng), 190, "Danger %d. They will want blood." % int(Turf.HIT_DANGER[tt]))
		for kind in Turf.DEALS:
			var kk: String = kind
			p._btn(row, Turf.DEALS[kk].name, func(): p.msg = Turf.deal(b, Game, gg, kk), 140, Turf.DEALS[kk].tip)
