class_name Perks
extends RefCounted
## Rocco's skills: Driving, Shooting, Charm, Business, each 0-5. You earn 1 point per rank-up
## and 1 per 3 medals; spend them in the Perks phone app. Plain bonuses, never difficulty.
## State: facts.perks = {skill: level, "spent": n}.

const SKILLS := {
	"driving": {"name": "Driving", "line": "+6% car speed per level."},
	"shooting": {"name": "Shooting", "line": "-12% aim spread per level."},
	"charm": {"name": "Charm", "line": "+3% street job pay per level."},
	"business": {"name": "Business", "line": "+4% on goods you sell per level."},
}
const MAX := 5


static func st(g) -> Dictionary:
	if not g.facts.has("perks"):
		g.facts.perks = {"spent": 0}
	return g.facts.perks


static func level(g, skill: String) -> int:
	return int(st(g).get(skill, 0))


static func points(g) -> int:
	return g.rank_index() + Medals.earned(g).size() / 3 - int(st(g).spent)


static func spend(g, skill: String) -> String:
	if points(g) <= 0:
		return "No perk points. Rank up or earn medals."
	if level(g, skill) >= MAX:
		return "%s is maxed." % SKILLS[skill].name
	st(g)[skill] = level(g, skill) + 1
	st(g).spent = int(st(g).spent) + 1
	return "%s is now level %d." % [SKILLS[skill].name, level(g, skill)]


static func driving_mult(g) -> float:
	return 1.0 + 0.06 * level(g, "driving")

static func spread_mult(g) -> float:
	return 1.0 - 0.12 * level(g, "shooting")

static func charm_mult(g) -> float:
	return 1.0 + 0.03 * level(g, "charm")

static func sell_mult(g) -> float:
	return 1.0 + 0.04 * level(g, "business")
