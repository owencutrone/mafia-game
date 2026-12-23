extends Node
## Difficulty probe (Driver autoload): plays the story stealth jobs (content/perro, do == "stealth") with a human-like bot.
## It walks a path to the goal, slows to a sneak when an unaware guard is near (after a 0.3 s reaction, and it forgets 8% of
## the time), pauses for a patrol to turn away, and never reads guard internals beyond what is on screen (position, facing).
## Prints win rate, how often a guard got suspicious, peak alarm, HP lost. Run: tools/run_one.sh sneak_human_bot
var SEEDS := int(OS.get_environment("SEEDS")) if OS.get_environment("SEEDS") != "" else 40
const CELL := 12.0

func _stealths(node, out: Array, src: String) -> void:
	if node is Dictionary:
		if str(node.get("do", "")) == "stealth" and node.has("cfg"):
			out.append({"src": src, "cfg": node.cfg})
		for k in node:
			_stealths(node[k], out, src)
	elif node is Array:
		for v in node:
			_stealths(v, out, src)

func _ready() -> void:
	await get_tree().process_frame
	Game.new_game("romano", "")
	_gear()
	var list: Array = []
	for f in DirAccess.get_files_at("res://content/perro"):
		if f.ends_with(".json") and f.begins_with("m"):
			_stealths(JSON.parse_string(FileAccess.get_file_as_string("res://content/perro/" + f)), list, f)
	for it in list:
		var wins := 0
		var spotted := 0
		var peak := 0.0
		var lost := 0.0
		var secs := 0.0
		for s in SEEDS:
			var r := await _play(it.cfg, 500 + s)
			wins += 1 if r.won else 0
			spotted += 1 if r.spotted else 0
			peak += r.peak
			lost += r.lost
			secs += r.t
		print("%-9s %-16s guards=%s win=%3d%% spotted=%3d%% peak_alarm=%.0f hp_lost=%.1f  %.0fs" % [it.src, str(it.cfg.get("title", "")).substr(0, 16), str(it.cfg.get("guards", "?")), 100.0 * wins / SEEDS, 100.0 * spotted / SEEDS, peak / SEEDS, lost / SEEDS, secs / SEEDS])
	get_tree().quit(0)

func _path(h, from: Vector2, to: Rect2) -> Array:
	var key := func(p: Vector2) -> Vector2i: return Vector2i(int(p.x / CELL), int(p.y / CELL))
	var start: Vector2i = key.call(from)
	var goal := Vector2i(-99, -99)
	var prev := {start: start}
	var q := [start]
	var qi := 0
	while qi < q.size():
		var c: Vector2i = q[qi]
		qi += 1
		if to.has_point((Vector2(c) + Vector2(0.5, 0.5)) * CELL):
			goal = c
			break
		for d in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
			var n: Vector2i = c + d
			if prev.has(n) or n.x < -4 or n.y < -4 or n.x > 120 or n.y > 80:
				continue
			if h._blocked(Vector2(n.x + 0.5, n.y + 0.5) * CELL, 10.0):
				continue
			prev[n] = c
			q.append(n)
	var out: Array = []
	if not prev.has(goal):
		return out
	var c := goal
	while c != start:
		out.push_front((Vector2(c) + Vector2(0.5, 0.5)) * CELL)
		c = prev[c]
	return out

func _play(cfg: Dictionary, seed_: int) -> Dictionary:
	var h = load("res://scenes/heist.tscn").instantiate()
	h.story = cfg.duplicate(true)
	add_child(h)
	h.set_process(false)
	h.set_process_unhandled_input(false)
	h.rng.seed = seed_
	var brng := RandomNumberGenerator.new()
	brng.seed = seed_ * 13
	var goal: Vector2 = h.vault_rect.get_center()
	var path := _path(h, h.player.pos, h.vault_rect)
	var hp0: float = h.player.hp
	if OS.get_environment("DBG") != "": for g in h.guards: print("guard a ", g.a, " b ", g.b, " kind ", g.kind, " tier ", g.tier)
	if OS.get_environment("DBG") != "": print("start ", h.player.pos, " goal ", goal, " path ", path.size(), " vault ", h.vault_rect, " TS ", h.TS, " guards ", h.guards.size())
	var dt := 1.0 / 30.0
	var t := 0.0
	var peak := 0.0
	var spotted := false
	var near_t := 0.0 # how long an unaware guard has been near (reaction)
	var forget := false
	var wait := 0.0
	while not h.over and t < 120.0:
		t += dt
		var close := false
		var facing_me := false
		for g in h.guards:
			if g.dead or g.alert:
				continue
			var d: float = g.pos.distance_to(h.player.pos)
			if d < 300.0:
				close = true
				if g.face.dot((h.player.pos - g.pos).normalized()) > 0.2 and d < 260.0:
					facing_me = true
		near_t = near_t + dt if close else 0.0
		if near_t == dt:
			forget = brng.randf() < 0.08
		h.sneaking = close and near_t > 0.3 and not forget and OS.get_environment("CARELESS") == ""
		wait = maxf(0.0, wait - dt)
		if facing_me and near_t > 0.3 and wait <= 0.0 and brng.randf() < 0.07 and not any_alert(h):
			wait = brng.randf_range(0.6, 1.4) # freeze (or back off) while he looks this way
		var back := Vector2.ZERO # a guard walking straight at you: back away (after the 0.3 s reaction) and let him pass
		if near_t > 0.3 and not any_alert(h) and OS.get_environment("CARELESS") == "":
			for g in h.guards:
				if not g.dead and g.pos.distance_to(h.player.pos) < 170.0 and g.face.dot((h.player.pos - g.pos).normalized()) > 0.3:
					back = (h.player.pos - g.pos).normalized()
		var spd := (170.0 if h.player.hp >= 3 else 115.0) * (0.55 if h.sneaking else 1.0)
		if any_alert(h):
			h.sneaking = false
			spd = 170.0 if h.player.hp >= 3 else 115.0
		if back != Vector2.ZERO:
			h._move(h.player, back * spd * dt)
			path = _path(h, h.player.pos, h.vault_rect)
		elif wait <= 0.0 and path.is_empty():
			h._move(h.player, (h.vault_rect.get_center() - h.player.pos).normalized() * spd * dt)
		if back == Vector2.ZERO and wait <= 0.0 and not path.is_empty():
			if h.player.pos.distance_to(path[0]) < 10.0:
				path.pop_front()
			if not path.is_empty():
				h._move(h.player, (path[0] - h.player.pos).normalized() * spd * dt)
		h._guards(dt)
		h._objective(dt)
		h.elapsed += dt
		for e in [h.player] + h.guards:
			e.shot_t = float(e.get("shot_t", 9.0)) + dt
			e.hit_t = float(e.get("hit_t", 9.0)) + dt
		h.hurt_t += dt
		if h.player.down:
			h.player.bleed -= dt
			if h.player.bleed <= 0.0:
				break
		if h.over and OS.get_environment("DBG") != "": print("CAUGHT t=", snappedf(t, 0.1), " me ", h.player.pos, " guards ", h.guards.map(func(g): return [g.pos.round(), g.face.snapped(Vector2(0.1,0.1)), g.alert, snappedf(g.get("sus",0.0),0.1)]))
		peak = maxf(peak, h.alarm)
		spotted = spotted or any_alert(h) or h.guards.any(func(g): return float(g.get("sus", 0.0)) > 0.0)
	if OS.get_environment("DBG") != "" and not h.over: print("END pos ", h.player.pos, " path left ", path.size(), " next ", path[0] if path.size() > 0 else "-", " wait ", wait)
	var won: bool = h.over and h.result.get("ok", h.result.get("success", false))
	var res: Dictionary = {"won": won, "spotted": spotted, "peak": peak, "lost": hp0 - float(h.player.hp), "t": t, "alerted": any_alert(h)}
	h.queue_free()
	await get_tree().process_frame
	return res

func any_alert(h) -> bool:
	return h.guards.any(func(g): return g.alert and not g.dead)

## GEAR=none|a|b|c|d: what the bot carries (4 pocket slots). a: vest + SMG, b: heavy vest + Desert Eagle, c: vest + assault rifle, d: riot gear + magnum.
func _gear() -> void:
	var g := OS.get_environment("GEAR")
	Game.facts.inv = {"carry": {}, "trunks": {}, "stash": {}}
	var kit := {"a": ["vest", "smg"], "b": ["heavy_vest", "deagle"], "c": ["vest", "assault_rifle"], "d": ["riot_gear", "magnum"], "m": ["vest", "medkit", "medkit"], "e": ["heavy_vest", "medkit"]}
	for id in kit.get(g, []):
		Inventory.add(Game, id)
