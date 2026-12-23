class_name Cars
extends RefCounted
## Cars you can buy after the lent starter car (Sunset Motors, Eastside). Each one trades
## speed, trunk space, looks and how much attention it draws. You own several; the garage
## (Game.facts.garage) holds them and Game.vehicle is the one you drive.

const CARS := {
	"clunker": {"name": "Used clunker", "price": 2500, "speed": 1.3, "trunk": 7, "heat": 0.0, "color": "7a8a6a", "pitch": "Runs. Mostly. The salesman will not say more."},
	"boat": {"name": "The Boat", "price": 0, "speed": 1.4, "trunk": 8, "heat": 0.0, "color": "d8c47a", "pitch": "1987 Buick LeSabre, the color of old butter. One door is a different car's. Apologize and she'll take you anywhere."},
	"beater": {"name": "Rusty beater", "price": 0, "speed": 1.0, "trunk": 5, "heat": 0.0, "color": "8a6e4a", "pitch": "Came with the trailer. Doors open from the inside only."},
	"hatch": {"name": "'71 Hatchback", "price": 7000, "speed": 1.6, "trunk": 6, "heat": 0.0, "color": "c9a86a", "pitch": "Nobody looks twice at it. That's the point."},
	"sedan": {"name": "Family sedan", "price": 32000, "speed": 2.2, "trunk": 10, "heat": 0.2, "color": "1e1e24", "pitch": "Big trunk, soft seats, looks like a dentist drives it."},
	"van": {"name": "Panel van", "price": 45000, "speed": 1.8, "trunk": 20, "heat": 0.5, "color": "d9d4c0", "pitch": "Fits a lot of 'flowers'. Cops love to pull vans over."},
	"muscle": {"name": "Muscle car", "price": 68000, "speed": 3.0, "trunk": 4, "heat": 1.5, "color": "b0303a", "pitch": "Loud, red and fast. Every cop in town knows it by sound."},
	"scooter": {"name": "Vespa scooter", "price": 4000, "speed": 2.0, "trunk": 1, "heat": 0.0, "accel": 3.0, "color": "5fa8a0", "pitch": "Zips between cars. Fits one grocery bag. Mamma mia."},
	"bike": {"name": "Black chopper", "price": 28000, "speed": 3.4, "trunk": 2, "heat": 1.0, "accel": 2.6, "color": "222222", "pitch": "No doors, no trunk, no roof. Every cop notices the noise."},
	"pickup": {"name": "Pickup truck", "price": 22000, "speed": 2.0, "trunk": 14, "heat": 0.1, "color": "7a5a3a", "pitch": "Bed full of whatever. Slow off the line, never stuck."},
	"taxi": {"name": "Checker cab", "price": 15000, "speed": 1.9, "trunk": 6, "heat": 0.0, "color": "e8c42a", "pitch": "Nobody notices a cab. Nobody asks where it's been."},
	"suv": {"name": "Black SUV", "price": 55000, "speed": 2.5, "trunk": 14, "heat": 0.4, "color": "20242c", "pitch": "Heavy, tinted, plenty of room. Looks like a bodyguard."},
	"coupe": {"name": "Sport coupe", "price": 95000, "speed": 3.3, "trunk": 2, "heat": 1.2, "color": "2a6f97", "pitch": "Two seats, one purpose. It drifts if you look at it hard."},
	"sportbike": {"name": "Sport bike", "price": 42000, "speed": 3.9, "trunk": 0, "heat": 1.4, "accel": 3.2, "color": "c2182b", "pitch": "Two wheels, no excuses. Fastest thing on the road and the rider is the crumple zone."},
	"cruiser": {"name": "Cruiser motorcycle", "price": 24000, "speed": 2.8, "trunk": 2, "heat": 0.8, "accel": 1.9, "color": "262626", "pitch": "Chrome, saddlebags and a rumble you feel in your teeth. Steady in corners, not quick."},
	"tuner": {"name": "Drift tuner", "price": 38000, "speed": 2.3, "trunk": 3, "heat": 0.6, "color": "e0a030", "pitch": "Light, stiff, built to hang the tail out. Corners like a dream, stops like a wish."},
	"armored": {"name": "Armored Suburban", "price": 240000, "speed": 2.0, "trunk": 10, "heat": 0.8, "color": "2c2f36", "pitch": "Bulletproof glass, run-flats, two tons. Rival bullets bounce. It wallows in corners."},
	"limo": {"name": "Black Cadillac", "price": 185000, "speed": 2.4, "trunk": 12, "heat": 1.0, "color": "15151c", "pitch": "When you pull up in this, people stand up."},
}
const REPAIR_PER_POINT := 6   # dollars per damage point at Sal's
const JACK_HEAT := 6.0
## Handling: how fast a car reaches top speed (higher = snappier). Vans and limos wallow.
const ACCEL := {"tuner": 1.5, "armored": 0.6, "pickup": 0.8, "taxi": 1.0, "suv": 1.0, "coupe": 2.0, "van": 0.9, "limo": 0.8, "muscle": 1.8, "sedan": 1.2, "clunker": 0.7, "boat": 0.8}
## Personality: how long a car takes to stop (1 = normal, higher = floaty boat) and how easily it chirps its tires.
## Limo = the Boat, sedan = DeLuca Sedan, muscle = Lowrider, van = Stingrays Van, hatch = Hatchback.
const BRAKE := {"sportbike": 0.6, "cruiser": 0.9, "tuner": 0.9, "armored": 1.7, "pickup": 1.3, "suv": 1.35, "taxi": 1.0, "coupe": 0.65, "limo": 1.8, "boat": 1.8, "van": 1.5, "sedan": 1.2, "clunker": 1.3, "muscle": 0.7, "hatch": 0.8, "scooter": 0.6, "bike": 0.6}
const SKIDDY := {"sportbike": 1.2, "cruiser": 0.7, "tuner": 2.0, "armored": 0.3, "coupe": 1.8, "pickup": 0.7, "suv": 0.5, "taxi": 0.9, "muscle": 1.6, "hatch": 1.1, "bike": 1.3, "scooter": 0.5, "limo": 0.4, "boat": 0.4, "van": 0.6}
## Handling: cornering grip (1 = normal; higher sticks to the road, lower slides). Weight: 1 = a sedan;
## heavy cars shrug off hits and are hard to spin, light ones get thrown. Armor: share of gunfire shrugged off.
const GRIP := {"sportbike": 1.3, "cruiser": 1.0, "coupe": 1.2, "sedan": 1.0, "taxi": 1.0, "hatch": 1.15, "suv": 1.0, "pickup": 0.9, "van": 0.8, "limo": 0.85, "armored": 0.8, "muscle": 0.8, "tuner": 0.75, "scooter": 1.3, "bike": 1.2, "clunker": 0.7, "boat": 0.7}
const WEIGHT := {"sportbike": 0.35, "cruiser": 0.6, "scooter": 0.3, "bike": 0.4, "hatch": 0.7, "tuner": 0.75, "coupe": 0.85, "clunker": 0.9, "taxi": 1.0, "sedan": 1.0, "muscle": 1.2, "pickup": 1.4, "boat": 1.4, "suv": 1.5, "van": 1.6, "limo": 1.7, "armored": 2.4}
const ARMOR := {"limo": 0.5, "armored": 0.95, "suv": 0.2, "van": 0.1}
## Two-wheelers: quick and agile, but the rider is exposed (no armor, bigger damage) and a hard hit throws him.
const MOTO := ["scooter", "bike", "sportbike", "cruiser"]
const RIDER_DAMAGE := 1.5      # rams and falls hurt a bike more
const THROW_BASE := 190.0      # px/s impact that throws the lightest bike's rider (heavier needs more)

static func is_moto(id: String) -> bool:
	return id in MOTO


## Does a crash at this closing speed (px/s) throw the rider off? Light bikes throw sooner. For the ragdoll code.
static func crash_throw(game: Node, id: String, impact: float) -> bool:
	if not is_moto(id):
		return false
	return impact >= THROW_BASE * (0.7 + 0.6 * weight(id, game))


const LENT := ["pizza_car", "delivery_van", "produce_truck"]
const DELIVERY_FEE := 400 # buying from the phone: the car is driven to your door
const TUNE_PRICE := 3000 # the mechanic: +15% speed, once per car


static func garage(game: Node) -> Array:
	if not game.facts.has("garage"):
		game.facts.garage = []
	return game.facts.garage


static func speed(game: Node, id: String) -> float:
	if not CARS.has(id):
		return 2.2
	var s: float = CARS[id].speed
	if id in game.facts.get("tuned", []):
		s *= 1.15
	if has_mod(game, id, "engine"):
		s *= 1.12
	return s * Perks.driving_mult(game)


## Trunk slots: the car's own plus a trunk upgrade.
static func trunk_cap(game: Node, id: String) -> int:
	if not CARS.has(id):
		return 0
	return int(CARS[id].trunk) + (4 if has_mod(game, id, "trunk") else 0)


static func buy(game: Node, id: String) -> String:
	var c: Dictionary = CARS[id]
	if id in garage(game):
		game.vehicle = id
		return "You take the %s out of the garage." % c.name.to_lower()
	if game.money < int(c.price):
		return "The %s is $%s. The salesman's smile fades." % [c.name.to_lower(), Retro.fmt(int(c.price))]
	game._cash(-int(c.price), "Bought: " + c.name)
	garage(game).append(id)
	var lent: bool = game.vehicle in ["pizza_car", "delivery_van", "produce_truck"]
	game.vehicle = id
	game.remember("Bought a %s." % c.name.to_lower())
	game.changed.emit()
	return "The %s is yours.%s" % [c.name.to_lower(), " You return the borrowed car with a full tank, like you were told." if lent else ""]


static func tune(game: Node) -> String:
	var id: String = game.vehicle
	if not CARS.has(id):
		return "The mechanic won't touch a car that isn't yours."
	if not game.facts.has("tuned"):
		game.facts.tuned = []
	if id in game.facts.tuned:
		return "Already tuned. Any more and it'll come apart."
	if game.money < TUNE_PRICE:
		return "Tune-up is $%s." % Retro.fmt(int(TUNE_PRICE))
	game._cash(-TUNE_PRICE, "Mechanic: tune-up")
	game.facts.tuned.append(id)
	return "Sal the mechanic (no relation) tunes the %s. It growls now." % CARS[id].name.to_lower()


## Flashy cars draw police attention each day you own and drive them.
static func daily_heat(game: Node) -> float:
	if has_mod(game, game.vehicle, "plates") or Cover.plates_on(game):
		return 0.0
	return float(CARS.get(game.vehicle, {}).get("heat", 0.0)) + (1.0 if is_hot(game, game.vehicle) else 0.0)


## Chapter one ends: whoever lent you a car wants it back. Returns the news line, or "".
static func take_back(game: Node) -> String:
	if not game.vehicle in LENT:
		return ""
	var who: String = {"pizza_car": Perro.t("Nonna Lucia"), "delivery_van": "Manager Han", "produce_truck": "Mateo"}.get(game.vehicle, "The boss")
	game.vehicle = ""
	game.remember("%s took the borrowed car back. Time to buy my own." % who)
	return "%s wants the car back. \"You're a made guy now, buy your own.\" Try Sunset Motors, or the Cars app on your phone." % who


## Buy from the phone: no test drive, $400 delivery.
static func buy_remote(game: Node, id: String) -> String:
	var c: Dictionary = CARS[id]
	if id in garage(game):
		game.vehicle = id
		return "You take the %s out of the garage." % str(c.name).to_lower()
	if game.money < int(c.price) + DELIVERY_FEE:
		return "The %s is $%s plus $%s delivery." % [str(c.name).to_lower(), Retro.fmt(int(c.price)), Retro.fmt(int(DELIVERY_FEE))]
	game._cash(-DELIVERY_FEE, "Car delivery")
	return buy(game, id)


## Garage upgrades, bought once per car at Sal's: tires (+30% handling), armor (half crash damage), plates (no daily heat).
const MODS := {"stash": {"name": "Hidden compartment", "price": 7000}, "tires": {"name": "Racing tires", "price": 4500}, "armor": {"name": "Armor plating", "price": 9000}, "plates": {"name": "Clean plates", "price": 6000},
	"engine": {"name": "Engine rebuild (+12% speed, +15% accel)", "price": 12000}, "brakes": {"name": "Sport brakes (stop 20% shorter)", "price": 3500},
	"suspension": {"name": "Stiff suspension (+15% grip, harder to spin)", "price": 6000}, "trunk": {"name": "Bigger trunk (+4 slots)", "price": 5000}}

static func has_mod(game: Node, id: String, mod: String) -> bool:
	return mod in game.facts.get("mods", {}).get(id, [])


static func install(game: Node, mod: String) -> String:
	var id: String = game.vehicle
	if not CARS.has(id) or not MODS.has(mod):
		return "Sal only works on cars you own."
	if has_mod(game, id, mod):
		return "It already has %s." % MODS[mod].name.to_lower()
	var price := int(MODS[mod].price)
	var disc: bool = bool(game.facts.get("meet_discount", false))
	if disc:
		price = int(price * 0.8)
	if game.money < price:
		return "%s costs $%s." % [MODS[mod].name, Retro.fmt(price)]
	if disc:
		game.facts.erase("meet_discount")
	game._cash(-price, "Mechanic: " + MODS[mod].name.to_lower())
	if not game.facts.has("mods"):
		game.facts.mods = {}
	if not game.facts.mods.has(id):
		game.facts.mods[id] = []
	game.facts.mods[id].append(mod)
	return "Sal bolts on the %s. Sal charges for the bolts too." % MODS[mod].name.to_lower()


## Stopping distance factor (see BRAKE).
static func brake(id: String, game: Node = null) -> float:
	return float(BRAKE.get(id, 1.0)) * (0.8 if game != null and has_mod(game, id, "brakes") else 1.0)


## How much the car skids and smokes on hard stops and sharp corners, 0..2.
static func skiddy(id: String) -> float:
	return float(SKIDDY.get(id, 1.0))


static func grip(id: String, game: Node = null) -> float:
	var g := float(GRIP.get(id, 1.0))
	if game != null and has_mod(game, id, "tires"):
		g *= 1.2
	if game != null and has_mod(game, id, "suspension"):
		g *= 1.15
	return g


static func weight(id: String, game: Node = null) -> float:
	return float(WEIGHT.get(id, 1.0)) * (1.15 if game != null and has_mod(game, id, "suspension") else 1.0)


static func armor(id: String, game: Node = null) -> float:
	return clampf(float(ARMOR.get(id, 0.0)) + (0.3 if game != null and has_mod(game, id, "armor") else 0.0), 0.0, 0.95)


## Gunfire damage after armor (rams use hit() directly, armor plating halves those).
static func shot(game: Node, id: String, amount: float) -> void:
	hit(game, id, amount * (1.0 - armor(id, game)))


## One-line stats for the dealer and garage.
static func stats_line(id: String) -> String:
	var c: Dictionary = CARS.get(id, {})
	var a := float(c.get("accel", ACCEL.get(id, 1.0)))
	var drift := "drifty" if skiddy(id) >= 1.5 else ("loose" if skiddy(id) >= 1.0 else "planted")
	var cls := "Motorcycle.  " if is_moto(id) else ""
	var arm := "  Armor %d%%." % roundi(armor(id) * 100.0) if armor(id) > 0.0 else ""
	return cls + "Top %.1f  Accel %.1f  Grip %.2f  %s  Weight %.1f  Trunk %d.%s" % [float(c.get("speed", 1.0)), a, grip(id), drift, weight(id), int(c.get("trunk", 0)), arm]


static func accel(id: String, game: Node = null) -> float:
	var a := float(CARS.get(id, {}).get("accel", ACCEL.get(id, 1.0)))
	if game != null and has_mod(game, id, "tires"):
		a *= 1.3
	if game != null and has_mod(game, id, "engine"):
		a *= 1.15
	return a


## Damage 0..100 per car id. Above 30 it slows the car; at 100 it barely moves.
static func damage(game: Node, id: String) -> float:
	return float(game.facts.get("car_damage", {}).get(id, 0.0))


static func hit(game: Node, id: String, amount: float) -> void:
	if not CARS.has(id):
		return
	if has_mod(game, id, "armor"):
		amount *= 0.5
	if is_moto(id):
		amount *= RIDER_DAMAGE
	if not game.facts.has("car_damage"):
		game.facts.car_damage = {}
	game.facts.car_damage[id] = clampf(damage(game, id) + amount, 0.0, 100.0)


## Speed multiplier from damage: 1.0 until 30, then down to 0.35.
static func damage_mult(game: Node, id: String) -> float:
	var d := damage(game, id)
	return 1.0 if d <= 30.0 else lerpf(1.0, 0.35, (d - 30.0) / 70.0)


static func repair_cost(game: Node, id: String) -> int:
	return int(ceil(damage(game, id))) * REPAIR_PER_POINT


static func repair(game: Node) -> String:
	var id: String = game.vehicle
	var cost := repair_cost(game, id)
	if not CARS.has(id) or cost <= 0:
		return "Sal walks around it twice. \"Nothing wrong. Go away.\""
	if game.money < cost:
		return "Bodywork is $%s. Sal does not do payment plans." % Retro.fmt(int(cost))
	game._cash(-cost, "Mechanic: bodywork")
	game.facts.car_damage[id] = 0.0
	return "Sal hammers out the dents. Good as used."


const PAINT_PRICE := 1200
const PAINTS := ["b0303a", "1e1e24", "d9d4c0", "2a6f97", "e0a030", "4f7a4a"]

static func respray(game: Node) -> String:
	var id: String = game.vehicle
	if not CARS.has(id):
		return "Sal only paints cars you own."
	if game.money < PAINT_PRICE:
		return "A paint job is $%s." % Retro.fmt(int(PAINT_PRICE))
	if not game.facts.has("paint"):
		game.facts.paint = {}
	var cur: String = game.facts.paint.get(id, CARS[id].color)
	var nxt: String = PAINTS[(PAINTS.find(cur) + 1) % PAINTS.size()]
	game._cash(-PAINT_PRICE, "Mechanic: paint")
	game.facts.paint[id] = nxt
	if game.facts.has("hot"):
		game.facts["hot"].erase(id)
	return "Fresh paint. Nobody will recognise it, except everyone."


static func color_of(game: Node, id: String) -> String:
	return str(game.facts.get("paint", {}).get(id, CARS.get(id, {}).get("color", "f1ede4")))


## Which car you get when you take a street car of this kind (CityLife.KINDS).
const KIND_CAR := {"sedan": "sedan", "hatch": "hatch", "van": "van", "delivery": "van", "pickup": "pickup", "taxi": "taxi", "suv": "suv", "limo": "limo"}
const CHOP_RATE := 0.15   # you already own it: the chop shop pays this share of the price
const FIGHT_CHANCE := 0.25
const CHOP_PER_DAY := 2        # the chop shop takes this many cars a day (all sources); the second pays half
const CHOP_PRICE_CAP := 60000  # it never values a car above this: a stolen limo is not a printing press


## Cars the chop shop can still take today.
static func chop_left(game: Node) -> int:
	var st: Dictionary = game.facts.get("chop", {})
	return CHOP_PER_DAY if int(st.get("day", -1)) != game.day else maxi(0, CHOP_PER_DAY - int(st.get("n", 0)))


## What the shop pays for a car of this price at this rate, and uses up one of today's slots. 0 = the shop is full.
static func chop_pay(game: Node, price: int, rate: float) -> int:
	var left := chop_left(game)
	if left <= 0:
		return 0
	var n := CHOP_PER_DAY - left
	game.facts["chop"] = {"day": game.day, "n": n + 1}
	return roundi(float(mini(price, CHOP_PRICE_CAP)) * rate * (1.0 if n == 0 else 0.5))


## Hot cars are stolen ones: they add daily heat until repainted or given clean plates.
static func is_hot(game: Node, id: String) -> bool:
	return id in game.facts.get("hot", [])


## Car-jack a real street car (moving or parked) of the given kind and paint (hex or "").
## You get that car type, in its paint, dented, and hot. If you already own one you sell it to a
## chop shop instead. The owner fights back 25% of the time (more damage, more heat).
## Returns the news line; sets game.vehicle only when you keep the car.
static func jack_kind(game: Node, kind: String, color: String, rng: RandomNumberGenerator) -> String:
	var id: String = KIND_CAR.get(kind, "sedan")
	var fight := rng.randf() < FIGHT_CHANCE
	var heat := JACK_HEAT + (3.0 if fight else 0.0)
	if typeof(game.get("biz")) == TYPE_DICTIONARY and game.biz.has("heat"):
		game.biz.heat = float(game.biz.heat) + heat
	var nm: String = str(CARS[id].name).to_lower()
	if id in garage(game):
		var cash := chop_pay(game, int(CARS[id].price), CHOP_RATE)
		if cash <= 0:
			return "You already own a %s and the chop shop is full for today. You leave this one at the curb.%s" % [nm, " The owner swung at you first." if fight else ""]
		game._gain(cash, 0, "Chop shop")
		game.remember("Sold a stolen %s to the chop shop." % nm)
		return "You already own a %s, so the chop shop pays $%s for this one.%s" % [nm, Retro.fmt(cash), " The owner swung at you first." if fight else ""]
	garage(game).append(id)
	game.vehicle = id
	if color != "":
		if not game.facts.has("paint"):
			game.facts.paint = {}
		game.facts.paint[id] = color
	if not game.facts.has("hot"):
		game.facts["hot"] = []
	game.facts["hot"].append(id)
	hit(game, id, rng.randf_range(5.0, 25.0) + (15.0 if fight else 0.0))
	game.remember(Perro.t("Stole a %s. Do not tell Nonna.") % nm)
	return "You take a %s. %s" % [nm, "The owner fights you for it and loses. " if fight else ""] + "It's hot until you repaint it or fit clean plates."


## Old random version, kept for tests and callers without a car in hand.
static func jack(game: Node, rng: RandomNumberGenerator) -> String:
	var pool := ["hatch", "sedan", "van", "muscle", "scooter", "clunker"]
	var id: String = pool[rng.randi() % pool.size()]
	if id in garage(game):
		return "You reach for the door of a %s. You already own one. Awkward." % CARS[id].name.to_lower()
	garage(game).append(id)
	game.vehicle = id
	hit(game, id, rng.randf_range(5.0, 25.0))
	game.remember(Perro.t("Stole a %s. Do not tell Nonna.") % CARS[id].name.to_lower())
	if typeof(game.get("biz")) == TYPE_DICTIONARY and game.biz.has("heat"):
		game.biz.heat = float(game.biz.heat) + JACK_HEAT
	return "You borrow a %s without asking. It has some dents already." % CARS[id].name.to_lower()


const VALET_FEE := 150

## Garage: the valet swaps the car you're driving for the next one you own. Only on foot or stopped.
static func next_owned(game: Node) -> String:
	if game.facts.has("impound"):
		return claim_impound(game)
	var g: Array = garage(game)
	if g.size() < 2 and not (g.size() == 1 and game.vehicle == ""):
		return "Your garage has only one car."
	if game.money < VALET_FEE:
		return "The valet wants $%d for the swap." % VALET_FEE
	var i: int = g.find(game.vehicle)
	var id: String = g[(i + 1) % g.size()]
	game._cash(-VALET_FEE, "Valet")
	game.facts.erase("parked")
	game.vehicle = id
	return "The valet brings round the %s." % str(CARS[id].name).to_lower()


## Parking: F leaves your car on the tile you stand on; F beside it again gets back in.
## While parked you are on foot (vehicle ""). Facts: parked = {id, x, y}.
static func park(game: Node, tile: Vector2i, pos := Vector2.INF, ang := 0.0) -> String:
	if game.vehicle == "" or not CARS.has(game.vehicle):
		return ""
	if game.facts.has("test_drive"):
		return StreetLeague.end_test_drive(game)
	game.facts.parked = {"id": game.vehicle, "x": tile.x, "y": tile.y}
	if pos != Vector2.INF: # exact spot and heading, so the car stays where you left it
		game.facts.parked.px = pos.x
		game.facts.parked.py = pos.y
		game.facts.parked.ang = ang
	game.vehicle = ""
	return "You park the %s." % CARS[game.facts.parked.id].name.to_lower()


## Where a parked car stands in map pixels (exact spot if known, else its tile center).
static func parked_pos(pk: Dictionary, view: Node) -> Vector2:
	if pk.has("px"):
		return Vector2(float(pk.px), float(pk.py))
	return view.tile_center(Vector2i(int(pk.x), int(pk.y)))


static func can_unpark(game: Node, tile: Vector2i) -> bool:
	if game.vehicle != "" or not game.facts.has("parked"):
		return false
	return true   # never strand the player: far away, the valet brings it round


static func unpark(game: Node, tile: Vector2i) -> String:
	if not can_unpark(game, tile):
		return ""
	var id: String = game.facts.parked.id
	var far: bool = absi(int(game.facts.parked.x) - tile.x) + absi(int(game.facts.parked.y) - tile.y) > 2
	game.facts.erase("parked")
	if far:
		game.vehicle = id
		return "A valet brings the %s round. \"Courtesy of the family.\"" % CARS[id].name.to_lower()
	game.vehicle = id
	return "You climb back into the %s." % CARS[id].name.to_lower()


## Pick a specific paint (the mechanic's colour chart). Also cools a stolen car.
static func respray_to(game: Node, color: String) -> String:
	var id: String = game.vehicle
	if not CARS.has(id):
		return "Sal only paints cars you own."
	if not color in PAINTS:
		return "Sal doesn't stock that colour."
	if game.money < PAINT_PRICE:
		return "A paint job is $%s." % Retro.fmt(int(PAINT_PRICE))
	game._cash(-PAINT_PRICE, "Mechanic: paint")
	if not game.facts.has("paint"):
		game.facts.paint = {}
	game.facts.paint[id] = color
	if game.facts.has("hot"):
		game.facts["hot"].erase(id)
	return "Fresh paint. Nobody will recognise it, except everyone."


# ---------- parking: tickets and towing ----------
const TOW_HOURS := 6.0   # a car left in a no-parking district this long gets towed
const TOW_FEE := 250
const TICKET_HOURS := 3.0


static func clock_now(game: Node) -> float:
	return float(game.day) * 24.0 + game.hour()


## Mark the parked car as left in a busy (no-parking) district or not. Called right after park().
static func mark_parking(game: Node, busy: bool) -> void:
	if game.facts.has("parked"):
		game.facts.parked["t"] = clock_now(game)
		game.facts.parked["busy"] = busy
		game.facts.parked["ticketed"] = false


## Call every few seconds. A busy-curb car earns a ticket after TICKET_HOURS and is towed after TOW_HOURS
## (Part 2 only, like other driving trouble). Returns a news line or "".
static func parking_check(game: Node) -> String:
	if not game.facts.has("parked") or not bool(game.facts.parked.get("busy", false)) or not game.facts.parked.has("t"):
		return ""
	if not CarTrouble.enabled(game):
		return ""
	var el: float = clock_now(game) - float(game.facts.parked.t)
	var id: String = game.facts.parked.id
	if el >= TOW_HOURS:
		game.facts.erase("parked")
		game.facts["impound"] = {"id": id, "fee": TOW_FEE}
		return "The %s was towed. Pay $%d at the impound lot: press G." % [str(CARS[id].name).to_lower(), TOW_FEE]
	if el >= TICKET_HOURS and not bool(game.facts.parked.get("ticketed", false)):
		game.facts.parked["ticketed"] = true
		game._cash(-CarTrouble.TICKET, "Parking ticket")
		return "A parking ticket on the %s: $%d. Move it before it gets towed." % [str(CARS[id].name).to_lower(), CarTrouble.TICKET]
	return ""


## Pay the impound fee and drive your car away.
static func claim_impound(game: Node) -> String:
	var im: Dictionary = game.facts.get("impound", {})
	if im.is_empty():
		return ""
	if game.money < int(im.fee):
		return "The impound clerk wants $%d. Come back with it." % int(im.fee)
	game._cash(-int(im.fee), "Impound fee")
	game.vehicle = str(im.id)
	game.facts.erase("impound")
	return "You pay $%d and get the %s back. The clerk does not smile." % [int(im.fee), str(CARS[game.vehicle].name).to_lower()]


# ---------- haul jobs: move parcels in your trunk ----------
const HAUL_DEST := ["diner", "club", "pub", "dragon", "taqueria", "grocery", "casino", "railyard", "pizzeria", "deli"]
const HAUL_PER_DAY := 2     # courier runs you can take a day
const HAUL_PER_SLOT := 55   # dollars a slot of cargo pays


static func haul_load(game: Node) -> int:
	return int(game.facts.get("haul", {}).get("n", 0))


## Accept a courier job sized to the trunk: you fill most of it, so a van earns far more than a scooter.
static func haul_start(game: Node, rng: RandomNumberGenerator) -> String:
	if game.facts.has("haul"):
		return "You are already carrying a parcel run."
	if int(game.facts.get("haul_day", -1)) == game.day and int(game.facts.get("haul_count", 0)) >= HAUL_PER_DAY:
		return Perro.t("Sal's cousin has no more parcels today. Come back tomorrow.")
	if not CARS.has(game.vehicle):
		return Perro.t("Sal's cousin needs a car with a trunk. Get in one.")
	var cap := trunk_cap(game, game.vehicle)
	if cap < 2:
		return "Nothing fits in a %s." % str(CARS[game.vehicle].name).to_lower()
	var n := maxi(1, int(cap * 0.8))
	var dest: String = HAUL_DEST[rng.randi() % HAUL_DEST.size()]
	var pay := n * HAUL_PER_SLOT
	if int(game.facts.get("haul_day", -1)) != game.day:
		game.facts["haul_day"] = game.day
		game.facts["haul_count"] = 0
	game.facts["haul_count"] = int(game.facts.get("haul_count", 0)) + 1
	game.facts["haul"] = {"n": n, "to": dest, "pay": pay, "by": game.day + 2}
	return "Loaded %d parcels. Drop them at %s by day %d for $%s. It sags the car a little." % [n, City.PLACE_DEFS[dest].name, game.day + 2, Retro.fmt(pay)]


## Call when you arrive at a place. Pays if it is the drop and the deadline holds; a late drop pays half.
static func haul_deliver(game: Node, place_id: String) -> String:
	var h: Dictionary = game.facts.get("haul", {})
	if h.is_empty() or str(h.to) != place_id:
		return ""
	var late: bool = game.day > int(h.by)
	var pay := int(h.pay) / (2 if late else 1)
	game.facts.erase("haul")
	game._gain(pay, 0, "Haul job")
	game.remember("Delivered a parcel run%s." % (" late" if late else ""))
	return "The parcels are signed for. $%s%s." % [Retro.fmt(pay), " (half: you were late)" if late else ""]
