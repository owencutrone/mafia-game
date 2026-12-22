class_name Trade
extends RefCounted
## Part 2 supply chains: your own trucks run goods in from outside the city along routes with
## different cost, travel time and customs risk. Import/export (the freight front) unlocks the
## border and air routes. State: biz.fx.trade {trucks, ships}.

const TRUCK_PRICE := 75000
const TRUCK_RENT := 1500
const TRUCK_MAX := 3
const LOAD := 15                # boxes a truck carries
const ROUTES := {
	"local": {"name": "Local haul", "days": 1, "mult": 0.8, "risk": 0.04, "need": 0, "goods": ["cigarettes", "fakes", "booze", "stereos", "weed"],
		"blurb": "A day's drive. Small discount, tiny risk."},
	"port": {"name": "Harbor container", "days": 3, "mult": 0.6, "risk": 0.12, "need": 0, "goods": ["cigarettes", "fakes", "booze", "stereos", "pills"],
		"blurb": "A container off a freighter. Cheap, but customs picks boxes at random."},
	"border": {"name": "Border crossing", "days": 4, "mult": 0.5, "risk": 0.22, "need": 1, "goods": ["powder", "guns", "pills", "booze"],
		"blurb": "The cheapest and the riskiest. Needs the import-export front for papers."},
	"air": {"name": "Air freight", "days": 2, "mult": 0.7, "risk": 0.15, "need": 2, "goods": ["fakes", "pills", "stereos", "powder", "guns"],
		"blurb": "Fast and clean-looking, needs an import-export front at level 2. Flat $5,000 handling."},
}


static func trd(b: Dictionary) -> Dictionary:
	var s := Fronts.st(b)
	if not s.has("trade"):
		s.trade = {"trucks": 0, "ships": [], "lost": 0, "delivered": 0}
	return s.trade


static func cost(b: Dictionary, g: String, route: String) -> int:
	var r: Dictionary = ROUTES[route]
	var c := roundi(float(Business.GOODS[g].base) * 0.6 * float(r.mult) * LOAD * Fronts.buy_mult(b, g))
	if route == "air":
		c += 5000
	return c


static func risk(b: Dictionary, route: String) -> float:
	var r := float(ROUTES[route].risk) + float(b.heat) / 400.0
	if Legal.official(b, "inspector"):
		r *= 0.5
	if Fronts.lvl(b, "freight") > 0:
		r *= 0.7
	return clampf(r, 0.02, 0.6)


static func risk_word(p: float) -> String:
	return "Low" if p < 0.08 else ("Medium" if p < 0.18 else ("High" if p < 0.3 else "Very high"))


static func unlocked(b: Dictionary, route: String) -> bool:
	return Fronts.lvl(b, "freight") >= int(ROUTES[route].need)


static func buy_truck(b: Dictionary, game: Node) -> String:
	var t := trd(b)
	if int(t.trucks) >= TRUCK_MAX:
		return "Three trucks is a fleet. You'd need a bigger yard."
	var c := Fronts.px(b, TRUCK_PRICE)
	if game.money < c:
		return "A used truck costs $%s." % Retro.fmt(int(c))
	game._cash(-c, "Bought a truck")
	t.trucks = int(t.trucks) + 1
	return "A tired old truck with the name of a bakery painted over. $%s a week to run." % Retro.fmt(int(Fronts.px(b, TRUCK_RENT)))


static func idle_trucks(b: Dictionary) -> int:
	return int(trd(b).trucks) - trd(b).ships.size()


static func ship(b: Dictionary, game: Node, g: String, route: String) -> String:
	var t := trd(b)
	if not unlocked(b, route):
		return "You need the import-export front for that route."
	if not g in ROUTES[route].goods:
		return "That route doesn't carry that."
	if idle_trucks(b) <= 0:
		return "Every truck is on the road. Buy another or wait."
	if Business.stock(b) + LOAD > Business.capacity(b):
		return "No room to put %d boxes when it arrives." % LOAD
	var c := cost(b, g, route)
	if game.money < c:
		return "That shipment costs $%s." % Retro.fmt(int(c))
	game._cash(-c, "Shipment: %s via %s" % [Business.GOODS[g].name, ROUTES[route].name])
	t.ships.append({"good": g, "route": route, "due": game.day + int(ROUTES[route].days)})
	return "A truck rolls out with %d boxes of %s coming in by %s. Back in %d day%s." % [LOAD, Business.GOODS[g].name.to_lower(), ROUTES[route].name.to_lower(), int(ROUTES[route].days), "" if int(ROUTES[route].days) == 1 else "s"]


static func end_day(b: Dictionary, game: Node, rng: RandomNumberGenerator) -> String:
	var t := trd(b)
	var out: Array = []
	for i in range(t.ships.size() - 1, -1, -1):
		var sh: Dictionary = t.ships[i]
		if game.day < int(sh.due):
			continue
		t.ships.remove_at(i)
		var gname: String = Business.GOODS[sh.good].name
		var rt: Dictionary = ROUTES[sh.route]
		# rival hijack when somebody is angry at you
		var mad := false
		for g in Sabotage.rivals(game):
			if Sabotage.grudge(b, g) >= 40.0:
				mad = true
		if mad and rng.randf() < 0.08:
			t.lost = int(t.lost) + 1
			out.append("HIJACKED: an angry rival's boys stopped your %s truck on the highway. The cargo is gone." % rt.name.to_lower())
			continue
		if rng.randf() < risk(b, sh.route):
			t.lost = int(t.lost) + 1
			if Legal.official(b, "sergeant") and rng.randf() < 0.5:
				out.append("CUSTOMS: your %s shipment was flagged, but Sgt. Dugan made a call. It's through." % rt.name.to_lower())
			else:
				HeatCase.add(b, 8.0)
				b.heat = float(b.heat) + 5.0
				out.append("SEIZED: customs opened your %s shipment of %s and kept it. The detective got a copy of the manifest. (Case +8)" % [rt.name.to_lower(), gname.to_lower()])
				continue
		if Business.stock(b) + LOAD > Business.capacity(b):
			out.append("Your %s truck arrives but there's no room. The load gets dumped for pennies." % rt.name.to_lower())
			continue
		b.lots.append({"good": sh.good, "qty": LOAD, "quality": 3, "bad": rng.randf() < 0.04, "sup": "import"})
		t.delivered = int(t.delivered) + 1
		out.append("Your %s truck is in: %d boxes of %s unloaded." % [rt.name.to_lower(), LOAD, gname.to_lower()])
	return "\n".join(out)


static func week_lines(b: Dictionary) -> Array:
	var n: int = int(trd(b).trucks)
	return [["Trucks (%d)" % n, Fronts.px(b, TRUCK_RENT) * n]] if n > 0 else []
