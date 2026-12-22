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

## Ultimates that touch crew risk (research/mafia-design.md sec 7). Others are
## stored by id and handled by Game. Edges are small; Moments have a cooldown.
const ULTIMATES := {
	"iron_nerve": {"name": "Iron Nerve", "nerve": 2.0, "moment_cooldown": 7},   # survive one fatal roll a week
	"mother_hen": {"name": "Mother Hen", "team_nerve": 1.0, "moment_cooldown": 0}, # save one crewmate per job
	"wheelman": {"name": "Wheelman", "tag": "driving", "tag_skill": 2.0, "else_skill": -1.0},
	"brawler": {"name": "Brawler", "tag": "fight", "tag_skill": 2.0},
	"dead_eye": {"name": "Dead Eye", "tag": "fight", "tag_skill": 1.0, "nerve": -1.0},   # calm shot, panics when surprised
	"ghost": {"name": "Ghost", "tag": "stealth", "tag_skill": 2.0, "else_skill": -0.5},
	"lucky": {"name": "Lucky", "moment_cooldown": 7},                            # reroll a death once a week
}

## Starting stats for known crew (Game.PEOPLE ids): [skill, nerve, loyalty, ultimate].
const STARTERS := {
	"tony": [8.0, 8.0, 70, "iron_nerve"],
	"paulie": [5.0, 5.0, 55, "brawler"],
	"vince": [3.0, 4.0, 75, "lucky"],
	# Kim Syndicate (Han runs them) and Hernandez Cartel (Mateo runs them): 2 grunts and a veteran each
	"danny": [3.0, 4.0, 70, "lucky"],
	"sujin": [4.0, 6.0, 55, "ghost"],
	"minjun": [7.0, 7.0, 65, "dead_eye"],
	"lalo": [3.0, 5.0, 75, "brawler"],
	"hector": [4.0, 5.0, 60, "wheelman"],
	"carmen": [7.0, 8.0, 65, "mother_hen"],
	# Terrace Kings (Santo Perro): Dice drives, Kee keeps the books
	"dice": [6.0, 7.0, 70, "wheelman"],
	"kee": [5.0, 8.0, 65, "mother_hen"],
}
## Who joins a player's crew by gang, and at which rank (2 = first guys, 3 = the rest).
const CREW_OF := {
	"romano": {2: ["vince"], 3: ["paulie"]},
	"kim": {2: ["danny", "sujin"], 3: ["minjun"]},
	"hernandez": {2: ["lalo", "hector"], 3: ["carmen"]},
	"jackson": {2: ["dice"], 3: ["kee"]},
}
## Who hands out crew jobs: the underboss, not the player's own right-hand.
const HANDLER := {"romano": "tony", "kim": "han", "hernandez": "mateo", "jackson": "moss"}

var members: Dictionary = {}       # id -> member dict
var right_hand: String = ""


func hire(id: String, skill: float = 2.0, nerve: float = 5.0, loyalty: int = 50, ultimate_id: String = "") -> void:
	if members.has(id):
		return
	members[id] = {"id": id, "skill": skill, "nerve": nerve, "loyalty": loyalty,
		"training_xp": 0, "hurt_until_day": -1, "jobs_done": 0, "alive": true,
		"ambition": 0, "grief_until_day": -1,
		"ultimate_id": ultimate_id, "moment_day": -999}

## An Ultimate is locked once set. Returns false if one is already set.
func set_ultimate(id: String, ultimate_id: String) -> bool:
	if not members.has(id) or members[id]["ultimate_id"] != "":
		return false
	members[id]["ultimate_id"] = ultimate_id
	return true

## DEV FLAG: false = special abilities (Ultimates) are off in gameplay. The data, saves and code stay; set true to bring them back.
const ABILITIES := false

func _uid(id: String) -> String:
	return members[id].get("ultimate_id", "") if ABILITIES else ""

func _ult(id: String) -> Dictionary:
	if not ABILITIES:
		return {}
	return ULTIMATES.get(members[id].get("ultimate_id", ""), {})

func _moment_ready(id: String, day: int) -> bool:
	var u := _ult(id)
	return u.has("moment_cooldown") and day - members[id]["moment_day"] >= u["moment_cooldown"]

## Skill for this job after Ultimate edges (job tags like "driving", "fight").
func job_skill(id: String, tags: Array = []) -> float:
	var u := _ult(id)
	var s: float = members[id]["skill"]
	if u.has("tag"):
		s += u["tag_skill"] if u["tag"] in tags else u.get("else_skill", 0.0)
	s += Inventory.edge(members[id])  # guns and vests lower job risk
	return clampf(s, 1.0, MAX_SKILL)

## Hire someone from STARTERS with their authored stats, or as a green grunt.
func hire_known(id: String) -> void:
	var s: Array = STARTERS.get(id, [2.0, 4.0, 50, ""])
	hire(id, s[0], s[1], s[2], s[3])
	var ml := Engine.get_main_loop() as SceneTree # no Game autoload when run with -s
	if ml != null and ml.root.has_node("Game"):
		ml.root.get_node("Game").meet(id)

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
func train(id: String, days: int, mult := 1) -> float:
	if not members.has(id) or not members[id]["alive"]:
		return 0.0
	var m: Dictionary = members[id]
	var before: float = m["skill"]
	m["training_xp"] += days * mult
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

## p_die = clamp((D - skill) * 0.08 + (D - nerve) * 0.04, 0.02, MAX_DEATH 0.4); 0.02 if D <= skill.
func death_chance(id: String, danger: int, day: int = -1, tags: Array = [], team: Array = []) -> float:
	if not members.has(id):
		return 0.0
	var sk := job_skill(id, tags)
	if danger <= sk:
		return 0.02
	return clampf((danger - sk) * 0.08 + (danger - nerve(id, day, team)) * 0.04, 0.02, MAX_DEATH)

## Owen: nobody should be sent out to near-certain death. The hidden odds top out at 40%.
const MAX_DEATH := 0.4

## What the player sees instead of a number.
static func risk_word(p: float) -> String:
	if p < 0.08: return "Low"
	if p < 0.2: return "Medium"
	if p < 0.32: return "High"
	return "Very high"

## Nerve, lowered while grieving a dead crewmate.
func nerve(id: String, day: int = -1, team: Array = []) -> float:
	var m: Dictionary = members[id]
	var n: float = m["nerve"] + _ult(id).get("nerve", 0.0)
	for other in team:
		if other != id and members.has(other):
			n += _ult(other).get("team_nerve", 0.0)
	return n - (GRIEF_NERVE if day >= 0 and m["grief_until_day"] >= day else 0.0)

## True when the right-hand man has been risked so often he may turn.
func right_hand_restless() -> bool:
	return right_hand != "" and members[right_hand]["ambition"] >= AMBITION_DEFECT

## Chance this member pulls it off (if they survive).
func success_chance(id: String, danger: int, team: Array, with_player: bool = false, tags: Array = []) -> float:
	var p: float = 0.5 + (job_skill(id, tags) - danger) * 0.1
	if with_player: p += PLAYER_BONUS
	if right_hand != "" and right_hand in team and id != right_hand: p += RIGHT_HAND_BONUS
	return clampf(p, 0.1, 0.95)

## Send members on a job of danger 1-10 on game day `day`.
## tags: job kind for Ultimate edges, e.g. ["driving"]. Results may carry
## "moment": ultimate id when one fired (show its callback line).
## Returns {results: [{id, result, skill_gain}], dead: [ids], right_hand_lost: bool, loyalty_hit: int}.
## result: success | partial (hurt 2-3 days) | fail | death. Unavailable members are skipped.
func send(ids: Array, danger: int, rng: RandomNumberGenerator, day: int, with_player: bool = false, tags: Array = []) -> Dictionary:
	var team: Array = ids.filter(func(i): return is_available(i, day))
	var out := {"results": [], "dead": [], "right_hand_lost": false, "loyalty_hit": 0}
	var hen_used := false
	for id in team:
		var m: Dictionary = members[id]
		var result := "fail"
		var gain := 0.0
		var moment := ""
		if id == right_hand and danger >= 5:
			m["ambition"] += AMBITION_PER_RISK
		var dies := rng.randf() < death_chance(id, danger, day, tags, team)
		if dies:   # Moments: at most one save per member, never more than one step
			var uid: String = _uid(id)
			if uid == "lucky" and _moment_ready(id, day):
				m["moment_day"] = day; moment = uid
				dies = rng.randf() < death_chance(id, danger, day, tags, team)
			elif uid == "iron_nerve" and _moment_ready(id, day):
				m["moment_day"] = day; moment = uid
				dies = false
				result = "partial"
				m["hurt_until_day"] = day + 2
			if dies and not hen_used:
				for other in team:
					if other != id and members[other]["alive"] and _uid(other) == "mother_hen":
						hen_used = true; moment = "mother_hen"; dies = false
						result = "partial"; m["hurt_until_day"] = day + rng.randi_range(2, 3)
						break
		if dies:
			result = "death"
		elif result != "partial":
			var p := success_chance(id, danger, team, with_player, tags)
			var r := rng.randf()
			if r < p:
				result = "success"
				gain = minf(MAX_SKILL - m["skill"], 1.0 if danger > job_skill(id, tags) else 0.3)
				m["skill"] += gain
				m["jobs_done"] += 1
			elif r < p + (1.0 - p) * 0.6:
				result = "partial"
				m["hurt_until_day"] = day + rng.randi_range(2, 3)
		if result == "death":
			m["alive"] = false
			out["dead"].append(id)
			if id == right_hand:
				m["was_rh"] = true
				right_hand = ""
				out["right_hand_lost"] = true
				out["loyalty_hit"] = RIGHT_HAND_LOYALTY_HIT
		var res := {"id": id, "result": result, "skill_gain": gain}
		if moment != "":
			res["moment"] = moment
		out["results"].append(res)
	# any death shakes the survivors' nerve; losing the right-hand man hits loyalty
	for id in alive_ids():
		if not out["dead"].is_empty():
			# Mother Hen's weakness: shaken twice as long if a friend dies on her job
			var hen: bool = _uid(id) == "mother_hen" and id in team
			members[id]["grief_until_day"] = day + GRIEF_DAYS * (2 if hen else 1)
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
		for k in ["loyalty", "training_xp", "hurt_until_day", "jobs_done", "ambition", "grief_until_day", "moment_day"]:
			m[k] = int(m.get(k, 0))
		m["ultimate_id"] = m.get("ultimate_id", "")
	return c
