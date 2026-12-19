class_name Crew
extends RefCounted
## The player's crew: grunts with training levels, a right-hand man, and the
## death risk of sending them on jobs (design doc section 4).
## Pure logic and plain data (to_dict/from_dict), no nodes, testable headless.
## Game decides what to show and log; send() just returns results.

const MAX_SKILL := 10.0
const TRAIN_XP_PER_LEVEL := 5      # training days per +1 skill
const TRAIN_MAX_SKILL := 6.0       # training only gets a grunt so far; jobs do the rest
const RIGHT_HAND_MIN_SKILL := 6.0
const RIGHT_HAND_BONUS := 0.15     # success bonus for the whole team when he comes along
const PLAYER_BONUS := 0.15         # success bonus when the player shows up
const RIGHT_HAND_LOYALTY_HIT := -20
const AMBITION_PER_RISK := 8       # right-hand man grows ambitious when you keep risking him
const AMBITION_DEFECT := 60        # at this he may plot or leave (Game decides how)
const GRIEF_DAYS := 5              # a crewmate's death shakes nerve for a while
const GRIEF_NERVE := 2.0

var members: Dictionary = {}       # id -> member dict
var right_hand: String = ""


func hire(id: String, skill: float = 2.0, nerve: float = 5.0, loyalty: int = 50) -> void:
	if members.has(id):
		return
	members[id] = {"id": id, "skill": skill, "nerve": nerve, "loyalty": loyalty,
		"training_xp": 0, "hurt_until_day": -1, "jobs_done": 0, "alive": true,
		"ambition": 0, "grief_until_day": -1}

func fire(id: String) -> void:
	members.erase(id)
	if right_hand == id:
		right_hand = ""

func get_member(id: String) -> Dictionary:
	return members.get(id, {})

func alive_ids() -> Array:
	return members.keys().filter(func(k): return members[k]["alive"])

func is_available(id: String, day: int) -> bool:
	return members.has(id) and members[id]["alive"] and members[id]["hurt_until_day"] < day

## Right-hand man must be skilled. Returns false if he isn't ready yet.
func set_right_hand(id: String) -> bool:
	if not members.has(id) or not members[id]["alive"] or members[id]["skill"] < RIGHT_HAND_MIN_SKILL:
		return false
	right_hand = id
	return true

## Spend days training a grunt (costs time, no risk). Caps at TRAIN_MAX_SKILL.
func train(id: String, days: int) -> float:
	if not members.has(id) or not members[id]["alive"]:
		return 0.0
	var m: Dictionary = members[id]
	var before: float = m["skill"]
	m["training_xp"] += days
	while m["training_xp"] >= TRAIN_XP_PER_LEVEL and m["skill"] < TRAIN_MAX_SKILL:
		m["training_xp"] -= TRAIN_XP_PER_LEVEL
		m["skill"] = minf(TRAIN_MAX_SKILL, m["skill"] + 1.0)
	return m["skill"] - before

## Training level label for the UI.
static func rank(skill: float) -> String:
	if skill <= 3.0: return "Green"
	if skill <= 5.0: return "Trained"
	if skill <= 7.0: return "Seasoned"
	return "Veteran"

## p_die = clamp((D - skill) * 0.08 + (D - nerve) * 0.04, 0, 0.6); 0.02 if D <= skill.
func death_chance(id: String, danger: int, day: int = -1) -> float:
	if not members.has(id):
		return 0.0
	var m: Dictionary = members[id]
	if danger <= m["skill"]:
		return 0.02
	return clampf((danger - m["skill"]) * 0.08 + (danger - nerve(id, day)) * 0.04, 0.02, 0.6)

## Nerve, lowered while grieving a dead crewmate.
func nerve(id: String, day: int = -1) -> float:
	var m: Dictionary = members[id]
	return m["nerve"] - (GRIEF_NERVE if day >= 0 and m["grief_until_day"] >= day else 0.0)

## True when the right-hand man has been risked so often he may turn.
func right_hand_restless() -> bool:
	return right_hand != "" and members[right_hand]["ambition"] >= AMBITION_DEFECT

## Chance this member pulls it off (if they survive).
func success_chance(id: String, danger: int, team: Array, with_player: bool = false) -> float:
	var m: Dictionary = members[id]
	var p: float = 0.5 + (m["skill"] - danger) * 0.1
	if with_player: p += PLAYER_BONUS
	if right_hand != "" and right_hand in team and id != right_hand: p += RIGHT_HAND_BONUS
	return clampf(p, 0.1, 0.95)

## Send members on a job of danger 1-10 on game day `day`.
## Returns {results: [{id, result, skill_gain}], dead: [ids], right_hand_lost: bool, loyalty_hit: int}.
## result: success | partial (hurt 2-3 days) | fail | death. Unavailable members are skipped.
func send(ids: Array, danger: int, rng: RandomNumberGenerator, day: int, with_player: bool = false) -> Dictionary:
	var team: Array = ids.filter(func(i): return is_available(i, day))
	var out := {"results": [], "dead": [], "right_hand_lost": false, "loyalty_hit": 0}
	for id in team:
		var m: Dictionary = members[id]
		var result := "fail"
		var gain := 0.0
		if id == right_hand and danger >= 5:
			m["ambition"] += AMBITION_PER_RISK
		if rng.randf() < death_chance(id, danger, day):
			result = "death"
		else:
			var p := success_chance(id, danger, team, with_player)
			var r := rng.randf()
			if r < p:
				result = "success"
				gain = minf(MAX_SKILL - m["skill"], 1.0 if danger > m["skill"] else 0.3)
				m["skill"] += gain
				m["jobs_done"] += 1
			elif r < p + (1.0 - p) * 0.6:
				result = "partial"
				m["hurt_until_day"] = day + rng.randi_range(2, 3)
		if result == "death":
			m["alive"] = false
			out["dead"].append(id)
			if id == right_hand:
				right_hand = ""
				out["right_hand_lost"] = true
				out["loyalty_hit"] = RIGHT_HAND_LOYALTY_HIT
		out["results"].append({"id": id, "result": result, "skill_gain": gain})
	# any death shakes the survivors' nerve; losing the right-hand man hits loyalty
	for id in alive_ids():
		if not out["dead"].is_empty():
			members[id]["grief_until_day"] = day + GRIEF_DAYS
		if out["right_hand_lost"]:
			members[id]["loyalty"] = clampi(members[id]["loyalty"] + RIGHT_HAND_LOYALTY_HIT, 0, 100)
	return out


func to_dict() -> Dictionary:
	return {"members": members.duplicate(true), "right_hand": right_hand}

static func from_dict(d: Dictionary) -> Crew:
	var c := Crew.new()
	c.members = d.get("members", {}).duplicate(true)
	c.right_hand = d.get("right_hand", "")
	for m in c.members.values():   # JSON loads ints as floats
		for k in ["loyalty", "training_xp", "hurt_until_day", "jobs_done", "ambition", "grief_until_day"]:
			m[k] = int(m.get(k, 0))
	return c
