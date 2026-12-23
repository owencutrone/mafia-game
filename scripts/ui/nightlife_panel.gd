class_name NightlifePanel
extends RefCounted
## "Nightlife" tab of the business panel. Rules: scripts/world/nightclub.gd. Sub-tabs: Tonight, Door, Booking, Bar, VIP, Staff, Rivals.

const SUBS := [["tonight", "Tonight"], ["door", "Door"], ["book", "Booking"], ["bar", "Bar"], ["vip", "VIP"], ["staff", "Staff & licence"], ["rival", "Rivals"]]


static func _line(col: Control, t: String, size := 15, color := Retro.EDGE) -> void:
	var l := Retro.label(t, size, color)
	l.autowrap_mode = TextServer.AUTOWRAP_WORD
	l.custom_minimum_size = Vector2(720, 0)
	col.add_child(l)


static func build(p, col: VBoxContainer, b: Dictionary, rng: RandomNumberGenerator) -> void:
	var s := Nightclub.st(b)
	if Nightclub.mine(b).is_empty():
		_for_sale(p, col, b)
		return
	var mains := Nightclub.mine(b)
	if not s.sel in mains:
		s.sel = mains[0]
	var id: String = s.sel
	var c: Dictionary = Nightclub.club(b, id)
	var def: Dictionary = Nightclub.CLUBS[id]
	if mains.size() > 1:
		var crow := HFlowContainer.new()
		col.add_child(crow)
		for m in mains:
			var mm: String = m
			p._btn(crow, ("> " if mm == id else "") + Nightclub.CLUBS[mm].name, func(): s.sel = mm, 220)
	BizPic.row(col, "nightclub", "%s, %s. %d doormen, %d bar staff, %d VIP tables." % [def.name, def.where, c.bouncers.size(), int(c.bartenders), int(c.vip)], 16, Retro.TEXT, 64)
	var buzz: float = float(c.buzz)
	col.add_child(Retro.meter("BUZZ - " + def.name, buzz / 100.0, Nightclub.tier_word(buzz), Color("ff7a2f") if buzz >= 50.0 else Color("6a7a8a"),
		"Buzz is how hot the room is. It falls %.1f a night on its own. Good acts, a good door and a full bar push it up. Dead for 14 days invites a takeover bid." % (Nightclub.DECAY * float(def.decay))))
	var last: Dictionary = c.last
	col.add_child(Retro.chips([
		["LAST NIGHT", ("$" + Retro.fmt(int(last.net))) if not last.is_empty() else "none yet", Color("3d7a4a") if int(last.get("net", 0)) >= 0 else Retro.HOT],
		["HEADS", str(int(last.get("heads", 0))) + " / " + str(def.cap), Color("3d5a7a")],
		["WASH / DAY", "$" + Retro.fmt(roundi(buzz * 18.0)), Color("b8801c")],
		["WHOLESALE", Nightclub.price_trend(b), Color("3d5a7a")]]))
	# pending decisions
	if s.has("pending_poach"):
		var pp: Dictionary = s.pending_poach
		col.add_child(Retro.banner("POACHED: %s's people offered %s double. Match it?" % [Nightclub.rival_name(pp.rival), Nightclub.djdef(pp.dj).name], Retro.HOT, 17))
		var r2 := HFlowContainer.new()
		col.add_child(r2)
		p._btn(r2, "Counter-offer ($%d)" % (Nightclub.dj_fee(b, pp.club, pp.dj) * 4), func(): p.msg = Nightclub.counter_poach(b, Game, true), 300)
		p._btn(r2, "Let him go", func(): p.msg = Nightclub.counter_poach(b, Game, false), 200)
	if s.has("pending_offer"):
		var po: Dictionary = s.pending_offer
		col.add_child(Retro.banner("TAKEOVER BID: $%s for %s from %s" % [Retro.fmt(int(po.offer)), Nightclub.CLUBS[po.club].name, Nightclub.rival_name(po.rival)], Retro.HOT, 17))
		var r3 := HFlowContainer.new()
		col.add_child(r3)
		p._btn(r3, "Sell", func(): p.msg = Nightclub.answer_offer(b, Game, true), 160)
		p._btn(r3, "Refuse", func(): p.msg = Nightclub.answer_offer(b, Game, false), 160)
	if not s.pending.is_empty():
		var e: Dictionary = s.pending
		col.add_child(Retro.banner("DECISION: " + e.title, Retro.HOT, 18))
		_line(col, e.text, 15)
		var row := HFlowContainer.new()
		col.add_child(row)
		for i in e.opts.size():
			var ii: int = i
			p._btn(row, e.opts[i].t, func(): p.msg = Nightclub.decide(b, Game, ii), 330)
	var tabs := HFlowContainer.new()
	col.add_child(tabs)
	for t in SUBS:
		var tid: String = t[0]
		p._btn(tabs, ("> " if p.nsub == tid else "") + t[1], func(): p.nsub = tid; p.msg = "", 170)
	match p.nsub:
		"tonight":
			_tonight(p, col, b, id)
		"door":
			_door(p, col, b, id)
		"book":
			_book(p, col, b, id)
		"bar":
			_bar(p, col, b, id)
		"vip":
			_vip(p, col, b, id)
		"staff":
			_staff(p, col, b, id)
		"rival":
			_rival(p, col, b, rng)
	if not s.log.is_empty():
		col.add_child(Retro.section("Recent"))
		for l in s.log.slice(-4):
			_line(col, l, 13, Retro.DIM)


static func _for_sale(p, col: VBoxContainer, b: Dictionary) -> void:
	col.add_child(Retro.section("Nightclubs for sale"))
	_line(col, "Three clubs are on the market. Buy one and the other two go to rivals within days, and they will come for your crowd. Choose the room that fits the way you want to play.", 15, Retro.DIM)
	for id in Nightclub.CLUBS:
		var d: Dictionary = Nightclub.CLUBS[id]
		var cid: String = id
		var card := Retro.card()
		col.add_child(card)
		var v: VBoxContainer = card.get_child(0)
		v.add_child(Retro.label("%s  (%s)" % [d.name, d.where], 18))
		_line(v, "%s Capacity %d, spend x%.1f, buzz fades x%.1f, %d VIP tables. Rival if you pass: %s. %s" % [d.blurb, d.cap, d.spend, d.decay, d.tables, d.rival.name, d.rival.blurb], 14, Retro.DIM)
		p._btn(v, "Buy for $%s" % Retro.fmt(Nightclub.price_of(b, id)), func(): p.msg = Nightclub.buy(b, Game, cid), 300)


static func _tonight(p, col: VBoxContainer, b: Dictionary, id: String) -> void:
	var c: Dictionary = Nightclub.club(b, id)
	var def: Dictionary = Nightclub.CLUBS[id]
	var we := Nightclub.weekend(Game)
	col.add_child(Retro.section("Tonight (%s)" % ("weekend" if we else "weeknight")))
	var slot: String = "wend" if we else "week"
	var dj: String = c.slots[slot]
	var exp_heads := roundi(float(def.cap) * Nightclub.fill_of(c))
	var can_serve: int = int(c.bartenders) * Nightclub.SERVE_PER_BARTENDER
	if can_serve < exp_heads * 0.85:
		_line(col, "WARNING: your bar serves about %d of the %d people expected. Hire a bartender (Staff & licence) or the crowd gets cranky and trouble rises." % [can_serve, exp_heads], 14, Retro.HOT)
	if dj == "":
		_line(col, "No act booked tonight: the jukebox draws nobody. Book one in Booking.", 14, Retro.HOT)
	if c.bouncers.is_empty():
		_line(col, "No doormen. Fights will cost you.", 14, Retro.HOT)
	_line(col, "Act: %s. Door: %s%s, cover $%s. Doormen: %d, bartenders: %d. Expect about %d people." % [Nightclub.djdef(dj).get("name", "jukebox") if dj != "" else "jukebox", Nightclub.STRICT[int(c.strict)].to_lower(), ", dress code" if c.dress else "", Retro.fmt(int(int(c.cover) * Nightclub.COVER_STEP)), c.bouncers.size(), int(c.bartenders), roundi(float(def.cap) * Nightclub.fill_of(c))], 15)
	_line(col, "Crowd: " + ", ".join(Nightclub.crowd(c).keys().filter(func(k): return Nightclub.crowd(c)[k] >= 0.1).map(func(k): return "%s %d%%" % [Nightclub.ARCH[k].name.to_lower(), roundi(Nightclub.crowd(c)[k] * 100.0)])), 14, Retro.DIM)
	_line(col, "Press End the day to run the night. Buzz tiers: Dead under 25, Quiet, Busy 50, Hot 75, The Place 90.", 13, Retro.DIM)
	if int(c.shut) >= Game.day:
		_line(col, "CLOSED until day %d." % (int(c.shut) + 1), 15, Retro.HOT)
	if c.hist.size() > 0:
		_line(col, "Last nights: " + ", ".join(c.hist.map(func(n): return ("$" if int(n) >= 0 else "-$") + Retro.fmt(absi(int(n)))))
		, 14, Retro.DIM)


static func _door(p, col: VBoxContainer, b: Dictionary, id: String) -> void:
	var c: Dictionary = Nightclub.club(b, id)
	col.add_child(Retro.section("Door policy"))
	_line(col, "Who you let in decides who pays and who makes you famous. A velvet rope shrinks the line but fills it with the rich and the photogenic. Dockers and students spend less and start more fights. Students are cheap and loud; influencers cost nothing and make you famous.", 14, Retro.DIM)
	var r := HFlowContainer.new()
	col.add_child(r)
	for i in 3:
		var ii: int = i
		p._btn(r, ("> " if int(c.strict) == i else "") + Nightclub.STRICT[i], func(): Nightclub.set_strict(b, id, ii), 200)
	var r2 := HFlowContainer.new()
	col.add_child(r2)
	p._btn(r2, "Dress code: " + ("on" if c.dress else "off"), func(): Nightclub.set_dress(b, id, not c.dress), 220, "Keeps out dockers and students, adds exclusivity, costs a little of the crowd.")
	p._btn(r2, "Cover -", func(): Nightclub.set_cover(b, id, int(c.cover) - 1), 120)
	p._btn(r2, "Cover +", func(): Nightclub.set_cover(b, id, int(c.cover) + 1), 120)
	_line(col, "Cover charge: $%d (each step turns away about 10%% of the line)." % (int(c.cover) * Nightclub.COVER_STEP), 14)
	var mix := Nightclub.crowd(c)
	for k in Nightclub.ARCH:
		var a: Dictionary = Nightclub.ARCH[k]
		col.add_child(Retro.row_label("%s  %d%%  (spend x%.1f, buzz %+.0f, trouble %s)" % [a.name, roundi(float(mix[k]) * 100.0), float(a.spend), float(a.buzz), Nightclub.risk_word(float(a.trouble))], 14, 560))
	_line(col, "Bouncers cut trouble by about %d%%." % roundi(Nightclub.bouncer_cut(c) * 100.0), 14, Retro.DIM)


static func _book(p, col: VBoxContainer, b: Dictionary, id: String) -> void:
	var c: Dictionary = Nightclub.club(b, id)
	col.add_child(Retro.section("Booking: weekend and weeknight acts"))
	_line(col, "Your room's sound: %s. A matching genre draws 30%% more, a mismatch 40%% less. Stars cost more than they draw until the room is big and full. A booking loses 6%% of its pull every week you repeat it." % c.genre, 14, Retro.DIM)
	var gr := HFlowContainer.new()
	col.add_child(gr)
	for g in Nightclub.GENRES:
		var gg: String = g
		p._btn(gr, ("> " if c.genre == g else "") + g.capitalize(), func(): Nightclub.set_genre(b, id, gg), 110)
	for slot in ["wend", "week"]:
		var sl: String = slot
		var cur: String = c.slots[sl]
		col.add_child(Retro.section(("Weekend nights" if sl == "wend" else "Weeknights (half weight)") + ": " + (Nightclub.djdef(cur).get("name", "") if cur != "" else "jukebox")))
		var row := HFlowContainer.new()
		col.add_child(row)
		p._btn(row, "Jukebox (free)", func(): p.msg = Nightclub.book(b, id, sl, ""), 190)
		for d in Nightclub.DJS:
			var did: String = d[0]
			var dd := Nightclub.djdef(did)
			var tip := "Fame %d, plays %s, reliable %d%%. %s Draw about %.0f Buzz." % [dd.fame, dd.genre, dd.rel, dd.blurb, Nightclub.draw_of(c, did)]
			var gone: bool = did in c.gone
			if gone or did in c.slots.values() and cur != did:
				continue
			p._btn(row, "%s ($%s)" % [dd.name, Retro.fmt(int(Nightclub.dj_fee(b, id, did)))], func(): p.msg = Nightclub.book(b, id, sl, did), 270, tip)
	col.add_child(Retro.section("Exclusive contracts (4 weeks, no poaching)"))
	var cr := HFlowContainer.new()
	col.add_child(cr)
	for dj in c.slots.values():
		if dj != "":
			var dn: String = dj
			if c.contract.has(dn):
				col.add_child(Retro.row_label("%s: contract, %d days left" % [Nightclub.djdef(dn).name, int(c.contract[dn])], 14, 500))
			else:
				p._btn(cr, "Lock %s ($%s)" % [Nightclub.djdef(dn).name, Retro.fmt(int(Nightclub.dj_fee(b, id, dn) * 8))], func(): p.msg = Nightclub.contract(b, Game, id, dn), 360)


static func _bar(p, col: VBoxContainer, b: Dictionary, id: String) -> void:
	var c: Dictionary = Nightclub.club(b, id)
	col.add_child(Retro.section("Bar: prices and supply"))
	var s := Nightclub.st(b)
	var sh: Dictionary = s.get("shock", {})
	if not sh.is_empty():
		col.add_child(Retro.banner({"strike": "Dock strike: legit beer is not arriving.", "seizure": "Customs seizure: legit supply is short.", "harvest": "Bumper harvest: wholesale is cheap."}[sh.kind] + " (%d days)" % int(sh.days), Retro.HOT, 15))
	_line(col, "Wholesale drifts every week. Raise a price and you sell fewer; spirits and cocktails react fastest, premium bottles least. Run dry and the room loses 8 Buzz.", 14, Retro.DIM)
	for k in Nightclub.DRINKS:
		var d: Dictionary = Nightclub.DRINKS[k]
		var dk: String = k
		var row := HBoxContainer.new()
		col.add_child(row)
		row.add_child(Retro.row_label("%s  $%.2f  (wholesale x%.2f)" % [d.name, float(d.price) * float(Nightclub.PRICE_TIERS[int(c.tier[k])]), Nightclub.wholesale(b, k)], 15, 480))
		var m := Retro.button("-", 60)
		m.pressed.connect(func(): Nightclub.set_price(b, id, dk, -1); p._build())
		row.add_child(m)
		var pl := Retro.button("+", 60)
		pl.pressed.connect(func(): Nightclub.set_price(b, id, dk, 1); p._build())
		row.add_child(pl)
	col.add_child(Retro.section("Supplier"))
	var sr := HFlowContainer.new()
	col.add_child(sr)
	for k in Nightclub.SUPPLIERS:
		var sk: String = k
		var sp: Dictionary = Nightclub.SUPPLIERS[k]
		p._btn(sr, ("> " if c.supplier == k else "") + "%s (cost x%.2f)" % [sp.name, float(sp.cost)], func(): Nightclub.set_supplier(b, id, sk), 330, "Cheaper sources risk bad batches. Family bootleg ties into your Fronts & Law supply.")


static func _vip(p, col: VBoxContainer, b: Dictionary, id: String) -> void:
	var c: Dictionary = Nightclub.club(b, id)
	var maxt: int = int(Nightclub.CLUBS[id].tables)
	col.add_child(Retro.section("VIP tables: %d of %d" % [int(c.vip), maxt]))
	_line(col, "Bottle service. Tables fill with Buzz and weekends; a luxury package in a cold room goes half-empty. Rich crowds spend again on their entourage.", 14, Retro.DIM)
	var r := HFlowContainer.new()
	col.add_child(r)
	p._btn(r, "Add a table ($%s)" % Retro.fmt(int(Fronts.px(b, Nightclub.VIP_UP))), func(): p.msg = Nightclub.add_table(b, Game, id), 280)
	p._btn(r, "Package -", func(): Nightclub.set_pkg(b, id, -1), 140)
	p._btn(r, "Package +", func(): Nightclub.set_pkg(b, id, 1), 140)
	_line(col, "Bottle package: $%s a table." % Retro.fmt(int(Nightclub.VIP_PKG[int(c.pkg)])), 15)


static func _staff(p, col: VBoxContainer, b: Dictionary, id: String) -> void:
	var c: Dictionary = Nightclub.club(b, id)
	col.add_child(Retro.section("Doormen"))
	for bn in c.bouncers:
		col.add_child(Retro.row_label("%s: strength %d, eyes %d, discretion %d, loyalty %d" % [bn.name, bn.str, bn.eyes, bn.disc, bn.loy], 14, 560))
	var r := HFlowContainer.new()
	col.add_child(r)
	p._btn(r, "Hire a bouncer ($%s + $%s/night)" % [Retro.fmt(int(Nightclub.BOUNCER_HIRE)), Retro.fmt(int(Nightclub.BOUNCER_NIGHT))], func(): p.msg = Nightclub.hire_bouncer(b, Game, id), 380)
	p._btn(r, "Let one go", func(): Nightclub.fire_bouncer(b, id), 180)
	col.add_child(Retro.section("Bar staff: %d (serve about %d heads)" % [int(c.bartenders), int(c.bartenders) * Nightclub.SERVE_PER_BARTENDER]))
	var r2 := HFlowContainer.new()
	col.add_child(r2)
	p._btn(r2, "Hire a bartender ($%s + $%s/night)" % [Retro.fmt(int(Nightclub.BARTENDER_HIRE)), Retro.fmt(int(Nightclub.BARTENDER_NIGHT))], func(): p.msg = Nightclub.hire_bartender(b, Game, id), 400)
	p._btn(r2, "Let one go", func(): Nightclub.fire_bartender(b, id), 180)
	col.add_child(Retro.section("Licence and noise"))
	var L: Dictionary = Nightclub.LICENCES[int(c.lic)]
	_line(col, "Licence: %s. Complaints this week: %d (5 = a visit, 10 = a fine). Soundproofing: %s." % [L.name, roundi(float(c.complaints)), "yes" if c.sound else "no"], 14)
	var r3 := HFlowContainer.new()
	col.add_child(r3)
	p._btn(r3, "Upgrade licence", func(): p.msg = Nightclub.buy_licence(b, Game, id), 240)
	p._btn(r3, "Soundproofing ($%s)" % Retro.fmt(int(Nightclub.SOUND_PRICE)), func(): p.msg = Nightclub.buy_soundproofing(b, Game, id), 300)


static func _rival(p, col: VBoxContainer, b: Dictionary, rng: RandomNumberGenerator) -> void:
	var s := Nightclub.st(b)
	col.add_child(Retro.section("Rival clubs"))
	col.add_child(Retro.meter("Escalation", float(s.ladder) / 5.0, Nightclub.ladder_word(int(s.ladder)), Retro.HOT, "Cold war, price war, poaching, sabotage, violence. It cools when a week stays quiet; you can raise it too."))
	for id in Nightclub.rivals(b):
		var r: Dictionary = Nightclub.club(b, id)
		var rid: String = id
		var card := Retro.card()
		col.add_child(card)
		var v: VBoxContainer = card.get_child(0)
		v.add_child(Retro.label("%s, owned by %s" % [Nightclub.CLUBS[id].name, Nightclub.rival_name(id)], 17))
		_line(v, "%s Buzz: %s." % [Nightclub.CLUBS[id].rival.blurb, Nightclub.tier_word(float(r.buzz))], 14, Retro.DIM)
		var row := HFlowContainer.new()
		v.add_child(row)
		p._btn(row, "Spread a rumour ($300)", func(): p.msg = Nightclub.attack(b, Game, rid, "rumour", rng), 260)
		p._btn(row, "Poach an act ($1,200)", func(): p.msg = Nightclub.attack(b, Game, rid, "poach", rng), 260)
		p._btn(row, "Sabotage ($2,000)", func(): p.msg = Nightclub.attack(b, Game, rid, "sabotage", rng), 240)
		p._btn(row, "Peace dinner ($1,500)", func(): p.msg = Nightclub.attack(b, Game, rid, "peace", rng), 250)
		p._btn(row, "Buy them out ($%s)" % Retro.fmt(Nightclub.price_of(b, id)), func(): p.msg = Nightclub.buy(b, Game, rid), 300)
	if Nightclub.empire(b):
		_line(col, "NIGHTLIFE EMPIRE: you own every club in town.", 16, Retro.HOT)
