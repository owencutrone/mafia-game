class_name TurfPanel
extends RefCounted
## "Turf & rivals" and "Weekly report" tabs of the business panel. Rules in scripts/world/turf.gd.

## A card holding one HFlowContainer row (a district, a rival gang); returns the row.
static func _card_row(col: VBoxContainer, color := Retro.EDGE, title := "", sub := "") -> HFlowContainer:
	var c := Retro.card(color)
	col.add_child(c)
	var v: VBoxContainer = c.get_child(0)
	if title != "":
		v.add_child(Retro.row_label(title.to_upper(), 24, 0, Retro.TEXT, true))
	if sub != "":
		var sl := Retro.label(sub, 14, Retro.DIM)
		sl.custom_minimum_size = Vector2(500, 0)
		v.add_child(sl)
	var r := HFlowContainer.new()
	v.add_child(r)
	return r


static func _man(p) -> String:
	return p._man()

## Take an ending: the farewell scene plays (skippable), then the report shows THE END screen.
static func _end_it(p, b: Dictionary, pp: String) -> void:
	p.msg = Endgame.take(b, Game, pp)
	if b.get("ending", "") == pp:
		await Rides.play_moment(Game, Game.get_tree().current_scene, "ending", pp)

static func build(p, col: VBoxContainer, b: Dictionary, tab: String, rng: RandomNumberGenerator) -> void:
	if tab == "report":
		if b.has("ending") and not b.get("ending_seen", false):
			var e: Dictionary = Endgame.PATHS[b.ending]
			var bd := EndingBackdrop.new()
			bd.kind = b.ending
			bd.custom_minimum_size = Vector2(720, 260)
			col.add_child(bd)
			col.add_child(Retro.label("THE END: " + e.title, 34, Retro.EDGE, true))
			var txt := Retro.label(e.text, 18)
			txt.autowrap_mode = TextServer.AUTOWRAP_WORD
			txt.custom_minimum_size = Vector2(720, 0)
			col.add_child(txt)
			var er := HFlowContainer.new()
			col.add_child(er)
			if b.ending != "taken_down":
				p._btn(er, "Keep playing", func(): b.ending_seen = true, 220)
			p._btn(er, "Back to the title screen", func(): Game.get_tree().change_scene_to_file("res://scenes/title.tscn"), 300)
			return
		for line in Endgame.progress(b, Game):
			col.add_child(Retro.label(line, 15, Retro.EDGE))
		var ns := Endgame.next_step(b, Game)
		if ns != "":
			col.add_child(Retro.label(ns, 15, Retro.EDGE))
		for path in Endgame.available(b, Game):
			var pp: String = path
			p._btn(col, "End it: %s" % Endgame.PATHS[pp].title, func(): _end_it(p, b, pp), 400, Perro.t(Endgame.PATHS[pp].need))
		for line in Turf.report(b, Game):
			col.add_child(Retro.label(line, 15, Retro.EDGE if line.begins_with("WEEK") else Retro.DIM))
		return
	_war(p, col, b, rng)
	col.add_child(Retro.section("Districts"))
	col.add_child(Retro.label("Push in with your crew, buy a quiet corner, or leave it alone.", 15, Retro.DIM))
	for d in City.DISTRICTS:
		var t: Dictionary = Turf.state(b).districts[d]
		var who: String = "you" if t.owner == "you" else (Game.FACTIONS[t.owner].name if Game.FACTIONS.has(t.owner) else "nobody")
		var row := _card_row(col)
		row.add_child(BizPic.tile("turf", 40, t.owner == "you"))
		row.add_child(Retro.row_label(City.DISTRICTS[d].name.to_upper(), 22, 130, Retro.TEXT, true))
		row.add_child(Retro.chip("%s  ·  hold %d" % [who, int(t.hold)], Retro.GREEN.darkened(0.45) if t.owner == "you" else Retro.CREAM.darkened(0.6), 15))
		if t.owner == "you":
			continue
		var dd: String = d
		p._btn(row, "Push in", func(): p.msg = Turf.push(b, Game, dd, [_man(p)], rng), 130, "Send your free man. Danger grows with their hold.")
		if t.owner == "":
			p._btn(row, "Buy in $%d" % (30 * Turf.BUY_IN_PER_HOLD), func(): p.msg = Turf.buy_in(b, Game, dd), 150, "No blood, just money.")
	col.add_child(Retro.section("Rival gangs"))
	col.add_child(Retro.label("Hit them for money, or make a deal.", 15, Retro.DIM))
	for gang in Game.FACTIONS:
		if gang == Game.gang:
			continue
		var gg: String = gang
		col.add_child(Retro.label("%s (%s). %s" % [Game.FACTIONS[gang].leader, BossMood.describe(gang), BossMood.mood_line(b, Game, gang)], 13, Retro.DIM))
		var row := _card_row(col)
		var dl: Dictionary = Turf.state(b).deals.get(gang, {})
		row.add_child(BizPic.tile("gang", 40))
		row.add_child(Retro.row_label(str(Game.FACTIONS[gang].name).to_upper(), 22, 150, Retro.TEXT, true))
		row.add_child(Retro.chip("%s%s" % [Game.stance(Turf.feeling(b, gang)), " [%s]" % dl.kind if not dl.is_empty() else ""], Retro.CREAM.darkened(0.6), 15))
		for target in Turf.HIT_DANGER:
			var tt: String = target
			p._btn(row, "Hit %s $%s" % [Turf.HIT_NAMES[tt].trim_prefix("a ").trim_prefix("the "), Retro.fmt(int(Turf.HIT_PAY[tt]))],
				func(): p.msg = Turf.hit(b, Game, gg, tt, _man(p), rng), 190, "Danger %d. They will want blood." % int(Turf.HIT_DANGER[tt]))
		for kind in Turf.DEALS:
			var kk: String = kind
			p._btn(row, Turf.DEALS[kk].name, func(): p.msg = Turf.deal(b, Game, gg, kk), 140, Turf.DEALS[kk].tip)


## Offers from rival bosses, a burned hideout, and what each gang's racket is doing.
static func _war(p, col: VBoxContainer, b: Dictionary, rng: RandomNumberGenerator) -> void:
	if RivalWar.burned(b):
		col.add_child(Retro.label("Your hideout burned. Production is stopped.", 15, Retro.EDGE))
		p._btn(col, "Repair the hideout $%s" % Retro.fmt(int(RivalWar.BURN_REPAIR)), func(): p.msg = RivalWar.repair(b, Game), 300)
	for o in RivalWar.war(b).offers:
		var oo: Dictionary = o
		var gang: String = oo.gang
		var head := Retro.label("%s (%s): %s" % [RivalWar._leader(Game, gang), Game.FACTIONS[gang].name, RivalWar.say(gang, oo.kind)], 14, Retro.EDGE)
		head.autowrap_mode = TextServer.AUTOWRAP_WORD
		head.custom_minimum_size = Vector2(720, 0)
		col.add_child(head)
		var row := _card_row(col)
		for opt in RivalWar.options(b, Game, oo, _man(p)):
			var oid: String = opt.id
			p._btn(row, "%s  [Risk: %s]" % [opt.label, opt.risk], func(): p.msg = RivalWar.respond(b, Game, int(oo.id), oid, _man(p), rng), 330, opt.tip)
	col.add_child(Retro.section("Rival businesses"))
	col.add_child(Retro.label("Weaken a gang's racket and they weaken too, but they remember.", 15, Retro.DIM))
	for gang in RivalWar.rivals(Game):
		var gg: String = gang
		var row2 := _card_row(col, Retro.EDGE, str(Game.FACTIONS[gg].name), RivalWar.racket_line(b, gg))
		p._btn(row2, "Tip off cops [Risk: Low]", func(): p.msg = RivalWar.sabotage(b, Game, gg, "tipoff", "", rng), 230, "Anonymous. Small damage.")
		p._btn(row2, "Bribe driver $3000 [Risk: Medium]", func(): p.msg = RivalWar.sabotage(b, Game, gg, "bribe", "", rng), 280, "They may find out.")
		p._btn(row2, "Torch it [Risk: %s]" % RivalWar.fight_risk(Game, _man(p), gg, b), func(): p.msg = RivalWar.sabotage(b, Game, gg, "torch", _man(p), rng), 260, "Big damage, big grudge.")
