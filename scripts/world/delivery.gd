class_name Delivery
extends RefCounted
## Part 2: van runs. Load boxes, pick a district and a route, send a driver (or drive yourself).
## The van drives on the city map (city.gd animates it); when it gets there, resolve() decides.
## State: Game.facts.biz.van = {good, qty, to, route, driver} while a run is out; biz.has_van once bought.
## Routes: main roads = fast, police stops scale with heat; back streets = slower, hijack risk.

const VAN_PRICE := 9000
const VAN_CAP := 20
const ROUTES := {
	"main": {"name": "Main roads", "speed": 1.4, "stop": 0.10, "hijack": 0.03},
	"back": {"name": "Back streets", "speed": 0.9, "stop": 0.03, "hijack": 0.10},
}
const BULK := 0.9 # a van sells at 90% of street price, but with no daily limit


static func buy_van(b: Dictionary, game: Node) -> String:
	if b.get("has_van", false):
		return "You already have a van."
	if game.money < VAN_PRICE:
		return "A van costs $%s." % Retro.fmt(int(VAN_PRICE))
	game._cash(-VAN_PRICE, "Bought a delivery van")
	b.has_van = true
	return "You bought a beat-up delivery van. It says 'FLOWERS' on the side. It has never carried flowers."


static func start(b: Dictionary, game: Node, g: String, to: String, route: String, driver: String) -> String:
	if not b.get("has_van", false):
		return "You need a van first."
	if b.has("van"):
		return "The van is already out."
	var n := mini(VAN_CAP, Business.stock_of(b, g))
	if n <= 0:
		return "Nothing to load."
	var left := n
	for l in b.lots:
		if l.good == g and left > 0:
			var take := mini(int(l.qty), left)
			l.qty = int(l.qty) - take
			left -= take
	b.lots = b.lots.filter(func(l): return int(l.qty) > 0)
	b.van = {"good": g, "qty": n, "to": to, "route": route, "driver": driver}
	var who := "You drive" if driver == "" else "%s drives" % game._short(driver)
	return "%s %d boxes of %s to %s by the %s." % [who, n, Business.GOODS[g].name, Business.MARKET_NAMES.get(to, to), ROUTES[route].name.to_lower()]


## Called when the van arrives (or immediately in tests). Returns what happened.
static func resolve(b: Dictionary, game: Node, rng: RandomNumberGenerator) -> String:
	if not b.has("van"):
		return ""
	var v: Dictionary = b.van
	b.erase("van")
	var r: Dictionary = ROUTES[v.route]
	var heat := float(b.heat)
	var who: String = "you" if v.driver == "" else game._short(v.driver)
	var roll := rng.randf()
	var stop: float = float(r.stop) + heat / 300.0
	var h: float = game.hour()
	if Weather.rain(game.day, h) > 0.5 or Weather.fog(game.day, h) > 0.5: # cops stay in their cars
		stop *= 0.5
	if roll < stop:
		b.heat = heat + 8.0
		if v.driver != "" and game.crew != null and game.crew.members.has(v.driver):
			game.crew.members[v.driver].hurt_until_day = game.day + 3 # a few days in a cell
		return "POLICE STOP on the %s. They took all %d boxes. %s spent the night downtown." % [r.name.to_lower(), int(v.qty), who.capitalize()]
	if roll < stop + float(r.hijack):
		var lost := int(v.qty) / 2
		return "HIJACKED in the back streets. They got %d boxes before %s floored it out of there." % [lost, who] + _sell(b, game, v.to, v.good, int(v.qty) - lost)
	return "The van made it to %s." % Business.MARKET_NAMES.get(v.to, v.to) + _sell(b, game, v.to, v.good, int(v.qty))


static func _sell(b: Dictionary, game: Node, d: String, g: String, n: int) -> String:
	if n <= 0:
		return ""
	var earned := 0
	for i in n:
		earned += roundi(Business.price(b, d, g) * BULK)
		b.supply[d + ":" + g] = float(b.supply.get(d + ":" + g, 0.0)) + 1.0
	b.heat = float(b.heat) + float(Business.GOODS[g].heat) * n * 0.5
	game._gain(earned, 2, "Van run: %d %s to %s" % [n, Business.GOODS[g].name, Business.MARKET_NAMES.get(d, d)])
	return " Sold %d boxes for $%s." % [n, Retro.fmt(int(earned))]
