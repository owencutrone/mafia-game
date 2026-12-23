class_name Boats
extends RefCounted
## Boats kept at Cape Marina. They are not road vehicles (the harbor strip is too thin to drive on); they earn
## by cargo runs and cruises, so they are an asset like a front: a boat earns about 1% of its price a day at
## most (design/money-scale.md), pays a slip fee, and runs draw coast guard heat.
## State: facts.boats = {owned: [ids], last_run: {id: day}}. Pure logic; the marina panel and the phone use it.

const BOATS := {
	"skiff": {"name": "Aluminum skiff", "price": 18000, "cargo": 6, "speed": 1.2, "heat": 0.5, "pitch": "A dented boat with an outboard. Good for fishing, better for things that aren't fish."},
	"speedboat": {"name": "Speedboat", "price": 120000, "cargo": 12, "speed": 2.6, "heat": 1.0, "pitch": "Fast enough that the coast guard just waves. Twin engines, no questions."},
	"cruiser": {"name": "Cabin cruiser", "price": 450000, "cargo": 30, "speed": 1.8, "heat": 0.7, "pitch": "A floating hideout with a galley. Looks like a retired dentist's weekend."},
}
const MARINA := "marina"
const SLIP_RATE := 0.001   # of price, per day, paid at the morning
const RUN_RATE := 0.01     # of price: the most a run pays
const COAST_GUARD := 0.04  # base bust chance per run; fast boats and a clean name cut it


static func state(game: Node) -> Dictionary:
	if not game.facts.has("boats"):
		game.facts["boats"] = {"owned": [], "last_run": {}}
	return game.facts.boats


static func owned(game: Node) -> Array:
	return state(game).owned


static func buy(game: Node, id: String) -> String:
	if not BOATS.has(id):
		return ""
	if id in owned(game):
		return "You already own the %s." % str(BOATS[id].name).to_lower()
	var price := int(BOATS[id].price)
	if game.money < price:
		return "The %s is $%s." % [str(BOATS[id].name).to_lower(), Retro.fmt(price)]
	game._cash(-price, "Bought: " + str(BOATS[id].name))
	owned(game).append(id)
	game.remember("Bought a %s." % str(BOATS[id].name).to_lower())
	return "The %s is tied up in your slip." % str(BOATS[id].name).to_lower()


## Daily slip fees, called each morning. Returns a news line or "".
static func morning(game: Node) -> String:
	var o := owned(game)
	if o.is_empty():
		return ""
	var fee := 0
	for id in o:
		fee += int(float(BOATS[id].price) * SLIP_RATE)
	game._cash(-mini(fee, game.money), "Marina slip fees")
	return "Marina slip fees: $%s." % Retro.fmt(fee)


static func can_run(game: Node, id: String) -> String:
	if not id in owned(game):
		return "You don't own that boat."
	if int(state(game).last_run.get(id, -99)) >= game.day:
		return "The %s has already been out today." % str(BOATS[id].name).to_lower()
	return ""


## A cargo run to the freighters and back. Pays up to RUN_RATE of the boat's price; speed and a low heat
## keep the coast guard away. A bust loses the cargo money and adds heat.
static func run(game: Node, id: String, rng: RandomNumberGenerator) -> String:
	var why := can_run(game, id)
	if why != "":
		return why
	var b: Dictionary = BOATS[id]
	state(game).last_run[id] = game.day
	var heat: float = float(game.facts.biz.heat) if game.facts.has("biz") else 0.0
	var risk := clampf(COAST_GUARD + heat / 400.0 - 0.01 * float(b.speed), 0.01, 0.5)
	if rng.randf() < risk:
		if game.facts.has("biz"):
			game.facts.biz.heat = heat + 6.0
		return "The coast guard lights up behind the %s. You dump the load and run. Heat up." % str(b.name).to_lower()
	var pay := int(float(b.price) * RUN_RATE * rng.randf_range(0.6, 1.0))
	game._gain(pay, 0, "Boat run")
	if game.facts.has("biz"):
		game.facts.biz.heat = heat + float(b.heat) * 2.0
	return "The %s makes the run. $%s, a few wet boxes, no witnesses." % [str(b.name).to_lower(), Retro.fmt(pay)]


## A calm harbor cruise: relaxes stress and earns a little respect once a day. Needs any boat.
static func cruise(game: Node) -> String:
	if owned(game).is_empty():
		return "You need a boat."
	if int(game.facts.get("cruise_day", -1)) == game.day:
		return "Once a day is plenty. Your hair is still wet."
	game.facts["cruise_day"] = game.day
	game._gain(0, 1, "Harbor cruise")
	return "A slow loop past the skyline. Nobody calls, nobody shoots. Worth a point of respect."


static func options(game: Node) -> Array:
	var out: Array = []
	for id in owned(game):
		out.append({"id": "run:" + id, "name": "Cargo run: %s" % BOATS[id].name, "desc": "Up to $%s. %s Coast guard risk rises with heat." % [Retro.fmt(int(float(BOATS[id].price) * RUN_RATE)), can_run(game, id)], "cost": 0})
	out.append({"id": "list", "name": "Boats for sale", "desc": "Skiff $18k, speedboat $120k, cabin cruiser $450k. Buy in person at Cape Marina.", "cost": 0})
	out.append({"id": "cruise", "name": "Harbor cruise", "desc": "Free, once a day, +1 respect.", "cost": 0})
	out.append({"id": "fees", "name": "Slip fees", "desc": "%s boats, $%s a day." % [owned(game).size(), Retro.fmt(_fees(game))], "cost": 0})
	for d in out:
		d["risk"] = ""
		d["cd"] = 0
	return out


static func _fees(game: Node) -> int:
	var f := 0
	for id in owned(game):
		f += int(float(BOATS[id].price) * SLIP_RATE)
	return f


static func use(game: Node, oid: String, rng: RandomNumberGenerator) -> String:
	if oid == "cruise":
		return cruise(game)
	if oid == "list":
		return "Skiff $18,000, speedboat $120,000, cabin cruiser $450,000. Cape Marina, in person."
	if oid == "fees":
		return "$%s a day in slip fees." % Retro.fmt(_fees(game))
	if oid.begins_with("run:"):
		return run(game, oid.get_slice(":", 1), rng)
	return ""
