class_name Cover
extends RefCounted
## Part 2: staying off the cops' radar in the open world. Disguises, fake plates, switching cars, a safehouse,
## paying cops off mid-chase, and witnesses who name you. Phone > Services > "Cover".
## State: Game.facts.cover = {worn, wear_left, plates_until, safe_until, id_until, known_car, known_until, bribes: [days]}. JSON-safe ints/strings.
## Heat the cops act on is Cover.effective(): raw heat (biz.heat) times a cover factor, so the same heat reads as fewer stars
## when you are disguised, on fake plates, or in a car they do not know. A witness naming you voids the disguise and plates.

const DISGUISES := {
	"cap": {"name": "Cap and shades", "cost": 600, "cover": 0.20, "days": 3, "tip": "Cheap. Cops looking for a face still look twice."},
	"work": {"name": "Workwear and a clipboard", "cost": 1400, "cover": 0.30, "days": 4, "tip": "Nobody stops a man who looks like he is working."},
	"fake_id": {"name": "Wig, glasses and fake ID", "cost": 3800, "cover": 0.45, "days": 5, "tip": "The good one. Passes in daylight."},
}
const PLATES_COST := 900
const PLATES_DAYS := 3
const PLATES_COVER := 0.20
const KNOWN_CAR_DAYS := 2 ## after a chase starts, the cops know your car and plate this long
const KNOWN_CAR_PENALTY := 0.25 ## extra heat factor while you drive the known car
const COVER_MAX := 0.60
const SAFEHOUSE_COST := 1200
const SAFEHOUSE_DAYS := 3
const SAFE_KEEP := 0.78 ## daily heat left in a safehouse (normal is Business.HEAT_KEEP 0.85)
const LOW_KEEP := 0.92 ## extra on top while laying low
const ID_DAYS := 3
const ID_HEAT := 8.0
const CALLOFF_PER_STAR := 2500
const WITNESS_COST := 800
const BRIBE_WINDOW := 7 ## days a bribe counts as recent: each makes the next dearer and riskier


static func st(game: Node) -> Dictionary:
	if not game.facts.has("cover"):
		game.facts["cover"] = {"worn": "", "wear_left": 0, "plates_until": -1, "safe_until": -1, "id_until": -1, "known_car": "", "known_until": -1, "bribes": [], "leads": 0, "inv": 0.0, "named": [], "warrant_until": -1}
	return game.facts.cover


static func identified(game: Node) -> bool:
	return int(st(game).id_until) >= game.day

static func plates_on(game: Node) -> bool:
	return int(st(game).plates_until) >= game.day

static func in_safehouse(game: Node) -> bool:
	return int(st(game).safe_until) >= game.day

static func car_known(game: Node) -> bool:
	var s := st(game)
	return str(s.known_car) != "" and str(s.known_car) == game.vehicle and int(s.known_until) >= game.day

static func disguise_cover(game: Node) -> float:
	var w := str(st(game).worn)
	if w == "" or not DISGUISES.has(w) or identified(game):
		return 0.0
	return float(DISGUISES[w].cover)


## Share of your heat the cops can act on: 1.0 = all of it.
static func factor(game: Node) -> float:
	var c := disguise_cover(game)
	if plates_on(game) and not identified(game):
		c += PLATES_COVER
	c = minf(c, COVER_MAX)
	var f := 1.0 - c
	if car_known(game):
		f += KNOWN_CAR_PENALTY
	if identified(game):
		f += 0.2
	if warrant(game):
		f += 0.15
	f += minf(0.25, bounty(game) / 6000.0) # bounty hunters and cops who want the reward look harder
	return clampf(f, 0.3, 1.5)

static func effective(game: Node, heat: float) -> float:
	return heat * factor(game)


## Chase sight is lost faster in a disguise or after changing cars.
static func lose_rate(game: Node) -> float:
	var r := 1.0 + disguise_cover(game)
	if str(st(game).known_car) != "" and str(st(game).known_car) != game.vehicle and int(st(game).known_until) >= game.day:
		r += 0.4 # you swapped cars since they got your plate
	return r


## Daily heat multiplier on top of Business.HEAT_KEEP.
static func keep_mult(game: Node) -> float:
	var m := 1.0
	if in_safehouse(game):
		m *= SAFE_KEEP / 0.85
	if game.facts.has("biz") and HeatCase.laying_low(game.facts.biz, game):
		m *= LOW_KEEP
	if identified(game):
		m *= 1.08 # a name on a witness statement keeps the heat up
	return m


static func chase_started(game: Node) -> void:
	var s := st(game)
	if not plates_on(game):
		add_lead(game, 1) # a patrol car ran your real plate
	s.known_car = game.vehicle
	s.known_until = game.day + KNOWN_CAR_DAYS


## Once a day (Business.end_day): disguises wear out.
static func end_day(game: Node) -> String:
	var s := st(game)
	var out := ""
	if str(s.worn) != "":
		s.wear_left = int(s.wear_left) - 1
		if int(s.wear_left) <= 0:
			out = "Your %s is worn out." % DISGUISES[s.worn].name.to_lower()
			s.worn = ""
	var inv := _investigate(game)
	if inv != "":
		out = (out + " " + inv).strip_edges()
	var nk: Array = []
	for d in s.named:
		if game.day - int(d) <= BOUNTY_WINDOW:
			nk.append(int(d))
	s.named = nk
	var keep: Array = []
	for d in s.bribes:
		if game.day - int(d) <= BRIBE_WINDOW:
			keep.append(int(d))
	s.bribes = keep
	return out


## ---- cop-side investigation ----
## Witness statements and plates seen in a chase are leads. Each day the detective works them (inv points); at INV_NEEDED
## he gets a warrant: heat jumps, the cops know your car again, and your disguise is burned. Leads go cold after a few days.
## Repeat offenders (named by witnesses within BOUNTY_WINDOW days) carry a bounty that makes cops see more of your heat.
const INV_NEEDED := 6.0
const INV_PER_LEAD := 1.0
const LEADS_MAX := 6
const COLD := 0.5 ## leads lost per day (rounded down to whole leads every other day)
const BOUNTY_WINDOW := 14
const BOUNTY_EACH := 600
const WARRANT_HEAT := 12.0
const WARRANT_DAYS := 2
const BURN_COST := 1500

static func add_lead(game: Node, n: int) -> void:
	var s := st(game)
	s.leads = mini(LEADS_MAX, int(s.leads) + n)

static func bounty(game: Node) -> int:
	var n := 0
	for d in st(game).named:
		if game.day - int(d) <= BOUNTY_WINDOW:
			n += 1
	return maxi(0, n - 1) * BOUNTY_EACH # the first time is a mistake, repeats are a habit

static func warrant(game: Node) -> bool:
	return int(st(game).warrant_until) >= game.day

static func _investigate(game: Node) -> String:
	var s := st(game)
	if int(s.leads) <= 0:
		s.inv = maxf(0.0, float(s.inv) - 1.0)
		return ""
	s.inv = float(s.inv) + INV_PER_LEAD * int(s.leads)
	if game.day % 2 == 0:
		s.leads = maxi(0, int(s.leads) - 1) # trails go cold
	if float(s.inv) >= INV_NEEDED and game.facts.has("biz"):
		s.inv = 0.0
		s.leads = 0
		s.warrant_until = game.day + WARRANT_DAYS
		s.known_car = game.vehicle
		s.known_until = game.day + WARRANT_DAYS
		if str(s.worn) != "":
			s.worn = ""
			s.wear_left = 0
		game.facts.biz.heat = float(game.facts.biz.heat) + WARRANT_HEAT
		return "%s's detectives got a warrant on you: heat up, and the cops know your car and face." % Perro.t("Detective Brennan")
	return ""


static func recent_bribes(game: Node) -> int:
	var n := 0
	for d in st(game).bribes:
		if game.day - int(d) <= BRIBE_WINDOW:
			n += 1
	return n


## A crime in front of people. Returns a news line, or "" when nobody got a look.
## kind: "jack" | "shoot" | "crash" | "heist". Disguise helps; the more crowd, the likelier somebody names you.
static func witness(game: Node, rng: RandomNumberGenerator, kind: String, crowd: float = 1.0) -> String:
	if not game.facts.has("biz") or identified(game):
		return ""
	var base: float = {"jack": 0.45, "shoot": 0.6, "crash": 0.2, "heist": 0.4}.get(kind, 0.3)
	var p := clampf(base * crowd * (1.0 - disguise_cover(game)), 0.0, 0.9)
	if rng.randf() >= p:
		return ""
	var s := st(game)
	s.id_until = game.day + ID_DAYS
	add_lead(game, 2)
	s.named.append(game.day)
	game.facts.biz.heat = float(game.facts.biz.heat) + ID_HEAT
	if str(s.worn) != "":
		s.wear_left = 0
		s.worn = "" # the disguise is burned: they described it
	return "A witness got a good look and gave your description. Heat up. Disguise and plates won't help until it blows over."


## ---- phone Services "cover" ----
static func options(game: Node) -> Array:
	var out: Array = []
	var s := st(game)
	for id in DISGUISES:
		var d: Dictionary = DISGUISES[id]
		var worn: bool = str(s.worn) == id and int(s.wear_left) > 0
		out.append({"id": "wear:" + id, "name": "%s%s" % [d.name, " (wearing)" if worn else ""], "desc": "%s Cover %d%%, lasts %d days." % [d.tip, roundi(float(d.cover) * 100.0), int(d.days)], "cost": int(d.cost), "risk": "", "cd": 0})
	out.append({"id": "fakeplates", "name": "Fake plates", "desc": "%d days. Cover %d%%, and no daily heat from a hot or flashy car. Stolen plates, so a witness voids them." % [PLATES_DAYS, roundi(PLATES_COVER * 100.0)], "cost": PLATES_COST, "risk": "Low", "cd": 0})
	out.append({"id": "safehouse", "name": "Rent a safehouse", "desc": "%d days: heat fades much faster. Stacks with laying low." % SAFEHOUSE_DAYS, "cost": SAFEHOUSE_COST, "risk": "", "cd": 0})
	out.append({"id": "calloff", "name": "Pay off the chase", "desc": "Only during a chase. $%s a star, dearer for each cop paid this week. He may take it and keep chasing." % Retro.fmt(CALLOFF_PER_STAR), "cost": CALLOFF_PER_STAR, "risk": "Medium", "cd": 0})
	out.append({"id": "burn", "name": "Burn the leads", "desc": "A clerk loses the file. Clears what the detective is working on; a warrant stays.", "cost": BURN_COST, "risk": "Low", "cd": 0})
	out.append({"id": "bounty", "name": "Pay off the bounty", "desc": "Repeat offenders carry a price on their head. Pay it and the cops stop looking so hard.", "cost": 600, "risk": "", "cd": 0})
	out.append({"id": "witness", "name": "Pay off the witness", "desc": "Only after a witness named you. A scared man forgets fast. Mostly.", "cost": WITNESS_COST, "risk": "Medium", "cd": 0})
	return out


static func calloff_price(game: Node) -> int:
	var stars := int(game.facts.get("chase_stars", 0))
	return int(CALLOFF_PER_STAR * maxi(stars, 1) * (1.0 + 0.5 * recent_bribes(game)))


## Why an option can't be used right now ("" = fine).
static func why_not(game: Node, oid: String) -> String:
	var s := st(game)
	match oid:
		"calloff":
			if int(game.facts.get("chase_stars", 0)) <= 0:
				return "No cops on you right now."
			if game.money < calloff_price(game):
				return "Costs $%s." % Retro.fmt(calloff_price(game))
		"burn":
			if int(s.leads) <= 0 and float(s.inv) <= 0.0:
				return "The detective has nothing on you right now."
		"bounty":
			if bounty(game) <= 0:
				return "No bounty on you."
			if game.money < bounty(game):
				return "Costs $%s." % Retro.fmt(bounty(game))
		"witness":
			if not identified(game):
				return "Nobody has named you."
		"safehouse":
			if in_safehouse(game):
				return "You already have one."
		"fakeplates":
			if plates_on(game):
				return "Plates are already swapped."
	return ""


static func use(game: Node, oid: String, rng: RandomNumberGenerator) -> String:
	var b: Dictionary = game.facts.biz
	var s := st(game)
	var why := why_not(game, oid)
	if why != "":
		return why
	if oid.begins_with("wear:"):
		var id := oid.get_slice(":", 1)
		var d: Dictionary = DISGUISES[id]
		if game.money < int(d.cost):
			return "Costs $%s." % Retro.fmt(int(d.cost))
		game._cash(-int(d.cost), "Disguise: " + d.name)
		s.worn = id
		s.wear_left = int(d.days)
		if identified(game):
			return "You put on the %s, but a witness already has your description. It won't fool anyone until that blows over." % d.name.to_lower()
		return "You walk out as someone else: %s. The cops' eyes slide right past." % d.name.to_lower()
	match oid:
		"fakeplates":
			if game.money < PLATES_COST:
				return "Costs $%s." % Retro.fmt(PLATES_COST)
			game._cash(-PLATES_COST, "Fake plates")
			s.plates_until = game.day + PLATES_DAYS
			if rng.randf() < 0.1:
				b.heat = float(b.heat) + 3.0
				return "The plates belong to a car that was reported stolen. Heat up a little, but the swap holds."
			return "New plates, someone else's number. They hold for %d days." % PLATES_DAYS
		"safehouse":
			if game.money < SAFEHOUSE_COST:
				return "Costs $%s." % Retro.fmt(SAFEHOUSE_COST)
			game._cash(-SAFEHOUSE_COST, "Safehouse")
			s.safe_until = game.day + SAFEHOUSE_DAYS
			b.heat = maxf(0.0, float(b.heat) - 6.0)
			return "A rented flat above a laundromat, no name on the lease. You sleep there for %d days: heat fades fast." % SAFEHOUSE_DAYS
		"calloff":
			var price := calloff_price(game)
			var odds := 0.7 - 0.15 * recent_bribes(game)
			game._cash(-price, "Paid off a chase")
			s.bribes.append(game.day)
			if rng.randf() < odds:
				game.facts["call_off"] = true # city.gd ends the chase
				return "A voice on the radio says the car was a false alarm. The sirens peel away."
			b.heat = float(b.heat) + 4.0
			return "The envelope goes in a pocket. The chase doesn't stop. Heat up, money gone."
		"burn":
			game._cash(-BURN_COST, "Burned the leads")
			if rng.randf() < 0.85:
				s.leads = 0
				s.inv = 0.0
				return "The file goes missing. Months of paper, gone. For now."
			b.heat = float(b.heat) + 3.0
			return "The clerk takes the money and the file turns up anyway. Heat up."
		"bounty":
			var pay := bounty(game)
			game._cash(-pay, "Paid off a bounty")
			s.named = []
			return "$%s to the right people. Your name comes off the list." % Retro.fmt(pay)
		"witness":
			game._cash(-WITNESS_COST, "Witness")
			if rng.randf() < 0.8 - 0.15 * recent_bribes(game):
				s.id_until = -1
				s.leads = maxi(0, int(s.leads) - 2)
				return "He suddenly remembers nothing. You are a stranger again."
			s.bribes.append(game.day)
			b.heat = float(b.heat) + 3.0
			return "He takes it, then calls the precinct anyway. Heat up."
	return ""


## One-line status for the phone page and HUD hint.
static func status(game: Node) -> String:
	var s := st(game)
	var bits: Array = []
	if identified(game):
		bits.append("NAMED by a witness until day %d" % int(s.id_until))
	if str(s.worn) != "":
		bits.append("wearing %s (%d days left)" % [DISGUISES[s.worn].name.to_lower(), int(s.wear_left)])
	if plates_on(game):
		bits.append("fake plates to day %d" % int(s.plates_until))
	if in_safehouse(game):
		bits.append("safehouse to day %d" % int(s.safe_until))
	if car_known(game):
		bits.append("cops know this car")
	if warrant(game):
		bits.append("WARRANT")
	if int(s.leads) > 0:
		bits.append("%d lead%s open (case %d/%d)" % [int(s.leads), "" if int(s.leads) == 1 else "s", roundi(float(s.inv)), roundi(INV_NEEDED)])
	if bounty(game) > 0:
		bits.append("bounty $%s" % Retro.fmt(bounty(game)))
	if bits.is_empty():
		return "No cover. The cops see all your heat."
	return "  ·  ".join(bits) + "  ·  cops see %d%% of your heat" % roundi(factor(game) * 100.0)


## Short HUD tags for the driving readout: [] when you have no cover at all.
static func hud_tags(game: Node) -> Array:
	var s := st(game)
	var out: Array = []
	if identified(game):
		out.append("NAMED")
	if str(s.worn) != "" and not identified(game):
		out.append("DISGUISED")
	if plates_on(game) and not identified(game):
		out.append("FAKE PLATES")
	if car_known(game):
		out.append("CAR KNOWN")
	if warrant(game):
		out.append("WARRANT")
	if in_safehouse(game):
		out.append("SAFEHOUSE")
	return out
