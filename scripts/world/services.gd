class_name Services
extends RefCounted
## Part 2 phone services (Services app in the phone): call a mechanic, lawyer, fixer, taxi, cleaner or gun dealer.
## Every service has several options with a cost and a Low/Medium/High risk word (real odds hidden).
## State in Game.facts.svc: {last: {"svc/opt": day}, gear: [ids], bail: bool}.
## Gear (drill, jammer, suppressors) is kept until the next heist uses it (scripts/world/heist_job.gd).

const LIST := {
	"mechanic": {"name": "Mechanic", "who": "Rocco's Garage", "blurb": "Keeps the cars quiet and fast."},
	"lawyer": {"name": "Lawyer", "who": "Abe Feldman, Esq.", "blurb": "Makes the detective's life harder."},
	"fixer": {"name": "Fixer", "who": "Benny's cousin", "blurb": "Knows a guy. Always."},
	"taxi": {"name": "Taxi", "who": "Yellow Cab", "blurb": "Be anywhere in a few minutes."},
	"cleaner": {"name": "Cleaner", "who": "Mr. Wolf", "blurb": "Nothing happened here."},
	"evidence": {"name": "Evidence board", "who": "Mr. Wolf or Benny's cousin", "blurb": "What the cops could pin on you. Clean it before it costs you."},
	"payoffs": {"name": "Weekly payoffs", "who": "Your envelopes", "blurb": "Precinct, judge, newspaper. Pay weekly or pay later."},
	"van": {"name": "Surveillance van", "who": "The plumbing van outside", "blurb": "Detective Brennan's eyes on your door."},
	"racing": {"name": "Street league", "who": "Dice Ruiz's crowd", "blurb": "Weekly races, bets, a championship and night car meets."},
	"ring": {"name": "Car ring", "who": "The chop shop", "blurb": "Thieves who work nights. The shop pays by the car."},
	"cover": {"name": "Cover", "who": "The costume man, Benny's cousin's cousin", "blurb": "Disguises, fake plates, a safehouse, paying off a chase or a witness."},
	"boats": {"name": "Marina", "who": "Cape Marina dockmaster", "blurb": "Your boats: cargo runs and cruises. Buy them at the marina in person."},
	"dealer": {"name": "Gun dealer", "who": "Harbor Arms, after hours", "blurb": "No questions. Delivered to you."},
}

## opt = {id, name, desc, cost, risk ("" none | Low | Medium | High), cd (days between uses)}
const OPTS := {
	"mechanic": [
		{"id": "tune", "name": "Tune up the car", "desc": "Faster, once per car.", "cost": 3000, "risk": "", "cd": 0},
		{"id": "plates", "name": "Swap the plates", "desc": "Heat on the car drops a little.", "cost": 1500, "risk": "Low", "cd": 2},
		{"id": "respray", "name": "Respray it", "desc": "New colour, new car. Heat drops a lot.", "cost": 4000, "risk": "Low", "cd": 4},
		{"id": "repair", "name": "Fix the bodywork", "desc": "Dents out, $6 a point of damage.", "cost": 0, "risk": "", "cd": 0},
		{"id": "engine", "name": "Engine rebuild", "desc": "+12% top speed, +15% acceleration.", "cost": 12000, "risk": "", "cd": 0},
		{"id": "brakes", "name": "Sport brakes", "desc": "Stops 20% shorter.", "cost": 3500, "risk": "", "cd": 0},
		{"id": "suspension", "name": "Stiff suspension", "desc": "+15% grip, harder to spin out.", "cost": 6000, "risk": "", "cd": 0},
		{"id": "trunk", "name": "Bigger trunk", "desc": "+4 slots of cargo.", "cost": 5000, "risk": "", "cd": 0},
		{"id": "haul", "name": "Courier run", "desc": "Sal's cousin loads your trunk with parcels. Drop them in two days for cash. Bigger trunk, bigger pay.", "cost": 0, "risk": "", "cd": 0},
	],
	"lawyer": [
		{"id": "retainer", "name": "Pay the retainer", "desc": "Quietly chips away at the case.", "cost": 2500, "risk": "", "cd": 3},
		{"id": "motion", "name": "Challenge the wiretap", "desc": "Big dent in the case. Needs a wiretap to challenge. The judge may say no.", "cost": 7000, "risk": "Medium", "cd": 5},
		{"id": "bail", "name": "Set up a bail fund", "desc": "If a man is left behind on a job, he is out by morning.", "cost": 4000, "risk": "", "cd": 0},
	],
	"fixer": [
		{"id": "cop", "name": "Grease a beat cop", "desc": "Heat drops. He remembers your face.", "cost": 2000, "risk": "Low", "cd": 2},
		{"id": "smooth", "name": "Smooth things over", "desc": "Rival gangs feel a bit warmer about you.", "cost": 3500, "risk": "Low", "cd": 4},
		{"id": "jammer", "name": "Get an alarm jammer", "desc": "Heist gear: the alarm panel cuts in a flash. The gear may be a dud.", "cost": 6000, "risk": "Medium", "cd": 0},
	],
	"cleaner": [
		{"id": "quick", "name": "Quick wipe-down", "desc": "A little heat gone.", "cost": 1500, "risk": "", "cd": 1},
		{"id": "deep", "name": "Deep clean", "desc": "Heat and the case both drop.", "cost": 5000, "risk": "Low", "cd": 3},
		{"id": "torch", "name": "Torch the evidence", "desc": "Almost everything goes away. Fire has a mind of its own.", "cost": 9000, "risk": "High", "cd": 6},
	],
	"dealer": [
		{"id": "tidy", "name": "Tidy .38", "desc": "A real pistol. Replaces the Hand-Me-Down: straighter, rarely jams.", "cost": 2200, "risk": "", "cd": 0},
		{"id": "vest", "name": "Kevlar vest", "desc": "One more bullet survived in a heist.", "cost": 2500, "risk": "", "cd": 0},
		{"id": "sights", "name": "Tuned sights", "desc": "Your shots land truer.", "cost": 1600, "risk": "", "cd": 0},
		{"id": "suppressors", "name": "Suppressed pistols", "desc": "Heist gear: shots carry half as far.", "cost": 5000, "risk": "", "cd": 0},
		{"id": "drill", "name": "Cutting drill", "desc": "Heist gear: the safe opens much faster.", "cost": 7000, "risk": "", "cd": 0},
	],
}
const TAXI_STOPS := {"home": "Your apartment", "docks": "Pier 9 Warehouse", "casino": "The Golden Horseshoe", "cleaners": "Sunshine Cleaners", "arms": "Harbor Arms"}


static func svc(game: Node) -> Dictionary:
	if not game.facts.has("svc"):
		game.facts.svc = {"last": {}, "gear": [], "bail": false}
	return game.facts.svc


static func available(game: Node) -> bool:
	return game.facts.has("biz") and not PerroBiz.story() # Santo Perro story days: the heists are missions, the Heists app waits for Part 2


static func has_gear(game: Node, id: String) -> bool:
	return id in svc(game).gear


static func options(game: Node, sid: String) -> Array:
	var out: Array = []
	var s := svc(game)
	if sid == "taxi":
		for pid in TAXI_STOPS:
			out.append({"id": "cab:" + pid, "name": Perro.t("Cab to " + TAXI_STOPS[pid]), "desc": "Straight there.", "cost": 200, "risk": "", "cd": 0, "ok": true, "why": ""})
		out.append({"id": "loop:home", "name": "Shake a tail, then home", "desc": "The driver loops the block. Heat drops, and it takes a while.", "cost": 600, "risk": "", "cd": 1, "ok": true, "why": ""})
	elif sid == "cover":
		for o in Cover.options(game):
			var d: Dictionary = o.duplicate()
			d.ok = true
			d.why = Cover.why_not(game, str(d.id))
			if d.why != "":
				d.ok = false
			out.append(d)
	elif sid in ["racing", "ring", "boats"]:
		for o in (Boats.options(game) if sid == "boats" else StreetLeague.options(game, sid)):
			var d: Dictionary = o.duplicate()
			d.ok = true
			d.why = ""
			out.append(d)
	else:
		for o in OPTS[sid]:
			var d: Dictionary = o.duplicate()
			d.ok = true
			d.why = ""
			out.append(d)
	for d in out:
		var last: int = int(s.last.get(sid + "/" + d.id, -99))
		if int(d.cd) > 0 and game.day - last < int(d.cd):
			d.ok = false
			d.why = "Wait %d more day(s)." % (int(d.cd) - (game.day - last))
		elif game.money < int(d.cost):
			d.ok = false
			d.why = "Costs $%s." % Retro.fmt(int(d.cost))
		elif d.id in ["suppressors", "drill", "jammer"] and has_gear(game, d.id):
			d.ok = false
			d.why = "You already have one."
		elif d.id == "vest" and Shops.heist_hp(game) > 3:
			d.ok = false
			d.why = "You already own one."
		elif d.id == "tidy" and GunRange.upgraded(game):
			d.ok = false
			d.why = "You already own one."
		elif d.id in ["vest", "sights", "tidy"] and not GunRange.has_gun(game):
			d.ok = false
			d.why = "Go see Frankie about a range first."
		elif d.id == "sights" and "sights" in game.facts.get("shop", {}).get("owned", []):
			d.ok = false
			d.why = "You already own them."
		elif d.id == "bail" and bool(s.bail):
			d.ok = false
			d.why = "The fund is already set up."
		elif d.id == "motion" and HeatCase.stage(game.facts.biz) < 2:
			d.ok = false
			d.why = "No wiretap to challenge yet."
		elif d.id in ["engine", "brakes", "suspension", "trunk"] and (not Cars.CARS.has(game.vehicle) or Cars.has_mod(game, game.vehicle, d.id)):
			d.ok = false
			d.why = "No car of yours needs it." if not Cars.CARS.has(game.vehicle) else "Already fitted."
		elif d.id == "haul" and game.facts.has("haul"):
			d.ok = false
			d.why = "Finish the current run first."
		elif d.id == "tune" and (not Cars.CARS.has(game.vehicle) or game.vehicle in game.facts.get("tuned", [])):
			d.ok = false
			d.why = "No car of yours that needs it."
	return out


static func _lower_heat(game: Node, n: float) -> void:
	game.facts.biz.heat = maxf(0.0, float(game.facts.biz.heat) - n)


## Use an option. Returns the message to show.
static func use(game: Node, sid: String, oid: String, rng: RandomNumberGenerator) -> String:
	return Perro.t(_use(game, sid, oid, rng))

static func _use(game: Node, sid: String, oid: String, rng: RandomNumberGenerator) -> String:
	var found := {}
	for o in options(game, sid):
		if o.id == oid:
			found = o
	if found.is_empty():
		return ""
	if not found.ok:
		return found.why
	var b: Dictionary = game.facts.biz
	var s := svc(game)
	s.last[sid + "/" + oid] = game.day
	if sid == "cover": # takes its own payment
		return Cover.use(game, oid, rng)
	if oid == "tune": # these take their own payment
		return Cars.tune(game)
	if sid == "boats":
		return Boats.use(game, oid, rng)
	if sid in ["racing", "ring"]: # these take their own payment
		return StreetLeague.use(game, oid, rng)
	if oid == "repair":
		return Cars.repair(game)
	if oid == "haul":
		return Cars.haul_start(game, rng)
	if oid in ["engine", "brakes", "suspension", "trunk"]:
		return Cars.install(game, oid)
	if oid == "vest" or oid == "sights" or oid == "tidy":
		return Shops.buy(game, "arms", oid)
	game._cash(-int(found.cost), "%s: %s" % [LIST[sid].name, found.name])
	match oid:
		"plates":
			if rng.randf() < 0.12:
				b.heat = float(b.heat) + 4.0
				return Perro.t("The plates were on a hot list. The mechanic swears it's news to him. Heat up.")
			_lower_heat(game, 6.0)
			return "New plates, same car. The patrol cars look right past you."
		"respray":
			_lower_heat(game, 12.0)
			return "Midnight blue is the new you. The old car doesn't exist anymore."
		"retainer":
			HeatCase.add(b, -12.0)
			return "Feldman bills the hours and files something. The case loses weight."
		"motion":
			if rng.randf() < 0.3:
				HeatCase.add(b, -5.0)
				return "The judge reads it twice and says no. Feldman keeps the fee. The case barely moves."
			HeatCase.add(b, -30.0)
			return Perro.t("Thrown out on a technicality. The wire comes off. Detective Brennan is not smiling.")
		"bail":
			s.bail = true
			return "Bail fund set. Any man left behind on a job is out by morning."
		"cop":
			_lower_heat(game, 8.0)
			return "The patrolman takes the envelope without looking at it. Heat drops."
		"smooth":
			for f in game.FACTIONS:
				if f != game.gang:
					game._rep(f, 5)
			return "Phone calls, a few gifts, a lunch. The other families soften a little."
		"jammer":
			if rng.randf() < 0.2:
				return "The jammer arrives in a cereal box. It lights up, then dies. Benny's cousin shrugs. Money gone."
			s.gear.append("jammer")
			return "You get an alarm jammer. It'll cut a heist panel in a heartbeat."
		"quick":
			_lower_heat(game, 5.0)
			return "Mr. Wolf's boys come, mop, and leave. Smells like lemon."
		"deep":
			_lower_heat(game, 15.0)
			HeatCase.add(b, -8.0)
			return "Floors, walls, phones, records. Whatever they had, they have less."
		"torch":
			if rng.randf() < 0.25:
				_lower_heat(game, 8.0)
				b.heat = float(b.heat) + 12.0
				game.respect = maxi(0, game.respect - 2)
				return "The fire spreads to the next building. The papers print your name. Some of it burned, some of it you."
			b.heat = 0.0
			HeatCase.add(b, -25.0)
			return "A very bright night in the old lot. By morning there is nothing to find."
		"suppressors", "drill":
			s.gear.append(oid)
			return "Delivered in a flower box. %s: yours for the next job." % found.name
	if oid.begins_with("cab:") or oid.begins_with("loop:"):
		var to := oid.get_slice(":", 1)
		if oid.begins_with("loop:"):
			_lower_heat(game, 4.0)
			game.pass_time(1.0)
		game.facts.taxi_to = to # city.gd picks this up and drives you there
		return "Your cab is outside."
	return ""
