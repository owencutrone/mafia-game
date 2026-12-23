class_name HeistJob
extends RefCounted
## Part 2 optional heists: pick a target, spend money and time on prep, then play it in the heist scene
## (scripts/heist.gd reads the plan). State in Game.facts.heist_plan (JSON-safe):
##   {target, active, intel 0-2, ride 0-3, safecracker "" | good | cheap, insider, crew [ids], notes [lines]}
## Prep effects: intel removes guards, drill/safecracker speed the safe, jammer speeds the panel,
## suppressors quiet the shots, ride decides how the getaway goes. Real odds stay hidden: Low/Medium/High only.

const TARGETS := {
	"jeweler": {"name": "Fifth Avenue Jewelers", "pay": 50000, "strength": 1, "blurb": "Rent-a-cops and a safe older than you. Small, quick, forgiving."},
	"payroll": {"name": "Union Payroll Office", "pay": 110000, "strength": 2, "blurb": "Friday's wages in cash. Real security on the upper floors."},
	"casino": {"name": "Golden Horseshoe Vault", "pay": 340000, "strength": 3, "needs": "casino_heist_ready", "blurb": "You skimmed the count room, so you know the schedule. Lou will never forgive you."},
	"pawn": {"name": "Honest Abe's Pawn", "pay": 25000, "strength": 1, "blurb": "One owner, one dog, one shotgun that has never been fired. A warm-up job."},
	"racetrack": {"name": "Eastside Racetrack Counting Room", "pay": 90000, "strength": 2, "blurb": "Race-day cash in a room above the stables. The guards love horses more than the money."},
	"depot": {"name": "Armored Car Depot", "pay": 150000, "strength": 3, "blurb": "Trucks come and go all night. Lots of guns, lots of schedules, and a very good camera system."},
	"museum": {"name": "Harbor Museum Gala", "pay": 125000, "strength": 2, "blurb": "Tuxedos, canapes, and a necklace nobody can pronounce. Charm beats force here."},
	"bank": {"name": "First National Night Vault", "pay": 240000, "strength": 3, "blurb": "Police-grade guards all the way up. The big one."},
}
const COOLDOWN := 10 # days between any two jobs
const TARGET_COOLDOWN := 45 # days before the same place can be hit again: they double the guards
const CUT := 0.10 # each hired specialist takes this share of the haul


static func plan(game: Node) -> Dictionary:
	return game.facts.get("heist_plan", {})


static func start(game: Node, target: String) -> String:
	if not TARGETS.has(target):
		return ""
	if game.day < int(game.facts.get("heist_cd", 0)):
		return "The city is still buzzing from the last one. Wait %d day(s)." % (int(game.facts.heist_cd) - game.day)
	var last: int = int(game.facts.get("heist_hit", {}).get(target, -9999))
	if game.day - last < TARGET_COOLDOWN:
		return "They doubled the guards at %s after the last job. Give it %d more day(s)." % [str(TARGETS[target].name), TARGET_COOLDOWN - (game.day - last)]
	if TARGETS[target].has("needs") and not game.facts.get(TARGETS[target].needs, false):
		return "You don't know enough about that place yet."
	game.facts.heist_plan = {"target": target, "active": true, "intel": 2 if target == "casino" else 0, "ride": 0, "safecracker": "", "insider": false, "crew": [], "notes": []}
	return "You pin up the plans for %s." % TARGETS[target].name


static func cancel(game: Node) -> void:
	game.facts.erase("heist_plan")


## Hidden numeric danger; the player only ever sees risk_word().
static func score(game: Node, p: Dictionary) -> float:
	var s: float = float(TARGETS[p.target].strength) * 2.0
	s -= float(p.intel) * 1.0 + float(p.ride) * 0.5
	for g in ["drill", "jammer", "suppressors"]:
		if Services.has_gear(game, g):
			s -= 0.5
	if p.safecracker == "good":
		s -= 1.0
	elif p.safecracker == "cheap":
		s -= 0.5
	if Shops.heist_hp(game) > 3:
		s -= 0.5
	return s


static func risk_word(game: Node, p: Dictionary) -> String:
	var s := score(game, p)
	if s <= 2.5:
		return "Low"
	if s <= 4.0:
		return "Medium"
	if s <= 5.5:
		return "High"
	return "Very high"


static func crew_for(game: Node) -> Array:
	var out: Array = []
	if game.crew == null:
		return out
	var ids: Array = game.crew.alive_ids().filter(func(i): return game.crew.is_available(i, game.day))
	ids.sort_custom(func(a, b): return game.crew.job_skill(a) > game.crew.job_skill(b))
	for i in ids:
		if out.size() < 2:
			out.append(i)
	return out


## Prep options: {id, name, desc, cost, risk, ok, why}. Taking one applies it right away.
static func prep_options(game: Node) -> Array:
	var p := plan(game)
	var o: Array = []
	if p.is_empty():
		return o
	var has_car: bool = Cars.CARS.has(game.vehicle)
	o.append_array([
		{"id": "case", "group": "Scout", "name": "Case it yourself", "desc": "Free, takes half a day. Someone might notice you loitering.", "cost": 0, "risk": "Medium"},
		{"id": "lookout", "group": "Scout", "name": "Hire a lookout", "desc": "A kid with a notebook. Guard schedule for a price.", "cost": 3000, "risk": "Low"},
		{"id": "blueprints", "group": "Scout", "name": "Buy the blueprints", "desc": "The fixer finds the plans. Best intel.", "cost": 8000, "risk": "Low"},
		{"id": "own_car", "group": "Getaway", "name": "Use your own car", "desc": "Free. As fast as it is, and it's yours to lose.", "cost": 0, "risk": "Low"},
		{"id": "steal_car", "group": "Getaway", "name": "Steal a fast car", "desc": "Free. Someone may see you take it.", "cost": 0, "risk": "Medium"},
		{"id": "wheelman", "group": "Getaway", "name": "Hire a wheelman", "desc": "A driver with a tuned car and no questions.", "cost": 5000, "risk": "Low"},
		{"id": "safecracker", "group": "Crew", "name": "Hire a master safecracker", "desc": "Opens the safe in a fraction of the time. Takes a cut.", "cost": 6000, "risk": "Low"},
		{"id": "cheap_cracker", "group": "Crew", "name": "Hire a cheap safecracker", "desc": "Faster than you, slower than the pro. Takes a cut. Might talk.", "cost": 2500, "risk": "Medium"},
		{"id": "insider", "group": "Crew", "name": "Bribe an inside man", "desc": "A guard looks the other way. Takes a cut. Might sell you out.", "cost": 5000, "risk": "Medium"},
	])
	for d in o:
		d.ok = true
		d.why = ""
		if game.money < int(d.cost):
			d.ok = false
			d.why = "Costs $%s." % Retro.fmt(int(d.cost))
	for d in o:
		if not d.ok:
			continue
		match d.id:
			"case", "lookout":
				if int(p.intel) >= 2 or (int(p.intel) >= 1 and d.id == "case"):
					d.ok = false
					d.why = "You know enough already."
			"blueprints":
				if int(p.intel) >= 2:
					d.ok = false
					d.why = "You already have them."
			"own_car":
				if not has_car:
					d.ok = false
					d.why = "You have no car of your own."
				elif int(p.ride) >= 1:
					d.ok = false
					d.why = "Getaway is sorted."
			"steal_car":
				if int(p.ride) >= 1:
					d.ok = false
					d.why = "Getaway is sorted."
			"wheelman":
				if int(p.ride) >= 3:
					d.ok = false
					d.why = "You have a wheelman."
			"safecracker", "cheap_cracker":
				if p.safecracker != "" and not (d.id == "safecracker" and p.safecracker == "cheap"):
					d.ok = false
					d.why = "You have a safecracker."
			"insider":
				if p.insider:
					d.ok = false
					d.why = "He's already on the payroll."
	return o


static func prep(game: Node, oid: String, rng: RandomNumberGenerator) -> String:
	var p := plan(game)
	for d in prep_options(game):
		if d.id != oid:
			continue
		if not d.ok:
			return d.why
		if int(d.cost) > 0:
			game._cash(-int(d.cost), "Heist prep: " + d.name)
		var b: Dictionary = game.facts.get("biz", {})
		match oid:
			"case":
				game.pass_time(4.0)
				p.intel = maxi(int(p.intel), 1)
				if rng.randf() < 0.3 and b.has("heat"):
					b.heat = float(b.heat) + 5.0
					return "You learn the shifts, but a shopkeeper sees the same face three times. Heat up."
				return "Four hours on a bench with a newspaper. You know their rounds now."
			"lookout":
				p.intel = maxi(int(p.intel), 1)
				return "The kid's notes are neat. Two guards sleep through their breaks."
			"blueprints":
				p.intel = 2
				return "Floor plans, shift sheets, the alarm wiring. Every blind spot is circled."
			"own_car":
				p.ride = 2 if game.vehicle in game.facts.get("tuned", []) else 1
				return "You'll drive. No one else touches the wheel."
			"steal_car":
				p.ride = 2
				if rng.randf() < 0.3 and b.has("heat"):
					b.heat = float(b.heat) + 6.0
					return "You get the car, but an old lady took down the plate. Heat up."
				return "A black sedan, quiet, full tank. It'll be gone before the owner wakes."
			"wheelman":
				p.ride = 3
				return "Hired. He says the car is 'twice as fast as yours', which is probably true."
			"safecracker":
				p.safecracker = "good"
				return "He puts his ear to a wall and nods. Ten percent, and he means it."
			"cheap_cracker":
				p.safecracker = "cheap"
				if rng.randf() < 0.25 and b.has("heat"):
					b.heat = float(b.heat) + 4.0
					return "He's hired, but he can't keep his mouth shut at the bar. Heat up."
				return "A nervous guy with a drill. He'll do."
			"insider":
				p.insider = true
				p.intel = maxi(int(p.intel), 1)
				if rng.randf() < 0.2:
					p.sold_out = true # a guard stays on the stairs when you come in
					return "The guard takes the money. He also takes it to his boss. Something feels off."
				return "A guard will 'step out' when you arrive. Ten percent of the take."
	return ""


## Go: moves the clock to night and flags the heist scene. Returns "" or why not.
static func launch(game: Node) -> String:
	var p := plan(game)
	if p.is_empty():
		return "Nothing planned."
	p.crew = crew_for(game)
	if p.crew.is_empty():
		return "You need at least one healthy man to come along."
	game.pass_time(fposmod(23.0 - game.hour(), 24.0))
	game.facts.go_heist = true
	return ""


# ---------- the heist scene reads these ----------
static func active(game: Node) -> bool:
	return bool(plan(game).get("active", false))


static func crack_scale(game: Node) -> float:
	var p := plan(game)
	var f := 1.0
	if Services.has_gear(game, "drill"):
		f = 0.6
	if p.get("safecracker", "") == "cheap":
		f = minf(f, 0.75)
	elif p.get("safecracker", "") == "good":
		f = minf(f, 0.4)
	return f


static func panel_time(game: Node) -> float:
	return 2.0 if Services.has_gear(game, "jammer") else 6.0


static func noise_scale(game: Node) -> float:
	return 0.5 if Services.has_gear(game, "suppressors") else 1.0


## Called once in the scene: tougher or softer guards, and intel removes some.
static func tune_guards(game: Node, floors: Array, tiers: Array) -> void:
	var p := plan(game)
	var shift: int = int(TARGETS[p.target].strength) - 2
	for k in floors.size():
		var gs: Array = floors[k].guards
		var cut: int = int(p.intel) + (1 if p.get("insider", false) and not p.get("sold_out", false) and k == 0 else 0)
		if k == floors.size() - 1 and floors.size() > 1: # the vault floor scales with the target: a pawn shop has no marksman or riot guard
			var st: int = int(TARGETS[p.target].strength)
			var thin: int = 4 - st # weaker targets keep fewer patrols up top; intel thins the harder ones too
			for i in range(gs.size() - 1, -1, -1):
				var kind := str(gs[i].get("kind", ""))
				if kind == "beat_cop" and thin > 0 and (int(p.intel) >= 1 or st <= 1): # the easy jobs are thin on their own
					gs.remove_at(i)
					thin -= 1
					continue
				if (kind == "swat_sniper" and (st <= 2 or int(p.intel) >= 2)) or (kind == "swat_heavy" and (st <= 1 or int(p.intel) >= 2)):
					gs.remove_at(i)
		if k < 2:
			while cut > 0 and gs.size() > 1:
				gs.pop_back()
				cut -= 1
		for g in gs:
			g.tier = clampi(int(g.tier) + shift, 0, 2)
			g.hp = int(tiers[g.tier])
		if p.get("sold_out", false) and k == 0 and not gs.is_empty():
			gs[0].alert = true


## After the scene. res = {ok, alarm, crew:{id: fine|hurt|saved|dead|left}}.
static func finish(game: Node, res: Dictionary, rng: RandomNumberGenerator) -> String:
	var p := plan(game)
	var t: Dictionary = TARGETS[p.target]
	var lines: Array = []
	var s := Services.svc(game)
	var b: Dictionary = game.facts.biz
	for id in res.crew:
		var st: String = res.crew[id]
		var m: Dictionary = game.crew.members.get(id, {})
		var nm: String = game._short(id)
		if st == "left" and bool(s.bail):
			st = "bailed"
		if st == "dead":
			if not m.is_empty():
				m.alive = false
				for oid in game.crew.alive_ids():
					game.crew.members[oid].grief_until_day = game.day + Crew.GRIEF_DAYS
			if game.people.has(id):
				game.people[id].alive = false
			game.remember("%s died on the %s job." % [nm, t.name])
			lines.append("%s didn't make it." % nm)
		elif st == "left":
			if not m.is_empty():
				m.hurt_until_day = game.day + 6
			game.remember("%s was left behind at %s and the cops took him." % [nm, t.name])
			lines.append("%s was left behind. The cops have him for a few days." % nm)
		elif st == "bailed":
			s.bail = false
			if not m.is_empty():
				m.hurt_until_day = game.day + 1
			lines.append("%s was picked up, but the bail fund had him out by morning." % nm)
		elif st == "hurt":
			if not m.is_empty():
				m.hurt_until_day = game.day + 3
			lines.append("%s took a bullet. He's laid up a few days." % nm)
		elif st == "saved":
			if not m.is_empty():
				m.loyalty = clampi(int(m.loyalty) + 8, 0, 100)
			lines.append("%s lives because you dragged him out." % nm)
	for g in ["drill", "jammer", "suppressors"]:
		s.gear.erase(g)
	game.facts.heist_cd = game.day + COOLDOWN
	if res.ok:
		if not game.facts.has("heist_hit"):
			game.facts["heist_hit"] = {}
		game.facts.heist_hit[str(p.target)] = game.day
	game.facts.erase("heist_plan")
	var seen := Cover.witness(game, rng, "heist", 1.6 if res.alarm else 0.4) # a loud job gets you named; a quiet one rarely
	if seen != "":
		lines.append(seen)
	if not res.ok:
		game.facts.erase("wait_to")
		game.pass_time(4.0)
		b.heat = float(b.heat) + 6.0
		lines.push_front("You wake up in the back of the getaway car. No money. The prep is spent.")
		lines.append(Evidence.crime(game, "heist_fail", true))
		return "\n".join(lines)
	if p.target == "casino":   # Lou does not forget
		var cs := Casino.state(game)
		cs.banned_until = game.day + 60
		cs.rel = -100
		cs.vip.stake = false
		cs.vip.skims = 0
		game.facts.erase("casino_heist_ready")
		game.remember("Robbed the Golden Horseshoe vault. Lou Castellano wants me dead and the casino is closed to me for two months.")
		lines.append("Lou's casino is closed to you for two months. He will not forget.")
	var pay: int = int(t.pay)
	if not res.alarm:
		pay = int(pay * 1.1)
		lines.push_front("Quiet as a church. Bonus for no alarm.")
	var cuts := 0
	for k in [p.safecracker != "", p.insider]:
		if k:
			cuts += 1
	if cuts > 0:
		pay = int(pay * (1.0 - CUT * cuts))
		lines.append("Your specialists took their cut.")
	# the getaway: a better ride loses less
	var lose: float = [0.5, 0.3, 0.15, 0.05][clampi(int(p.ride), 0, 3)]
	if rng.randf() < lose:
		pay = int(pay * 0.7)
		lines.append("A patrol car clipped the chase. Part of the take went out the window.")
	elif int(p.ride) >= 2:
		lines.append("Clean getaway. Nobody even followed.")
	b.heat = float(b.heat) + (12.0 if res.alarm else 4.0) * (1.5 if int(p.ride) == 0 else 1.0)
	HeatCase.add(b, 10.0 if res.alarm else 3.0)
	var ev := Evidence.crime(game, "heist", bool(res.alarm)) # a quiet job leaves one piece less
	if ev != "":
		lines.append(ev)
	lines.push_front("The %s job pays. (+$%s)" % [t.name, Retro.fmt(int(pay))])
	game._gain(pay, 10 + 10 * int(t.strength), t.name)
	game.remember("Pulled off the %s job." % t.name)
	game.wait_until(5.5)
	return "\n".join(lines)
