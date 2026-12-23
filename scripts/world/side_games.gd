class_name SideGames
extends RefCounted
## Side activities and mini-games (scripts/ui/mini/*.gd). Rules only: what each costs, pays, and risks.
## State: facts.side_games = {plays: {id: n today}, day, best: {id: score}, count, earned}. JSON-safe.
## Where they live: pub props (darts, pool, cee-lo, fight club), Grandma's stove (cook), Jackson's booth (shave),
## and the phone's Hustles app (HUSTLES). Money pays less each time you repeat the same game on one day.

## cost: entry/stake. cash: payout at a perfect score. resp: respect at a perfect score. heat: added on a win.
## fail_heat: added on a loss. min: score needed to count as a win. flat: payout = cash * score (a bet, not a wage).
const GAMES := {
	"darts": {"name": "Darts", "cost": 10, "cash": 70, "resp": 0, "heat": 0.0, "fail_heat": 0.0, "min": 0.5, "hours": 0.3, "blurb": "Three darts at the Anchor. Hit 45 to collect."},
	"pool": {"name": "Pool", "cost": 20, "cash": 120, "resp": 1, "heat": 0.0, "fail_heat": 0.0, "min": 0.6, "hours": 0.5, "blurb": "Five shots, sink three. A hustler's respect."},
	"ceelo": {"name": "Cee-lo", "cost": 25, "cash": 50, "resp": 0, "heat": 0.0, "fail_heat": 0.0, "min": 0.0, "flat": true, "hours": 0.3, "blurb": "Street dice for $25 a throw. Win doubles it."},
	"boxing": {"name": "Fight club", "cost": 0, "cash": 180, "resp": 3, "heat": 0.5, "fail_heat": 0.0, "min": 0.6, "hours": 1.0, "blurb": "Back-room bout. Win for purse and respect."},
	"cook": {"name": "Cook for Grandma", "cost": 0, "cash": 0, "resp": 2, "heat": 0.0, "fail_heat": 0.0, "min": 0.5, "hours": 1.0, "blurb": "Grandma's sauce. She remembers who helps."},
	"shave": {"name": "Hot-towel shave", "cost": 0, "cash": 0, "resp": 0, "heat": 0.0, "fail_heat": 0.0, "min": 0.5, "hours": 0.5, "blurb": "Walter lets you earn a tip behind the chair."},
	"lockpick": {"name": "Pick a lock", "cost": 0, "cash": 220, "resp": 0, "heat": 2.0, "fail_heat": 3.0, "min": 0.5, "hours": 1.0, "blurb": "A flat nobody's watching. Quick cash, some heat."},
	"safecrack": {"name": "Crack a safe", "cost": 0, "cash": 700, "resp": 1, "heat": 4.0, "fail_heat": 6.0, "min": 0.5, "hours": 2.0, "blurb": "An office safe. Big money, big heat."},
	"pickpocket": {"name": "Pick a pocket", "cost": 0, "cash": 110, "resp": 0, "heat": 1.0, "fail_heat": 3.0, "min": 0.5, "hours": 0.5, "blurb": "A tourist's wallet. Don't get caught."},
	"count": {"name": "Count the take", "cost": 0, "cash": 90, "resp": 2, "heat": 0.0, "fail_heat": 0.0, "min": 0.5, "hours": 1.0, "blurb": "File the family's cash. A clean count earns trust."},
	"race": {"name": "Street race", "cost": 100, "cash": 380, "resp": 2, "heat": 2.0, "fail_heat": 1.0, "min": 0.6, "hours": 1.0, "blurb": "Night race, $100 in. Win the pot."},
	"street_race": {"name": "Street race (open city)", "cost": 150, "cash": 650, "resp": 3, "heat": 3.0, "fail_heat": 1.0, "min": 0.6, "hours": 0.5, "blurb": "Four checkpoints across town against Dutch, Marisol and Tito. $150 in. First or second pays."},
	"drift": {"name": "Drift challenge", "cost": 0, "cash": 320, "resp": 2, "heat": 1.0, "fail_heat": 0.0, "min": 0.4, "hours": 0.3, "blurb": "60 seconds to slide your car for points. Long chains build the multiplier; walls hurt."},
	"getaway": {"name": "Getaway driving test", "cost": 0, "cash": 500, "resp": 4, "heat": 0.0, "fail_heat": 2.0, "min": 0.55, "hours": 0.3, "blurb": "Reach the drop on time with cops on your tail. Crews pay for a real wheelman."},
	"light": {"name": "Light the don's cigar", "cost": 0, "cash": 0, "resp": 2, "heat": 0.0, "fail_heat": 0.0, "min": 0.6, "hours": 0.2, "blurb": "Manners matter. Three lights, timed right."},
	"bribe": {"name": "Bribe the sergeant", "cost": 150, "cash": 0, "resp": 1, "heat": -8.0, "fail_heat": 2.0, "min": 0.6, "hours": 0.5, "blurb": "$150 in an envelope. Right amount cools the heat."},
	"reload": {"name": "Reload drill", "cost": 0, "cash": 60, "resp": 1, "heat": 0.0, "fail_heat": 0.0, "min": 0.6, "hours": 0.5, "blurb": "Sarge's range pays for quick hands."},
	"bowling": {"name": "Bowling night", "cost": 15, "cash": 90, "resp": 1, "heat": 0.0, "fail_heat": 0.0, "min": 0.6, "hours": 1.5, "blurb": "League night. Wholesome, mostly."},
	"fish": {"name": "Pier fishing", "cost": 0, "cash": 60, "resp": 0, "heat": -2.0, "fail_heat": 0.0, "min": 0.5, "hours": 1.5, "blurb": "Quiet money, and the heat cools down."},
}
## Driving challenges: played on the city map in your own car (scripts/world/drive_events.gd).
const DRIVES := ["street_race", "drift", "getaway"]
const HUSTLES := ["lockpick", "safecrack", "pickpocket", "count", "race", "fish", "light", "bribe", "reload", "bowling"]
## Furniture kind -> game, by room (rooms not listed have none).
const STATIONS := {
	"pub": {"pooltable": "pool", "dartboard": "darts", "dicetable": "ceelo", "punchbag": "boxing"},
	"kitchen": {"stove": "cook"},
	"barber": {"booth": "shave"},
}


static func available(game: Node) -> bool:
	return game.chapter() >= 2


static func station(kind: String, location: String) -> String:
	return str(STATIONS.get(location, {}).get(kind, ""))


static func state(game: Node) -> Dictionary:
	var s: Dictionary = game.facts.get("side_games", {})
	if s.is_empty():
		s = {"plays": {}, "day": game.day, "best": {}, "count": 0, "earned": 0}
		game.facts["side_games"] = s
	if int(s.day) != game.day:
		s.day = game.day
		s.plays = {}
	return s


static func plays_today(game: Node, id: String) -> int:
	return int(state(game).plays.get(id, 0))


## Wage multiplier: 1.0 on the first play of a day, then 0.75, 0.5, 0.25.
static func dwindle(game: Node, id: String) -> float:
	return maxf(0.25, 1.0 - 0.25 * plays_today(game, id))


static func quote(game: Node, id: String) -> String:
	var g: Dictionary = GAMES[id]
	var bits: Array = []
	if int(g.cost) > 0:
		bits.append("Entry $%s" % Retro.fmt(int(g.cost)))
	if int(g.cash) > 0:
		bits.append("pays up to $%d" % roundi(float(g.cash) * (1.0 if g.get("flat", false) else dwindle(game, id))))
	if int(g.resp) > 0:
		bits.append("+%d respect" % int(g.resp))
	if float(g.heat) > 0.0 or float(g.fail_heat) > 0.0:
		bits.append("heat risk")
	return " · ".join(bits)


static func why_not(game: Node, id: String) -> String:
	var g: Dictionary = GAMES[id]
	if game.money < int(g.cost):
		return "You need $%s to play." % Retro.fmt(int(g.cost))
	return ""


static func _add_heat(game: Node, n: float) -> void:
	var b: Dictionary = game.facts.get("biz", {})
	if not b.is_empty():
		b.heat = maxf(0.0, float(b.get("heat", 0.0)) + n)


## Apply a finished game (score 0..1, or < 0 = walked away: nothing happens). Returns the line to show.
static func settle(game: Node, id: String, score: float) -> String:
	if score < 0.0:
		return ""
	var g: Dictionary = GAMES[id]
	var st := state(game)
	var win: bool = score >= float(g.min) and (score > 0.0 or not g.get("flat", false))
	var wage := 1.0 if g.get("flat", false) else dwindle(game, id)
	var cash := 0
	if g.get("flat", false):
		cash = roundi(float(g.cash) * score)
	elif win:
		cash = roundi(float(g.cash) * (0.5 + 0.5 * score) * wage)
	var resp := roundi(float(g.resp) * score) if win else 0
	var net: int = cash - int(g.cost)
	game._gain(net, resp, "%s" % g.name)
	_add_heat(game, float(g.heat) if win else float(g.fail_heat))
	st.plays[id] = plays_today(game, id) + 1
	st.count = int(st.count) + 1
	st.earned = int(st.earned) + net
	st.best[id] = maxf(float(st.best.get(id, 0.0)), score)
	game.pass_time(float(g.hours))
	if id == "cook" and win and game.people.has("lucia"):
		game._rel("lucia", 1)
	var out: Array = []
	if g.get("flat", false):
		out.append("Won $%d." % (cash - int(g.cost)) if cash > int(g.cost) else ("Pushed." if cash == int(g.cost) else "Lost $%s." % Retro.fmt(int(g.cost))))
	elif win:
		var bits: Array = []
		if cash > 0:
			bits.append("$%s" % Retro.fmt(int(cash)))
		if resp > 0:
			bits.append("+%d respect" % resp)
		out.append("%s: %s%s." % [g.name, " ".join(bits) if not bits.is_empty() else "well done", " (-$%d entry)" % int(g.cost) if int(g.cost) > 0 else ""])
	else:
		out.append("%s: no luck%s." % [g.name, ", -$%d" % int(g.cost) if int(g.cost) > 0 else ""])
	if float(g.heat if win else g.fail_heat) > 0.0 and not game.facts.get("biz", {}).is_empty():
		out.append("Heat is up.")
	return " ".join(out)


static func make(id: String) -> MiniGame:
	match id:
		"lockpick": return LockpickGame.new()
		"safecrack": return SafecrackGame.new()
		"pickpocket": return PickpocketGame.new()
		"count": return CountGame.new()
		"darts": return DartsGame.new()
		"pool": return PoolGame.new()
		"ceelo": return CeeloGame.new()
		"boxing": return BoxingGame.new()
		"race": return RaceGame.new()
		"light": return LightGame.new()
		"bribe": return BribeGame.new()
		"reload": return ReloadGame.new()
		"bowling": return BowlingGame.new()
		"cook", "shave", "fish":
			var b := BalanceGame.new()
			b.mode = id
			return b
	return null


## Play one: checks you can afford it, runs the game over `host`, applies the result. Returns what to tell the player.
static func run(host: Node, id: String) -> String:
	var why := why_not(Game, id)
	if why != "":
		return why
	var layer := CanvasLayer.new()
	layer.layer = 40
	layer.process_mode = Node.PROCESS_MODE_ALWAYS
	var mg := make(id)
	mg.title = GAMES[id].name
	mg.stake = quote(Game, id)
	layer.add_child(mg)
	host.add_child(layer)
	var score: float = await mg.done
	layer.queue_free()
	return settle(Game, id, score)
