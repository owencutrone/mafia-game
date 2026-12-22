class_name StreetFight
extends Node2D
## A street shootout: a few thugs, a few crates, one cop-free block. WASD move, mouse aim, click shoot, R reload.
## Enemies advance, flank, retreat behind crates when hurt, and call backup once (see EnemyAI). Win: clear them all.
## Pay: a little cash and respect. Lose: you get rolled for 10% of your cash.

const W := 1100.0
const H := 640.0
const MAG := 8

var player := {"pos": Vector2(120, 320), "hp": 4, "face": Vector2.RIGHT}
var foes: Array = []
var cover: Array = [Rect2(420, 120, 70, 60), Rect2(520, 400, 80, 60), Rect2(700, 250, 60, 90), Rect2(300, 480, 70, 50)]
var raid := false # set by the caller (Game.facts.fight_mode == raid)
var ammo := MAG
var reload_t := -1.0
var cd := 0.0
var tracers: Array = []
var backup_called := false
var backup_t := -1.0
var started := 0
var done := false
var won := false
var rng := RandomNumberGenerator.new()
var msg: Label
var _pressed := false
var _hit_t := 9.0


func _ready() -> void:
	rng.randomize()
	raid = Game.facts.get("fight_mode", "") == "raid"
	Game.facts.erase("fight_mode")
	for i in (3 if raid else 4):
		_spawn(Vector2(W - 80, 100 + i * 140), _kind_for(i))
	started = foes.size()
	var cam := Camera2D.new()
	cam.position = Vector2(W / 2.0, H / 2.0)
	add_child(cam)
	var cl := CanvasLayer.new()
	add_child(cl)
	msg = Label.new()
	msg.position = Vector2(20, 12)
	msg.add_theme_font_size_override("font_size", 18)
	cl.add_child(msg)
	Audio.chase_start()


## Who turns up depends on the heat: thugs and gang soldiers on the street, a lieutenant when you're hot.
func _heat() -> float:
	return float(Game.facts.get("biz", {}).get("heat", 0.0)) if Game.facts.get("biz", null) is Dictionary else 0.0


func _kind_for(i: int) -> String:
	var heat := _heat()
	if raid: # a police raid: the lead unit depends on the heat; the rest are beat cops and detectives so it stays winnable
		if i == 0:
			var lead := Arms.police_for_heat(heat, rng.randf())
			return "swat" if lead in ["swat_heavy", "swat_sniper"] else lead # a pistol can't realistically drop a heavy
		return "detective" if i % 3 == 0 else "beat_cop"
	if heat >= 60.0 and i == 3:
		return "gang_lieutenant"
	return "gang_soldier" if i % 3 == 2 else "thug"


func _spawn(p: Vector2, kind := "") -> void:
	if kind == "":
		kind = _kind_for(foes.size())
	var st := EnemyAI.stats(kind)
	foes.append({"pos": p, "kind": kind, "hp": float(st.hp), "max_hp": float(st.hp), "armor": str(st.armor), "helmet": bool(st.helmet), "id": foes.size() + 1, "state": "advance", "cd": rng.randf_range(0.8, 1.6), "aim": 0.0, "speed": 70.0 * float(st.speed), "acc": float(st.acc), "sight": float(st.sight), "dead": false, "retreated": 0})


func _blocked(p: Vector2) -> bool:
	for r in cover:
		if r.grow(8.0).has_point(p):
			return true
	return p.x < 10 or p.y < 10 or p.x > W - 10 or p.y > H - 10


func _los(a: Vector2, b: Vector2) -> bool:
	for r in cover:
		var steps := int(a.distance_to(b) / 12.0)
		for i in range(1, steps):
			if r.has_point(a.lerp(b, float(i) / steps)):
				return false
	return true


func _step_to(e: Dictionary, dir: Vector2, spd: float, delta: float) -> void:
	var v: Vector2 = dir * spd * delta
	if not _blocked(e.pos + Vector2(v.x, 0)):
		e.pos.x += v.x
	if not _blocked(e.pos + Vector2(0, v.y)):
		e.pos.y += v.y


## One tick; d = move input, shoot_at = Vector2.INF or a target to fire at.
func step(delta: float, d: Vector2, shoot_at: Vector2) -> void:
	if done:
		return
	_hit_t += delta
	cd -= delta
	if reload_t >= 0.0:
		reload_t += delta
		if reload_t >= 1.4:
			reload_t = -1.0
			ammo = MAG
	_step_to(player, d.normalized(), 170.0, delta)
	if shoot_at != Vector2.INF:
		player.face = (shoot_at - player.pos).normalized()
		if cd <= 0.0 and reload_t < 0.0:
			if ammo <= 0:
				reload_t = 0.0
			else:
				_fire(shoot_at)
	for t in tracers:
		t.t -= delta
	tracers = tracers.filter(func(t): return t.t > 0.0)
	var alive := 0
	for e in foes:
		if not e.dead:
			alive += 1
	for e in foes:
		if e.dead:
			continue
		e.state = EnemyAI.choose(e, player, alive)
		var g: Vector2 = EnemyAI.goal(e, player, cover)
		var before: Vector2 = e.pos
		if float(e.get("detour", 0.0)) > 0.0: # stuck on a crate: sidestep for a moment instead of grinding against it
			e.detour -= delta
			g = e.pos + (player.pos - e.pos).normalized().rotated(e.get("detour_dir", 1.0) * PI / 2.0) * 90.0
		if e.pos.distance_to(g) > 8.0:
			_step_to(e, (g - e.pos).normalized(), e.speed * (1.3 if e.state == "retreat" else 1.0), delta)
			if e.state != "retreat" and e.pos.distance_to(before) < e.speed * delta * 0.2:
				e.stuck_t = float(e.get("stuck_t", 0.0)) + delta
				if e.stuck_t > 0.6:
					e.stuck_t = 0.0
					e.detour = 1.2
					e.detour_dir = 1.0 if rng.randf() < 0.5 else -1.0
			else:
				e.stuck_t = 0.0
		elif e.state == "retreat":
			e.hide_t = float(e.get("hide_t", 0.0)) + delta # catches his breath behind the crate, then fights on
			if e.hide_t > 3.0:
				e.hide_t = 0.0
				e.retreated += 1
		var see: bool = _los(e.pos, player.pos) and e.pos.distance_to(player.pos) < minf(480.0, e.sight + 100.0)
		e.cd -= delta
		if see and e.aim <= 0.0 and e.cd <= 0.0:
			e.aim = 0.45
			e.cd = rng.randf_range(1.0, 1.6)
		elif e.aim > 0.0:
			e.aim -= delta
			if e.aim <= 0.0:
				var hit: bool = rng.randf() < e.acc and _los(e.pos, player.pos)
				tracers.append({"a": e.pos, "b": player.pos if hit else player.pos + Vector2(rng.randf_range(-50, 50), rng.randf_range(-50, 50)), "t": 0.08, "col": Color(1, 0.5, 0.4)})
				Audio.gunshot("revolver")
				if hit:
					player.hp -= 1
					_hit_t = 0.0
					Audio.hit()
	if not raid and EnemyAI.wants_backup(alive, started, backup_called):
		backup_called = true
		backup_t = 3.0
		msg.text = "One of them is on the phone: more are coming!"
	if backup_t >= 0.0:
		backup_t -= delta
		if backup_t < 0.0:
			_spawn(Vector2(W - 40, 80))
			_spawn(Vector2(W - 40, H - 80))
			started += 2
	if player.hp <= 0:
		done = true
		won = false
	elif alive == 0 and backup_t < 0.0:
		done = true
		won = true


func _fire(at: Vector2) -> void:
	ammo -= 1
	cd = 0.25
	var dir: Vector2 = (at - player.pos).normalized().rotated(rng.randf_range(-0.05, 0.05))
	var end: Vector2 = player.pos + dir * 700.0
	var best := 700.0
	var hit: Dictionary = {}
	for e in foes:
		if e.dead:
			continue
		var to: Vector2 = e.pos - player.pos
		var along: float = to.dot(dir)
		if along > 0.0 and along < best and (to - dir * along).length() < 13.0 and _los(player.pos, e.pos):
			best = along
			hit = e
	for r in cover: # crates stop bullets
		var steps := int(best / 10.0)
		for i in steps:
			var p: Vector2 = player.pos + dir * (i * 10.0)
			if r.has_point(p):
				best = minf(best, i * 10.0)
				hit = {}
				break
	end = player.pos + dir * best
	tracers.append({"a": player.pos, "b": end, "t": 0.08, "col": Color(1, 0.9, 0.5)})
	Audio.gunshot("pistol")
	if not hit.is_empty():
		var roll := rng.randf()
		var zone := "head" if roll < 0.12 else ("limb" if roll > 0.88 else "chest")
		hit.hp -= Arms.hit_damage("pistol", zone, hit.armor, hit.helmet)
		hit.hurt = hit.get("hurt", 0) + 1
		if hit.helmet and zone == "head":
			Audio.play_sfx("hit_punch", 6.0, -6.0) # a clang
		else:
			Audio.hit()
		if hit.hp <= 0:
			hit.dead = true
			Audio.body_fall()


func _process(delta: float) -> void:
	var d := Vector2.ZERO
	if Input.is_physical_key_pressed(KEY_A): d.x -= 1
	if Input.is_physical_key_pressed(KEY_D): d.x += 1
	if Input.is_physical_key_pressed(KEY_W): d.y -= 1
	if Input.is_physical_key_pressed(KEY_S): d.y += 1
	var sh := get_global_mouse_position() if Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT) else Vector2.INF
	step(delta, d, sh)
	if not done:
		msg.text = ("RAID" if raid else "STREET FIGHT") + "   hp %d   ammo %d/%d%s   foes %d" % [player.hp, ammo, MAG, " (reloading)" if reload_t >= 0.0 else "", foes.filter(func(e): return not e.dead).size()]
	elif not msg.text.begins_with("Done"):
		_finish()
	queue_redraw()


func _unhandled_input(ev: InputEvent) -> void:
	if ev is InputEventKey and ev.pressed and not ev.echo and ev.physical_keycode == KEY_R and reload_t < 0.0 and ammo < MAG:
		reload_t = 0.0
	if done and ev.is_pressed() and not ev.is_echo() and (ev is InputEventKey or ev is InputEventMouseButton):
		_pressed = true


func _finish() -> void:
	Audio.chase_end()
	if won:
		Game._gain(150 if not raid else 400, 5 if not raid else 15, "Street fight")
		msg.text = "Done. They won't bother you again. (+$%d)" % (400 if raid else 150)
	else:
		var lost: int = int(Game.money * 0.1)
		if lost > 0:
			Game._gain(-lost, 0, "Rolled in a street fight")
		msg.text = "Done. You wake up in an alley, lighter by $%s." % Retro.fmt(int(lost))
	msg.text += "\n\n(click or press a key)"
	await get_tree().create_timer(0.6).timeout
	_pressed = false
	while not _pressed:
		await get_tree().process_frame
	get_tree().change_scene_to_file("res://scenes/city.tscn")


func _draw() -> void:
	draw_rect(Rect2(0, 0, W, H), Color("33363b"))
	for r in cover:
		draw_rect(r, Color("8a6a3a"))
	for e in foes:
		draw_circle(e.pos, 11.0, Color("555555") if e.dead else {"advance": Color("c0392b"), "flank": Color("e67e22"), "retreat": Color("8e44ad")}.get(e.state, Color("c0392b")))
		if not e.dead and e.aim > 0.0:
			draw_line(e.pos, player.pos, Color(1, 0.2, 0.2, 0.5), 1.0)
	draw_circle(player.pos, 12.0, Color("f4ead5") if _hit_t > 0.2 else Color("ff5555"))
	draw_line(player.pos, player.pos + player.face * 18.0, Color.BLACK, 3.0)
	for t in tracers:
		draw_line(t.a, t.b, t.col, 2.0)
