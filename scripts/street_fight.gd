class_name StreetFight
extends Node2D
## A street shootout: a few thugs, a few crates, one cop-free block. WASD move, mouse aim, click shoot, R reload.
## Enemies advance, flank, retreat behind crates when hurt, and call backup once (see EnemyAI). Win: clear them all.
## Pay: a little cash and respect. Lose: you get rolled for 10% of your cash.

const W := 1100.0
const H := 640.0
const MAG := 8
const PERRO := true
## Santo Perro story fight. `cfg` comes from the mission step (FightCfg.read()), or a test sets it before add_child. All keys optional:
##   map "street" (default) | "rooftop" | "alley" | "yard", cover [[x,y,w,h]...] and start [x,y] override it, title "text"
##   enemies ["thug", {kind, n, at:[x,y]}, ...] (default: the usual four), allies [{name, kind, hp}] shoot back for you
##   (Chapter 1 writer's shape also works: mode "fists"|"guns", enemies as a number + names ["Pudge"], allies ["moss","tre"], tutorial true = slower, softer foes)
##   weapon "pistol" (default) | "fists" | any Arms id. Fists: click = jab, jab, hook; right click = heavy punch. E = dodge-step (street and rooftop)
##   goal "clear" (default) | "hold" with secs (waves keep coming) | "reach" with exit [x,y,w,h]; protect true = fail if an ally falls
##   nonlethal true = the ones you beat are knocked out, not killed (flag kills stays 0), why_fail "text"
## Result: Missions.finish_action(ok, {why, flags: {kills, ko, hp_left, allies}}) then Missions.leave. At most 16 armed people (FightCfg.MAX_ARMED).
const PERRO_NAMES := {"revolver": "Precious", "pistol": "The DeLuca Special", "pistol_sd": "Sweetheart", "ak": "Oxtail"} ## display names in the Perro campaign
const MAPS := {
	"street": [[420, 120, 70, 60], [520, 400, 80, 60], [700, 250, 60, 90], [300, 480, 70, 50]],
	"rooftop": [[300, 100, 90, 50], [560, 270, 120, 80], [820, 120, 60, 60], [400, 460, 90, 50], [800, 440, 70, 70]],
	"alley": [[350, 60, 60, 150], [350, 430, 60, 150], [600, 180, 70, 70], [600, 390, 70, 70], [820, 60, 60, 150], [820, 430, 60, 150]],
	"yard": [[250, 140, 140, 40], [500, 300, 60, 60], [700, 120, 40, 120], [700, 420, 120, 40]],
	"garage": [[300, 100, 80, 120], [300, 420, 80, 120], [620, 260, 90, 120]], # car bonnets
	"terrace_street": [[380, 110, 70, 60], [520, 420, 90, 60], [740, 260, 60, 100]],
	"bank_lobby": [[300, 90, 40, 170], [300, 380, 40, 170], [560, 250, 140, 50], [760, 90, 60, 120], [760, 430, 60, 120]],
	"nightclub": [[260, 150, 60, 60], [260, 430, 60, 60], [500, 270, 130, 70], [740, 140, 60, 60], [740, 440, 60, 60]],
	"barber": [[330, 150, 40, 120], [330, 380, 40, 120], [640, 270, 110, 80]], # chairs and counters
}
const FISTS := [{"mult": 1.0, "cd": 0.28, "knock": 8.0}, {"mult": 1.0, "cd": 0.28, "knock": 8.0}, {"mult": 2.0, "cd": 0.5, "knock": 40.0}] ## jab, jab, hook
const HEAVY := {"mult": 3.0, "cd": 0.85, "knock": 70.0}
const WEAPON_ALIAS := {"deluca_special": "pistol", "precious": "revolver", "sweetheart": "pistol_sd", "oxtail": "ak", "gun": "pistol"} ## story names -> Arms ids
const MELEE_REACH := 40.0 ## fist fights: how close a foe must be to swing
const STYLE_AIM := {"shotgun": 0.65, "burst": 0.3, "snipe": 0.9} ## enemy wind-up before a shot, by style (see Arms.ENEMIES)
const STYLE_CD := {"shotgun": 1.5, "burst": 0.5, "snipe": 2.0} ## and how long before the next one
const OPEN_ACC := 0.33 ## street shootouts (random encounters) are not story set pieces: a human with 4 HP must be able to win them
const OPEN_ACC_RAID := 0.45 ## police raids hit harder than street thugs
const DODGE_T := 0.16
const DODGE_CD := 0.55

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
var cfg := {} ## story config, {} = the old street fight / raid
var story := false
var weapon := "pistol"
var mag := MAG
var allies: Array = []
var goal := "clear"
var hold_left := 0.0
var exit_rect := Rect2()
var nonlethal := false
var tutorial := false
var melee := false ## fists mode: foes and allies fight with fists too (cfg "armed_foes": true keeps their guns)
var kills := 0
var kos := 0
var combo := 0
var combo_t := 0.0
var swing_t := 0.0 ## > 0 while a punch is on screen
var swing_dir := Vector2.RIGHT
var dodge_t := 0.0
var dodge_cd := 0.0
var dodge_dir := Vector2.RIGHT
var _wave_t := 0.0
var _why := ""
var _last_d := Vector2.ZERO
var max_hp := 4
var _med_t := 0.0 ## medkit lockout


func _ready() -> void:
	rng.randomize()
	var from_runner := cfg.is_empty()
	if from_runner:
		cfg = FightCfg.read()
	if FightCfg.auto_win(get_tree(), from_runner and not cfg.is_empty(), cfg):
		set_process(false)
		set_process_unhandled_input(false)
		return
	story = not cfg.is_empty()
	raid = not story and Game.facts.get("fight_mode", "") == "raid"
	Game.facts.erase("fight_mode")
	if story:
		_setup_story()
	else:
		weapon = Inventory.best_gun(Game) # what you carry is what you fight with
		mag = maxi(int(Arms.weapon(weapon).get("mag", MAG)), 1) if weapon != "pistol" else MAG
		mag = int(mag * (1.5 if _owns("ext_mag") else 1.0))
		ammo = mag
		for i in (3 if raid else 4):
			_spawn(Vector2(W - 80, 100 + i * 140), _kind_for(i))
	started = foes.size()
	max_hp = int(player.hp)
	var cam := Camera2D.new()
	cam.position = Vector2(W / 2.0, H / 2.0)
	add_child(cam)
	var cl := CanvasLayer.new()
	add_child(cl)
	msg = Label.new()
	msg.position = Vector2(20, 12)
	msg.add_theme_font_size_override("font_size", 18)
	cl.add_child(msg)
	if story:
		Coach.banner(cl, "fight", Vector2(20, H - 40))
	Audio.chase_start()


func _setup_story() -> void:
	var m = cfg.get("map", "street")
	cover.clear()
	for r in (cfg.cover if cfg.has("cover") else MAPS.get(str(m), MAPS.street)):
		cover.append(Rect2(r[0], r[1], r[2], r[3]))
	if cfg.has("start"):
		player.pos = Vector2(cfg.start[0], cfg.start[1])
	weapon = str(cfg.get("weapon", "fists" if str(cfg.get("mode", "")) == "fists" else "pistol"))
	if not cfg.has("weapon") and weapon == "pistol":
		weapon = PlayerGear.weapon(Game) # no gun named by the story: you bring what you carry
	weapon = WEAPON_ALIAS.get(weapon, weapon)
	if str(cfg.get("mode", "")) == "fists":
		weapon = "fists"
	tutorial = bool(cfg.get("tutorial", false))
	melee = weapon == "fists" and not cfg.get("armed_foes", false)
	mag = maxi(int(Arms.weapon(weapon).get("mag", MAG)), 1) if weapon != "pistol" else MAG
	ammo = mag
	nonlethal = bool(cfg.get("nonlethal", false))
	goal = str(cfg.get("goal", "clear"))
	hold_left = float(cfg.get("secs", 60.0)) if goal == "hold" else 0.0
	if goal == "reach":
		var e: Array = cfg.get("exit", [W - 120, H / 2.0 - 50, 90, 100])
		exit_rect = Rect2(e[0], e[1], e[2], e[3])
	var room := FightCfg.MAX_ARMED
	var al: Array = cfg.get("allies", [])
	for a in al:
		if allies.size() >= 3 or room <= 1:
			break
		if a is String:
			a = {"name": Game.person_name(a).get_slice(" ", 0) if Game.PEOPLE.has(a) else a.capitalize()}
		var st := EnemyAI.stats(str(a.get("kind", "thug")))
		allies.append({"pos": player.pos + Vector2(-30, 28 + allies.size() * 34), "name": str(a.get("name", "Friend")), "hp": float(a.get("hp", 4)), "acc": float(st.acc) + 0.1, "cd": 1.0, "dead": false})
		room -= 1
	var list = cfg.get("enemies", ["thug", "thug", "gang_soldier", "thug"])
	if list is float or list is int:
		var many: Array = []
		for i in int(cfg.enemies):
			many.append("thug")
		list = many
	var names: Array = cfg.get("names", [])
	var n := 0
	for it in list:
		var kind := str(it.kind if it is Dictionary else it)
		var count: int = int(it.get("n", 1)) if it is Dictionary else 1
		for k in count:
			if room <= 1 or n >= 15:
				break
			var at := Vector2(W - 80, 100 + (n % 4) * 140 + (n / 4) * 40)
			if it is Dictionary and it.has("at"):
				at = Vector2(it.at[0], it.at[1]) + Vector2(0, k * 36)
			_spawn(at, kind)
			if n < names.size():
				foes[-1].name = str(names[n])
			foes[-1].hp *= float(cfg.get("hp_mult", 1.0)) # tune a fight's length
			foes[-1].max_hp = foes[-1].hp
			foes[-1].acc *= float(cfg.get("foe_acc", 1.0))
			if tutorial: # a first fight: slower, softer, misses more
				foes[-1].speed *= 0.7
				foes[-1].acc *= 0.6
			room -= 1
			n += 1


func _armed_now() -> int:
	var c := 1 + allies.filter(func(a): return not a.dead).size()
	return c + foes.filter(func(e): return not e.dead).size()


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
	foes.append({"pos": p, "kind": kind, "hp": float(st.hp), "max_hp": float(st.hp), "armor": str(st.armor), "helmet": bool(st.helmet), "id": foes.size() + 1, "state": "advance", "cd": rng.randf_range(0.8, 1.6), "aim": 0.0, "speed": 70.0 * float(st.speed), "acc": float(st.acc) * (1.0 if story else (OPEN_ACC_RAID if raid else OPEN_ACC)), "sight": float(st.sight), "dead": false, "retreated": 0, "style": str(st.get("style", "shoot"))})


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
	_med_t = maxf(0.0, _med_t - delta)
	cd -= delta
	combo_t -= delta
	swing_t = maxf(0.0, swing_t - delta)
	dodge_cd = maxf(0.0, dodge_cd - delta)
	if combo_t <= 0.0:
		combo = 0
	if reload_t >= 0.0:
		reload_t += delta
		if reload_t >= (1.4 if weapon == "pistol" else float(Arms.weapon(weapon).get("reload", 1.4))):
			reload_t = -1.0
			ammo = mag
			Audio.reload_done()
	if dodge_t > 0.0: # the dodge-step: a short fast slide, hits miss you while it lasts
		dodge_t -= delta
		_step_to(player, dodge_dir, 520.0, delta)
	else:
		_step_to(player, d.normalized(), 170.0, delta)
	if weapon == "fists":
		if shoot_at != Vector2.INF:
			player.face = (shoot_at - player.pos).normalized()
	elif shoot_at != Vector2.INF:
		player.face = (shoot_at - player.pos).normalized()
		if cd <= 0.0 and reload_t < 0.0:
			if ammo <= 0:
				reload_t = 0.0
				Audio.reload_start()
			else:
				_fire(shoot_at)
	for a in allies:
		_ally_tick(a, delta)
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
		if e.state == "retreat": # a hurt man who cannot reach his cover (a prop in the way) must not run on the spot for ever
			e.run_t = float(e.get("run_t", 0.0)) + delta
			if e.run_t > 6.0:
				e.run_t = 0.0
				e.retreated = 2
		var g: Vector2 = EnemyAI.goal(e, player, cover)
		var rush: bool = e.get("style", "shoot") == "rush"
		if (melee or rush) and e.state != "retreat": # a fist fight, or a brawler closing in with a bat: walk right up to the nearest of you and your friends
			g = _target_for(e).pos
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
		var tgt := _target_for(e)
		var swing: bool = melee or rush
		var style: String = str(e.get("style", "shoot"))
		var see: bool = _los(e.pos, tgt.pos) and e.pos.distance_to(tgt.pos) < (MELEE_REACH if swing else minf(480.0 if style != "snipe" else 760.0, e.sight + 100.0))
		e.cd -= delta
		if see and e.aim <= 0.0 and e.cd <= 0.0:
			e.aim = 0.5 if swing else (STYLE_AIM.get(style, 0.45) as float) # a wind-up you can see, and dodge, or interrupt by hitting him
			e.cd = rng.randf_range(1.0, 1.6) * (0.9 if swing else (STYLE_CD.get(style, 1.0) as float))
		elif e.aim > 0.0:
			e.aim -= delta
			if e.aim <= 0.0:
				var far: float = e.pos.distance_to(tgt.pos)
				var chance: float = e.acc * (1.0 if style != "shotgun" else (1.0 if far < 200.0 else 0.35)) # a shotgun is a close-range gun
				var hit: bool = rng.randf() < chance and _los(e.pos, tgt.pos)
				if swing:
					hit = hit and far < MELEE_REACH + 16.0
					Audio.punch()
				else:
					tracers.append({"a": e.pos, "b": tgt.pos if hit else tgt.pos + Vector2(rng.randf_range(-50, 50), rng.randf_range(-50, 50)), "t": 0.08, "col": Color(1, 0.5, 0.4)})
					Audio.gunshot("revolver")
				if hit and tgt == player:
					if dodge_cd <= DODGE_CD - 0.18: # the first 0.18 s of a dodge-step is untouchable
						if swing or not PlayerGear.soaks(Game, rng, str(e.kind)): # a vest takes some bullets, not fists
							player.hp -= 2 if style == "shotgun" and far < 200.0 else 1
							_hit_t = 0.0
							Audio.hit()
						else:
							Audio.play_sfx("hit_punch", 6.0, -6.0) # the vest takes it
				elif hit:
					tgt.hp -= 1.0
					Audio.hit()
					if tgt.hp <= 0.0:
						tgt.dead = true
						Audio.body_fall()
	if story and goal == "hold":
		hold_left -= delta
		_wave_t -= delta
		if _wave_t <= 0.0 and alive < 4 and _armed_now() < FightCfg.MAX_ARMED - 1:
			_wave_t = 9.0
			_spawn(Vector2(W - 40, 100 + rng.randf() * (H - 200.0)), _kind_for(started))
			started += 1
	if not raid and not story and not _owns("suppressor") and EnemyAI.wants_backup(alive, started, backup_called):
		backup_called = true
		backup_t = 3.0
		msg.text = "One of them is on the phone: more are coming!"
	if backup_t >= 0.0:
		backup_t -= delta
		if backup_t < 0.0:
			_spawn(Vector2(W - 40, 80))
			_spawn(Vector2(W - 40, H - 80))
			started += 2
	if story and cfg.get("protect", false) and allies.any(func(a): return a.dead):
		done = true
		won = false
		_why = "%s went down." % allies.filter(func(a): return a.dead)[0].name
	elif player.hp <= 0:
		done = true
		won = false
	elif story and goal == "hold":
		if hold_left <= 0.0:
			done = true
			won = true
	elif story and goal == "reach":
		if exit_rect.has_point(player.pos):
			done = true
			won = true
	elif alive == 0 and backup_t < 0.0:
		done = true
		won = true


## The nearest of you and your allies, from this enemy's point of view.
func _target_for(e: Dictionary) -> Dictionary:
	var best: Dictionary = player
	var bd: float = e.pos.distance_to(player.pos)
	for a in allies:
		if not a.dead and e.pos.distance_to(a.pos) < bd - 30.0:
			best = a
			bd = e.pos.distance_to(a.pos)
	return best


func _ally_tick(a: Dictionary, delta: float) -> void:
	if a.dead:
		return
	var tgt := {}
	var bd := 460.0
	for e in foes:
		if not e.dead and e.pos.distance_to(a.pos) < bd and _los(a.pos, e.pos):
			bd = e.pos.distance_to(a.pos)
			tgt = e
	if melee and not tgt.is_empty():
		if bd > 30.0:
			_step_to(a, (tgt.pos - a.pos).normalized(), 150.0, delta)
		a.cd -= delta
		if bd < 36.0 and a.cd <= 0.0:
			a.cd = rng.randf_range(0.9, 1.4)
			Audio.swing()
			Audio.punch()
			if rng.randf() < a.acc:
				_damage_foe(tgt, 1.0)
		return
	if tgt.is_empty() or bd > 300.0:
		var slot: Vector2 = player.pos + Vector2(-40, 40 * (allies.find(a) + 1) - 40)
		if a.pos.distance_to(slot) > 30.0:
			_step_to(a, (slot - a.pos).normalized(), 150.0, delta)
	a.cd -= delta
	if not tgt.is_empty() and a.cd <= 0.0:
		a.cd = rng.randf_range(0.9, 1.5)
		tracers.append({"a": a.pos, "b": tgt.pos, "t": 0.08, "col": Color(0.6, 0.8, 1)})
		Audio.gunshot("pistol")
		if rng.randf() < a.acc:
			_damage_foe(tgt, 1.0)


## Apply damage to a foe; returns true if he went down. Nonlethal fights knock out instead of kill.
func _damage_foe(e: Dictionary, dmg: float) -> bool:
	e.hp -= dmg
	e.hurt = e.get("hurt", 0) + 1
	if e.hp <= 0.0 and not e.dead:
		e.dead = true
		if float(e.get("kick_t", 0.0)) > 0.0:
			e.erase("kick") # an old shove must not make the body skid now
		if nonlethal:
			e.ko = true
			kos += 1
		else:
			kills += 1
		Audio.body_fall()
		if not story and str(e.get("style", "shoot")) != "shoot" and rng.randf() < 0.35: # heavy hitters drop what they carried
			var gid: String = str(Arms.enemy(str(e.kind)).weapon)
			if Inventory.ITEMS.has(gid) and Inventory.add(Game, gid) != "":
				loot.append(str(Arms.weapon(gid).name))
		return true
	return false


## Start a punch (fists). heavy = right click. Returns true if a swing happened.
func swing(at: Vector2, heavy := false) -> bool:
	if done or weapon != "fists" or cd > 0.0 or dodge_t > 0.0:
		return false
	var move: Dictionary = HEAVY if heavy else FISTS[combo]
	if not heavy:
		combo = (combo + 1) % FISTS.size()
		combo_t = 0.75
	else:
		combo = 0
	cd = float(move.cd)
	swing_t = 0.14
	player.face = (at - player.pos).normalized() if at.distance_to(player.pos) > 1.0 else player.face
	swing_dir = player.face
	Audio.swing()
	Audio.punch()
	var reach: float = float(Arms.weapon("fists").range) + (14.0 if heavy else 0.0) + 12.0
	var best := {}
	var bd := 99999.0
	for e in foes:
		if e.dead:
			continue
		var to: Vector2 = e.pos - player.pos
		if to.length() < reach + 11.0 and to.normalized().dot(player.face) > 0.35 and to.length() < bd:
			bd = to.length()
			best = e
	if best.is_empty():
		return true
	var dmg: float = Arms.hit_damage("fists", "chest", best.armor, best.helmet) * float(move.mult)
	var kind: String = "heavy" if heavy else ("hook" if combo == 0 else "jab") # combo already advanced
	best.state = "advance"
	var push: Vector2 = player.face * float(move.knock)
	if not _blocked(best.pos + push):
		best.pos += push
	best.aim = 0.0 # a hit knocks the aim off
	_damage_foe(best, dmg)
	Audio.hit()
	tracers.append({"a": player.pos + player.face * 14.0, "b": best.pos, "t": 0.06, "col": Color(1, 0.9, 0.6) if kind != "jab" else Color(1, 1, 1)})
	return true


## The dodge-step (E): a short slide the way you're moving (or facing). Street and rooftop fights only.
func _med_hint() -> String:
	var n := PlayerGear.medkits(Game)
	return " · M medkit %d" % n if n > 0 else ""


## Medkit (M): +2 HP up to where you started, one kit at a time (0.8 s to patch up).
func medkit() -> bool:
	if done or player.hp >= max_hp or player.hp <= 0 or _med_t > 0.0 or not PlayerGear.use_medkit(Game):
		return false
	player.hp = mini(max_hp, int(player.hp) + PlayerGear.MEDKIT_HP)
	_med_t = 0.8
	Audio.reload_done()
	return true


func dodge(d := Vector2.ZERO) -> bool:
	if done or dodge_t > 0.0 or dodge_cd > 0.0:
		return false
	dodge_dir = d.normalized() if d.length() > 0.1 else player.face
	dodge_t = DODGE_T
	dodge_cd = DODGE_CD
	return true


func _owns(att: String) -> bool:
	return att in Game.facts.get("shop", {}).get("owned", [])


const AMMO_COST := {"pistol": 3, "revolver": 4, "smg": 3, "shotgun": 6, "rifle": 6, "lmg": 5, "sniper": 12, "launcher": 400} ## dollars a round, money-scale
var shots := 0
var loot: Array = []


func _fire(at: Vector2) -> void:
	ammo -= 1
	shots += 1
	var w: Dictionary = Arms.weapon(weapon)
	cd = 0.25 if weapon == "pistol" else 1.0 / maxf(float(w.rate), 0.5)
	var pellets: int = int(w.get("pellets", 1))
	var spread: float = (0.05 if weapon == "pistol" else float(w.get("spread", 0.05))) * (0.7 if not story and _owns("scope") else 1.0)
	var range_px: float = (700.0 if weapon == "pistol" else float(w.range) + 120.0) * (1.3 if not story and _owns("scope") else 1.0)
	var sound := "pistol" if weapon == "pistol" or str(w["class"]) in ["pistol", "revolver"] else ("shotgun" if str(w["class"]) == "shotgun" else "revolver")
	var end: Vector2 = at
	for pi in pellets:
		var dir: Vector2 = (at - player.pos).normalized().rotated(rng.randf_range(-spread, spread))
		var best := range_px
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
					Audio.ricochet()
					break
		end = player.pos + dir * best
		tracers.append({"a": player.pos, "b": end, "t": 0.08, "col": Color(1, 0.9, 0.5)})
		if not hit.is_empty():
			var roll := rng.randf()
			var zone := "head" if roll < 0.12 else ("limb" if roll > 0.88 else "chest")
			var dmg: float = Arms.hit_damage(weapon, zone, hit.armor, hit.helmet)
			hit.hurt = hit.get("hurt", 0) + 1
			hit["kick"] = dir * Ragdoll.kick_for(str(w.get("class", "pistol"))) # flinches away from the bullet; a dead man skids along it
			hit["kick_t"] = 0.0
			if hit.helmet and zone == "head":
				Audio.play_sfx("hit_punch", 6.0, -6.0) # a clang
			else:
				Audio.hit()
			_damage_foe(hit, dmg)
	Audio.gunshot(sound)


func _process(delta: float) -> void:
	var d := Vector2.ZERO
	if Input.is_physical_key_pressed(KEY_A): d.x -= 1
	if Input.is_physical_key_pressed(KEY_D): d.x += 1
	if Input.is_physical_key_pressed(KEY_W): d.y -= 1
	if Input.is_physical_key_pressed(KEY_S): d.y += 1
	_last_d = d
	var sh := get_global_mouse_position() if Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT) else Vector2.INF
	if weapon == "fists" and not done:
		if Input.is_mouse_button_pressed(MOUSE_BUTTON_RIGHT):
			swing(get_global_mouse_position(), true)
		elif sh != Vector2.INF:
			swing(sh, false)
	step(delta, d, sh)
	for e in foes:
		if e.has("kick_t"):
			e.kick_t += delta
	if not done:
		var left := foes.filter(func(e): return not e.dead).size()
		var gun := "%s   ammo %d/%d%s" % [PERRO_NAMES.get(weapon, str(Arms.weapon(weapon).name)) if story else "", ammo, mag, " (reloading)" if reload_t >= 0.0 else ""] if weapon != "fists" else "FISTS  (click: jab, jab, hook · right click: heavy)"
		if story:
			var gl := {"clear": "Take them all down", "hold": "Hold out %ds" % int(ceil(hold_left)), "reach": "Get to the exit"}.get(goal, "") as String
			msg.text = "%s   hp %d   %s   foes %d   [E dodge%s]\n%s" % [str(cfg.get("title", "FIGHT")), player.hp, gun, left, _med_hint(), gl]
		else:
			msg.text = ("RAID" if raid else "STREET FIGHT") + "   hp %d   ammo %d/%d%s   foes %d%s" % [player.hp, ammo, mag, " (reloading)" if reload_t >= 0.0 else "", left, _med_hint()]
	elif not msg.text.begins_with("Done"):
		_finish()
	queue_redraw()


func _unhandled_input(ev: InputEvent) -> void:
	if ev is InputEventKey and ev.pressed and not ev.echo and ev.physical_keycode == KEY_R and reload_t < 0.0 and ammo < mag and weapon != "fists":
		reload_t = 0.0
	if ev is InputEventKey and ev.pressed and not ev.echo and ev.physical_keycode == KEY_E:
		dodge(_last_d)
	if ev is InputEventKey and ev.pressed and not ev.echo and ev.physical_keycode == KEY_M:
		medkit()
	if done and ev.is_pressed() and not ev.is_echo() and (ev is InputEventKey or ev is InputEventMouseButton):
		_pressed = true


func _finish() -> void:
	Audio.chase_end()
	if story:
		msg.text = "Done. You walk away." if won else "Done. %s" % str(cfg.get("why_fail", _why if _why != "" else "They put you down."))
		msg.text += "\n\n(click or press a key)"
		await get_tree().create_timer(0.6).timeout
		_pressed = false
		while not _pressed:
			await get_tree().process_frame
		var flags := {"kills": kills, "ko": kos, "hp_left": int(player.hp), "allies": allies.filter(func(a): return not a.dead).size()}
		if not FightCfg.finish(get_tree(), won, _why if _why != "" else ("" if won else "You went down."), flags):
			get_tree().change_scene_to_file("res://scenes/city.tscn")
		return
	if won:
		Game._gain(600 if not raid else 1500, 5 if not raid else 15, "Street fight")
		msg.text = "Done. They won't bother you again. (+$%d)" % (1500 if raid else 600)
		if not loot.is_empty():
			msg.text += "\nYou pick up: %s." % ", ".join(loot)
	else:
		var lost: int = int(Game.money * 0.1)
		if lost > 0:
			Game._gain(-lost, 0, "Rolled in a street fight")
		msg.text = "Done. You wake up in an alley, lighter by $%s." % Retro.fmt(int(lost))
	var bill: int = shots * int(AMMO_COST.get(str(Arms.weapon(weapon)["class"]), 3))
	if bill > 0 and weapon != "fists":
		Game._gain(-mini(bill, maxi(Game.money, 0)), 0, "Ammo")
		msg.text += "\nAmmo: -$%d." % bill
	msg.text += "\n\n(click or press a key)"
	await get_tree().create_timer(0.6).timeout
	_pressed = false
	while not _pressed:
		await get_tree().process_frame
	get_tree().change_scene_to_file("res://scenes/city.tscn")


func _draw() -> void:
	if story:
		_draw_story()
		return
	draw_rect(Rect2(0, 0, W, H), Color("33363b"))
	for r in cover:
		draw_rect(r, Color("8a6a3a"))
	if goal == "reach":
		draw_rect(exit_rect, Color(0.4, 1, 0.5, 0.18))
	for a in allies:
		draw_circle(a.pos, 11.0, Color("555555") if a.dead else Color("4a90d9"))
	for e in foes:
		if e.has("name") and not e.dead:
			draw_string(ThemeDB.fallback_font, e.pos + Vector2(-24, -18), str(e.name), HORIZONTAL_ALIGNMENT_LEFT, -1, 13, Color(1, 0.9, 0.7))
		draw_circle(e.pos, 11.0, Color("6b7b8c") if e.get("ko", false) else Color("555555") if e.dead else {"advance": Color("c0392b"), "flank": Color("e67e22"), "retreat": Color("8e44ad")}.get(e.state, Color("c0392b")))
		if not e.dead and e.aim > 0.0:
			draw_line(e.pos, player.pos, Color(1, 0.2, 0.2, 0.5), 1.0)
	draw_circle(player.pos, 12.0, Color("f4ead5") if _hit_t > 0.2 else Color("ff5555"))
	draw_line(player.pos, player.pos + player.face * 18.0, Color.BLACK, 3.0)
	if swing_t > 0.0: # the punch: a short bright arc in front of you
		draw_arc(player.pos, 30.0, swing_dir.angle() - 0.7, swing_dir.angle() + 0.7, 8, Color(1, 0.95, 0.7, swing_t * 6.0), 4.0)
	if dodge_t > 0.0:
		draw_circle(player.pos - dodge_dir * 22.0, 10.0, Color(1, 1, 1, 0.25))
	for t in tracers:
		draw_line(t.a, t.b, t.col, 2.0)


# ---------- Story look: a floor and props per map, and full pixel people ----------
var _looks := {}

func _look_for(key: String, name := "", suit := Color("5a4a3a")) -> Dictionary:
	if _looks.has(key):
		return _looks[key]
	var id := name.to_lower()
	var l: Dictionary
	if key == "player":
		l = PixelPerson.look_for("player")
	elif id != "" and (Looks.has(id) or Game.PEOPLE.has(id)):
		l = PixelPerson.look_for(id)
	elif id.contains("white suit") or id.contains("king"):
		l = PixelPerson.look_extra(Color("f4f4f4"), Color("e0b48c"))
	else:
		l = PixelPerson.look_extra(suit, Color(["e8c4a0", "c8946a", "7a4a2e", "eccaa4"][hash(key) % 4]))
	_looks[key] = l
	return l


static func _face_idx(v: Vector2) -> int:
	if absf(v.x) > absf(v.y):
		return 3 if v.x > 0 else 2
	return 0 if v.y > 0 else 1


func _floor() -> void:
	var m := str(cfg.get("map", "street"))
	var R := Rect2(0, 0, W, H)
	match m:
		"barber": # checker tiles
			for ix in int(W / 40.0) + 1:
				for iy in int(H / 40.0) + 1:
					draw_rect(Rect2(ix * 40, iy * 40, 40, 40), Color("e8e4d8") if (ix + iy) % 2 == 0 else Color("2a2a30"))
			draw_rect(Rect2(0, 0, W, 26), Color("5a2a2a")) # back wall with a mirror strip
			draw_rect(Rect2(60, 4, W - 120, 14), Color("9ab8c8"))
			draw_rect(Rect2(W * 0.5 - 150, H * 0.5 - 90, 300, 180), Color(0.55, 0.12, 0.14, 0.55)) # rug
			draw_rect(Rect2(W * 0.5 - 150, H * 0.5 - 90, 300, 180), Color("e9c46a", 0.5), false, 3.0)
			for k in 6: # shelf of bottles along the back wall
				draw_rect(Rect2(110 + k * 130, 28, 18, 26), Color("3a6a8a") if k % 2 == 0 else Color("a8322a"))
			draw_rect(Rect2(100, 52, W - 200, 4), Color("3a2a22"))
			for k in 8: # barber pole stripes on the left wall
				draw_rect(Rect2(6, 80 + k * 22, 18, 11), Color("c0392b") if k % 2 == 0 else Color("f4f4f0"))
			draw_rect(Rect2(0, H - 12, W, 12), Color("3a2a22")) # baseboard
		"bank_lobby": # marble checker
			for ix in int(W / 50.0) + 1:
				for iy in int(H / 50.0) + 1:
					draw_rect(Rect2(ix * 50, iy * 50, 50, 50), Color("d8d4c8") if (ix + iy) % 2 == 0 else Color("a8a49a"))
			draw_rect(Rect2(0, 0, W, 24), Color("3a3a3e"))
			draw_rect(Rect2(W / 2.0 - 60, 0, 120, 24), Color("c9a24a")) # the vault door
			draw_rect(Rect2(W / 2.0 - 160, H / 2.0 - 70, 320, 140), Color(0.45, 0.1, 0.12, 0.45)) # a long red carpet
			for cx in [160.0, W - 180.0]: # marble columns
				draw_circle(Vector2(cx, 70), 22.0, Color("e8e4d8"))
				draw_circle(Vector2(cx, H - 70), 22.0, Color("e8e4d8"))
			draw_rect(Rect2(0, H - 14, W, 14), Color("3a3a3e"))
		"nightclub": # dark floor, green light squares, stage strip
			draw_rect(R, Color("14141c"))
			for ix in int(W / 55.0) + 1:
				for iy in range(2, int(H / 55.0) + 1):
					if (ix * 7 + iy * 3) % 4 == 0:
						draw_rect(Rect2(ix * 55 + 4, iy * 55 + 4, 47, 47), Color(0.1, 0.8, 0.4, 0.22))
			draw_rect(Rect2(0, 0, W, 60), Color("3a2a4a"))
			draw_rect(Rect2(0, 54, W, 6), Color(0.1, 1, 0.5, 0.6))
			draw_rect(Rect2(W * 0.3, 8, W * 0.4, 40), Color("7a1a2a")) # stage curtain
			for k in 8:
				draw_rect(Rect2(W * 0.3 + k * W * 0.05, 8, 3, 40), Color("a82a3a"))
			var pulse := 0.5 + 0.5 * sin(float(Time.get_ticks_msec()) / 400.0)
			for k in 4: # disco spots
				draw_circle(Vector2(W * (0.2 + k * 0.2), H * 0.55), 70.0, Color(1.0, 0.3 + 0.2 * k, 0.8 - 0.15 * k, 0.05 + 0.05 * pulse))
		"rooftop": # gravel and a parapet
			draw_rect(R, Color("55524c"))
			for k in 260:
				var q := Vector2(fposmod(sin(k * 12.9898) * 43758.5, W), fposmod(sin(k * 78.233) * 24634.6, H))
				draw_rect(Rect2(q, Vector2(3, 2)), Color("6a665e") if k % 2 == 0 else Color("3e3c38"))
			for pr in [Rect2(0, 0, W, 18), Rect2(0, H - 18, W, 18), Rect2(0, 0, 18, H), Rect2(W - 18, 0, 18, H)]:
				draw_rect(pr, Color("8a8478"))
				draw_rect(Rect2(pr.position, Vector2(pr.size.x, 4) if pr.size.x > pr.size.y else Vector2(4, pr.size.y)), Color("a8a296"))
			for q in [Vector2(120, 520), Vector2(900, 90), Vector2(70, 120)]: # tar patches and a vent pipe
				draw_rect(Rect2(q, Vector2(70, 40)), Color("2e2c28", 0.6))
			draw_circle(Vector2(W - 70, H - 80), 16.0, Color("6a6e72"))
			draw_circle(Vector2(W - 70, H - 80), 9.0, Color("2a2a2e"))
		"garage": # concrete, bay lines and oil
			draw_rect(R, Color("4a4a4e"))
			for ix in range(60, int(W), 180):
				draw_rect(Rect2(ix, 40, 4, H - 80), Color("c9c27a"))
			draw_circle(Vector2(480, 330), 38.0, Color(0.1, 0.1, 0.12, 0.5))
			draw_rect(Rect2(0, 0, W, 22), Color("2a2a2e"))
			for k in 3: # workbench, tool wall and tire stacks along the back
				draw_rect(Rect2(90 + k * 300, 2, 200, 18), Color("5a3a22"))
				draw_rect(Rect2(100 + k * 300, 4, 20, 8), Color("8a8a92"))
			for k in 3:
				draw_circle(Vector2(30, 120 + k * 22), 20.0, Color("1c1c20"))
				draw_circle(Vector2(30, 120 + k * 22), 8.0, Color("5a5a62"))
			draw_rect(Rect2(0, H - 16, W, 16), Color("2a2a2e"))
			draw_rect(Rect2(W - 120, H - 15, 100, 12), Color("c9a24a")) # a hazard stripe by the roll door
		"alley", "yard": # packed dirt / brick lane
			draw_rect(R, Color("4a4038") if m == "alley" else Color("5a5a3a"))
			for k in 120:
				draw_rect(Rect2(fposmod(sin(k * 12.9898) * 43758.5, W), fposmod(sin(k * 78.233) * 24634.6, H), 6, 3), Color("3a3028") if k % 2 == 0 else Color("6a5a4a"))
			draw_rect(Rect2(0, 0, W, 14), Color("6a3a30"))
			draw_rect(Rect2(0, H - 14, W, 14), Color("6a3a30"))
			for k in int(W / 36.0) + 1: # brick courses and fence slats
				draw_rect(Rect2(k * 36, 0, 2, 14), Color("3a1a14"))
				draw_rect(Rect2(k * 36 + 18, H - 14, 2, 14), Color("3a1a14"))
			if m == "yard":
				for k in int(W / 24.0) + 1:
					draw_rect(Rect2(k * 24, 14, 2, 34), Color("8a8a8e", 0.6))
			else:
				draw_circle(Vector2(W * 0.5, H * 0.5), 34.0, Color(0.2, 0.28, 0.36, 0.55)) # a puddle
				draw_circle(Vector2(W * 0.28, H * 0.7), 20.0, Color(0.2, 0.28, 0.36, 0.5))
		_: # street: asphalt, sidewalks, lane dashes
			draw_rect(R, Color("33363b"))
			draw_rect(Rect2(0, 0, W, 50), Color("77736a"))
			draw_rect(Rect2(0, H - 50, W, 50), Color("77736a"))
			for ix in range(20, int(W), 90):
				draw_rect(Rect2(ix, H / 2.0 - 2, 44, 4), Color("c9c27a"))
			for k in int(W / 130.0): # shopfronts and awnings behind the top sidewalk, curbs, a crosswalk
				var sx := 20.0 + k * 130.0
				draw_rect(Rect2(sx, 0, 110, 30), [Color("8a3a2a"), Color("3a5a6a"), Color("6a5a2a")][k % 3])
				draw_rect(Rect2(sx, 22, 110, 10), Color("c0392b") if k % 2 == 0 else Color("e9c46a"))
				draw_rect(Rect2(sx + 40, 6, 24, 16), Color("2a1a10"))
			draw_rect(Rect2(0, 50, W, 4), Color("55524a"))
			draw_rect(Rect2(0, H - 54, W, 4), Color("55524a"))
			for k in 8:
				draw_rect(Rect2(W - 160, 60 + k * 18, 70, 8), Color("e8e4d8", 0.7))
			draw_circle(Vector2(180, H * 0.72), 14.0, Color("1c1c20")) # a manhole cover
			draw_circle(Vector2(180, H * 0.72), 9.0, Color("3a3a40"))


func _prop(r: Rect2) -> void:
	var m := str(cfg.get("map", "street"))
	var c := r.get_center()
	match m:
		"barber": # barber chair: red seat, chrome base
			draw_rect(r.grow(-4), Color("2a2a30"))
			draw_rect(Rect2(r.position + Vector2(6, 8), r.size - Vector2(12, 16)), Color("b0302a"))
			draw_rect(Rect2(r.position + Vector2(r.size.x / 2.0 - 3, 2), Vector2(6, r.size.y - 4)), Color("c8ccd0"))
		"bank_lobby": # green marble counter with a brass rail
			draw_rect(r, Color("1f4a38"))
			draw_rect(r.grow(-4), Color("2f6a50"))
			draw_rect(Rect2(r.position, Vector2(r.size.x, 4)), Color("c9a24a"))
		"nightclub": # table or bar
			if r.size.x > 100:
				draw_rect(r, Color("3a2a1a"))
				draw_rect(r.grow(-5), Color("6a4a2a"))
			else:
				draw_circle(c, r.size.x * 0.45, Color("2a2a34"))
				draw_circle(c, r.size.x * 0.3, Color("7a3a5a"))
		"rooftop":
			draw_rect(r, Color("6a6e72"))
			draw_rect(r.grow(-5), Color("8a8e94"))
			draw_line(r.position + Vector2(6, r.size.y / 2.0), r.position + Vector2(r.size.x - 6, r.size.y / 2.0), Color("55585c"), 3.0)
		"alley":
			draw_rect(r, Color("2f5a3a")) # dumpster
			draw_rect(Rect2(r.position, Vector2(r.size.x, 8)), Color("1f3a28"))
		"yard":
			draw_rect(r, Color("8a6a3a"))
			draw_rect(r.grow(-4), Color("a07a44"))
		_: # street / terrace / garage: a parked car, seen from above
			var col := Color(["8a2a2a", "2a4a8a", "d0cdbf", "3a3a40"][int(r.position.x) % 4])
			draw_rect(r, col.darkened(0.3))
			draw_rect(r.grow(-3), col)
			var cab := Rect2(c - Vector2(r.size.x * 0.22, r.size.y * 0.3), Vector2(r.size.x * 0.44, r.size.y * 0.6)) if r.size.x >= r.size.y else Rect2(c - Vector2(r.size.x * 0.3, r.size.y * 0.22), Vector2(r.size.x * 0.6, r.size.y * 0.44))
			draw_rect(cab, Color("8aa4b8"))


func _shot_off(e: Dictionary, dead: bool) -> Vector2:
	return Ragdoll.shot_offset(e.get("kick", Vector2.ZERO), float(e.get("kick_t", 9.0)), dead)


func _person(pos: Vector2, look: Dictionary, face: Vector2, state: String, t: float, fall := 0.0) -> void:
	PixelPerson.draw_combat(self, pos - Vector2(0, 8), look, _face_idx(face), state, t, 0.0, fall, t * 8.0)


func _draw_story() -> void:
	_floor()
	if goal == "reach":
		draw_rect(exit_rect, Color(0.4, 1, 0.5, 0.18))
		draw_string(ThemeDB.fallback_font, exit_rect.position + Vector2(4, -6), "EXIT", HORIZONTAL_ALIGNMENT_LEFT, -1, 14, Color(0.6, 1, 0.7))
	for r in cover:
		_prop(r)
	var items: Array = []
	for e in foes:
		items.append([e.pos.y, "f", e])
	for a in allies:
		items.append([a.pos.y, "a", a])
	items.append([player.pos.y, "p", player])
	items.sort_custom(func(x, y): return x[0] < y[0])
	var tm := float(Time.get_ticks_msec()) / 1000.0
	var suits := {"thug": Color("5a3a2a"), "gang_soldier": Color("2a2a3a"), "gang_lieutenant": Color("1c1c24"), "guard": Color("1c3a7a"), "beat_cop": Color("1c3a7a"), "detective": Color("5a4a3a"), "swat": Color("101014"), "brawler": Color("7a3a1a"), "gang_shotgunner": Color("3a2a1a"), "gang_heavy": Color("15151a"), "gang_marksman": Color("2a3a2a")}
	for it in items:
		var kind: String = it[1]
		var e: Dictionary = it[2]
		if kind == "f":
			var look := _look_for("f%d" % int(e.id), str(e.get("name", "")), suits.get(str(e.kind), Color("5a3a2a")))
			var face: Vector2 = (player.pos - e.pos).normalized()
			if e.dead:
				_person(e.pos + _shot_off(e, true), look, face, "down" if e.get("ko", false) else "dead", tm, 1.0)
			else:
				_person(e.pos + _shot_off(e, false), look, face, "wounded" if e.hp < e.max_hp * 0.5 else "aim", tm)
				if e.has("name"):
					draw_string(ThemeDB.fallback_font, e.pos + Vector2(-24, -44), str(e.name), HORIZONTAL_ALIGNMENT_LEFT, -1, 13, Color(1, 0.9, 0.7))
				if e.aim > 0.0: # wind-up: a red ring that shrinks onto the target
					draw_arc(e.pos, 14.0 + e.aim * 30.0, 0, TAU, 20, Color(1, 0.25, 0.2, 0.8), 2.0)
		elif kind == "a":
			var look := _look_for("a" + str(e.name), str(e.name), Color("2a4a7a"))
			_person(e.pos, look, (player.pos - e.pos).normalized() if e.pos.distance_to(player.pos) > 40.0 else player.face, "dead" if e.dead else "aim", tm, 1.0)
			if not e.dead:
				draw_string(ThemeDB.fallback_font, e.pos + Vector2(-20, -44), str(e.name), HORIZONTAL_ALIGNMENT_LEFT, -1, 13, Color(0.7, 0.85, 1))
		else:
			var look := _look_for("player")
			var st := "wounded" if player.hp <= 1 else "aim"
			if _hit_t < 0.15:
				st = "shoot"
			_person(player.pos, look, player.face, st, tm)
			if _hit_t < 0.2:
				draw_circle(player.pos, 14.0, Color(1, 0.2, 0.2, 0.25))
	if swing_t > 0.0: # the punch: a short bright arc in front of you
		draw_arc(player.pos, 30.0, swing_dir.angle() - 0.7, swing_dir.angle() + 0.7, 8, Color(1, 0.95, 0.7, swing_t * 6.0), 4.0)
	if dodge_t > 0.0:
		draw_circle(player.pos - dodge_dir * 22.0, 10.0, Color(1, 1, 1, 0.25))
	for t in tracers:
		draw_line(t.a, t.b, t.col, 2.0)
