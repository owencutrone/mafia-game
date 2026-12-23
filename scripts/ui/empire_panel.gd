class_name EmpirePanel
extends RefCounted
## "Empire" tab of the business panel: rank, dashboard, objectives, challenges, weekly goal, ending paths.
## Rules in scripts/world/campaign.gd.

static func _line(col: VBoxContainer, t: String, size := 15, color := Retro.EDGE) -> void:
	var l := Retro.label(t, size, color)
	l.autowrap_mode = TextServer.AUTOWRAP_WORD
	l.custom_minimum_size = Vector2(720, 0)
	col.add_child(l)

static func build(p, col: VBoxContainer, b: Dictionary) -> void:
	var c := Campaign.state(b)
	var m := Campaign.metrics(b, Game)
	BizPic.row(col, "rank", "Rank: %s" % Campaign.rank_name(b), 24, Retro.HOT, 64)
	var nx := Campaign.next_rank(b)
	if nx.is_empty():
		_line(col, "You are the top of the ladder. Pick how it ends.", 15, Retro.DIM)
	else:
		_line(col, "Next: %s. %s" % [nx.name, ", ".join(Campaign.progress_lines(nx.need, m).map(Perro.t))], 15, Retro.DIM)
	col.add_child(Retro.section("Your empire"))
	var heat := roundi(float(m.heat))
	BizPic.row(col, "turf", "%d of 6 districts held. %d crew, %d properties." % [m.turf, m.crew, m.props], 15, Retro.TEXT, 48)
	_line(col, "Turf: %d of 6 districts    Crew: %d    Properties: %d    Cash: $%s" % [m.turf, m.crew, m.props, Retro.fmt(int(m.cash))])
	_line(col, "Last week's cash change: %s$%d    Heat: %d%s    %s's case: %s" % ["+" if int(m.week_gain) >= 0 else "-", absi(int(m.week_gain)),
		heat, " (raid risk)" if heat >= 45 else "", HeatCase.detective(), HeatCase.stage_name(b)])
	_line(col, "Standing: #%d among the families." % int(m.place))
	col.add_child(Retro.section("This week's goal"))
	_line(col, Campaign.goal_line(b, Game))
	if not c.goal_offer.is_empty():
		var row := HFlowContainer.new()
		col.add_child(row)
		p._btn(row, "Accept", func(): Campaign.replied(b, Game, "goal_yes"); p.msg = "Goal accepted. Check back Sunday.", 160, "Bonus cash if you hit it. No penalty if you miss.")
		p._btn(row, "Pass", func(): Campaign.replied(b, Game, "goal_no"); p.msg = "You passed.", 160)
	_line(col, "Goals met: %d   missed: %d" % [int(c.goals_done), int(c.goals_missed)], 14, Retro.DIM)
	col.add_child(Retro.section("Objectives"))
	for o in Campaign.OBJECTIVES:
		_item(col, o, c, m)
	col.add_child(Retro.section("Side goals"))
	for o in Campaign.CHALLENGES:
		_item(col, o, c, m)
	if b.has("ending"):
		_epilogue(col, b)
	col.add_child(Retro.section("Five ways it ends"))
	for path in Endgame.PATHS:
		if path == "taken_down":
			_line(col, "Taken Down: three raids on you. The only ending you can't choose.", 14, Retro.DIM)
		else:
			_line(col, "%s: %s%s" % [Endgame.PATHS[path].title, Perro.t(Endgame.PATHS[path].need), "  [READY]" if path in Endgame.available(b, Game) else ""], 14)

static func _epilogue(col: VBoxContainer, b: Dictionary) -> void:
	col.add_child(Retro.section("Epilogue: %s" % Endgame.PATHS[b.ending].title))
	_line(col, Endgame.PATHS[b.ending].text, 14)
	_line(col, "Legacy score: %d / 100.   Medals: %d / %d." % [Endgame.legacy(b, Game), Medals.earned(Game).size(), Medals.defs().size()], 15)
	for l in Endgame.epilogue(b, Game):
		_line(col, l, 13, Retro.DIM)


static func _item(col: VBoxContainer, o: Dictionary, c: Dictionary, m: Dictionary) -> void:
	var done: bool = o.id in c.done
	var tail := ""
	if o.has("path"):
		tail = "  (leads to: %s)" % Endgame.PATHS[o.path].title
	elif int(o.reward) > 0:
		tail = "  (+$%s)" % Retro.fmt(int(o.reward))
	var head := "%s %s: %s%s" % ["●" if done else "○", o.title, Perro.t(o.desc), tail]
	_line(col, head, 14, Retro.DIM if done else Retro.EDGE)
	if not done:
		_line(col, "      " + ", ".join(Campaign.progress_lines(o.need, m).map(Perro.t)), 13, Retro.DIM)
