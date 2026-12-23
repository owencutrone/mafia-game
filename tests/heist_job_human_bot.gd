extends Node
## Difficulty probe (Driver autoload): plays Part 2 heist jobs (HeistJob targets) with a human-like bot at three prep levels
## (none, some, full). Walks stairs, cuts the panel on the offices floor, cracks the safe, fights back with aim lag and wobble, leaves
## by the front door. Prints win rate, alarm rate, HP lost. Run: tools/run_one.sh heist_job_human_bot   (SEEDS=n, TARGET=id, PREP=none|some|full)
const CELL := 12.0
var SEEDS := int(OS.get_environment("SEEDS")) if OS.get_environment("SEEDS") != "" else 20

func _ready() -> void:
	await get_tree().process_frame
	var only := OS.get_environment("TARGET")
	var preps: Array = [OS.get_environment("PREP")] if OS.get_environment("PREP") != "" else ["none", "some", "full"]
	for tid in HeistJob.TARGETS:
		if only != "" and tid != only:
			continue
		for prep in preps:
			var wins := 0
			var alarms := 0
			var lost := 0.0
			var secs := 0.0
			for s in SEEDS:
				var r := await _play(tid, prep, 900 + s)
				wins += 1 if r.won else 0
				alarms += 1 if r.alarm else 0
				lost += r.lost
				secs += r.t
			print("%-10s prep=%-4s win=%3d%% alarm=%3d%% hp_lost=%.1f  %.0fs" % [tid, prep, 100.0 * wins / SEEDS, 100.0 * alarms / SEEDS, lost / SEEDS, secs / SEEDS])
	get_tree().quit(0)

func _setup(tid: String, prep: String) -> void:
	Game.new_game("romano", "")
	_gear()
	Game.facts.chapter = 4
	if not Game.facts.has("biz"):
		Game.facts.biz = Business.start(false, 5000)
	Game.crew = Crew.new()
	Game.crew.hire_known("vince")
	Game.crew.hire_known("paulie")
	Game.facts.casino_heist_ready = true
	HeistJob.start(Game, tid)
	var p: Dictionary = HeistJob.plan(Game)
	p.crew = ["vince", "paulie"]
	if prep == "some":
		p.intel = 1
		p.ride = 1
		p.safecracker = "cheap"
	elif prep == "full":
		p.intel = 2
		p.ride = 2
		p.safecracker = "good"
		p.insider = true

func _path(h, from: Vector2, to: Rect2) -> Array:
	var start := Vector2i(int(from.x / CELL), int(from.y / CELL))
	var prev := {start: start}
	var q := [start]
	var qi := 0
	var goal := Vector2i(-99, -99)
	while qi < q.size():
		var c: Vector2i = q[qi]
		qi += 1
		if to.has_point((Vector2(c) + Vector2(0.5, 0.5)) * CELL):
			goal = c
			break
		for d in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
			var n: Vector2i = c + d
			if prev.has(n) or n.x < -4 or n.y < -4 or n.x > 260 or n.y > 160:
				continue
			if h._blocked(Vector2(n.x + 0.5, n.y + 0.5) * CELL, 14.0):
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

func _play(tid: String, prep: String, seed_: int) -> Dictionary:
	_setup(tid, prep)
	var h = load("res://scenes/heist.tscn").instantiate()
	add_child(h)
	h.set_process(false)
	h.set_process_unhandled_input(false)
	h.planning = false
	h.rng.seed = seed_
	var brng := RandomNumberGenerator.new()
	brng.seed = seed_ * 31
	var hp0: float = h.player.hp
	var dt := 1.0 / 30.0
	var t := 0.0
	var path: Array = []
	var goal_key := ""
	var next_shot := 0.0
	var hist: Array = []
	var did_panel := false
	var flash_t := 0.0
	var med_t := 0.0
	var top: int = h.floors.size() - 1
	while not h.over and t < 420.0:
		t += dt
		h._crew_ai(dt)
		h._guards(dt)
		h._objective(dt)
		if h.over:
			break
		# what the bot is trying to do right now
		var goal := Rect2()
		var tag := ""
		if h.step == 0 or h.step == 1:
			if h.fl < top:
				goal = h.floors[h.fl].up
				tag = "up%d" % h.fl
				if h.fl == 1 and not did_panel and not h.alarm_on:
					goal = Rect2(h.panel_pos - Vector2(20, 20), Vector2(40, 40))
					tag = "panel"
			else:
				goal = Rect2(h.safe_pos - Vector2(h.TS, h.TS) * 1.0, Vector2(h.TS, h.TS) * 2.0)
				tag = "safe"
		else:
			if h.fl > 0:
				goal = h.floors[h.fl].down
				tag = "down%d" % h.fl
			else:
				goal = h.exit_rect
				tag = "exit"
		if tag != goal_key:
			goal_key = tag
			path = _path(h, h.player.pos, goal)
		# threats: alerted guards that can see me
		var tgt = null
		var bd := 1e9
		for g in h.guards:
			if g.dead or not g.alert:
				continue
			var d: float = g.pos.distance_to(h.player.pos)
			if d < 460.0 and h._los(g.pos, h.player.pos) and d < bd:
				bd = d
				tgt = g
		if OS.get_environment("DBG2") != "" and int(t * 30) % 150 == 0: print("t ", snappedf(t, 1), " fl ", h.fl, " pos ", h.player.pos.round(), " tag ", tag, " tgt ", (tgt.pos.round() if tgt else "-"), " panel ", h.panel_pos.round(), " pt ", snappedf(h.panel_t, 0.1), " path ", path.size(), " ammo ", h.ammo, " spare ", h.spare, " alarm ", snappedf(h.alarm, 1))
		if h.player.hp <= 2 and t > med_t and h.use_medkit():
			med_t = t + 2.0
		hist.append(tgt.pos if tgt else Vector2.ZERO)
		if hist.size() > 8:
			hist.pop_front()
		var spd := 170.0 if h.player.hp >= 3 else 115.0
		var sneaking := false
		for g in h.guards:
			if not g.dead and not g.alert and g.pos.distance_to(h.player.pos) < 300.0:
				sneaking = true
		h.sneaking = sneaking and not h.alarm_on
		if h.sneaking:
			spd *= 0.55
		if h.player.down:
			pass
		elif tgt != null and bd < 330.0 and hist[0] != Vector2.ZERO:
			# a person uses the kit: flashbang a cluster, smoke when hurt, knock out blinded guards in reach
			var cluster := 0
			for g in h.guards:
				if not g.dead and g.alert and g.pos.distance_to(tgt.pos) < 150.0:
					cluster += 1
			if cluster >= 2 and h.flashbangs > 0 and t > flash_t and bd > 90.0:
				h.throw_flashbang(tgt.pos)
				flash_t = t + 5.0
			if h.player.hp <= 1 and h.smokes_left > 0 and t > flash_t:
				h.throw_smoke(h.player.pos)
				flash_t = t + 3.0
			for g in h.guards:
				if not g.dead and float(g.get("stun_t", 0.0)) > 0.5 and g.pos.distance_to(h.player.pos) < 52.0:
					h.takedown()
			# stop and fight back
			h.player.face = (tgt.pos - h.player.pos).normalized()
			if h.ammo <= 0 and h.reload_t < 0.0:
				h.reload_press()
			elif t > next_shot and h.reload_t < 0.0:
				h.shoot(hist[0] + Vector2(brng.randfn(0, 14), brng.randfn(0, 14)))
				next_shot = t + brng.randf_range(0.2, 0.42)
		else:
			if tgt != null and h.ammo <= 3 and h.reload_t < 0.0:
				h.reload_press()
			if tag == "safe" and goal.has_point(h.player.pos) or (tag == "panel" and h.player.pos.distance_to(h.panel_pos) < h.TS * 1.5):
				if tag == "panel":
					h.panel_t += dt * 2.0 # _panel() decays it each tick because no E key is held in a headless run
					if h.panel_t >= h.PANEL_TIME:
						h.alarm_off = true
						did_panel = true
				elif tgt == null and h.step == 1 or h.vault_rect.has_point(h.player.pos):
					if h.player.pos.distance_to(h.safe_pos) < h.TS * 1.8:
						h.crack_tick(dt)
						h.crack += 0.4 * dt # undo the decay _objective() applies when E is not held
					else:
						h._move(h.player, (h.safe_pos - h.player.pos).normalized() * spd * dt)
				else:
					h._move(h.player, (h.safe_pos - h.player.pos).normalized() * spd * dt)
			else:
				while not path.is_empty() and h.player.pos.distance_to(path[0]) < 10.0:
					path.pop_front()
				if not path.is_empty():
					h._move(h.player, (path[0] - h.player.pos).normalized() * spd * dt)
				else:
					h._move(h.player, (goal.get_center() - h.player.pos).normalized() * spd * dt)
			if h.floors[h.fl].up.has_point(h.player.pos) or h.floors[h.fl].down.has_point(h.player.pos):
				var before: int = h.fl
				h._unhandled_input_stairs()
				if h.fl != before:
					goal_key = ""
					did_panel = did_panel or h.fl != 1
					hist.clear()
		h._shot_cd = maxf(0.0, h._shot_cd - dt)
		h.bloom = maxf(0.0, h.bloom - dt * 1.6)
		h.melee_cd = maxf(0.0, h.melee_cd - dt)
		if h.reload_t >= 0.0:
			h.reload_t += dt
			if h.reload_t >= h.RELOAD:
				h._finish_reload()
		if h.player.down:
			h.player.bleed -= dt
			if h.player.bleed <= 0.0:
				break
		h.elapsed += dt
		for e in [h.player] + h.crew + h.guards:
			e.shot_t = float(e.get("shot_t", 9.0)) + dt
			e.hit_t = float(e.get("hit_t", 9.0)) + dt
	if OS.get_environment("DBG") != "" and not (h.over and h.result.get("ok", false)): print("END step ", h.step, " fl ", h.fl, " pos ", h.player.pos.round(), " tag ", goal_key, " hp ", h.player.hp, " down ", h.player.down, " alarm ", snappedf(h.alarm, 1), " crack ", snappedf(h.crack, 1), "/", h.CRACK, " over ", h.over, " pathleft ", path.size(), " guards ", h.guards.size(), " t ", snappedf(t, 1), " pt ", h.panel_t, "/", h.PANEL_TIME, " alarm_off ", h.alarm_off, " didp ", did_panel, " panel ", h.panel_pos)
	var won: bool = h.over and bool(h.result.get("ok", false))
	var res := {"won": won, "alarm": h.alarm_on, "lost": hp0 - float(h.player.hp), "t": t}
	h.queue_free()
	await get_tree().process_frame
	return res

## GEAR=none|a|b|c|d: what the bot carries (4 pocket slots). a: vest + SMG, b: heavy vest + Desert Eagle, c: vest + assault rifle, d: riot gear + magnum.
func _gear() -> void:
	var g := OS.get_environment("GEAR")
	Game.facts.inv = {"carry": {}, "trunks": {}, "stash": {}}
	var kit := {"a": ["vest", "smg"], "b": ["heavy_vest", "deagle"], "c": ["vest", "assault_rifle"], "d": ["riot_gear", "magnum"], "m": ["vest", "medkit", "medkit"], "e": ["heavy_vest", "medkit"]}
	for id in kit.get(g, []):
		Inventory.add(Game, id)
