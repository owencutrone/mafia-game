class_name BackroomPanel
extends RefCounted
## Fronts & Law > "Back room" sub-tab. Rules: scripts/world/backroom.gd.


static func _line(col: Control, t: String, size := 14, color := Retro.DIM) -> void:
	var l := Retro.label(t, size, color)
	l.autowrap_mode = TextServer.AUTOWRAP_WORD
	l.custom_minimum_size = Vector2(720, 0)
	col.add_child(l)


static func build(p, col: VBoxContainer, b: Dictionary, rng: RandomNumberGenerator) -> void:
	var s := Backroom.st(b)
	var k := Backroom.club(b)
	if not s.built:
		_line(col, "Behind the coat check there's a steel door. High-stakes poker, a dealer or two, a lounge where cops drink free. It makes real money, and it's the first thing a raid takes.", 15, Retro.EDGE)
		p._btn(col, "Build the back room ($%s)" % Retro.fmt(Fronts.px(b, Backroom.PRICE)), func(): p.msg = Backroom.build(b, Game), 380)
		return
	var wcol: Color = Retro.HOT if Backroom.raid_word(b, Game) in ["High", "Very high"] else Color("3d7a4a")
	col.add_child(Retro.chips([
		["EXPOSURE", Backroom.exposure_word(b), Retro.HOT if float(s.exp) >= 45 else Color("3d5a7a")],
		["RAID RISK", Backroom.raid_word(b, Game), wcol],
		["TILL ROOM", "$" + Retro.fmt(Backroom.till_cap(b)) + "/day", Color("b8801c")],
		["DIRT", str(int(s.dirt)), Color("6a4a7a")]]))
	if Backroom.is_shut(b, Game):
		col.add_child(Retro.banner("SEALED by the cops until day %d" % (int(s.shut) + 1), Retro.HOT, 16))
	if bool(s.informant):
		col.add_child(Retro.banner("There's a rat on your payroll.", Retro.HOT, 16))
		p._btn(col, "Hire a private eye ($3,000)", func(): p.msg = Backroom.find_rat(b, Game, rng), 300)
	col.add_child(Retro.section("Poker game"))
	var row := HFlowContainer.new()
	col.add_child(row)
	for id in Backroom.STAKES:
		var sid: String = id
		p._btn(row, ("> " if s.stakes == sid else "") + Backroom.STAKES[id].name, func(): p.msg = Backroom.set_stakes(b, sid), 300)
	_line(col, "The house takes a rake. Bigger games bring bigger rakes, less often, and more heat. Whales want a lively club and sometimes cause a scene.")
	col.add_child(Retro.section("Dealing (%d dealers, $%s a week each)" % [int(s.dealers), Retro.fmt(int(Fronts.px(b, Backroom.DEALER_WEEK)))]))
	var r2 := HFlowContainer.new()
	col.add_child(r2)
	p._btn(r2, "Hire dealer ($%s)" % Retro.fmt(int(Fronts.px(b, Backroom.DEALER_HIRE))), func(): p.msg = Backroom.hire(b, Game, "dealer"), 220)
	p._btn(r2, "Let one go", func(): p.msg = Backroom.fire(b, "dealer"), 160)
	for g in ["off", "pills", "powder"]:
		var gg: String = g
		p._btn(r2, ("> " if s.good == gg else "") + ("Not dealing" if gg == "off" else Backroom.DEAL_GOODS[gg]), func(): p.msg = Backroom.set_good(b, gg), 200)
	_line(col, "Dealers sell your hideout stock to the VIP crowd at 1.5x the street price. Powder pays most and draws the most heat. A dealer may skim, or talk.")
	col.add_child(Retro.section("Door muscle (%d bouncers, $%s a week each)" % [int(s.bouncers), Retro.fmt(int(Fronts.px(b, Backroom.BOUNCER_WEEK)))]))
	var r3 := HFlowContainer.new()
	col.add_child(r3)
	p._btn(r3, "Hire bouncer ($%s)" % Retro.fmt(int(Fronts.px(b, Backroom.BOUNCER_HIRE))), func(): p.msg = Backroom.hire(b, Game, "bouncer"), 240)
	p._btn(r3, "Let one go", func(): p.msg = Backroom.fire(b, "bouncer"), 160)
	for id in Backroom.UPGRADES:
		var uid: String = id
		var u: Dictionary = Backroom.UPGRADES[id]
		if Backroom.has_up(b, uid):
			p._btn(r3, u.name + " (installed)", func(): pass, 280, u.tip)
		else:
			p._btn(r3, "%s ($%s)" % [u.name, Retro.fmt(Fronts.px(b, int(u.price)))], func(): p.msg = Backroom.buy_up(b, Game, uid), 280, u.tip)
	col.add_child(Retro.section("The till"))
	var r4 := HFlowContainer.new()
	col.add_child(r4)
	for id in Backroom.TILL:
		var tid: String = id
		p._btn(r4, ("> " if s.till == tid else "") + Backroom.TILL[id].name, func(): p.msg = Backroom.set_till(b, tid), 280)
	_line(col, "Dirty cash gets washed through the club's till. A stuffed till washes more but the auditors notice (scrutiny).")
	if Backroom.has_up(b, "lounge"):
		col.add_child(Retro.section("Private lounge: blackmail"))
		var r5 := HFlowContainer.new()
		col.add_child(r5)
		p._btn(r5, "Squeeze a VIP (1 dirt)", func(): p.msg = Backroom.use_dirt(b, Game, "squeeze", rng), 260)
		p._btn(r5, "Call in a favour (2 dirt)", func(): p.msg = Backroom.use_dirt(b, Game, "favour", rng), 260)
		_line(col, "Bribed officials (Law & officials) drink here: exposure falls and dirt piles up faster.")
	if s.last != "":
		_line(col, "Last night: " + s.last, 13)
