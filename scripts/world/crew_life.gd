class_name CrewLife
extends RefCounted
## Part 2 crew management, on top of Crew (crew.gd). Pure logic, plain data.
## Weekly payday envelopes and promises, moods made of named thoughts,
## one "want" per person that feeds ambition, and skimming with clues.
## Research: /mnt/project-files/research/mafia-people-management.md (1.1-1.4).
## The game does the routine; this only surfaces exceptions as events/lines.

const WEEK := 7
const BREAK_GAP_DAYS := 14         # at most one mood break per person per two weeks

## type -> [mood amount, days it lasts, label shown on his card]
const THOUGHTS := {
	"friend_died": [-15, 14, "lost a friend"],
	"paid_short": [-8, 7, "paid short"],
	"broken_promise": [-12, 14, "you broke a promise"],
	"envy": [-5, 7, "knows someone got more"],
	"humiliated": [-10, 7, "humiliated"],
	"cop_pressure": [-6, 5, "cops leaning on him"],
	"hurt": [-6, 5, "laid up hurt"],
	"paid_well": [6, 7, "paid well"],
	"big_score": [8, 5, "big score"],
	"night_off": [10, 3, "had a night off"],
	"want_met": [12, 14, "got what he wanted"],
}

## want id -> label. One per person; ignoring it grows ambition.
const WANTS := {
	"bigger_cut": "wants a bigger cut",
	"own_corner": "wants his own corner",
	"seat": "wants a seat at the table",
	"respect": "wants you to back him in front of the others",
}

const BREAKS := ["drunk_talk", "fight", "skip_job", "skim"]

var people: Dictionary = {}   # id -> {wage, thoughts:[{type,until}], want, promise_day, last_pay, last_break, skim}
var ledger: Array = []        # {day, id, expected, handed}


func _p(id: String) -> Dictionary:
	if not people.has(id):
		people[id] = {"wage": 0, "thoughts": [], "want": "", "promise_day": -1, "last_pay": 0,
			"last_break": -999, "skim": {"active": false, "rate": 0.0, "taken": 0, "evidence": 0, "marked": false}}
	return people[id]

## Standard weekly wage from skill.
static func wage_for(skill: float) -> int:
	return 200 + int(round(skill)) * 50

func set_want(id: String, want: String) -> void:
	_p(id)["want"] = want

func add_thought(id: String, type: String, day: int) -> void:
	var t: Array = THOUGHTS[type]
	var list: Array = _p(id)["thoughts"]
	for th in list:   # same thought again refreshes rather than stacks
		if th["type"] == type:
			th["until"] = day + t[1]
			return
	list.append({"type": type, "until": day + t[1]})

func _active(id: String, day: int) -> Array:
	return _p(id)["thoughts"].filter(func(th): return th["until"] >= day)

## Mood 0-100: loyalty sets the base, thoughts push it around.
func mood(crew: Crew, id: String, day: int) -> int:
	var m: int = 50 + (int(crew.members[id]["loyalty"]) - 50) / 2
	for th in _active(id, day):
		m += THOUGHTS[th["type"]][0]
	return clampi(m, 0, 100)

func band(crew: Crew, id: String, day: int) -> String:
	var m := mood(crew, id, day)
	if m >= 40: return "Steady"
	if m >= 25: return "Edgy"
	return "Cracking"

## Named reasons for his card, strongest first: ["lost a friend (-15)", ...]
func reasons(id: String, day: int) -> Array:
	var act := _active(id, day)
	act.sort_custom(func(a, b): return absi(THOUGHTS[a["type"]][0]) > absi(THOUGHTS[b["type"]][0]))
	var out := []
	for th in act:
		var v: int = THOUGHTS[th["type"]][0]
		out.append("%s (%s%d)" % [THOUGHTS[th["type"]][2], "+" if v > 0 else "", v])
	var w: String = _p(id)["want"]
	if w != "":
		out.append(WANTS[w])
	return out


# ---------- payday ----------

## envelopes: {id: "standard" | "generous" | "short"}; missing = standard.
## Short pays half now with a promise for next payday. A promise not kept by
## then is a broken promise. Returns {cost, gossip: [lines], dispute: {id, text} or {}}.
func payday(crew: Crew, day: int, envelopes: Dictionary = {}) -> Dictionary:
	var out := {"cost": 0, "gossip": [], "dispute": {}}
	var paid := {}
	for id in crew.alive_ids():
		var p := _p(id)
		var m: Dictionary = crew.members[id]
		var base := wage_for(m["skill"])
		var kind: String = envelopes.get(id, "standard")
		var amount := base
		if p["promise_day"] >= 0:   # owed from last week
			if kind == "short":
				add_thought(id, "broken_promise", day)
				m["loyalty"] = clampi(m["loyalty"] - 8, 0, 100)
				out["dispute"] = {"id": id, "text": "%s: \"Twice now. You said next week.\"" % id}
			else:
				amount += base / 2
				p["promise_day"] = -1
		match kind:
			"generous":
				amount += base / 2
				add_thought(id, "paid_well", day)
				m["loyalty"] = clampi(m["loyalty"] + 3, 0, 100)
				if p["want"] == "bigger_cut":
					satisfy_want(crew, id, day)
			"short":
				amount = base / 2
				add_thought(id, "paid_short", day)
				if p["promise_day"] < 0:
					p["promise_day"] = day + WEEK
		p["wage"] = base
		p["last_pay"] = amount
		paid[id] = amount
		out["cost"] += amount
	# envelope gaps are gossip: lower-paid men who are at least as skilled notice
	for a in paid:
		for b in paid:
			if a != b and paid[b] > paid[a] and crew.members[a]["skill"] >= crew.members[b]["skill"]:
				add_thought(a, "envy", day)
				out["gossip"].append("%s knows %s got more." % [a, b])
				break
	return out

## Giving him what he wants turns ambition into loyalty.
func satisfy_want(crew: Crew, id: String, day: int) -> void:
	var m: Dictionary = crew.members[id]
	m["loyalty"] = clampi(m["loyalty"] + m["ambition"] / 2, 0, 100)
	m["ambition"] = 0
	_p(id)["want"] = ""
	add_thought(id, "want_met", day)

func night_off(id: String, day: int) -> void:
	add_thought(id, "night_off", day)


# ---------- events from jobs ----------

## Call after crew.send for each result: success | partial | fail | death.
func on_job(crew: Crew, id: String, result: String, day: int) -> void:
	match result:
		"success": add_thought(id, "big_score", day)
		"partial": add_thought(id, "hurt", day)
		"fail": add_thought(id, "humiliated", day)
		"death":
			for other in crew.alive_ids():
				add_thought(other, "friend_died", day)
			people.erase(id)


# ---------- weekly tick: ambition and breaks ----------

## Once a week. Unmet wants grow ambition; Cracking men break (one named break,
## at most every two weeks); low loyalty plus ambition can start skimming.
## Returns [{id, type, text}] events for the game to show and remember.
func week_tick(crew: Crew, day: int, rng: RandomNumberGenerator) -> Array:
	var events := []
	for id in crew.alive_ids():
		var p := _p(id)
		var m: Dictionary = crew.members[id]
		if p["want"] != "":
			m["ambition"] += 3
		var sk: Dictionary = p["skim"]
		if not sk["active"] and m["loyalty"] < 40 and (m["ambition"] >= 20 or band(crew, id, day) == "Cracking") \
				and rng.randf() < 0.5:
			_start_skim(p)
		if band(crew, id, day) == "Cracking" and day - p["last_break"] >= BREAK_GAP_DAYS:
			p["last_break"] = day
			var kind: String = BREAKS[rng.randi() % BREAKS.size()]
			if kind == "skim":
				if not sk["active"]:
					_start_skim(p)
				continue   # skimming is silent: the ledger tells on him
			events.append({"id": id, "type": kind, "text": {
				"drunk_talk": "%s got drunk at the bar and talked too much." % id,
				"fight": "%s picked a fight with a rival crew's guy." % id,
				"skip_job": "%s didn't show up today." % id}[kind]})
	return events

func _start_skim(p: Dictionary) -> void:
	p["skim"]["active"] = true
	p["skim"]["rate"] = 0.08


# ---------- skimming: money in, clues out ----------

## Call when a crew member carries money to you. Returns what he hands over.
## A skimmer keeps a small cut (growing a little each time) and leaves a ledger line.
func hand_in(id: String, amount: int, day: int) -> int:
	var sk: Dictionary = _p(id)["skim"]
	var handed := amount
	if sk["active"]:
		handed = amount - maxi(1, int(round(amount * sk["rate"])))
		sk["taken"] += amount - handed
		sk["rate"] = minf(0.2, sk["rate"] + 0.02)
		if sk["marked"]:
			sk["evidence"] = 3   # marked bills turned up in his pocket
	elif sk["marked"]:
		sk["marked"] = false     # clean run: the test clears him
	ledger.append({"day": day, "id": id, "expected": amount, "handed": handed})
	while ledger.size() > 1 and day - int(ledger[0]["day"]) > 2 * WEEK:   # only the last week matters: keep saves and scans small
		ledger.pop_front()
	return handed

## Ledger lines for the last week. Shortfalls are the clue; the player has to notice.
func ledger_lines(day: int) -> Array:
	var out := []
	for e in ledger:
		if day - e["day"] < WEEK:
			var short: bool = e["handed"] < e["expected"]
			out.append("Day %d, money via %s: $%d%s" % [e["day"], e["id"], e["handed"],
				" (expected $%s)" % Retro.fmt(int(e["expected"])) if short else ""])
	return out

## Player flags a ledger line as suspicious: +1 evidence if it really was short.
func flag(id: String, day: int) -> bool:
	for e in ledger:
		if e["id"] == id and day - e["day"] < WEEK and e["handed"] < e["expected"]:
			var sk: Dictionary = _p(id)["skim"]
			sk["evidence"] = mini(3, sk["evidence"] + 1)
			return true
	return false

## Audit job: catches an active skimmer (+2 evidence). Auditing an honest man humiliates him.
func audit(id: String, day: int) -> bool:
	var sk: Dictionary = _p(id)["skim"]
	if sk["active"]:
		sk["evidence"] = mini(3, sk["evidence"] + 2)
		return true
	add_thought(id, "humiliated", day)
	return false

## Give him marked bills on his next run. If he skims, evidence is certain.
func mark_bills(id: String) -> void:
	_p(id)["skim"]["marked"] = true

func evidence(id: String) -> int:
	return _p(id)["skim"]["evidence"]

## Confront him. choice: forgive | demote | payoff | exile | kill.
## Returns {guilty, text, loyalty_hit_to_others}. Punishing an innocent man is
## remembered: everyone else loses loyalty. The game handles deaths/exile on its side.
func confront(crew: Crew, id: String, choice: String, day: int) -> Dictionary:
	var sk: Dictionary = _p(id)["skim"]
	var guilty: bool = sk["active"]
	var m: Dictionary = crew.members[id]
	var out := {"guilty": guilty, "text": "", "loyalty_hit_to_others": 0}
	match choice:
		"forgive":
			m["loyalty"] = clampi(m["loyalty"] + (15 if guilty else 5), 0, 100)
			out.text = "He swears it'll never happen again." if guilty else "He looks at you like you're crazy, then lets it go."
		"payoff":
			satisfy_want(crew, id, day)
			out.text = "You give him what he's been after. The cut stops." if guilty else "He takes it, confused but happy."
		"demote":
			m["skill"] = maxf(1.0, m["skill"] - 1.0)
			add_thought(id, "humiliated", day)
			if crew.right_hand == id:
				crew.right_hand = ""
			out.text = "Back to the bottom." if guilty else "He takes it. He won't forget it."
		"exile", "kill":
			out.text = "It's done." if guilty else "It's done. And then the money keeps going missing anyway."
	if choice != "forgive" and choice != "payoff":
		if not guilty:
			out["loyalty_hit_to_others"] = -15
			for other in crew.alive_ids():
				if other != id:
					crew.members[other]["loyalty"] = clampi(crew.members[other]["loyalty"] - 15, 0, 100)
	sk["active"] = false
	sk["rate"] = 0.0
	sk["evidence"] = 0
	sk["marked"] = false
	return out


# ---------- save ----------

func to_dict() -> Dictionary:
	return {"people": people.duplicate(true), "ledger": ledger.duplicate(true)}

static func from_dict(d: Dictionary) -> CrewLife:
	var l := CrewLife.new()
	l.people = d.get("people", {}).duplicate(true)
	l.ledger = d.get("ledger", []).duplicate(true)
	for p in l.people.values():   # JSON loads ints as floats
		for k in ["wage", "promise_day", "last_pay", "last_break"]:
			p[k] = int(p[k])
		for th in p["thoughts"]:
			th["until"] = int(th["until"])
		p["skim"]["taken"] = int(p["skim"]["taken"])
		p["skim"]["evidence"] = int(p["skim"]["evidence"])
	for e in l.ledger:
		for k in ["day", "expected", "handed"]:
			e[k] = int(e[k])
	return l
