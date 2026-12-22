class_name Tower
extends RefCounted
## Part 2 endgame sink: "Santoro Tower", a skyscraper built in stages (lot, permits, frame, six fit-out floors, opening).
## Why build it: it is the one place a huge dirty pile can go. Stage payments need CLEAN cash (money minus the dirty
## pile), so washing capacity is the endgame resource. Once open it washes $40k a day through a mega front, pays rent,
## gives prestige, and each floor has a perk. Risks: strikes, cost overruns, upkeep, a federal seizure at scrutiny 90+.
## Spec: research/skyscraper-and-campaign.md. State: biz.fx.tower. Prices are the modern money scale.

const NET_WORTH_GATE := 500000
const MIN_PROPS := 3
const LOT := 600000
const PERMIT := 150000
const PERMIT_DAYS := 14
const FRAME := 1200000
const FRAME_DAYS := 28
const FLOOR_COST := 250000
const FLOOR_DAYS := 7
const OPEN_COST := 150000
const OPEN_DAYS := 7
const MAX_FLOORS := 6
const UPKEEP_WEEK := 14000
const MEGA_WASH := 40000
const SEIZE_SCR := 90.0
const FLOORS := {
	"law": {"name": "Law firm and accounting", "inc": 6000, "perk": "Scrutiny -0.4 a day, +5% to win in court.", "tenants": ["Dewey, Cheatham & Howe", "Weiss & Weiss, Attorneys"]},
	"bank": {"name": "Bank branch and lender", "inc": 10000, "perk": "The biggest rent, and debtors owe you favors.", "tenants": ["First Neighborhood Savings", "Honest Abe's Loans"]},
	"broker": {"name": "Brokerage and trading floor", "inc": 4000, "perk": "More insider tips on the stock market.", "tenants": ["Bull & Bear Securities", "Ocampo Imports (mostly parrots)"]},
	"lobby": {"name": "Lobbyists' suite", "inc": 3000, "perk": "+1 campaign power and councilman meetings upstairs.", "tenants": ["Citizens for Safer Streets", "Tri-County Development Council"]},
	"media": {"name": "Media and publishing", "inc": 8000, "perk": "Shape the headlines: heat -0.8 a day.", "tenants": ["The Metro Ledger bureau", "WKLT Radio 1190"]},
	"security": {"name": "Security and surveillance suite", "inc": 0, "perk": "See who visits each floor. Heat -0.5 a day.", "tenants": ["Gordon's Cameras (Gordon again)"]},
	"hidden": {"name": "The 37th floor (back office)", "inc": 0, "perk": "Safe room: +150 boxes of storage and +$10k a day of washing. Useless above heat 80.", "tenants": ["(no such floor)"]},
}


static func tw(b: Dictionary) -> Dictionary:
	var s := Fronts.st(b)
	if not s.has("tower"):
		s.tower = {"stage": 0, "due": -1, "floors": [], "open": false, "occ": 85.0, "prestige": 10.0, "overrun": 0.0, "spent": 0, "weeks": 0, "seized": 0}
	return s.tower


## Stages: 0 nothing, 1 lot owned, 2 permits pending, 3 permits done, 4 frame going up, 5 frame done (fit-out), 6 opening soon, 7 open.
static func stage_name(b: Dictionary) -> String:
	return ["No tower yet", "Lot owned", "Permits pending", "Permits approved", "Frame going up", "Frame topped out", "Opening soon", "OPEN"][int(tw(b).stage)]


static func net_worth(b: Dictionary, game: Node) -> int:
	var s := Fronts.st(b)
	var n: int = game.money + int(s.get("fin", {}).get("offshore", 0)) + Finance.portfolio(b)
	for p in s.props:
		n += int(p.value)
	for id in s.fronts:
		n += roundi(float(Fronts.FRONTS[id].price) * 0.6)
	return n - int(s.dirty) / 2 # dirty cash counts for half until washed


static func offered(b: Dictionary, game: Node) -> bool:
	return int(tw(b).stage) > 0 or (net_worth(b, game) >= NET_WORTH_GATE and Fronts.st(b).props.size() >= MIN_PROPS)


static func clean_cash(b: Dictionary, game: Node) -> int:
	return maxi(0, game.money - int(Fronts.st(b).dirty))


static func _pay(b: Dictionary, game: Node, cost: int, what: String) -> String:
	if clean_cash(b, game) < cost:
		if game.money >= cost:
			return "You have the money, but too much of it is dirty. A bank won't touch it. Wash it through your fronts and shells first (clean cash: $%s)." % Retro.fmt(clean_cash(b, game))
		return "%s costs $%s." % [what, Retro.fmt(cost)]
	game._cash(-cost, what)
	tw(b).spent = int(tw(b).spent) + cost
	return ""


static func buy_lot(b: Dictionary, game: Node) -> String:
	var t := tw(b)
	if int(t.stage) != 0:
		return "You already own the lot."
	if not offered(b, game):
		return "Not yet. You need $%s net worth and %d buildings." % [Retro.fmt(NET_WORTH_GATE), MIN_PROPS]
	var err := _pay(b, game, LOT, "Downtown lot")
	if err != "":
		return err
	t.stage = 1
	game.remember(Perro.t("Bought the downtown lot where Nonna's bakery used to stand."))
	return Perro.t("You buy the corner lot downtown. Nonna's bakery stood here once. A man in a hard hat is already measuring.")


static func permit_cost(b: Dictionary) -> int:
	if bool(tw(b).get("free_permit", false)):
		return 0
	return PERMIT / 2 if Legal.official(b, "alderman") else PERMIT


static func frame_cost(b: Dictionary) -> int:
	var c := FRAME
	if Legal.official(b, "union"):
		c = roundi(c * 0.8)
	return roundi(c * (1.0 + float(tw(b).overrun)))


static func start_permit(b: Dictionary, game: Node) -> String:
	var t := tw(b)
	if int(t.stage) != 1:
		return ""
	if int(Fronts.st(b).hostile) >= game.day:
		return "City Hall is hostile to you right now. The zoning board won't even take your call."
	var err := _pay(b, game, permit_cost(b), "Permits and zoning variance")
	if err != "":
		return err
	t.stage = 2
	t.erase("free_permit")
	t.due = game.day + PERMIT_DAYS
	return "Permits and a zoning variance filed%s. Fourteen days of paper." % (" (the alderman halved the price)" if Legal.official(b, "alderman") else "")


static func start_frame(b: Dictionary, game: Node, rng: RandomNumberGenerator) -> String:
	var t := tw(b)
	if int(t.stage) != 3:
		return ""
	if float(t.overrun) == 0.0:
		t.overrun = rng.randf_range(0.0, 0.3) # revealed when the bill comes
	var err := _pay(b, game, frame_cost(b), "Foundation and steel frame")
	if err != "":
		return err
	t.stage = 4
	t.due = game.day + FRAME_DAYS
	return "Concrete trucks line the block (%s). The frame goes up in 28 days.%s" % ["union crews, 20% off" if Legal.official(b, "union") else "non-union crews", " Costs ran over by %d%%." % roundi(float(t.overrun) * 100) if float(t.overrun) > 0.05 else ""]


static func floors_built(b: Dictionary) -> int:
	return tw(b).floors.size()


static func has_floor(b: Dictionary, k: String, built_only := true) -> bool:
	for f in tw(b).floors:
		if f.kind == k and (not built_only or bool(f.built)):
			return true
	return false


static func add_floor(b: Dictionary, game: Node, k: String, rng: RandomNumberGenerator) -> String:
	var t := tw(b)
	if int(t.stage) < 5:
		return "The frame isn't up yet."
	if t.floors.size() >= MAX_FLOORS:
		return "All six floors are in. Open the doors."
	if has_floor(b, k, false):
		return "You already have one of those."
	for f in t.floors:
		if not bool(f.built):
			return "One floor is still being fitted out."
	var err := _pay(b, game, FLOOR_COST, FLOORS[k].name)
	if err != "":
		return err
	var pool: Array = FLOORS[k].tenants
	t.floors.append({"kind": k, "built": false, "due": game.day + FLOOR_DAYS, "tenant": pool[rng.randi() % pool.size()]})
	return "Fit-out starts on the %s. Seven days." % FLOORS[k].name.to_lower()


static func open_doors(b: Dictionary, game: Node) -> String:
	var t := tw(b)
	if int(t.stage) != 5 or t.floors.is_empty():
		return "Finish the frame and at least one floor first."
	for f in t.floors:
		if not bool(f.built):
			return "A floor is still being fitted out."
	var err := _pay(b, game, OPEN_COST, "Tower opening and marketing")
	if err != "":
		return err
	t.stage = 6
	t.due = game.day + OPEN_DAYS
	return "Banners, a ribbon, a brass band. The grand opening is in a week."


static func delay(b: Dictionary, days: int) -> void:
	var t := tw(b)
	if int(t.due) >= 0:
		t.due = int(t.due) + days


static func building(b: Dictionary) -> bool:
	return int(tw(b).stage) in [2, 4, 6] or tw(b).floors.any(func(f): return not bool(f.built))


# ---------- operating ----------

static func is_open(b: Dictionary) -> bool:
	return bool(tw(b).open)


static func back_office_ok(b: Dictionary) -> bool:
	return is_open(b) and has_floor(b, "hidden") and float(b.heat) <= 80.0


static func wash_cap(b: Dictionary) -> int:
	if not is_open(b):
		return 0
	return MEGA_WASH + (10000 if back_office_ok(b) else 0)


static func extra_storage(b: Dictionary) -> int:
	return 150 if back_office_ok(b) else 0


static func scr_relief(b: Dictionary) -> float:
	if not is_open(b):
		return 0.0
	return 1.0 + (0.4 if has_floor(b, "law") else 0.0)


static func court_bonus(b: Dictionary) -> float:
	return 0.05 if is_open(b) and has_floor(b, "law") else 0.0


static func tip_bonus(b: Dictionary) -> float:
	return 0.05 if is_open(b) and has_floor(b, "broker") else 0.0


static func campaign_power(b: Dictionary) -> int:
	return (1 if has_floor(b, "lobby") else 0) + (1 if has_floor(b, "media") else 0) if is_open(b) else 0


static func prestige(b: Dictionary) -> int:
	return roundi(float(tw(b).prestige))


static func rent_week(b: Dictionary) -> int:
	var n := 0.0
	for f in tw(b).floors:
		if bool(f.built):
			n += float(FLOORS[f.kind].inc)
	return roundi(n * float(tw(b).occ) / 100.0)


static func upkeep_week(b: Dictionary) -> int:
	return Fronts.px(b, UPKEEP_WEEK)


static func end_day(b: Dictionary, game: Node, rng: RandomNumberGenerator) -> String:
	var t := tw(b)
	var out: Array = []
	var st: int = int(t.stage)
	if st in [2, 4, 6] and int(t.due) >= 0 and game.day >= int(t.due):
		match st:
			2:
				t.stage = 3
				out.append("TOWER: the zoning board approves your variance. You can pour the foundation.")
			4:
				t.stage = 5
				out.append("TOWER: the steel frame is topped out. Choose the floors to fit out.")
				game.press("price", "Steel Frame Tops Out Downtown")
			6:
				t.stage = 7
				t.open = true
				t.prestige = minf(100.0, float(t.prestige) + 25.0)
				out.append(Perro.t("TOWER: SANTORO TOWER OPENS. Rocco cuts the ribbon with the whole family in the front row. Uncle Frankie gets lost in the lobby."))
				game.press("price", Perro.t("Santoro Tower Opens Downtown"))
				game.remember(Perro.t("Santoro Tower opened downtown."))
	for f in t.floors:
		if not bool(f.built) and game.day >= int(f.due):
			f.built = true
			out.append("TOWER: the %s is finished. Tenant: %s." % [FLOORS[f.kind].name.to_lower(), f.tenant])
	if is_open(b):
		if has_floor(b, "media"):
			b.heat = maxf(0.0, float(b.heat) - 0.8)
		if has_floor(b, "security"):
			b.heat = maxf(0.0, float(b.heat) - 0.5)
		# the feds can take it if the books are a mess and a case is open
		if float(Fronts.st(b).scr) >= SEIZE_SCR and not Fronts.st(b).cases.is_empty() and rng.randf() < 0.08:
			var worth := roundi(float(t.spent) * 0.6)
			game._cash(worth, "Federal seizure of the tower (sold at 60%)")
			t.stage = 0
			t.open = false
			t.floors = []
			t.spent = 0
			t.seized = int(t.seized) + 1
			out.append(Perro.t("RICO: federal agents seize Santoro Tower. The government sells it at 60%%: you get $%s back. A good lawyer and lower scrutiny would have saved it.") % Retro.fmt(worth))
	return "\n".join(out)


static func week(b: Dictionary, game: Node) -> String:
	var t := tw(b)
	if not is_open(b):
		return ""
	t.weeks = int(t.weeks) + 1
	# occupancy follows prestige, heat and scrutiny
	var target: float = 82.0 + float(t.prestige) / 8.0 - float(b.heat) / 6.0 - float(Fronts.st(b).scr) / 12.0
	t.occ = move_toward(float(t.occ), clampf(target, 45.0, 100.0), 6.0)
	t.prestige = minf(100.0, float(t.prestige) + 0.3 * float(floors_built(b)))
	var rent := rent_week(b)
	var up := upkeep_week(b)
	game._cash(rent, "Tower rent")
	var msg := Perro.t("\nSantoro Tower: rent $%s (occupancy %d%%), upkeep $%s.") % [Retro.fmt(rent), roundi(float(t.occ)), Retro.fmt(up)]
	if game.money >= up:
		game._cash(-up, "Tower upkeep")
	else:
		t.occ = maxf(40.0, float(t.occ) - 15.0)
		t.prestige = maxf(0.0, float(t.prestige) - 5.0)
		msg += " You couldn't cover the upkeep: the elevators stall, the janitors walk out and tenants complain."
	return msg
