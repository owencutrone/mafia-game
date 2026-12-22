class_name FamilyTouches
extends RefCounted
## Small lovable touches (content/family.json): Sunday texts with running gags that step forward
## each week (never repeating), family texts after big events, Nonna's voicemails, the photo wall,
## street signs and easter eggs, family headlines. State: game.facts.family {sundays, seen[]}.

const CAST := ["frankie", "joey", "angie"]


static func data(game) -> Dictionary:
	return game.content.get("family", {})


static func _st(game) -> Dictionary:
	if not game.facts.has("family"):
		game.facts["family"] = {"sundays": 0, "seen": []}
	return game.facts["family"]


## Next unseen line of a pool; when all are seen, forget and start again. Returns "" for an empty pool.
static func fresh(game, key: String, pool: Array) -> String:
	if pool.is_empty():
		return ""
	var seen: Array = _st(game).seen
	var open := pool.filter(func(l): return not (key + str(l)) in seen)
	if open.is_empty():
		seen = seen.filter(func(s): return not str(s).begins_with(key))
		_st(game).seen = seen
		open = pool
	var line: String = str(open[randi() % open.size()])
	_st(game).seen.append(key + line)
	return line


## Called each Sunday morning: one relative's next running-gag text plus a Nonna voicemail.
static func sunday(game) -> void:
	var d := data(game)
	var st := _st(game)
	var n: int = st.sundays
	st.sundays = n + 1
	var arcs: Dictionary = d.get("arcs", {})
	var who: String = CAST[n % CAST.size()]
	var arc: Array = arcs.get(who, [])
	if not arc.is_empty():
		game.send_text(who, str(arc[(n / CAST.size()) % arc.size()]))
	var vm: Array = arcs.get("voicemail", [])
	if not vm.is_empty() and game.people.has("lucia") and game.people.lucia.alive:
		game.send_text("lucia", str(vm[n % vm.size()]))


## After a big event (after_death, after_job_success, promotion, raid, payday): a relative texts.
static func react(game, trigger: String, who_lost := "") -> void:
	var pool: Array = data(game).get("react", {}).get(trigger, [])
	var line := fresh(game, "r" + trigger, pool)
	if line == "":
		return
	var id := "lucia" if line.begins_with("Nonna") else line.get_slice(":", 0).to_lower()
	if id == "lucia" and not (game.people.has("lucia") and game.people.lucia.alive):
		return
	game.send_text(id, line.replace("{name}", who_lost))


static func sign(game) -> String:
	var d := data(game)
	var pool: Array = d.get("signs", []) + d.get("eggs", [])
	if pool.is_empty():
		return ""
	return str(pool[randi() % pool.size()])


static func photos(game) -> Array:
	var out: Array = []
	for p in data(game).get("photos", []):
		var ok := false
		match str(p.need):
			"always": ok = true
			"ch2": ok = game.chapter() >= 2
			"ch3": ok = game.chapter() >= 3
			"rich": ok = game.money >= 20000
			"death": ok = game.people.values().any(func(x): return not x.alive)
			"chief": ok = game.owns_gang
		if ok:
			out.append(str(p.text))
	return out


## What Nonna points at on the photo wall. Newest unseen photo first, then a random one.
static func photo_line(game) -> String:
	var all := photos(game)
	if all.is_empty():
		return ""
	var st := _st(game)
	for t in all:
		if not ("p" + t) in st.seen:
			st.seen.append("p" + t)
			return "(On the photo wall) " + t
	return "(On the photo wall) " + str(all[randi() % all.size()])


## Maybe one family headline for the morning paper (about one day in three).
static func press_line(game) -> String:
	if game.day % 3 != 0:
		return ""
	return fresh(game, "h", data(game).get("press", []))
