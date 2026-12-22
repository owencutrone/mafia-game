class_name Reputation
## Per-district reputation: what each part of town thinks of you (-10 hated .. 10 beloved).
## Stored in game.facts.rep {district letter: int}. Street gigs and encounters move it; payouts and greetings read it.

const MIN := -10
const MAX := 10

static func get_rep(game, d: String) -> int:
	return int(game.facts.get("rep", {}).get(d, 0))

static func add(game, d: String, n: int) -> String:
	if d == "" or n == 0:
		return ""
	var r: Dictionary = game.facts.get("rep", {})
	var old := tier(int(r.get(d, 0)))
	r[d] = clampi(int(r.get(d, 0)) + n, MIN, MAX)
	game.facts["rep"] = r
	var now := tier(int(r[d]))
	if now != old:
		return "%s: %s." % [name_of(d), now]
	return ""

static func name_of(d: String) -> String:
	return City.DISTRICTS.get(d, {}).get("name", d)

static func tier(v: int) -> String:
	if v <= -6: return "Hostile"
	if v <= -2: return "Wary"
	if v < 3: return "Unknown"
	if v < 6: return "Known"
	if v < 9: return "Respected"
	return "Beloved"

## Payout multiplier for gigs in a district: friends pay better, enemies stiff you.
static func pay_mult(game, d: String) -> float:
	return clampf(1.0 + 0.04 * get_rep(game, d), 0.6, 1.4) * Perks.charm_mult(game)

## A line of how the street treats you, or "" when you're a nobody here.
static func greeting(game, d: String) -> String:
	var t := tier(get_rep(game, d))
	match t:
		"Hostile": return "Conversations stop when you walk by."
		"Wary": return "People watch you a little too carefully."
		"Known": return "Someone nods at you from a doorway."
		"Respected": return "A shopkeeper waves. \"Good to see you!\""
		"Beloved": return "Kids point at your car. Somebody yells your name."
	return ""

## Summary lines for a menu: [[district name, tier, value], ...] for districts where you're not a nobody.
static func summary(game) -> Array:
	var out := []
	for d in game.facts.get("rep", {}):
		var v := get_rep(game, d)
		if tier(v) != "Unknown":
			out.append([name_of(d), tier(v), v])
	return out
