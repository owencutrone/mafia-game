extends Node
## Difficulty probe (Driver autoload): plays every story chase (content/perro, do == "chase") with a human-like driver:
## it sees the road 0.25 s late, steers toward the roadblock gap with a wobble of about 25 px, dodges winding-up cops and PIT shoves
## only after the red flash is on screen, and sometimes drifts too early. Prints win rate and HP lost. Run: tools/run_one.sh chase_human_bot
var SEEDS := int(OS.get_environment("SEEDS")) if OS.get_environment("SEEDS") != "" else 40

func _chases(node, out: Array, src: String) -> void:
	if node is Dictionary:
		if str(node.get("do", "")) == "chase" and node.has("cfg"):
			out.append({"src": src, "cfg": node.cfg})
		for k in node:
			_chases(node[k], out, src)
	elif node is Array:
		for v in node:
			_chases(v, out, src)

func _ready() -> void:
	await get_tree().process_frame
	Game.new_game("romano", "")
	var list: Array = []
	for f in DirAccess.get_files_at("res://content/perro"):
		if f.ends_with(".json") and f.begins_with("m"):
			_chases(JSON.parse_string(FileAccess.get_file_as_string("res://content/perro/" + f)), list, f)
	for it in list:
		var wins := 0
		var lost := 0.0
		for s in SEEDS:
			var r := _play(it.cfg, 700 + s)
			wins += 1 if r.won else 0
			lost += r.lost
		var c: Dictionary = it.cfg
		print("%-9s %-26s veh=%-9s len=%s cops=%s rivals=%s win=%3d%% hp_lost=%.1f" % [it.src, str(c.get("title", "")).substr(0, 26), c.get("vehicle", "sedan"), c.get("length", 40), c.get("cops", 0), c.get("rivals", 0), 100.0 * wins / SEEDS, lost / SEEDS])
	get_tree().quit(0)

func _play(cfg: Dictionary, seed_: int) -> Dictionary:
	var c := Chase.new()
	c.cfg = cfg.duplicate(true)
	c.rng.seed = seed_
	add_child(c)
	c.set_process(false)
	if OS.get_environment("NOCOPS") != "":
		c._spawn = 9999.0
		c.rivals = 0
	c.set_process_unhandled_input(false)
	var brng := RandomNumberGenerator.new()
	brng.seed = seed_ * 17
	var dt := 1.0 / 30.0
	var hp0: int = c.hp
	var lag: Array = [] # snapshots: {car_x, blocks, cops}
	var wob := 0.0
	var wob_t := 0.0
	var dodge_x := 320.0
	var dodge_t := 0.0
	var n := 0
	while not c.done and n < 3000:
		n += 1
		lag.append({"x": c.car.x, "blocks": c.blocks.duplicate(true), "cops": c.cops.duplicate(true), "y": c.car.y})
		if lag.size() > 8:
			lag.pop_front() # about 0.25 s ago
		var s: Dictionary = lag[0]
		wob_t -= dt
		if wob_t <= 0.0:
			wob = brng.randfn(0.0, 25.0)
			wob_t = brng.randf_range(0.4, 1.0)
		dodge_t -= dt
		var tx := 320.0
		var want := false
		for b in s.blocks:
			if b.y < s.y + 30.0 and b.y > -100.0:
				tx = float(b.gap) + wob
				want = true
				break
		if not want: # no block ahead: keep away from anyone about to hit
			var best := 1e9
			for cp in s.cops:
				var winding: bool = float(cp.get("lunge", 9.0)) <= 0.0 or float(cp.get("shove", 0.0)) > 0.0
				var near: bool = absf(cp.pos.y - s.y) < 170.0 and absf(cp.pos.x - s.x) < 70.0
				if (winding or cp.get("rival", false)) and near and absf(cp.pos.x - s.x) < best:
					best = absf(cp.pos.x - s.x)
					dodge_x = clampf(s.x + (130.0 if cp.pos.x < s.x else -130.0), 150.0, 490.0)
					dodge_t = 1.4 # and hold it until he has gone past
			if dodge_t > 0.0:
				tx = dodge_x
				want = true
			if not want:
				tx = 320.0 + wob * 0.5
		tx = clampf(tx, 150.0, 490.0)
		var d := Vector2(clampf((tx - c.car.x) / 40.0, -1.0, 1.0), 0.0)
		var hp_b: int = c.hp
		c.step(dt, d, brng.randf() < 0.01)
		if c.hp < hp_b and OS.get_environment("WHY") != "":
			print("HURT ", c.last_hurt)
	var res := {"won": c.won, "lost": float(hp0 - c.hp)}
	c.queue_free()
	return res
