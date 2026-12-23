class_name StreetLeague
extends RefCounted
## Street racing league, night car meets, showroom test drives and the car-theft ring.
## Pure logic over Game.facts so tests and bots drive it directly; the phone's Services app lists the
## options (services.gd "racing" and "ring"). Part 2 (needs Game.facts.biz) only, like the other services.
## facts.league {next: day of next race, round: 1..SEASON, pts: {racer: points}, wins: {racer: n}, bet: {who, stake}, titles: n}
## facts.ring {thieves: n, order: car id, busted: n}

const SEASON := 6              # races per championship
const WEEK := 7                # days between races
const ENTRY := 500
const STAKE := 500
const PRIZE := [3000, 1000, 300, 0, 0, 0]
const POINTS := [10, 6, 4, 2, 1, 0]
const TITLE_PRIZE := 25000
## Rival racers: name, car (Cars.CARS id), skill (-0.1..0.1 added to car power), taunt
const RIVALS := [
	{"id": "dice", "name": "Dice Ruiz", "car": "muscle", "skill": 0.04, "taunt": "Red Muscle car, loud mouth, louder engine."},
	{"id": "mika", "name": "Mika Tanaka", "car": "tuner", "skill": 0.08, "taunt": "Drift tuner. Takes corners sideways, on purpose."},
	{"id": "lou", "name": "Big Lou Brancato", "car": "sedan", "skill": 0.0, "taunt": "Family sedan, no mercy. Races like his mother is watching."},
	{"id": "widow", "name": "The Widow", "car": "coupe", "skill": 0.06, "taunt": "Sport coupe. Nobody remembers her husband's name."},
	{"id": "kid", "name": "Kid Zero", "car": "hatch", "skill": 0.1, "taunt": "A '71 hatchback and nerves of ice."},
]
const MEET_START := 21.0
const MEET_END := 4.0
const THIEF_PRICE := 20000
const MAX_THIEVES := 4
const CHOP_NOW := 0.1
const ODDS_SIMS := 4000
const RING_CUT := 0.004         # share of the chop price you keep (thieves, cops and the shop all eat some)
const ORDER_BONUS := 1.5       # a car somebody ordered pays half again
const BUST_PER_HEAT := 0.004   # chance per heat point that a thief is picked up in the morning


static func available(game: Node) -> bool:
	return game.facts.has("biz")


static func league(game: Node) -> Dictionary:
	if not game.facts.has("league"):
		game.facts["league"] = {"next": game.day, "round": 1, "pts": {}, "wins": {}, "bet": {}, "titles": 0}
	return game.facts.league


## How good a car is on a race night, 0..~1: top speed, acceleration and grip, minus damage and a flat.
static func power(game: Node, id: String) -> float:
	if not Cars.CARS.has(id):
		return 0.0
	var p: float = 0.40 * Cars.speed(game, id) / 3.4 + 0.30 * Cars.accel(id, game) / 3.0 + 0.30 * Cars.grip(id, game) / 1.5
	p *= Cars.damage_mult(game, id)
	if bool(game.facts.get("flat", false)) and id == game.vehicle:
		p *= 0.8
	return p


static func ready(game: Node) -> bool:
	return game.day >= int(league(game).next)


## Rival power is the base car at stock stats (no game mods).
static func rival_power(r: Dictionary) -> float:
	var c: Dictionary = Cars.CARS[r.car]
	return 0.40 * float(c.speed) / 3.4 + 0.30 * float(c.get("accel", Cars.ACCEL.get(r.car, 1.0))) / 3.0 + 0.30 * float(Cars.GRIP.get(r.car, 1.0)) / 1.5 + float(r.skill)


## Run one race. entries = [{id, power}], returns the ids best-first. Noise keeps upsets possible.
static func run(entries: Array, rng: RandomNumberGenerator) -> Array:
	var scored: Array = []
	for e in entries:
		scored.append({"id": e.id, "s": float(e.power) + rng.randf_range(-0.2, 0.2)})
	scored.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return a.s > b.s)
	return scored.map(func(d: Dictionary) -> String: return d.id)


## Win chances from a fixed-seed simulation of the field (so odds cannot be rerolled), and the fair odds
## with a 10% house edge: weaker racers pay more. Floor 1.4.
static func win_probs(game: Node) -> Dictionary:
	var entries: Array = [{"id": "me", "power": power(game, game.vehicle) + 0.0}]
	for r in RIVALS:
		entries.append({"id": r.id, "power": rival_power(r)})
	var rng := RandomNumberGenerator.new()
	rng.seed = 2468
	var wins: Dictionary = {}
	for i in ODDS_SIMS:
		var w: String = run(entries, rng)[0]
		wins[w] = int(wins.get(w, 0)) + 1
	var out: Dictionary = {}
	for e in entries:
		out[e.id] = maxf(0.004, float(wins.get(e.id, 0)) / ODDS_SIMS)
	return out


static func odds(game: Node, who: String, probs: Dictionary = {}) -> float:
	var p: Dictionary = probs if not probs.is_empty() else win_probs(game)
	return clampf(snappedf(0.9 / maxf(0.025, float(p.get(who, 0.05))), 0.1), 1.1, 36.0)


static func standings(game: Node) -> Array:
	var lg := league(game)
	var rows: Array = [{"id": "me", "name": "You", "pts": int(lg.pts.get("me", 0))}]
	for r in RIVALS:
		rows.append({"id": r.id, "name": r.name, "pts": int(lg.pts.get(r.id, 0))})
	rows.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return a.pts > b.pts)
	return rows


static func name_of(id: String) -> String:
	if id == "me":
		return "you"
	for r in RIVALS:
		if r.id == id:
			return str(r.name)
	return id


static func place_bet(game: Node, who: String) -> String:
	var lg := league(game)
	if not lg.bet.is_empty():
		return "You already have $%d on %s." % [int(lg.bet.stake), name_of(str(lg.bet.who))]
	if game.money < STAKE:
		return "A bet is $%d." % STAKE
	game._cash(-STAKE, "Race bet")
	var o := odds(game, who)
	lg.bet = {"who": who, "stake": STAKE, "odds": o}
	return "$%d on %s at %.1fx." % [STAKE, name_of(who), o]


## The race night. enter = you drive (fee, car needed); false = you watch and only your bet rides.
static func hold_race(game: Node, enter: bool, rng: RandomNumberGenerator) -> String:
	var lg := league(game)
	if not ready(game):
		return "The next race is on day %d." % int(lg.next)
	var entries: Array = []
	for r in RIVALS:
		entries.append({"id": r.id, "power": rival_power(r)})
	var msg := ""
	if enter:
		if not Cars.CARS.has(game.vehicle):
			return "Get a car first. Dice doesn't race people on foot."
		if game.vehicle in Cars.MOTO:
			return "It's a car league. Leave the two-wheeler at home."
		if game.money < ENTRY:
			return "Entry is $%d." % ENTRY
		game._cash(-ENTRY, "Race entry")
		entries.append({"id": "me", "power": power(game, game.vehicle)})
	var order: Array = run(entries, rng)
	lg.next = game.day + WEEK
	var winner: String = order[0]
	lg.wins[winner] = int(lg.wins.get(winner, 0)) + 1
	for i in order.size():
		lg.pts[order[i]] = int(lg.pts.get(order[i], 0)) + int(POINTS[mini(i, POINTS.size() - 1)])
	msg = "Race %d of %d: %s wins." % [int(lg.round), SEASON, name_of(winner).capitalize()]
	if enter:
		var place: int = order.find("me")
		var prize := int(PRIZE[mini(place, PRIZE.size() - 1)])
		if prize > 0:
			game._gain(prize, 1 if place == 0 else 0, "Street race")
		msg += " You finish %d%s%s." % [place + 1, _ord(place + 1), (", $%s" % Retro.fmt(prize)) if prize > 0 else ""]
		if place > 0 and place < 3:
			Cars.hit(game, game.vehicle, 3.0)  # a little paint traded
		Cars.hit(game, game.vehicle, 2.0)
	if not lg.bet.is_empty():
		if str(lg.bet.who) == winner:
			var win := int(round(float(lg.bet.stake) * float(lg.bet.get("odds", 2.0))))
			game._cash(win, "Race bet won")
			msg += " Your bet on %s pays $%s." % [name_of(winner), Retro.fmt(win)]
		else:
			msg += " Your bet on %s is lost." % name_of(str(lg.bet.who))
		lg.bet = {}
	lg.round = int(lg.round) + 1
	if int(lg.round) > SEASON:
		msg += " " + _finish_season(game)
	return msg


static func _ord(n: int) -> String:
	return {1: "st", 2: "nd", 3: "rd"}.get(n, "th")


static func _finish_season(game: Node) -> String:
	var lg := league(game)
	var rows := standings(game)
	var champ: Dictionary = rows[0]
	var out := "Season over. Champion: %s with %d points." % [champ.name, champ.pts]
	if champ.id == "me":
		lg.titles = int(lg.titles) + 1
		game._gain(TITLE_PRIZE, 5, "League championship")
		game.remember("Won the street league championship.")
		out += " You take the trophy and $%s." % Retro.fmt(TITLE_PRIZE)
	lg.round = 1
	lg.pts = {}
	return out


# ---------- night car meets ----------
static func meet_open(game: Node) -> bool:
	var h: float = game.hour()
	return h >= MEET_START or h < MEET_END


## Show the car off at the industrial-area meet. Once a night. Pays respect by how special it is; a clean
## tuned, repainted, upgraded car shows best. Hot cars draw looks of the wrong kind.
static func attend_meet(game: Node, rng: RandomNumberGenerator) -> String:
	if not meet_open(game):
		return "The meet only runs from 9pm to 4am, out by the old factories."
	if int(game.facts.get("meet_day", -1)) == game.day:
		return "You already showed your face tonight."
	if not Cars.CARS.has(game.vehicle):
		return "Come in a car. Nobody respects a pedestrian."
	var id: String = game.vehicle
	var score := float(Cars.CARS[id].price) / 20000.0
	for m in game.facts.get("mods", {}).get(id, []):
		score += 0.6
	if id in game.facts.get("tuned", []):
		score += 0.5
	if game.facts.get("paint", {}).has(id):
		score += 0.4
	score -= Cars.damage(game, id) / 40.0
	game.facts["meet_day"] = game.day
	if Cars.is_hot(game, id):
		if rng.randf() < 0.5 and game.facts.has("biz"):
			game.facts.biz.heat = float(game.facts.biz.heat) + 3.0
		return "A guy in the lot knows the plate. Nobody says it out loud, but the crowd thins. Heat up."
	var resp: int = clampi(int(score), 0, 4)
	if resp > 0:
		game._gain(0, resp, "Car meet")
	game.facts["meet_discount"] = true
	return "The %s draws a crowd under the sodium lights. %s A friend of Sal's offers 20%% off your next upgrade." % [str(Cars.CARS[id].name).to_lower(), "You gain %d respect." % resp if resp > 0 else "Nobody is impressed yet."]


# ---------- showroom test drives ----------
const TEST_HOURS := 1.0

static func test_drive(game: Node, id: String) -> String:
	if not Cars.CARS.has(id) or id in Cars.garage(game):
		return "You already own that one."
	if game.facts.has("test_drive"):
		return "You are already out on a test drive."
	game.facts["test_drive"] = {"id": id, "prev": game.vehicle, "until": Cars.clock_now(game) + TEST_HOURS}
	game.vehicle = id
	return "The salesman hands over the keys to the %s. One hour, and he's timing you." % str(Cars.CARS[id].name).to_lower()


static func end_test_drive(game: Node) -> String:
	var td: Dictionary = game.facts.get("test_drive", {})
	if td.is_empty():
		return ""
	game.facts.erase("test_drive")
	if game.vehicle == td.id:
		game.vehicle = str(td.prev)
	return "Time's up. The salesman takes the keys back."


## Call from the poll loop. Ends the test drive after the hour.
static func test_drive_check(game: Node) -> String:
	var td: Dictionary = game.facts.get("test_drive", {})
	if td.is_empty() or Cars.clock_now(game) < float(td.until):
		return ""
	return end_test_drive(game)


# ---------- car-theft ring ----------
static func ring(game: Node) -> Dictionary:
	if not game.facts.has("ring"):
		game.facts["ring"] = {"thieves": 0, "order": "", "busted": 0}
	return game.facts.ring


static func hire_thief(game: Node) -> String:
	var r := ring(game)
	if int(r.thieves) >= MAX_THIEVES:
		return "Four thieves is a ring. Five is a headline."
	if game.money < THIEF_PRICE:
		return "A decent thief wants $%d up front." % THIEF_PRICE
	game._cash(-THIEF_PRICE, "Hired a car thief")
	r.thieves = int(r.thieves) + 1
	return "You hire a thief. Gloves, slim-jim, a bad haircut."


## One morning of the ring: each thief steals a street car and the chop shop pays by the car's price, more
## for the day's order. Heat grows with the haul; busted thieves cost you bail and the man.
static func morning(game: Node, rng: RandomNumberGenerator) -> String:
	var r := ring(game)
	if int(r.thieves) <= 0 or not game.facts.has("biz"):
		return ""
	var order := str(r.order)
	var total := 0
	var lines := 0
	var busted := 0
	var steal_ids: Array = ["sedan", "sedan", "hatch", "hatch", "taxi", "pickup", "van", "suv", "muscle", "coupe", "limo"]
	for i in int(r.thieves):
		var id: String = steal_ids[rng.randi() % steal_ids.size()]
		var heat: float = float(game.facts.biz.heat)
		if rng.randf() < clampf(heat * BUST_PER_HEAT, 0.0, 0.5):
			busted += 1
			continue
		var pay := int(float(Cars.CARS[id].price) * RING_CUT)
		if id == order:
			pay = int(pay * ORDER_BONUS)
		total += pay
		lines += 1
		game.facts.biz.heat = heat + 2.0
	var neworder: String = steal_ids[rng.randi() % steal_ids.size()]
	r.order = neworder
	var msg := ""
	if total > 0:
		game._gain(total, 0, "Car ring")
		msg = "The ring moved %d car%s: $%s." % [lines, "s" if lines != 1 else "", Retro.fmt(total)]
	if busted > 0:
		var bail := 5000 * busted
		r.thieves = maxi(0, int(r.thieves) - busted)
		r.busted = int(r.busted) + busted
		game._cash(-mini(bail, game.money), "Bail for a thief")
		msg += " %d thief picked up; bail $%s and he talks to nobody." % [busted, Retro.fmt(bail)]
	return (msg + " Tomorrow's order: %s at +50%%." % str(Cars.CARS[neworder].name).to_lower()).strip_edges()


# ---------- phone options ----------
static func options(game: Node, sid: String) -> Array:
	var out: Array = []
	if sid == "racing":
		var lg := league(game)
		out.append({"id": "table", "name": "Standings", "desc": _table(game), "cost": 0})
		out.append({"id": "enter", "name": "Run the weekly race (day %d)" % int(lg.next), "desc": "Fee $%d. Prizes $3,000 / $1,000 / $300; points toward the championship. A good car matters, but it's never certain." % ENTRY, "cost": ENTRY})
		out.append({"id": "watch", "name": "Watch from the fence", "desc": "Only your bet rides.", "cost": 0})
		var probs := win_probs(game)
		for r in RIVALS:
			out.append({"id": "bet:" + str(r.id), "name": "Bet $%d on %s (%.1fx)" % [STAKE, r.name, odds(game, str(r.id), probs)], "desc": "%s Pays if %s wins the next race." % [r.taunt, str(r.name)], "cost": STAKE})
		out.append({"id": "bet:me", "name": "Bet $%d on yourself (%.1fx)" % [STAKE, odds(game, "me", probs)], "desc": "Only if you also run it. Confidence is cheap.", "cost": STAKE})
		out.append({"id": "meet", "name": "Night car meet (9pm to 4am)", "desc": "Show the car off in the industrial area. Respect, and a tip on parts.", "cost": 0})
	elif sid == "ring":
		var r := ring(game)
		out.append({"id": "status", "name": "Ring status", "desc": "%d thief(s). Today's order: %s. Cars pay about %d%% of their price, +50%% for the order." % [int(r.thieves), str(Cars.CARS[r.order].name).to_lower() if str(r.order) != "" else "none yet", int(RING_CUT * 100)], "cost": 0})
		out.append({"id": "hire", "name": "Hire a thief", "desc": "Up to %d. Each steals a car a night; heat climbs with the haul." % MAX_THIEVES, "cost": THIEF_PRICE})
	if sid == "ring":
		out.append({"id": "chop", "name": "Chop the car you drive", "desc": "Only a hot (stolen) car you own. The shop pays %d%% of its price and it leaves your garage." % int(CHOP_NOW * 100), "cost": 0})
		out.append({"id": "orders", "name": "Today's order", "desc": "The shop wants a %s. Thieves who bring it get +50%%." % (str(Cars.CARS[str(ring(game).order)].name).to_lower() if str(ring(game).order) != "" else "whatever turns up"), "cost": 0})
	for d in out:
		d["risk"] = ""
		d["cd"] = 0
	return out


static func _table(game: Node) -> String:
	var s := "Race %d of %d. " % [int(league(game).round), SEASON]
	for r in standings(game):
		s += "%s %d, " % [r.name, r.pts]
	return s.trim_suffix(", ")


static func use(game: Node, oid: String, rng: RandomNumberGenerator) -> String:
	match oid:
		"table": return _table(game)
		"enter": return hold_race(game, true, rng)
		"watch": return hold_race(game, false, rng)
		"meet": return attend_meet(game, rng)
		"hire": return hire_thief(game)
		"status": return options(game, "ring")[0].desc
		"orders": return options(game, "ring")[3].desc
		"chop": return chop_now(game)
	if oid.begins_with("bet:"):
		return place_bet(game, oid.get_slice(":", 1))
	return ""


## Sell the stolen car you are driving to the shop right away.
static func chop_now(game: Node) -> String:
	var id: String = game.vehicle
	if not Cars.CARS.has(id) or not Cars.is_hot(game, id):
		return "The shop only takes hot cars you're sitting in."
	var pay := Cars.chop_pay(game, int(Cars.CARS[id].price), CHOP_NOW)
	if pay <= 0:
		return "The shop is full for today. Come back tomorrow."
	var g: Array = Cars.garage(game)
	g.erase(id)
	game.facts["hot"].erase(id)
	game.vehicle = ""
	game._gain(pay, 0, "Chop shop")
	return "The %s is in pieces by sunrise. $%s, no questions." % [str(Cars.CARS[id].name).to_lower(), Retro.fmt(pay)]
