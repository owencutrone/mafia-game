class_name Evidence
extends RefCounted
## Evidence board: a hit, heist or fire leaves 1-5 tokens (witness, plates, weapon, camera, blood).
## Each token still on the board when the day ends feeds heat and the detective's case; after EXPIRE days the
## detectives "close the file" and the tokens go. Spend cash at the Evidence page of the phone's Services to remove them.
## State in Game.facts.evidence = {tokens: [{kind, day}]}. Needs Part 2 (a business).

const KINDS := {
	"witness": {"name": "Eyewitness", "tip": "Somebody saw your face."},
	"plates": {"name": "License plates", "tip": "A neighbor wrote them on a napkin."},
	"weapon": {"name": "The weapon", "tip": "Still warm, still in the river."},
	"camera": {"name": "Camera footage", "tip": "A shop camera nobody knew about."},
	"blood": {"name": "Blood on the floor", "tip": "It always gets on the shoes."},
}
## crime kind -> tokens it can leave (the first N are used, N is the severity)
const CRIMES := {"heist": ["camera", "witness", "plates", "weapon"], "heist_fail": ["camera", "witness", "plates", "weapon", "blood"],
	"torch": ["witness", "plates"], "hit": ["witness", "weapon", "blood"], "cheat": ["camera"]}
const EXPIRE := 6
const HEAT_PER_TOKEN := 2.0
const CASE_PER_TOKEN := 1.5
## cleaner -> {name, price multiplier, chance a removal works, heat added when it fails}
const CLEANERS := {
	"wolf": {"name": "Mr. Wolf", "mult": 1.0, "ok": 0.95, "fail": 4.0, "line": "Mr. Wolf arrives, works, leaves. Nothing happened here."},
	"cousin": {"name": "Benny's cousin", "mult": 0.5, "ok": 0.7, "fail": 8.0, "line": "Benny's cousin does it with a bucket and a lot of confidence."},
}
const BASE_PRICE := {"witness": 300, "plates": 150, "weapon": 200, "camera": 250, "blood": 120}


static func board(game: Node) -> Array:
	if not game.facts.has("evidence"):
		game.facts.evidence = {"tokens": []}
	return game.facts.evidence.tokens


static func count(game: Node) -> int:
	return board(game).size()


## A crime happened. `seen` = a witness was around (street, not an alley); unseen crimes leave one token fewer.
static func crime(game: Node, kind: String, seen := true) -> String:
	if not game.facts.has("biz") or not CRIMES.has(kind):
		return ""
	var pool: Array = CRIMES[kind]
	var n: int = pool.size() if seen else maxi(1, pool.size() - 1)
	var t := board(game)
	for i in n:
		t.append({"kind": pool[i], "day": game.day})
	if t.size() > 10:
		t.resize(10)
	game.facts.biz.heat = float(game.facts.biz.heat) + HEAT_PER_TOKEN * n
	return "The job left %d piece%s of evidence. Check the phone's Services: Evidence." % [n, "" if n == 1 else "s"]


static func price(game: Node, kind: String, cleaner: String) -> int:
	var mult: float = float(CLEANERS[cleaner].mult)
	return roundi(float(BASE_PRICE[kind]) * mult * (1.0 + float(game.facts.biz.heat) / 100.0) / 10.0) * 10


## Remove token i with a cleaner. Returns the message.
static func remove(game: Node, i: int, cleaner: String, rng: RandomNumberGenerator) -> String:
	var t := board(game)
	if i < 0 or i >= t.size() or not CLEANERS.has(cleaner):
		return ""
	var kind: String = t[i].kind
	var cost := price(game, kind, cleaner)
	if game.money < cost:
		return "%s wants $%s for that." % [CLEANERS[cleaner].name, Retro.fmt(int(cost))]
	game._cash(-cost, "%s: %s" % [CLEANERS[cleaner].name, KINDS[kind].name])
	if rng.randf() < float(CLEANERS[cleaner].ok):
		t.remove_at(i)
		return "%s Gone. ($%s)" % [CLEANERS[cleaner].line, Retro.fmt(int(cost))]
	game.facts.biz.heat = float(game.facts.biz.heat) + float(CLEANERS[cleaner].fail)
	return "%s made it worse: now there are footprints too. Heat up. ($%s)" % [CLEANERS[cleaner].name, Retro.fmt(int(cost))]


## Cops lean on the board: 0 none .. 3 heavy.
static func pressure(game: Node) -> int:
	return clampi(count(game) / 2 + (1 if count(game) > 0 else 0), 0, 3)


## Daily tick (after Business.end_day). Leftover evidence builds heat and the case; old files close.
static func end_day(game: Node) -> String:
	if not game.facts.has("biz"):
		return ""
	var t := board(game)
	if t.is_empty():
		return ""
	var b: Dictionary = game.facts.biz
	b.heat = float(b.heat) + HEAT_PER_TOKEN * 0.5 * t.size()
	HeatCase.add(b, CASE_PER_TOKEN * t.size() * (0.5 if Payoffs.paid(game, "judge") else 1.0))
	var before := t.size()
	game.facts.evidence.tokens = t.filter(func(e: Dictionary) -> bool: return game.day - int(e.day) < EXPIRE)
	var closed: int = before - game.facts.evidence.tokens.size()
	if closed > 0:
		return "The detectives close an old file. %d piece%s of evidence gone cold." % [closed, "" if closed == 1 else "s"]
	return "%d piece%s of evidence still on the board." % [before, "" if before == 1 else "s"]
