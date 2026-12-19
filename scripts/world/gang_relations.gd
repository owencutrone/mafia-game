class_name GangRelations
extends RefCounted
## Gang-to-gang feelings (-100 hate .. 100 brothers), seeded from rivals/allies,
## growing or souring from events. Plain data, no nodes.

const RIVAL_START := -40
const ALLY_START := 40
const WAR_AT := -70
const ALLY_AT := 30

## How much each event type moves the relation between two gangs.
const EVENT_DELTA := {
	"killing": -30,     # one of theirs killed by the other
	"insult": -10,
	"turf_grab": -20,
	"job_against": -12,
	"favor": 10,
	"gift": 6,
	"deal": 8,
	"saved": 20,
}

## Rivals/allies from design doc sec 11, using Game.FACTIONS ids.
const DEFAULT_ROSTER := [
	{"id": "romano", "rivals": ["hernandez", "ocampo"], "allies": ["santos"]},
	{"id": "hernandez", "rivals": ["romano", "kim"], "allies": ["santos"]},
	{"id": "kim", "rivals": ["hernandez"], "allies": ["ocampo"]},
	{"id": "santos", "rivals": [], "allies": ["romano", "hernandez", "ocampo"]},
	{"id": "dixon", "rivals": ["pastel"], "allies": [], "distrust": ["hernandez"]},
	{"id": "ocampo", "rivals": ["romano"], "allies": ["santos", "kim"]},
	{"id": "pastel", "rivals": ["dixon"], "allies": []},
]

var rel: Dictionary = {}           # "a|b" (sorted) -> int

static func with_defaults() -> GangRelations:
	var g := GangRelations.new()
	g.seed(DEFAULT_ROSTER)
	return g


## gangs: [{id, rivals:[ids], allies:[ids]}]
func seed(gangs: Array) -> void:
	for g in gangs:
		for r in g.get("rivals", []):
			rel[_key(g["id"], r)] = RIVAL_START
		for d in g.get("distrust", []):
			if not rel.has(_key(g["id"], d)):
				rel[_key(g["id"], d)] = RIVAL_START / 2
		for a in g.get("allies", []):
			if not rel.has(_key(g["id"], a)):
				rel[_key(g["id"], a)] = ALLY_START

func _key(a: String, b: String) -> String:
	return a + "|" + b if a < b else b + "|" + a

func get_rel(a: String, b: String) -> int:
	return int(rel.get(_key(a, b), 0))

func change(a: String, b: String, amount: int) -> int:
	if a == b:
		return 0
	var v := clampi(get_rel(a, b) + amount, -100, 100)
	rel[_key(a, b)] = v
	return v

## Apply an event between two gangs (e.g. "killing", "favor"). Returns new value.
func apply(event_type: String, by_gang: String, to_gang: String) -> int:
	return change(by_gang, to_gang, int(EVENT_DELTA.get(event_type, 0)))

func is_rival(a: String, b: String) -> bool:
	return get_rel(a, b) <= RIVAL_START / 2

func is_war(a: String, b: String) -> bool:
	return get_rel(a, b) <= WAR_AT

func is_ally(a: String, b: String) -> bool:
	return get_rel(a, b) >= ALLY_AT

## Bad blood slowly cools and friendships fade without upkeep: 1 point toward
## the seeded baseline every 10 days. Call once per game day.
func tick_day(day: int, baseline: GangRelations = null) -> void:
	if day % 10 != 0:
		return
	for k in rel.keys():
		var base := 0 if baseline == null else int(baseline.rel.get(k, 0))
		rel[k] += signi(base - rel[k])

func to_dict() -> Dictionary:
	return {"rel": rel.duplicate()}

static func from_dict(d: Dictionary) -> GangRelations:
	var g := GangRelations.new()
	for k in d.get("rel", {}):
		g.rel[k] = int(d["rel"][k])
	return g
