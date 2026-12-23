class_name CarTrouble
extends RefCounted
## Driving trouble and getaway helpers (no fuel meter: breakdowns come from flat tires instead).
## Pure logic over Game.facts so tests and the chase/missions threads can call it directly.
## facts: flat (bool, current car), tail {eyes 0..100} for shake-the-tail.

const FLAT_CHANCE := 0.012     # per tile driven; 0 with armor plating (run-flats)
const PATCH_PRICE := 40
const TICKET := 35
const TICKET_CHANCE := 0.4     # parking at the curb in a busy district (caller passes busy)


## Trouble only happens in free-roam Part Two business play, never in the story or on timed jobs.
static func enabled(game: Node) -> bool:
	return game.chapter() >= 5 and not game.facts.has("wait_to") and not game.facts.has("ride_along")


## Heavy trunk cargo slows the car and rattles: 1.0 empty, down to 0.7 when full.
static func load_mult(game: Node) -> float:
	if game.vehicle == "" or not Cars.CARS.has(game.vehicle):
		return 1.0
	var bag: Dictionary = Inventory._bag(game, "trunk")
	var n := 0
	for k in bag:
		n += int(bag[k])
	var cap := maxi(1, Cars.trunk_cap(game, game.vehicle))
	n += Cars.haul_load(game)
	return 1.0 - 0.3 * clampf(float(n) / cap, 0.0, 1.0)


## A cop sees sagging suspension: extra attention when the trunk is over half full.
static func sag_heat(game: Node) -> float:
	return 1.0 if load_mult(game) < 0.85 else 0.0


static func speed_mult(game: Node) -> float:
	return load_mult(game) * (0.4 if game.facts.get("flat", false) and enabled(game) else 1.0)


## Roll once per tile. Returns a news line when a tire blows, else "".
static func roll_flat(game: Node, rng: RandomNumberGenerator) -> String:
	if not enabled(game) or game.vehicle == "" or game.facts.get("flat", false) or Cars.has_mod(game, game.vehicle, "armor"):
		return ""
	if rng.randf() < FLAT_CHANCE:
		game.facts.flat = true
		return "Bang. Flat tire. You limp along until Sal can patch it."
	return ""


static func patch(game: Node) -> String:
	if not game.facts.get("flat", false):
		return "Tires are fine. Sal is offended you asked."
	if game.money < PATCH_PRICE:
		game.facts.flat = false
		return "Sal patches it on the house. \"Pay me when you're rich.\""
	game._cash(-PATCH_PRICE, "Mechanic: tire patch")
	game.facts.flat = false
	return "Sal patches the tire."


## Hot-wire minigame: press the colour that matches the wire. Needs `wires` correct in a row.
static func hotwire(presses: Array, wires: Array) -> bool:
	return presses.size() >= wires.size() and presses.slice(0, wires.size()) == wires


## Parking at a busy curb can earn a ticket (auto-paid next morning by the caller via pay_ticket).
static func park_ticket(game: Node, busy: bool, rng: RandomNumberGenerator) -> String:
	if enabled(game) and busy and rng.randf() < TICKET_CHANCE:
		game._cash(-TICKET, "Parking ticket")
		return "A parking ticket on the windshield: $%s." % Retro.fmt(int(TICKET))
	return ""


## Shake the tail: "eyes" is how hard the cop car sees you (0..100). Each second it rises when
## you are in the open and falls in alleys/tunnels/one-ways; fast cars lose it quicker.
## Returns the new eyes value; at 0 you have lost them.
static func tail_step(eyes: float, delta: float, cover: bool, car_speed: float) -> float:
	var rate := (-14.0 - 4.0 * car_speed) if cover else (6.0 - 1.5 * car_speed)
	return clampf(eyes + rate * delta, 0.0, 100.0)


## Tail-a-car missions: score drops if you get too close or too far. 1.0 perfect, 0 spotted/lost.
static func follow_score(distance_tiles: float) -> float:
	if distance_tiles < 2.0:
		return 0.0   # spotted
	if distance_tiles > 9.0:
		return 0.0   # lost
	return 1.0 - absf(distance_tiles - 5.0) / 5.0
