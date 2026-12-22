class_name Nightclub
extends RefCounted
## Part 2: ownable nightclubs. Three clubs for sale; the two you pass on are bought by rivals.
## Pure rules, no drawing. State is JSON-safe in Game.facts.biz.nc (see Nightclub.st). UI: scripts/ui/nightlife_panel.gd.
## Core meter is BUZZ (0-100). Each night: the door lets a crowd in, the DJ draws, the bar sells, staff keep order.
## Back room: Backroom.set_club(...) is called every night for your main club (scripts/world/backroom.gd).
## Prices follow design/money-scale.md (1970s dollars; a club is a long-term goal, not pocket change).

const CLUBS := {
	"santos": {"name": "Club Santos", "place": "club", "where": "Uptown", "cap": 300, "price": 450000, "spend": 1.2, "decay": 1.5,
		"tables": 8, "genre": "disco", "rent": 1600, "blurb": "Mid-size, mixed crowd. Buzz fades fast here, so keep the acts coming.",
		"rival": {"name": "Kenji Watanabe", "style": "copycat", "blurb": "Copies your acts, and he's easy to bait with a rumour."}},
	"velvet": {"name": "The Velvet Room", "place": "velvet_room", "where": "Midtown", "cap": 180, "price": 750000, "spend": 1.6, "decay": 1.0,
		"tables": 12, "genre": "jazz", "rent": 2400, "blurb": "Small, upscale, rich crowd and big bottle service. Strict noise and licence rules.",
		"rival": {"name": "Mags Delacroix", "style": "legal", "blurb": "Legal harassment and VIP poaching. Never violent."}},
	"rust": {"name": "The Rust Bucket", "place": "club_brighton", "where": "Brighton Row", "cap": 450, "price": 250000, "spend": 1.0, "decay": 0.7,
		"tables": 6, "genre": "rock", "rent": 1100, "blurb": "Huge, loud, cheap. Crowds stick around, but fights are routine.",
		"rival": {"name": "Big Tony Bruno", "style": "brawler", "blurb": "Price wars, brawls, bribed raids. Respects strength."}},
}
const GENRES := ["disco", "jazz", "rock", "house", "soul"]
const ARCH := {
	"regulars": {"name": "Regulars", "w": 30, "spend": 1.0, "buzz": 0.0, "trouble": 0.02},
	"students": {"name": "Students", "w": 22, "spend": 0.55, "buzz": 1.0, "trouble": 0.05},
	"rich": {"name": "Rich kids and VIPs", "w": 8, "spend": 2.3, "buzz": 2.0, "trouble": 0.03},
	"influencers": {"name": "Influencers", "w": 8, "spend": 1.0, "buzz": 4.0, "trouble": 0.04},
	"dockers": {"name": "Dockers", "w": 14, "spend": 0.9, "buzz": -1.0, "trouble": 0.12},
	"officials": {"name": "Politicians and off-duty cops", "w": 4, "spend": 1.5, "buzz": 0.0, "trouble": 0.01},
	"soldiers": {"name": "Rival soldiers", "w": 4, "spend": 0.8, "buzz": -1.0, "trouble": 0.22},
	"celebs": {"name": "Celebrities", "w": 2, "spend": 3.0, "buzz": 8.0, "trouble": 0.02},
}
const STRICT := ["Open door", "Selective", "Velvet rope"]
## DJs: [id, name, fame 1-5, genre, reliability %, blurb]
const DJS := [
	["lenny", "DJ Lenny the Spin", 1, "disco", 92, "Cousin of a cousin. Plays what's in the crate."],
	["mouse", "Maurice 'Mouse' Dupree", 1, "jazz", 88, "Plays trumpet like he's apologizing."],
	["gloria", "Gloria Fontaine", 2, "soul", 90, "Neighbourhood voice, loyal following."],
	["spike", "Spike Kowalski", 2, "rock", 70, "Brilliant, sometimes sober."],
	["tonic", "The Tonic Trio", 2, "jazz", 94, "Three brothers, one amp, no drama."],
	["ricky", "Ricky Rhythm", 3, "disco", 85, "Sequins and a smile. The floor fills."],
	["velma", "Velma Vance", 3, "soul", 90, "Her last record went gold in Philly."],
	["axel", "Axel Thunder", 3, "rock", 75, "Stage dive insurance not included."],
	["dino", "Dino Marchetti", 3, "house", 88, "New sound from overseas. Kids love it."],
	["nova", "Nova Knight", 4, "disco", 87, "Radio hit. Asks for a private dressing room."],
	["sugar", "Sugar Ray Ellison", 4, "soul", 80, "The crowd sings every word."],
	["fury", "The Furies", 4, "rock", 72, "Four sisters, one amplifier fire."],
	["cleo", "Cleopatra Jones", 5, "disco", 78, "A star. The line wraps the block."],
	["duke", "Duke Armstrong", 5, "jazz", 82, "A legend. One night is a headline."],
]
const FEES := {1: 100, 2: 250, 3: 600, 4: 1200, 5: 2600}
## Bar: [id, name, share of drinks, retail price, wholesale margin, elasticity per +10% price]
const DRINKS := {
	"beer": {"name": "Beer", "share": 0.35, "price": 7.0, "margin": 0.70, "el": 0.06},
	"wine": {"name": "Wine", "share": 0.10, "price": 12.0, "margin": 0.60, "el": 0.06},
	"spirits": {"name": "Spirits", "share": 0.25, "price": 11.0, "margin": 0.75, "el": 0.06},
	"premium": {"name": "Premium bottles", "share": 0.10, "price": 26.0, "margin": 0.85, "el": 0.03},
	"cocktail": {"name": "Cocktails", "share": 0.20, "price": 16.0, "margin": 0.80, "el": 0.08},
}
const PRICE_TIERS := [0.8, 0.9, 1.0, 1.15, 1.3]
const SUPPLIERS := {
	"legit": {"name": "Licensed distributor", "cost": 1.0, "risk": 0.0},
	"gray": {"name": "Gray-market wholesaler", "cost": 0.85, "risk": 0.05},
	"mob": {"name": "Family bootleg", "cost": 0.65, "risk": 0.02},
}
const LICENCES := [
	{"name": "Basic (closes 1am)", "price": 0, "week": 200, "inc": 1.0, "noise": 1.0},
	{"name": "Full (closes 3am)", "price": 1500, "week": 450, "inc": 1.12, "noise": 1.5},
	{"name": "Late (closes 5am)", "price": 4500, "week": 900, "inc": 1.22, "noise": 2.2},
]
const BOUNCER_HIRE := 400
const BOUNCER_NIGHT := 120
const BARTENDER_HIRE := 250
const BARTENDER_NIGHT := 100
const MAX_BOUNCERS := 4
const MAX_BARTENDERS := 4
const SERVE_PER_BARTENDER := 120
const BASE_SPEND := 0.9
const VIP_PKG := [150, 400, 900, 1500]
const VIP_UP := 2200
const DECAY := 2.5
const SOUND_PRICE := 6000
const COVER_STEP := 10  # dollars per cover step


# ---------- state ----------

static func st(b: Dictionary) -> Dictionary:
	if not b.has("nc"):
		b.nc = {"clubs": {}, "started": false, "log": [], "pending": {}, "ladder": 1, "cool": 0, "empire": false, "sel": ""}
	return b.nc


static func new_club(owner: String) -> Dictionary:
	return {"owner": owner, "buzz": 28.0, "strict": 0, "dress": false, "cover": 0, "lic": 0, "bouncers": [], "bartenders": 1,
		"slots": {"week": "", "wend": ""}, "genre": "", "tier": {"beer": 2, "wine": 2, "spirits": 2, "premium": 2, "cocktail": 2},
		"supplier": "legit", "vip": 0, "pkg": 1, "complaints": 0, "shut": -1, "sound": false, "dead": 0, "since": 0,
		"last": {}, "hist": [], "stockout": 0, "war": 0, "rbuzz": 40.0, "contract": {}, "dj_wk": {}, "gone": []}


static func club(b: Dictionary, id: String) -> Dictionary:
	return st(b).clubs.get(id, {})


static func mine(b: Dictionary) -> Array:
	var out: Array = []
	for id in st(b).clubs:
		if st(b).clubs[id].owner == "you":
			out.append(id)
	return out


static func rivals(b: Dictionary) -> Array:
	var out: Array = []
	for id in st(b).clubs:
		if st(b).clubs[id].owner == "rival":
			out.append(id)
	return out


static func offered(b: Dictionary, game: Node) -> bool:
	return int(game.day) >= 6 or not mine(b).is_empty() or Fronts.owned(b).size() > 0


static func djdef(id: String) -> Dictionary:
	for d in DJS:
		if d[0] == id:
			return {"id": d[0], "name": d[1], "fame": d[2], "genre": d[3], "rel": d[4], "blurb": d[5]}
	return {}


static func log_line(b: Dictionary, t: String) -> void:
	var s := st(b)
	s.log.append(t)
	s.log = s.log.slice(-10)


static func tier_word(buzz: float) -> String:
	if buzz < 25.0:
		return "Dead"
	if buzz < 50.0:
		return "Quiet"
	if buzz < 75.0:
		return "Busy"
	if buzz < 90.0:
		return "Hot"
	return "The Place"


static func risk_word(p: float) -> String:
	return "Low" if p < 0.05 else ("Medium" if p < 0.12 else ("High" if p < 0.25 else "Very high"))


# ---------- buying ----------

static func price_of(b: Dictionary, id: String) -> int:
	var p: int = int(CLUBS[id].price)
	if club(b, id).get("owner", "") == "rival":
		p = roundi(float(p) * (0.9 + float(club(b, id).buzz) / 70.0))
	return Fronts.px(b, p)


static func buy(b: Dictionary, game: Node, id: String) -> String:
	var s := st(b)
	if not CLUBS.has(id):
		return ""
	if not s.clubs.has(id):
		s.clubs[id] = new_club("")
	var c: Dictionary = s.clubs[id]
	if c.owner == "you":
		return "You already own it."
	var price := price_of(b, id)
	if game.money < price:
		return "%s costs $%s." % [CLUBS[id].name, Retro.fmt(price)]
	var first := mine(b).is_empty()
	var from_rival: bool = c.owner == "rival"
	game._cash(-price, "Bought " + CLUBS[id].name)
	c.owner = "you"
	c.since = game.day
	c.shut = -1
	c.genre = CLUBS[id].genre
	c.bouncers = [_bouncer(1)]
	c.buzz = maxf(float(c.buzz), 30.0) if from_rival else 30.0
	if not s.started:
		s.started = true
		s.sel = id
		for o in CLUBS:
			if o != id:
				var rc: Dictionary = new_club("rival")
				rc.buzz = 38.0 + float(CLUBS.keys().find(o) * 6)
				rc.since = game.day + 3
				s.clubs[o] = rc
	s.sel = id if first else s.sel
	game.remember("Bought %s." % CLUBS[id].name)
	Audio.upgrade()
	log_line(b, "Day %d: bought %s." % [game.day, CLUBS[id].name])
	if first:
		return "The papers are signed: %s is yours (%s). The two others now belong to rivals, and they're already measuring your door. Book an act, hire a doorman, and open tonight." % [CLUBS[id].name, CLUBS[id].where]
	return "You bought %s out. %s" % [CLUBS[id].name, "The old owner takes it badly." if from_rival else ""]


static func unowned_listing(b: Dictionary) -> Array:
	var out: Array = []
	for id in CLUBS:
		if not st(b).clubs.has(id) or st(b).clubs[id].owner == "":
			out.append(id)
	return out


static func _bouncer(lvl: int) -> Dictionary:
	var names := ["Big Sal", "Marco the Wall", "Joey Knuckles", "Tiny", "Bruno", "Gus", "Moose", "Dante"]
	var n: String = names[(lvl * 7 + Time.get_ticks_msec()) % names.size()]
	return {"name": n, "str": 2 + lvl, "eyes": 2, "disc": 2, "loy": 3}


# ---------- decisions ----------

static func set_strict(b: Dictionary, id: String, v: int) -> void:
	club(b, id).strict = clampi(v, 0, 2)


static func set_dress(b: Dictionary, id: String, v: bool) -> void:
	club(b, id).dress = v


static func set_cover(b: Dictionary, id: String, v: int) -> void:
	club(b, id).cover = clampi(v, 0, 3)


static func set_price(b: Dictionary, id: String, drink: String, d: int) -> void:
	var c := club(b, id)
	c.tier[drink] = clampi(int(c.tier[drink]) + d, 0, 4)


static func set_supplier(b: Dictionary, id: String, sup: String) -> void:
	club(b, id).supplier = sup


static func set_genre(b: Dictionary, id: String, g: String) -> void:
	club(b, id).genre = g


static func hire_bouncer(b: Dictionary, game: Node, id: String) -> String:
	var c := club(b, id)
	if c.bouncers.size() >= MAX_BOUNCERS:
		return "Four doormen is a wall. Any more and it's a fortress."
	if game.money < BOUNCER_HIRE:
		return "Bouncer's signing fee is $%s." % Retro.fmt(int(BOUNCER_HIRE))
	game._cash(-BOUNCER_HIRE, "Hired a bouncer")
	var bn := _bouncer(c.bouncers.size() + 1)
	c.bouncers.append(bn)
	return "%s signs on. $%s a night. Strength %d, eyes %d, discretion %d, loyalty %d." % [bn.name, Retro.fmt(int(BOUNCER_NIGHT)), bn.str, bn.eyes, bn.disc, bn.loy]


static func fire_bouncer(b: Dictionary, id: String) -> void:
	var c := club(b, id)
	if c.bouncers.size() > 0:
		c.bouncers.pop_back()


static func hire_bartender(b: Dictionary, game: Node, id: String) -> String:
	var c := club(b, id)
	if int(c.bartenders) >= MAX_BARTENDERS:
		return "The bar is full already."
	if game.money < BARTENDER_HIRE:
		return "Signing fee is $%s." % Retro.fmt(int(BARTENDER_HIRE))
	game._cash(-BARTENDER_HIRE, "Hired a bartender")
	c.bartenders = int(c.bartenders) + 1
	return "A new bartender. The bar can now serve about %d heads a night." % (int(c.bartenders) * SERVE_PER_BARTENDER)


static func fire_bartender(b: Dictionary, id: String) -> void:
	var c := club(b, id)
	c.bartenders = maxi(1, int(c.bartenders) - 1)


static func buy_licence(b: Dictionary, game: Node, id: String) -> String:
	var c := club(b, id)
	if int(c.lic) >= LICENCES.size() - 1:
		return "You have the latest licence the city issues."
	var L: Dictionary = LICENCES[int(c.lic) + 1]
	var cost: int = Fronts.px(b, int(L.price))
	if game.money < cost:
		return "That licence costs $%s (bribes and paperwork)." % Retro.fmt(int(cost))
	game._cash(-cost, "Liquor licence")
	c.lic = int(c.lic) + 1
	return "Licence upgraded: %s. Later hours, more money, more noise complaints." % L.name


static func buy_soundproofing(b: Dictionary, game: Node, id: String) -> String:
	var c := club(b, id)
	if c.sound:
		return "Already soundproofed."
	if game.money < SOUND_PRICE:
		return "Soundproofing costs $%s." % Retro.fmt(int(SOUND_PRICE))
	game._cash(-SOUND_PRICE, "Soundproofing")
	c.sound = true
	return "Thick walls and felt. The neighbours stop calling. Noise complaints drop by 60%."


static func add_table(b: Dictionary, game: Node, id: String) -> String:
	var c := club(b, id)
	var maxt: int = int(CLUBS[id].tables)
	if int(c.vip) >= maxt:
		return "No more room for VIP tables."
	var cost: int = Fronts.px(b, VIP_UP)
	if game.money < cost:
		return "A VIP table costs $%s to fit out." % Retro.fmt(int(cost))
	game._cash(-cost, "VIP table")
	c.vip = int(c.vip) + 1
	return "Velvet booth installed (%d of %d)." % [int(c.vip), maxt]


static func set_pkg(b: Dictionary, id: String, d: int) -> void:
	var c := club(b, id)
	c.pkg = clampi(int(c.pkg) + d, 0, VIP_PKG.size() - 1)


# ---------- DJs ----------

static func dj_fee(b: Dictionary, id: String, dj: String) -> int:
	var d := djdef(dj)
	var f: int = Fees_for(int(d.fame))
	var c := club(b, id)
	if c.contract.get(dj, 0) > 0:
		f = roundi(f * 1.0)  # contract rate is flat; the cost is exclusivity and its length
	return Fronts.px(b, f)


static func Fees_for(fame: int) -> int:
	return int(FEES[fame])


static func book(b: Dictionary, id: String, slot: String, dj: String) -> String:
	var c := club(b, id)
	if dj != "" and (dj in c.slots.values() or _poached_by_rival(b, dj)):
		return "That act is already booked or has a rival's contract."
	c.slots[slot] = dj
	if dj == "":
		return "Slot left to the jukebox."
	var d := djdef(dj)
	var gm := genre_mult(c, d)
	return "%s booked for %s nights. %s" % [d.name, "weekend" if slot == "wend" else "weeknight", "Their sound fits your room." if gm > 1.0 else ("Their sound clashes with the room." if gm < 1.0 else "Their sound is neutral.")]


static func _poached_by_rival(b: Dictionary, dj: String) -> bool:
	for id in rivals(b):
		if club(b, id).get("rdj", "") == dj:
			return true
	return false


static func genre_mult(c: Dictionary, d: Dictionary) -> float:
	return 1.3 if d.genre == c.genre else 0.6


static func draw_of(c: Dictionary, dj: String) -> float:
	if dj == "":
		return 0.0
	var d := djdef(dj)
	var base: float = float(d.fame) * 5.0 * genre_mult(c, d)
	var wk: int = int(c.dj_wk.get(dj, 0))
	base *= 1.0 - minf(0.5, 0.06 * wk)
	if c.contract.get(dj, 0) > 0:
		base *= 1.0
	return base


static func contract(b: Dictionary, game: Node, id: String, dj: String) -> String:
	var c := club(b, id)
	var d := djdef(dj)
	var cost: int = dj_fee(b, id, dj) * 8
	if game.money < cost:
		return "Locking up %s for four weeks costs $%s." % [d.name, Retro.fmt(int(cost))]
	game._cash(-cost, "Contract: " + d.name)
	c.contract[dj] = 28
	return "%s is yours exclusively for 4 weeks. No rival can poach them." % d.name


# ---------- the night ----------

static func crowd(c: Dictionary) -> Dictionary:
	var out: Dictionary = {}
	var tot := 0.0
	for k in ARCH:
		var w: float = float(ARCH[k].w)
		match int(c.strict):
			1:
				if k in ["students", "dockers", "soldiers"]:
					w *= 0.5
			2:
				if k in ["students", "dockers", "soldiers"]:
					w *= 0.1
				elif k == "regulars":
					w *= 0.5
				elif k in ["rich", "influencers", "celebs"]:
					w *= 1.8
		if c.dress:
			if k == "dockers":
				w *= 0.5
			elif k == "students":
				w *= 0.6
		out[k] = w
		tot += w
	for k in out:
		out[k] = out[k] / tot
	return out


static func fill_of(c: Dictionary) -> float:
	return 0.15 + 0.0085 * float(c.buzz)


static func bouncer_cut(c: Dictionary) -> float:
	var cut := 0.0
	for bn in c.bouncers:
		cut += 0.08 + 0.01 * (float(bn.str) + float(bn.eyes)) / 2.0
	return minf(0.55, cut)


static func weekend(game: Node) -> bool:
	return int(game.day) % 7 in [5, 6]


static func wholesale(b: Dictionary, drink: String) -> float:
	var s := st(b)
	if not s.has("wh"):
		s.wh = {}
	return float(s.wh.get(drink, 1.0))


static func night(b: Dictionary, game: Node, id: String, rng: RandomNumberGenerator) -> Dictionary:
	var c := club(b, id)
	var def: Dictionary = CLUBS[id]
	var rep := {"closed": false, "net": 0, "notes": []}
	if int(c.shut) >= int(game.day):
		rep.closed = true
		rep.notes.append("Closed. Doors chained.")
		c.buzz = maxf(0.0, float(c.buzz) - 6.0)
		return rep
	var we := weekend(game)
	var slot: String = "wend" if we else "week"
	var dj: String = c.slots[slot]
	var notes: Array = rep.notes
	# DJ shows up?
	var dj_ok := dj != ""
	if dj_ok:
		var d := djdef(dj)
		if rng.randf() * 100.0 > float(d.rel):
			dj_ok = false
			c.buzz = maxf(0.0, float(c.buzz) - 12.0)
			notes.append("%s didn't show. The room felt it (-12 Buzz)." % d.name)
		else:
			c.dj_wk[dj] = c.dj_wk.get(dj, 0)
	var draw := draw_of(c, dj) * (1.0 if we else 0.5) if dj_ok else 0.0
	# crowd
	var mix := crowd(c)
	var cap := int(def.cap)
	var heads := float(cap) * clampf(fill_of(c), 0.1, 1.0)
	if int(c.strict) == 1:
		heads *= 0.88
	elif int(c.strict) == 2:
		heads *= 0.7
	if c.dress:
		heads *= 0.92
	heads *= 1.0 - 0.1 * float(c.cover)
	if we:
		heads *= 1.2
	var draw_pre: float = draw_of(c, dj) * (1.0 if we else 0.5) if dj != "" else 0.0
	heads *= 1.0 + draw_pre / 70.0
	heads = minf(heads, float(cap))
	var lic: Dictionary = LICENCES[int(c.lic)]
	var exclus := 0.0
	var spend_mult := 0.0
	var trouble := 0.0
	var crowd_buzz := 0.0
	for k in mix:
		var a: Dictionary = ARCH[k]
		spend_mult += float(mix[k]) * float(a.spend)
		crowd_buzz += float(mix[k]) * float(a.buzz)
		trouble += float(mix[k]) * float(a.trouble)
	if int(c.strict) == 2:
		exclus = 4.0
	if c.dress:
		exclus += 1.0
	# service
	var served := float(int(c.bartenders) * SERVE_PER_BARTENDER)
	var service := minf(1.0, served / maxf(heads, 1.0))
	if service < 0.85:
		notes.append("Bar slammed: only %d%% of the crowd got served." % roundi(service * 100.0))
	# bar
	var bar_rev := 0.0
	var bar_cost := 0.0
	var stock_out := _stock_out(b, c, rng)
	if stock_out != "":
		notes.append(stock_out)
	var sup: Dictionary = SUPPLIERS[c.supplier]
	var spend_k: float = BASE_SPEND * float(def.spend) * spend_mult * service * (0.7 + 0.008 * float(c.buzz))
	if not stock_out.is_empty():
		spend_k *= 0.55
	for k in DRINKS:
		var dk: Dictionary = DRINKS[k]
		var ratio: float = PRICE_TIERS[int(c.tier[k])]
		var el: float = float(dk.el) * 10.0 * (ratio - 1.0)
		var units: float = heads * spend_k * float(dk.share) * (1.0 - el) * 1.4
		var unit_price: float = float(dk.price) * ratio * (1.0 - (0.2 if int(c.war) > 0 else 0.0))
		bar_rev += units * unit_price
		bar_cost += units * float(dk.price) * (1.0 - float(dk.margin)) * wholesale(b, k) * float(sup.cost)
	# cover
	var cover_rev := heads * float(c.cover) * COVER_STEP * (1.2 if we else 1.0)
	# vip
	var vip_rev := 0.0
	if int(c.vip) > 0:
		var occ := clampf((float(c.buzz) - 25.0) / 70.0 + (0.15 if we else 0.0), 0.0, 1.0)
		vip_rev = float(c.vip) * occ * float(VIP_PKG[int(c.pkg)]) * float(def.spend) * 1.0
		if int(c.pkg) >= 3 and float(c.buzz) < 60.0:
			vip_rev *= 0.5
	var rev := (bar_rev + cover_rev + vip_rev) * float(lic.inc)
	# costs
	var wages := float(c.bouncers.size() * BOUNCER_NIGHT + int(c.bartenders) * BARTENDER_NIGHT)
	var fee := 0.0
	if dj_ok:
		fee = float(dj_fee(b, id, dj))
	elif dj != "":
		fee = 0.0
	var upkeep := float(def.rent + int(lic.week)) / 7.0
	var cost := bar_cost + wages + fee + upkeep
	# trouble
	var tr := trouble * (1.0 - bouncer_cut(c)) * (1.5 if service < 0.85 else 1.0)
	if int(c.war) > 0:
		tr *= 1.4
	var damage := 0.0
	if rng.randf() < minf(0.9, tr * 3.0):
		damage = heads * 0.5 * (0.5 + rng.randf())
		notes.append("Scuffle at the bar. Damage and a lost tab: $%s." % Retro.fmt(int(roundi(damage))))
	cost += damage
	# buzz
	var target := 45.0 + draw + crowd_buzz + exclus + (4.0 if int(c.bouncers.size()) >= 2 else 0.0)
	target += (3.0 if we else 0.0)
	if stock_out != "":
		c.buzz = maxf(0.0, float(c.buzz) - 8.0)
	var decay := DECAY * float(def.decay)
	var pre: float = float(c.buzz)
	c.buzz = clampf(pre + (target - pre) * 0.3 - decay, 0.0, 100.0)
	if float(c.buzz) < 25.0:
		c.dead = int(c.dead) + 1
	else:
		c.dead = 0
	# noise
	var noise := heads / 120.0 * float(lic.noise) * (0.4 if c.sound else 1.0) * (1.0 + 0.5 * draw / 20.0)
	c.complaints = float(c.get("complaints", 0.0)) + noise
	if float(c.complaints) >= 10.0:
		var fine: int = Fronts.px(b, 600)
		game._cash(-mini(fine, game.money), "Noise fine")
		c.complaints = 0.0
		notes.append("NOISE: the neighbours won. $%s fine." % Retro.fmt(int(fine)))
	elif float(c.complaints) >= 5.0 and not c.get("warned", false):
		c.warned = true
		notes.append("NOISE: a patrol car sits outside. Five complaints this week. Soundproofing or an earlier closing would help.")
	var net := rev - cost
	game._cash(roundi(net), "Nightclub: " + str(def.name))
	rep.net = roundi(net)
	rep.rev = roundi(rev)
	rep.heads = roundi(heads)
	rep.draw = roundi(draw)
	rep.dj = dj if dj_ok else ""
	rep.buzz = float(c.buzz)
	rep.pre = pre
	rep.bar = roundi(bar_rev)
	rep.vip = roundi(vip_rev)
	rep.fee = roundi(fee)
	c.last = {"net": rep.net, "heads": rep.heads, "day": game.day, "rev": rep.rev}
	c.hist.append(rep.net)
	c.hist = c.hist.slice(-7)
	if dj_ok and dj != "":
		c.dj_wk[dj] = int(c.dj_wk.get(dj, 0))
	if float(c.buzz) >= 90.0 and pre < 90.0:
		notes.append("%s is The Place. The line wraps the block." % def.name)
	return rep


static func _stock_out(b: Dictionary, c: Dictionary, rng: RandomNumberGenerator) -> String:
	var s := st(b)
	var sh: Dictionary = s.get("shock", {})
	if not sh.is_empty() and int(sh.days) > 0 and c.supplier == "legit" and sh.kind in ["strike", "seizure"]:
		return "No beer came in. The %s has the docks shut, and the taps ran dry." % ("dock strike" if sh.kind == "strike" else "customs seizure")
	var risk: float = float(SUPPLIERS[c.supplier].risk)
	if rng.randf() < risk:
		return "Bad batch from the %s. Half the bar was pulled." % str(SUPPLIERS[c.supplier].name).to_lower()
	return ""


# ---------- daily / weekly ----------

static func end_day(b: Dictionary, game: Node, rng: RandomNumberGenerator) -> String:
	var s := st(b)
	if s.clubs.is_empty():
		return ""
	var out: Array = []
	_markets(b, game, rng)
	var mains := mine(b)
	for id in s.clubs:
		if not id in mains:
			Fronts.set_external_wash(b, "club_" + str(id), 0) # a sold or lost club washes nothing
	for id in mains:
		var c: Dictionary = s.clubs[id]
		var rep := night(b, game, id, rng)
		if rep.closed:
			out.append("%s stays shut." % CLUBS[id].name)
			continue
		var line := "%s: %s night, %d heads, net %s$%s. Buzz %d (%s)." % [CLUBS[id].name, "weekend" if weekend(game) else "weeknight", int(rep.heads), "-" if int(rep.net) < 0 else "", Retro.fmt(absi(int(rep.net))), roundi(float(rep.buzz)), tier_word(float(rep.buzz))]
		out.append(line)
		for n in rep.notes:
			out.append(n)
		for k in c.contract.keys():
			c.contract[k] = int(c.contract[k]) - 1
			if int(c.contract[k]) <= 0:
				c.contract.erase(k)
		Fronts.set_external_wash(b, "club_" + id, roundi(float(c.buzz) * 18.0) if int(c.shut) < int(game.day) else 0)
		var inc := _incident(b, game, id, rng)
		if inc != "":
			out.append(inc)
	if not mains.is_empty():
		var main: String = s.sel if s.sel in mains else mains[0]
		var mc: Dictionary = s.clubs[main]
		Backroom.set_club(b, main, CLUBS[main].name, float(mc.buzz), int(CLUBS[main].cap))
	_rivals_day(b, game, rng, out)
	if int(s.get("pending", {}).size()) == 0 and not mains.is_empty():
		_maybe_door(b, game, rng)
	return "\n".join(out)


static func _markets(b: Dictionary, game: Node, rng: RandomNumberGenerator) -> void:
	var s := st(b)
	if not s.has("wh"):
		s.wh = {}
	if int(game.day) % 7 == 0 or s.wh.is_empty():
		for k in DRINKS:
			var v: float = float(s.wh.get(k, 1.0))
			v = clampf(v * (1.0 + rng.randf_range(-0.08, 0.08)) + (1.0 - v) * 0.1, 0.7, 1.6)
			s.wh[k] = v
	var sh: Dictionary = s.get("shock", {})
	if not sh.is_empty():
		sh.days = int(sh.days) - 1
		if int(sh.days) <= 0:
			s.erase("shock")
			log_line(b, "Day %d: the wholesale market calms down." % game.day)
	elif rng.randf() < 0.03:
		var kinds := ["strike", "seizure", "harvest"]
		var k: String = kinds[rng.randi() % 3]
		s.shock = {"kind": k, "days": 4 + rng.randi() % 3}
		for d in DRINKS:
			s.wh[d] = float(s.wh[d]) * (0.82 if k == "harvest" else 1.25)
		log_line(b, "Day %d: %s moves the wholesale market." % [game.day, {"strike": "A dock strike", "seizure": "A customs seizure", "harvest": "A bumper harvest"}[k]])


static func price_trend(b: Dictionary) -> String:
	var tot := 0.0
	for k in DRINKS:
		tot += wholesale(b, k)
	var avg := tot / 5.0
	return "Cheap" if avg < 0.92 else ("Normal" if avg < 1.1 else ("Dear" if avg < 1.3 else "Shortage"))


static func week(b: Dictionary, game: Node, rng: RandomNumberGenerator) -> String:
	var s := st(b)
	if s.clubs.is_empty():
		return ""
	var out: Array = []
	for id in mine(b):
		var c: Dictionary = s.clubs[id]
		c.complaints = maxf(0.0, float(c.complaints) - 5.0)
		c.warned = false
		for dj in c.slots.values():
			if dj != "":
				c.dj_wk[dj] = int(c.dj_wk.get(dj, 0)) + 1
		for k in c.dj_wk.keys():
			if not k in c.slots.values():
				c.dj_wk[k] = maxi(0, int(c.dj_wk[k]) - 2)
		var tot := 0
		for n in c.hist:
			tot += int(n)
		out.append("%s: %s over the week's last %d nights." % [CLUBS[id].name, ("+$" if tot >= 0 else "-$") + Retro.fmt(absi(tot)), c.hist.size()])
		c.war = maxi(0, int(c.war) - 1)
	return "\n".join(out)


# ---------- incidents and door moments ----------

const DECK := [
	{"id": "fire", "title": "Fire alarm", "text": "Somebody pulled the alarm. 200 drunks on the sidewalk, and a fire marshal who likes a bribe.",
		"opts": [{"t": "Pay the marshal $400", "cash": -400, "buzz": 0}, {"t": "Make a speech, give free drinks", "cash": -250, "buzz": 4}, {"t": "Let him write you up", "cash": -900, "buzz": -2}]},
	{"id": "viral", "title": "Photo in the paper", "text": "A columnist took a photo of a famous actor dancing on your bar. Everybody wants in.",
		"opts": [{"t": "Frame it, put it by the door", "cash": -100, "buzz": 9}, {"t": "Sell the photo to the tabloids", "cash": 600, "buzz": 3}]},
	{"id": "review", "title": "Bad review", "text": "The critic says your martinis taste like lighter fluid.",
		"opts": [{"t": "Comp him a bottle", "cash": -300, "buzz": 0}, {"t": "Throw a retort ad in the paper", "cash": -450, "buzz": 5}, {"t": "Ignore it", "cash": 0, "buzz": -5}]},
	{"id": "ids", "title": "Fake IDs", "text": "Your doorman caught three kids with IDs that spell 'Pennsylvania' wrong.",
		"opts": [{"t": "Kick them out", "cash": 0, "buzz": 0}, {"t": "Call their parents (a great story)", "cash": 0, "buzz": 3}, {"t": "Let them in, quietly", "cash": 200, "buzz": 0, "exp": 3}]},
	{"id": "vinnie", "title": "Cousin Vinnie wants to DJ", "text": "Cousin Vinnie arrives with a crate of eight-tracks, all Perry Como. 'Trust me,' he says.",
		"opts": [{"t": "Give him ten minutes at 1am", "cash": 0, "buzz": -4, "story": "The floor cleared. Vinnie called it avant-garde."}, {"t": "Gently decline", "cash": 0, "buzz": 0}, {"t": "Put him on the roof", "cash": 0, "buzz": 2, "story": "Seventy people on the roof in a lightning storm. Legendary."}]},
	{"id": "tip", "title": "Raid tip-off", "text": "A cop at the bar whispers: the vice squad is coming Friday.",
		"opts": [{"t": "Thank him ($500)", "cash": -500, "buzz": 0, "exp": -10}, {"t": "Ignore", "cash": 0, "buzz": 0, "exp": 5}]},
	{"id": "power", "title": "Power cut", "text": "The whole block goes dark during the headline act.",
		"opts": [{"t": "Candles, acoustic set", "cash": -100, "buzz": 5}, {"t": "Send everyone home, refund covers", "cash": -800, "buzz": -3}]},
	{"id": "safe", "title": "Stolen safe", "text": "Somebody walked out the back with the small safe. The doorman swears he saw nothing.",
		"opts": [{"t": "Ask around the family ($600)", "cash": -600, "buzz": 0, "story": "The safe is back by morning, with an apology note."}, {"t": "Eat the loss", "cash": -1200, "buzz": 0}]},
	{"id": "bachelor", "title": "Bachelor party", "text": "Eight men in matching shirts want the whole upstairs, and a cake that does not stay in the cake.",
		"opts": [{"t": "Full package", "cash": 900, "buzz": 3}, {"t": "Politely refuse", "cash": 0, "buzz": 0}]},
	{"id": "private", "title": "Famous guest wants privacy", "text": "A movie star asks for the quiet table and no photographers.",
		"opts": [{"t": "Rope off a table, free bottle", "cash": -200, "buzz": 8}, {"t": "Make him wait with the rest", "cash": 0, "buzz": -2}]},
]


static func _incident(b: Dictionary, game: Node, id: String, rng: RandomNumberGenerator) -> String:
	var s := st(b)
	if not s.pending.is_empty() or rng.randf() > 0.18:
		return ""
	var e: Dictionary = DECK[rng.randi() % DECK.size()]
	s.pending = {"id": e.id, "club": id, "title": e.title + " at " + CLUBS[id].name, "text": e.text, "opts": e.opts}
	return "DECISION waiting in the Nightlife tab: " + e.title + "."


static func _maybe_door(b: Dictionary, game: Node, rng: RandomNumberGenerator) -> void:
	pass


static func decide(b: Dictionary, game: Node, i: int) -> String:
	var s := st(b)
	if s.pending.is_empty():
		return ""
	var e: Dictionary = s.pending
	var o: Dictionary = e.opts[clampi(i, 0, e.opts.size() - 1)]
	var c: Dictionary = club(b, e.club)
	if int(o.get("cash", 0)) != 0:
		game._cash(int(o.cash), e.title)
	c.buzz = clampf(float(c.buzz) + float(o.get("buzz", 0)), 0.0, 100.0)
	if o.has("exp"):
		Backroom.st(b).exp = clampf(float(Backroom.st(b).exp) + float(o.exp), 0.0, 100.0)
	s.pending = {}
	return str(o.get("story", "Done.")) + (" (Buzz %+d)" % int(o.get("buzz", 0)) if int(o.get("buzz", 0)) != 0 else "")


# ---------- rivals ----------

static func rival_name(id: String) -> String:
	return str(CLUBS[id].rival.name)


static func ladder_word(n: int) -> String:
	return ["", "Cold war", "Price war", "Poaching", "Sabotage", "Open violence"][clampi(n, 1, 5)]


static func _rivals_day(b: Dictionary, game: Node, rng: RandomNumberGenerator, out: Array) -> void:
	var s := st(b)
	for id in rivals(b):
		var r: Dictionary = s.clubs[id]
		var tgt := 45.0 + 4.0 * float(CLUBS[id].decay) + float(s.ladder) * 2.0
		r.buzz = clampf(float(r.buzz) + (tgt - float(r.buzz)) * 0.06 + rng.randf_range(-3.0, 3.0), 5.0, 98.0)
		if int(r.war) > 0 and int(game.day) % 7 == 0:
			pass
	if int(game.day) % 7 != 3 or rivals(b).is_empty() or mine(b).is_empty():
		return
	# weekly rival action
	var ids := rivals(b)
	var rid: String = ids[rng.randi() % ids.size()]
	var style: String = CLUBS[rid].rival.style
	var me: String = s.sel if s.sel in mine(b) else mine(b)[0]
	var mc: Dictionary = s.clubs[me]
	var lad: int = int(s.ladder)
	var nm: String = rival_name(rid)
	var net_worth: int = int(game.money)
	var pool: Array = ["smear"]
	if lad >= 2 or style == "brawler":
		pool.append("price")
	if lad >= 3 or style == "legal":
		pool.append("poach")
	if lad >= 4 and style != "legal":
		pool.append("sabotage")
	if style == "copycat":
		pool.append("copy")
	if style == "legal":
		pool.append("legal")
	if int(mc.dead) >= 14 and rng.randf() < 0.5:
		pool = ["takeover"]
	var act: String = pool[rng.randi() % pool.size()]
	if rng.randf() < 0.25 and act != "takeover":
		return
	match act:
		"smear":
			mc.buzz = maxf(0.0, float(mc.buzz) - 10.0)
			out.append("RIVAL: %s's people are telling everyone your gin is watered. -10 Buzz." % nm)
		"price":
			mc.war = 2
			out.append("PRICE WAR: %s drops every drink 20%% for two weeks. Your crowd drifts, your drink prices feel it." % nm)
			s.ladder = mini(5, lad + 1)
		"poach":
			var slot := "wend"
			var dj: String = mc.slots[slot]
			if dj != "" and not mc.contract.has(dj) and rng.randf() < 0.7:
				s.pending_poach = {"club": me, "slot": slot, "dj": dj, "rival": rid}
				out.append("POACH: %s offered %s double to play at their place. Counter-offer in the Nightlife tab." % [nm, djdef(dj).name])
			else:
				out.append("RIVAL: %s sent a scout to your door. Nobody got poached this week." % nm)
			s.ladder = mini(5, lad + 1)
		"sabotage":
			var msg := Backroom.rival_hit(b, game, "sabotage") if Backroom.built(b) else ""
			mc.shut = int(game.day) + 1
			game.press("turf", "Sabotage at a Nightclub")
			out.append("SABOTAGE: someone cut the sound system at %s. Closed tonight. %s" % [CLUBS[me].name, msg])
			s.ladder = mini(5, lad + 1)
		"copy":
			var dj2: String = mc.slots["wend"]
			if dj2 != "":
				out.append("COPYCAT: %s booked a lookalike of %s. Your draw is down 3 Buzz." % [nm, djdef(dj2).name])
				mc.buzz = maxf(0.0, float(mc.buzz) - 3.0)
		"legal":
			var fine: int = Fronts.px(b, 700)
			game._cash(-mini(fine, game.money), "Legal harassment")
			out.append("LEGAL: %s's lawyer filed a noise petition. $%s in legal fees." % [nm, Retro.fmt(int(fine))])
		"takeover":
			var offer := roundi(float(price_of(b, me)) * 0.5)
			s.pending_offer = {"club": me, "rival": rid, "offer": offer}
			out.append("TAKEOVER BID: %s offers $%s for %s. Decide in the Nightlife tab." % [nm, Retro.fmt(offer), CLUBS[me].name])
	log_line(b, "Day %d: %s (%s)." % [game.day, out[out.size() - 1].substr(0, 60), ladder_word(int(s.ladder))])


static func counter_poach(b: Dictionary, game: Node, accept: bool) -> String:
	var s := st(b)
	var p: Dictionary = s.get("pending_poach", {})
	if p.is_empty():
		return ""
	s.erase("pending_poach")
	var c := club(b, p.club)
	var d := djdef(p.dj)
	if accept:
		var cost: int = dj_fee(b, p.club, p.dj) * 4
		if game.money < cost:
			return "You can't afford the counter-offer ($%s)." % Retro.fmt(int(cost))
		game._cash(-cost, "Counter-offer: " + d.name)
		return "%s stays. It cost $%s and you've made a point." % [d.name, Retro.fmt(int(cost))]
	c.slots[p.slot] = ""
	c.gone.append(p.dj)
	club(b, p.rival).rdj = p.dj
	return "%s walks to the rival club. Your weekend slot is empty." % d.name


static func answer_offer(b: Dictionary, game: Node, accept: bool) -> String:
	var s := st(b)
	var o: Dictionary = s.get("pending_offer", {})
	if o.is_empty():
		return ""
	s.erase("pending_offer")
	if not accept:
		s.ladder = mini(5, int(s.ladder) + 1)
		return "You tell them where to put the offer. The ladder climbs a rung."
	var c := club(b, o.club)
	c.owner = "rival"
	game._cash(int(o.offer), "Sold " + CLUBS[o.club].name)
	return "You sold %s. A fresh start, with a cheque." % CLUBS[o.club].name


## Player moves against a rival club.
static func attack(b: Dictionary, game: Node, rid: String, how: String, rng: RandomNumberGenerator) -> String:
	var r := club(b, rid)
	if r.is_empty() or r.owner != "rival":
		return ""
	var nm := rival_name(rid)
	var s := st(b)
	match how:
		"rumour":
			if game.money < 300:
				return "A rumour costs $300 in drinks for the right people."
			game._cash(-300, "Whisper campaign")
			r.buzz = maxf(5.0, float(r.buzz) - (14.0 if CLUBS[rid].rival.style == "copycat" else 8.0))
			return "The rumour about %s's kitchen is all over town. Their Buzz drops." % nm
		"poach":
			if game.money < 1200:
				return "Poaching a regular act costs $1200 in sweeteners."
			game._cash(-1200, "Poach rival act")
			r.buzz = maxf(5.0, float(r.buzz) - 6.0)
			s.ladder = mini(5, int(s.ladder) + 1)
			return "You stole their Thursday act. %s will remember it." % nm
		"sabotage":
			if game.money < 2000:
				return "A sabotage crew costs $2000."
			game._cash(-2000, "Sabotage")
			s.ladder = mini(5, int(s.ladder) + 1)
			r.buzz = maxf(5.0, float(r.buzz) - 18.0)
			game.press("turf", "Sabotage at a Nightclub")
			return "%s's sign short-circuits during the Saturday rush. The ladder climbs." % nm
		"peace":
			if game.money < 1500:
				return "A peace dinner costs $1500."
			game._cash(-1500, "Peace dinner")
			s.ladder = maxi(1, int(s.ladder) - 1)
			return "You eat a very awkward dinner with %s. Things cool a step." % nm
	return ""


static func empire(b: Dictionary) -> bool:
	return mine(b).size() >= 3
