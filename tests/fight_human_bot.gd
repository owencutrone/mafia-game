extends Node
## Difficulty probe (Driver autoload): plays every story fight in content/perro with a human-like, non-cheating bot
## (0.25 s reaction, aim lag + wobble, limited fire rate, occasional dodge) and prints win rate and HP lost.
## Not a pass/fail test unless FIGHT_STRICT=1; run with tools/run_one.sh fight_human_bot.
const SEEDS := 24
var ok := true

func _fights(node, out: Array, src: String) -> void:
	if node is Dictionary:
		if str(node.get("do", "")) == "fight" and node.has("cfg"):
			out.append({"src": src, "cfg": node.cfg})
		for k in node:
			_fights(node[k], out, src)
	elif node is Array:
		for v in node:
			_fights(v, out, src)

func _ready() -> void:
	await get_tree().process_frame
	Game.new_game("romano", "")
	_gear()
	var list: Array = []
	for f in DirAccess.get_files_at("res://content/perro"):
		if f.ends_with(".json") and f.begins_with("m"):
			var j = JSON.parse_string(FileAccess.get_file_as_string("res://content/perro/" + f))
			_fights(j, list, f)
	var only := OS.get_environment("FIGHT_ONLY")
	if OS.get_environment("ENCOUNTERS") != "":
		for mode in ["raid", "street"]:
			for heat in [10.0, 50.0, 70.0, 90.0]:
				if mode == "raid" and heat < 50.0:
					continue
				var w := 0
				var l := 0.0
				for s in SEEDS:
					var r := _play({}, 300 + s, heat if mode == "raid" else -1.0, heat if mode == "street" else -1.0)
					w += 1 if r.won else 0
					l += r.lost
				print("ENC %-6s heat=%2d win=%3d%% hp_lost=%.1f" % [mode, int(heat), 100.0 * w / SEEDS, l / SEEDS])
		get_tree().quit(0)
		return
	for it in list:
		if only != "" and not str(it.src).begins_with(only):
			continue
		var wins := 0
		var lost := 0.0
		var secs := 0.0
		for s in SEEDS:
			var r := _play(it.cfg, 100 + s)
			wins += 1 if r.won else 0
			lost += r.lost
			secs += r.t
		print("%-9s %-5s %-24s foes=%-2s win=%3d%% hp_lost=%.1f  %.0fs" % [it.src, str(it.cfg.get("mode", "guns")), str(it.cfg.get("title", it.cfg.get("map", "")))
			.substr(0, 24), str(it.cfg.get("enemies", "?")).substr(0, 24), 100.0 * wins / SEEDS, lost / SEEDS, secs / SEEDS])
	get_tree().quit(0 if ok else 1)

func _play(cfg: Dictionary, seed_: int, raid_heat := -1.0, street_heat := -1.0) -> Dictionary:
	var f := StreetFight.new()
	if raid_heat >= 0.0 or street_heat >= 0.0: # the open-world encounters: a police raid, or a street fight at this heat
		Game.facts["biz"] = {"heat": maxf(raid_heat, street_heat)}
		f.raid = raid_heat >= 0.0
	f.cfg = cfg.duplicate(true)
	f.msg = Label.new()
	f.rng.seed = seed_
	add_child(f)
	var brng := RandomNumberGenerator.new()
	brng.seed = seed_ * 7
	var dt := 1.0 / 30.0
	var t := 0.0
	var hist: Array = [] # foe positions, for aim lag
	var strafe := Vector2.ZERO
	var strafe_t := 0.0
	var next_shot := 0.0
	var react := 0.0
	var med_t := 0.0
	var hp0: float = f.player.hp
	while not f.done and t < 150.0:
		t += dt
		var foes: Array = f.foes.filter(func(e): return not e.dead)
		var tgt = null
		var bd := 1e9
		for e in foes:
			var d: float = e.pos.distance_to(f.player.pos)
			if d < bd:
				bd = d
				tgt = e
		if f.player.hp <= 2 and t > med_t: # a person patches up when it gets scary, after a beat
			if f.medkit():
				med_t = t + 1.5
		hist.append(tgt.pos if tgt else Vector2.ZERO)
		if hist.size() > 8:
			hist.pop_front() # ~0.25 s of lag
		var move := Vector2.ZERO
		var shoot := Vector2.INF
		if f.goal == "reach":
			move = (f.exit_rect.get_center() - f.player.pos).normalized()
			if f._blocked(f.player.pos + move * 30.0): # walk round a crate
				move = Vector2(move.x * 0.2, 1.0 if f.player.pos.y < 320.0 else -1.0)
				if f._blocked(f.player.pos + move.normalized() * 30.0):
					move = Vector2(move.x, -move.y)
			if tgt and bd < 60.0 and f.weapon == "fists":
				f.swing(tgt.pos)
		elif tgt:
			var seen: bool = f._los(f.player.pos, tgt.pos)
			if f.weapon == "fists":
				move = (tgt.pos - f.player.pos).normalized() if bd > 34.0 else Vector2.ZERO
				if bd < 50.0 and t > react:
					f.player.face = (tgt.pos - f.player.pos).normalized()
					f.swing(tgt.pos, f.combo == 2 and false)
					react = t + brng.randf_range(0.05, 0.12)
				if bd < 60.0 and tgt.aim > 0.2 and f.dodge_cd <= 0.0 and brng.randf() < 0.012:
					f.dodge(-move if move != Vector2.ZERO else Vector2.LEFT)
			else:
				strafe_t -= dt
				if strafe_t <= 0.0:
					strafe = Vector2(brng.randf_range(-1, 1), brng.randf_range(-1, 1)).normalized() * 0.5
					strafe_t = brng.randf_range(0.5, 1.5)
				move = strafe
				if bd > 380.0:
					move += (tgt.pos - f.player.pos).normalized() * 0.6
				if seen and t > next_shot:
					var aim: Vector2 = hist[0] + Vector2(brng.randfn(0, 14), brng.randfn(0, 14))
					shoot = aim
					next_shot = t + brng.randf_range(0.18, 0.4)
				if tgt.aim > 0.3 and f.dodge_cd <= 0.0 and brng.randf() < 0.01:
					f.dodge(strafe)
		f.step(dt, move, shoot)
	var won: bool = f.won
	var lost: float = hp0 - float(f.player.hp)
	f.queue_free()
	return {"won": won, "lost": lost, "t": t}

## GEAR=none|a|b|c|d: what the bot carries (4 pocket slots). a: vest + SMG, b: heavy vest + Desert Eagle, c: vest + assault rifle, d: riot gear + magnum.
func _gear() -> void:
	var g := OS.get_environment("GEAR")
	Game.facts.inv = {"carry": {}, "trunks": {}, "stash": {}}
	var kit := {"a": ["vest", "smg"], "b": ["heavy_vest", "deagle"], "c": ["vest", "assault_rifle"], "d": ["riot_gear", "magnum"], "m": ["vest", "medkit", "medkit"], "e": ["heavy_vest", "medkit"]}
	for id in kit.get(g, []):
		Inventory.add(Game, id)
