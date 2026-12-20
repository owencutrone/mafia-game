class_name Cars
extends RefCounted
## Cars you can buy after the lent starter car (Sunset Motors, Eastside). Each one trades
## speed, trunk space, looks and how much attention it draws. You own several; the garage
## (Game.facts.garage) holds them and Game.vehicle is the one you drive.

const CARS := {
	"beater": {"name": "Rusty beater", "price": 0, "speed": 1.0, "trunk": 5, "heat": 0.0, "color": "8a6e4a", "pitch": "Came with the trailer. Doors open from the inside only."},
	"hatch": {"name": "'71 Hatchback", "price": 700, "speed": 1.6, "trunk": 6, "heat": 0.0, "color": "c9a86a", "pitch": "Nobody looks twice at it. That's the point."},
	"sedan": {"name": "Family sedan", "price": 1800, "speed": 2.2, "trunk": 10, "heat": 0.2, "color": "1e1e24", "pitch": "Big trunk, soft seats, looks like a dentist drives it."},
	"van": {"name": "Panel van", "price": 2400, "speed": 1.8, "trunk": 20, "heat": 0.5, "color": "d9d4c0", "pitch": "Fits a lot of 'flowers'. Cops love to pull vans over."},
	"muscle": {"name": "Muscle car", "price": 5500, "speed": 3.0, "trunk": 4, "heat": 1.5, "color": "b0303a", "pitch": "Loud, red and fast. Every cop in town knows it by sound."},
	"limo": {"name": "Black Cadillac", "price": 12000, "speed": 2.4, "trunk": 12, "heat": 1.0, "color": "15151c", "pitch": "When you pull up in this, people stand up."},
}
const TUNE_PRICE := 300 # the mechanic: +15% speed, once per car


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
	return s


static func buy(game: Node, id: String) -> String:
	var c: Dictionary = CARS[id]
	if id in garage(game):
		game.vehicle = id
		return "You take the %s out of the garage." % c.name.to_lower()
	if game.money < int(c.price):
		return "The %s is $%d. The salesman's smile fades." % [c.name.to_lower(), int(c.price)]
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
		return "Tune-up is $%d." % TUNE_PRICE
	game._cash(-TUNE_PRICE, "Mechanic: tune-up")
	game.facts.tuned.append(id)
	return "Sal the mechanic (no relation) tunes the %s. It growls now." % CARS[id].name.to_lower()


## Flashy cars draw police attention each day you own and drive them.
static func daily_heat(game: Node) -> float:
	return float(CARS.get(game.vehicle, {}).get("heat", 0.0))
