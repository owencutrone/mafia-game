class_name Backroom
extends RefCounted
## Part 2: the nightclub's back room. Private high-stakes poker, dealing out of the VIP crowd, the till as a
## laundry, a lounge for bribed officials and blackmail, and the risks (exposure, raids, undercover cops, rats).
## Pure rules. State is JSON-safe in Fronts.st(b).bk. UI: scripts/ui/backroom_panel.gd (Fronts & Law > Back room).
## Club core interface: the club builder calls Backroom.set_club(b, id, name, buzz, cap) each night (Buzz 0-100).
## Until then the owned "nightclub" front stands in (buzz 40 + 8 per upgrade). Rival hooks: rival_hit().
## Numbers follow design/money-scale.md ($2,000 is the top bet; a back room pays back in about 3 months).

const PRICE := 400000
const STAKES := {
	"off": {"name": "No game", "buy": 0, "players": 0, "rake": 0.0, "odds": 0.0, "exp": 0.0, "buzz": 0},
	"friendly": {"name": "Friendly game ($1,000 buy-in)", "buy": 1000, "players": 3, "rake": 0.05, "odds": 1.0, "exp": 1.5, "buzz": 0},
	"high": {"name": "High stakes ($3,000 buy-in)", "buy": 3000, "players": 4, "rake": 0.07, "odds": 0.5, "exp": 3.5, "buzz": 35},
	"whale": {"name": "Whale table ($12,000 buy-in)", "buy": 12000, "players": 3, "rake": 0.08, "odds": 0.2, "exp": 6.0, "buzz": 50},
}
const DEAL_GOODS := {"pills": "Pills", "powder": "The powder"}
const DEAL_MARKUP := 1.5
const DEALER_HIRE := 1500
const DEALER_WEEK := 400
const BOUNCER_HIRE := 1000
const BOUNCER_WEEK := 450
const MAX_DEALERS := 3
const MAX_BOUNCERS := 3
const UPGRADES := {
	"sound": {"name": "Soundproofing", "price": 75000, "tip": "Thick walls: exposure falls 2 extra a night."},
	"cameras": {"name": "Door cameras", "price": 55000, "tip": "Spots undercover cops 7 times in 10."},
	"lounge": {"name": "Private lounge", "price": 105000, "tip": "Where officials drink free and VIPs say too much. Unlocks blackmail."},
}
const TILL := {
	"honest": {"name": "Honest till", "mult": 1.0, "scr": 0.0},
	"padded": {"name": "Padded till (+50% room)", "mult": 1.5, "scr": 0.5},
	"stuffed": {"name": "Stuffed till (double room)", "mult": 2.0, "scr": 1.4},
}
const WASH_PER_BUZZ := 60 # dollars of washing room per Buzz point a day
const FLIP_WEEK := 0.04 # a dealer turns informant, per dealer per week
const DIRT_SQUEEZE := [3000, 9000]


static func st(b: Dictionary) -> Dictionary:
	var f := Fronts.st(b)
	if not f.has("bk"):
		f.bk = {"built": false, "exp": 10.0, "stakes": "off", "good": "off", "dealers": 0, "bouncers": 0, "up": [], "till": "honest",
			"shut": -1, "dirt": 0, "informant": false, "ucover": -1, "spotted": false, "tip": false, "club": {}, "last": "",
			"earned": 0, "raids": 0, "wk": {"rake": 0, "deal": 0, "wages": 0}}
	return f.bk


## The club the back room hangs off. {} if you have none.
static func club(b: Dictionary) -> Dictionary:
	var k: Dictionary = st(b).club
	if not k.is_empty():
		return k
	for id in Fronts.owned(b):
		if id == "nightclub":
			var f: Dictionary = Fronts.st(b).fronts[id]
			return {"id": "nightclub", "name": f.name, "buzz": 40 + 8 * (int(f.lvl) - 1), "cap": Fronts.cap_of(b, id)}
	return {}


static func set_club(b: Dictionary, id: String, nm: String, buzz: float, cap: int) -> void:
	st(b).club = {"id": id, "name": nm, "buzz": clampf(buzz, 0.0, 100.0), "cap": cap}


static func offered(b: Dictionary) -> bool:
	return not club(b).is_empty()


static func built(b: Dictionary) -> bool:
	return bool(st(b).built)


static func has_up(b: Dictionary, id: String) -> bool:
	return id in st(b).up


static func is_shut(b: Dictionary, game: Node) -> bool:
	return int(st(b).shut) >= game.day


static func exposure_word(b: Dictionary) -> String:
	var e: float = st(b).exp
	return "Low" if e < 20 else ("Medium" if e < 45 else ("High" if e < 70 else "Very high"))


static func _officials(b: Dictionary) -> int:
	var n := 0
	for id in ["sergeant", "inspector", "detective"]:
		if Legal.official(b, id):
			n += 1
	return n


static func raid_chance(b: Dictionary, game: Node) -> float:
	var s := st(b)
	if PerroBiz.quiet(b):
		return 0.0
	var p := 0.02 + float(s.exp) * 0.004 + float(b.heat) * 0.002 - 0.01 * float(_officials(b))
	if s.informant:
		p += 0.04
	if int(s.ucover) >= game.day and not s.spotted:
		p *= 2.0
	if s.tip:
		return 1.0
	return clampf(p, 0.0, 0.9)


static func raid_word(b: Dictionary, game: Node) -> String:
	var p := raid_chance(b, game)
	return "Low" if p < 0.06 else ("Medium" if p < 0.12 else ("High" if p < 0.25 else "Very high"))


static func build(b: Dictionary, game: Node) -> String:
	var s := st(b)
	if not offered(b):
		return "You need a nightclub first."
	if s.built:
		return "You already have a back room."
	var cost := Fronts.px(b, PRICE)
	if game.money < cost:
		return "A back room costs $%s." % Retro.fmt(int(cost))
	game._cash(-cost, "Built the back room")
	s.built = true
	return "A steel door behind the coat check. The back room is open for business."


static func buy_up(b: Dictionary, game: Node, id: String) -> String:
	var s := st(b)
	if not s.built or id in s.up:
		return "Not available."
	var cost := Fronts.px(b, int(UPGRADES[id].price))
	if game.money < cost:
		return "%s costs $%s." % [UPGRADES[id].name, Retro.fmt(int(cost))]
	game._cash(-cost, UPGRADES[id].name)
	s.up.append(id)
	return "%s installed." % UPGRADES[id].name


static func set_stakes(b: Dictionary, id: String) -> String:
	var s := st(b)
	if int(STAKES[id].buzz) > int(club(b).get("buzz", 0)):
		return "Nobody rich enough comes to a club this dead (needs Buzz %d)." % int(STAKES[id].buzz)
	s.stakes = id
	return "Back room game: %s." % STAKES[id].name


static func set_good(b: Dictionary, g: String) -> String:
	var s := st(b)
	if g != "off" and int(s.dealers) == 0:
		return "Hire a dealer first."
	s.good = g
	return "Dealing: %s." % ("stopped" if g == "off" else DEAL_GOODS[g])


static func set_till(b: Dictionary, id: String) -> String:
	st(b).till = id
	return TILL[id].name + "."


static func hire(b: Dictionary, game: Node, what: String) -> String:
	var s := st(b)
	var key: String = "dealers" if what == "dealer" else "bouncers"
	var mx := MAX_DEALERS if what == "dealer" else MAX_BOUNCERS
	var cost := Fronts.px(b, DEALER_HIRE if what == "dealer" else BOUNCER_HIRE)
	if not s.built:
		return "Build the back room first."
	if int(s[key]) >= mx:
		return "You have all the %ss the room can hide." % what
	if game.money < cost:
		return "That costs $%s." % Retro.fmt(int(cost))
	game._cash(-cost, "Hired a " + what)
	s[key] = int(s[key]) + 1
	Audio.hire_bell()
	return "Hired a %s (wage $%s a week)." % [what, Retro.fmt(int(Fronts.px(b, DEALER_WEEK if what == "dealer" else BOUNCER_WEEK)))]


static func fire(b: Dictionary, what: String) -> String:
	var s := st(b)
	var key: String = "dealers" if what == "dealer" else "bouncers"
	if int(s[key]) <= 0:
		return "None to let go."
	s[key] = int(s[key]) - 1
	if key == "dealers" and int(s.dealers) == 0:
		s.good = "off"
	Audio.fire_thud()
	return "Let a %s go." % what


## Take n boxes of g out of the hideout stock. Returns how many were taken.
static func _take(b: Dictionary, g: String, n: int) -> int:
	var got := 0
	for l in b.lots:
		if l.good == g and got < n:
			var t := mini(int(l.qty), n - got)
			l.qty = int(l.qty) - t
			got += t
	b.lots = b.lots.filter(func(l): return int(l.qty) > 0)
	return got


static func till_cap(b: Dictionary) -> int:
	var k := club(b)
	if k.is_empty() or not built(b):
		return 0
	return roundi(float(k.buzz) * WASH_PER_BUZZ * float(TILL[st(b).till].mult))


## Squeeze a VIP (spends 1 dirt) for cash, or call in a favour (2 dirt) to cool scrutiny.
static func use_dirt(b: Dictionary, game: Node, how: String, rng: RandomNumberGenerator) -> String:
	var s := st(b)
	if not has_up(b, "lounge"):
		return "You need the private lounge."
	var need := 1 if how == "squeeze" else 2
	if int(s.dirt) < need:
		return "You haven't got enough on anyone (dirt %d, need %d)." % [int(s.dirt), need]
	s.dirt = int(s.dirt) - need
	if how == "favour":
		Fronts.add_scrutiny(b, -20.0)
		return "A VIP makes a phone call. Scrutiny drops 20."
	if rng.randf() < 0.25:
		s.exp = minf(100.0, float(s.exp) + 10.0)
		b.heat = float(b.heat) + 6.0
		return "The VIP went straight to a cop friend. He's squeezed you back: heat +6, exposure up."
	var got := roundi(rng.randf_range(DIRT_SQUEEZE[0], DIRT_SQUEEZE[1]) * float(Fronts.st(b).infl))
	game._cash(got, "Hush money from a VIP")
	return "He pays $%s to keep a photograph in a drawer." % Retro.fmt(int(got))


## A rival owner hits you: "tip" sends cops tomorrow, "dealer" beats a dealer so he quits.
static func rival_hit(b: Dictionary, game: Node, kind: String) -> String:
	var s := st(b)
	if not s.built:
		return ""
	if kind == "dealer" and int(s.dealers) > 0:
		s.dealers = int(s.dealers) - 1
		if int(s.dealers) == 0:
			s.good = "off"
		return "A rival's boys put one of your dealers in the hospital. He's done."
	s.tip = true
	return "A rival owner phoned the cops about your back room. Expect a visit."


static func _raid(b: Dictionary, game: Node, rng: RandomNumberGenerator) -> String:
	var s := st(b)
	s.raids = int(s.raids) + 1
	s.tip = false
	var out := "RAID: the cops hit the back room."
	var fine := mini(roundi(float(game.money) * 0.08), 15000)
	if fine > 0:
		game._cash(-fine, "Back room raid fine")
		out += " Fine $%s." % Retro.fmt(int(fine))
	if s.good != "off":
		var lost := _take(b, s.good, 3)
		if lost > 0:
			out += " %d boxes confiscated." % lost
	if int(s.dealers) > 0:
		s.dealers = int(s.dealers) - 1
		out += " A dealer was taken away."
		if int(s.dealers) == 0:
			s.good = "off"
		if not Legal.official(b, "sergeant") and rng.randf() < 0.5:
			out += " " + Legal.open_case(b, game, "dealing narcotics out of a nightclub", 2, "")
	s.shut = game.day + 3
	s.exp = 30.0
	s.informant = false
	var f: Dictionary = Fronts.st(b).fronts.get("nightclub", {})
	if not f.is_empty():
		f.shut = maxi(int(f.shut), game.day + 2)
		out += " The club itself is shut two days."
	b.heat = float(b.heat) + 8.0
	return out


## Daily tick (called from Business.end_day, before Fronts.end_day so the till room is set).
static func end_day(b: Dictionary, game: Node, rng: RandomNumberGenerator) -> String:
	var s := st(b)
	var k := club(b)
	if k.is_empty() or not s.built:
		Fronts.set_external_wash(b, "backroom", 0)
		return ""
	var out: Array = []
	var buzz := float(k.buzz)
	var shut := is_shut(b, game)
	var dexp := -1.0 - (2.0 if has_up(b, "sound") else 0.0) - 0.8 * float(s.bouncers) - 0.7 * float(_officials(b))
	var rake := 0
	var deal := 0
	if not shut:
		var stk: Dictionary = STAKES[s.stakes]
		if s.stakes != "off" and buzz >= float(stk.buzz) and rng.randf() < float(stk.odds):
			var players := float(stk.players) * (0.6 + buzz / 100.0)
			rake = roundi(players * float(stk.buy) * 1.5 * float(stk.rake) * float(Fronts.st(b).infl))
			dexp += float(stk.exp)
			if s.stakes == "whale" and rng.randf() < 0.2:
				var loss := roundi(rng.randf_range(4000, 10000))
				game._cash(-loss, "Whale table: a sore loser")
				out.append("A whale lost big and made a scene. Smoothing it over cost $%s." % Retro.fmt(int(loss)))
				dexp += 4.0
		if s.good != "off" and int(s.dealers) > 0:
			var boxes := _take(b, s.good, int(s.dealers) * (2 if buzz >= 60 else 1))
			if boxes > 0:
				deal = roundi(float(Business.GOODS[s.good].base) * DEAL_MARKUP * boxes)
				b.heat = float(b.heat) + float(Business.GOODS[s.good].heat) * 1.3 * boxes
				dexp += 1.5 * float(int(s.dealers))
				if rng.randf() < 0.04 * float(s.dealers):
					var cut := roundi(float(deal) * 0.15)
					deal -= cut
					out.append("One of your dealers skimmed $%s off the night." % Retro.fmt(int(cut)))
			elif not shut:
				out.append("Your dealers had nothing to sell. Stock the hideout.")
		if rake > 0:
			game._cash(rake, "Back room poker rake")
			s.wk.rake = int(s.wk.rake) + rake
		if deal > 0:
			game._cash(deal, "Back room sales")
			s.wk.deal = int(s.wk.deal) + deal
		if rake + deal > 0:
			s.earned = int(s.earned) + rake + deal
			out.append("Back room: rake $%s, sales $%s." % [Retro.fmt(int(rake)), Retro.fmt(int(deal))])
	# the till
	var cap := 0 if shut else till_cap(b)
	Fronts.set_external_wash(b, "backroom", cap)
	if not shut and float(TILL[s.till].scr) > 0.0:
		Fronts.add_scrutiny(b, float(TILL[s.till].scr))
		dexp += 0.5 if s.till == "stuffed" else 0.0
	# undercover cops
	if int(s.ucover) < game.day and s.exp >= 25.0 and rng.randf() < 0.01 + float(s.exp) / 2500.0:
		s.ucover = game.day + 3
		s.spotted = has_up(b, "cameras") and rng.randf() < 0.7
		out.append("Door camera: that new regular is a cop. Keep it clean for three days." if s.spotted else "Something is off about a new face at the bar. You can't place it.")
	s.exp = clampf(float(s.exp) + dexp, 0.0, 100.0)
	if not shut and rng.randf() < raid_chance(b, game):
		out.append(_raid(b, game, rng))
	s.last = "\n".join(out)
	return s.last


## Weekly: wages, dirt, informants, rival tips.
static func week(b: Dictionary, game: Node, rng: RandomNumberGenerator) -> String:
	var s := st(b)
	if not s.built:
		return ""
	var out: Array = []
	var wages := Fronts.px(b, int(s.dealers) * DEALER_WEEK + int(s.bouncers) * BOUNCER_WEEK)
	if wages > 0:
		game._cash(-wages, "Back room wages")
		s.wk.wages = wages
	if has_up(b, "lounge"):
		s.dirt = mini(6, int(s.dirt) + 1 + (1 if _officials(b) > 0 else 0))
	for i in int(s.dealers):
		if not s.informant and rng.randf() < FLIP_WEEK:
			s.informant = true
			out.append("A rat. Somebody on your payroll is talking to the cops. Find him before they act.")
	if rng.randf() < 0.03 + float(s.exp) / 2500.0:
		out.append(rival_hit(b, game, "tip" if rng.randf() < 0.7 else "dealer"))
	out.append("BACK ROOM WEEK: rake $%s, sales $%s, wages $%s. Exposure: %s." % [Retro.fmt(int(s.wk.rake)), Retro.fmt(int(s.wk.deal)), Retro.fmt(int(wages)), exposure_word(b)])
	s.wk = {"rake": 0, "deal": 0, "wages": 0}
	return "\n".join(out)


## Pay $300 to find and fire the informant (works 6 times in 10; else you let an innocent go).
static func find_rat(b: Dictionary, game: Node, rng: RandomNumberGenerator) -> String:
	var s := st(b)
	if not s.informant:
		return "Nobody's talking to the cops that you know of."
	var cost := Fronts.px(b, 3000)
	if game.money < cost:
		return "A private eye costs $%s." % Retro.fmt(int(cost))
	game._cash(-cost, "Private eye: find the rat")
	if rng.randf() < 0.6:
		s.informant = false
		s.dealers = maxi(0, int(s.dealers) - 1)
		return "Found him. He won't be talking to anyone, and one dealer is gone."
	return "The eye came up empty. The leak is still there."
