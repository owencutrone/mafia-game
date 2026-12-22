class_name RivalAI
extends RefCounted
## Part 2: the other gangs live their own lives each week. They grow strength from turf,
## grab empty districts, make friends, go to war with each other, and ambush a weak crew.
## Uses Turf state (biz.turf) and its GangRelations (biz.turf.rel). Called from Turf.week.

const GROW_PER_DISTRICT := 3
const WAR_FIGHT := 20              # hold lost per week of war


static func power(b: Dictionary, gang: String) -> int:
	var t := Turf.state(b)
	if not t.has("power"):
		t.power = {}
	if not t.power.has(gang):
		t.power[gang] = 40
	return int(t.power[gang])

static func _set_power(b: Dictionary, gang: String, v: int) -> void:
	power(b, gang)
	Turf.state(b).power[gang] = clampi(v, 0, 200)

static func districts_of(b: Dictionary, gang: String) -> Array:
	var out := []
	var t := Turf.state(b)
	for d in t.districts:
		if t.districts[d].owner == gang:
			out.append(d)
	return out

static func gangs(game: Node) -> Array:
	return game.FACTIONS.keys().filter(func(g): return g != game.gang)

## One week of gang life. Returns news lines.
static func week(b: Dictionary, game: Node, rng: RandomNumberGenerator) -> Array:
	var news := []
	var t := Turf.state(b)
	var rel := Turf.rel(b)
	var gs := gangs(game)
	for g in gs:
		_set_power(b, g, power(b, g) + GROW_PER_DISTRICT * districts_of(b, g).size() - 2)
	for g in gs:
		var p := power(b, g)
		var gname: String = game.FACTIONS[g].name
		var roll := rng.randf()
		if b.get("warned", {}).get(g, false) and (Turf.feeling(b, g) > -40 or Turf.has_deal(b, game, g, "truce")):
			b.warned.erase(g)
			news.append("%s scouts went home. Whatever they planned, it's off." % gname)
		# 1) grab an empty district
		if roll < 0.25:
			var empty: Array = t.districts.keys().filter(func(d): return t.districts[d].owner == "")
			if not empty.is_empty() and p >= 30:
				var d: String = empty[rng.randi() % empty.size()]
				t.districts[d].owner = g
				t.districts[d].hold = 30
				news.append("%s moved into %s." % [gname, City.DISTRICTS[d].name])
		# 2) make a friend
		elif roll < 0.4:
			var other: String = gs[rng.randi() % gs.size()]
			if other != g and not rel.is_rival(g, other):
				rel.change(g, other, 15)
				if rel.is_ally(g, other):
					news.append("%s and %s are seen eating together. An alliance." % [gname, game.FACTIONS[other].name])
		# 3) war with a rival: hold shifts toward the stronger
		elif roll < 0.6:
			for other in gs:
				if other != g and rel.is_war(g, other):
					var theirs := districts_of(b, other)
					if theirs.is_empty():
						continue
					var d: String = theirs[rng.randi() % theirs.size()]
					if p > power(b, other) or rng.randf() < 0.3:
						t.districts[d].hold = int(t.districts[d].hold) - WAR_FIGHT
						_set_power(b, other, power(b, other) - 5)
						if int(t.districts[d].hold) <= 0:
							t.districts[d].owner = g
							t.districts[d].hold = 30
							news.append("%s took %s from %s." % [gname, City.DISTRICTS[d].name, game.FACTIONS[other].name])
						else:
							news.append("Shooting in %s: %s against %s." % [City.DISTRICTS[d].name, gname, game.FACTIONS[other].name])
					break
		# 4) bad blood boils over between rivals
		elif roll < 0.7:
			for other in gs:
				if other != g and rel.is_rival(g, other) and not rel.is_war(g, other):
					rel.change(g, other, -15)
					if rel.is_war(g, other):
						news.append("%s and %s are at war." % [gname, game.FACTIONS[other].name])
					break
		# 5) ambush a weak crew of yours
		elif roll < 0.8 and Turf.feeling(b, g) <= -40 and game.crew != null:
			# telegraphed: the first time you get a warning a week early; a truce or a better name in that week cancels it
			var warned: Dictionary = b.get("warned", {})
			if not warned.get(g, false):
				warned[g] = true
				b.warned = warned
				news.append("Warning: %s scouts have been watching your crew. Expect trouble next week unless you make peace." % gname)
				continue
			warned.erase(g)
			b.warned = warned
			var weak: Array = game.crew.alive_ids().filter(func(i): return game.crew.members[i].skill <= 4.0 and game.crew.is_available(i, game.day))
			if not weak.is_empty() and not Turf.has_deal(b, game, g, "truce"):
				var id: String = weak[rng.randi() % weak.size()]
				var out: Dictionary = game.crew.send([id], 4 + p / 40, rng, game.day, false, ["fight"])
				var res: String = out.results[0].result if not out.results.is_empty() else "fail"
				if res == "death" and game.people.has(id):
					game.people[id].alive = false
					game.remember("%s was killed in an ambush by %s." % [game._short(id), gname])
				news.append("%s's guys jumped %s. %s" % [gname, game._short(id),
					{"success": "He fought them off.", "partial": "He's hurt.", "fail": "He ran.", "death": "He didn't make it."}[res]])
	Turf._save_rel(b, rel)
	return news

## Ranking for the endgame and the report: [[gang or "you", score], ...] best first.
static func standings(b: Dictionary, game: Node) -> Array:
	var rows := [["you", Turf.yours(b).size() * 10 + game.respect / 10]]
	for g in gangs(game):
		rows.append([g, districts_of(b, g).size() * 10 + power(b, g) / 4])
	rows.sort_custom(func(a, c): return a[1] > c[1])
	return rows
