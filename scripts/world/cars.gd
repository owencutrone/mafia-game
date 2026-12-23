class_name Cars
extends RefCounted
## Cars you can buy after the lent starter car (Sunset Motors, Eastside). Each one trades
## speed, trunk space, looks and how much attention it draws. You own several; the garage
## (Game.facts.garage) holds them and Game.vehicle is the one you drive.

const CARS := {
	"clunker": {"name": "Used clunker", "price": 2500, "speed": 1.3, "trunk": 4, "heat": 0.0, "color": "7a8a6a", "pitch": "Runs. Mostly. The salesman will not say more."},
	"boat": {"name": "The Boat", "price": 0, "speed": 1.4, "trunk": 8, "heat": 0.0, "color": "d8c47a", "pitch": "1987 Buick LeSabre, the color of old butter. One door is a different car's. Apologize and she'll take you anywhere."},
	"beater": {"name": "Rusty beater", "price": 0, "speed": 1.0, "trunk": 5, "heat": 0.0, "color": "8a6e4a", "pitch": "Came with the trailer. Doors open from the inside only."},
	"hatch": {"name": "'71 Hatchback", "price": 7000, "speed": 1.6, "trunk": 6, "heat": 0.0, "color": "c9a86a", "pitch": "Nobody looks twice at it. That's the point."},
	"sedan": {"name": "Family sedan", "price": 32000, "speed": 2.2, "trunk": 10, "heat": 0.2, "color": "1e1e24", "pitch": "Big trunk, soft seats, looks like a dentist drives it."},
	"van": {"name": "Panel van", "price": 45000, "speed": 1.8, "trunk": 20, "heat": 0.5, "color": "d9d4c0", "pitch": "Fits a lot of 'flowers'. Cops love to pull vans over."},
	"muscle": {"name": "Muscle car", "price": 68000, "speed": 3.0, "trunk": 4, "heat": 1.5, "color": "b0303a", "pitch": "Loud, red and fast. Every cop in town knows it by sound."},
	"scooter": {"name": "Vespa scooter", "price": 4000, "speed": 2.0, "trunk": 1, "heat": 0.0, "accel": 3.0, "color": "5fa8a0", "pitch": "Zips between cars. Fits one grocery bag. Mamma mia."},
	"bike": {"name": "Black chopper", "price": 28000, "speed": 3.4, "trunk": 2, "heat": 1.0, "accel": 2.6, "color": "222222", "pitch": "No doors, no trunk, no roof. Every cop notices the noise."},
	"limo": {"name": "Black Cadillac", "price": 185000, "speed": 2.4, "trunk": 12, "heat": 1.0, "color": "15151c", "pitch": "When you pull up in this, people stand up."},
}
const REPAIR_PER_POINT := 6   # dollars per damage point at Sal's
const JACK_HEAT := 6.0
## Handling: how fast a car reaches top speed (higher = snappier). Vans and limos wallow.
const ACCEL := {"van": 0.9, "limo": 0.8, "muscle": 1.8, "sedan": 1.2, "clunker": 0.7, "boat": 0.8}
## Personality: how long a car takes to stop (1 = normal, higher = floaty boat) and how easily it chirps its tires.
## Limo = the Boat, sedan = DeLuca Sedan, muscle = Lowrider, van = Stingrays Van, hatch = Hatchback.
const BRAKE := {"limo": 1.8, "boat": 1.8, "van": 1.5, "sedan": 1.2, "clunker": 1.3, "muscle": 0.7, "hatch": 0.8, "scooter": 0.6, "bike": 0.6}
const SKIDDY := {"muscle": 1.6, "hatch": 1.1, "bike": 1.3, "scooter": 0.5, "limo": 0.4, "boat": 0.4, "van": 0.6}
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
	return s * Perks.driving_mult(game)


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
	if has_mod(game, game.vehicle, "plates"):
		return 0.0
	return float(CARS.get(game.vehicle, {}).get("heat", 0.0))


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
const MODS := {"stash": {"name": "Hidden compartment", "price": 7000}, "tires": {"name": "Racing tires", "price": 4500}, "armor": {"name": "Armor plating", "price": 9000}, "plates": {"name": "Clean plates", "price": 6000}}

static func has_mod(game: Node, id: String, mod: String) -> bool:
	return mod in game.facts.get("mods", {}).get(id, [])


static func install(game: Node, mod: String) -> String:
	var id: String = game.vehicle
	if not CARS.has(id) or not MODS.has(mod):
		return "Sal only works on cars you own."
	if has_mod(game, id, mod):
		return "It already has %s." % MODS[mod].name.to_lower()
	if game.money < int(MODS[mod].price):
		return "%s costs $%s." % [MODS[mod].name, Retro.fmt(int(MODS[mod].price))]
	game._cash(-int(MODS[mod].price), "Mechanic: " + MODS[mod].name.to_lower())
	if not game.facts.has("mods"):
		game.facts.mods = {}
	if not game.facts.mods.has(id):
		game.facts.mods[id] = []
	game.facts.mods[id].append(mod)
	return "Sal bolts on the %s. Sal charges for the bolts too." % MODS[mod].name.to_lower()


## Stopping distance factor (see BRAKE).
static func brake(id: String) -> float:
	return float(BRAKE.get(id, 1.0))


## How much the car skids and smokes on hard stops and sharp corners, 0..2.
static func skiddy(id: String) -> float:
	return float(SKIDDY.get(id, 1.0))


static func accel(id: String, game: Node = null) -> float:
	var a := float(CARS.get(id, {}).get("accel", ACCEL.get(id, 1.0)))
	if game != null and has_mod(game, id, "tires"):
		a *= 1.3
	return a


## Damage 0..100 per car id. Above 30 it slows the car; at 100 it barely moves.
static func damage(game: Node, id: String) -> float:
	return float(game.facts.get("car_damage", {}).get(id, 0.0))


static func hit(game: Node, id: String, amount: float) -> void:
	if not CARS.has(id):
		return
	if has_mod(game, id, "armor"):
		amount *= 0.5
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
	return "Fresh paint. Nobody will recognise it, except everyone."


static func color_of(game: Node, id: String) -> String:
	return str(game.facts.get("paint", {}).get(id, CARS.get(id, {}).get("color", "f1ede4")))


## Car-jack a parked car: free car, big heat, a 25% chance the owner fights back (damage to you handled by caller).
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


## Parking: F leaves your car on the tile you stand on; F beside it again gets back in.
## While parked you are on foot (vehicle ""). Facts: parked = {id, x, y}.
static func park(game: Node, tile: Vector2i, pos := Vector2.INF, ang := 0.0) -> String:
	if game.vehicle == "" or not CARS.has(game.vehicle):
		return ""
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
