extends Node2D
## Chapter 4: the playable heist. Top-down, at night.
## WASD move, mouse aim, left click shoot, E (hold) crack the safe / stabilize a downed friend,
## F grab or let go of a downed friend to drag him to the car.
## Health: 3 hit points. 1-2 = WOUNDED (slower), 0 = DOWN (bleeds out in 30 s unless stabilized
## or dragged to the car). No friendly fire. Guards hear gunshots; seeing you fills the alarm,
## and a full alarm brings reinforcements through the back door.
## Steps: 1 get into the vault, 2 crack the safe, 3 get to the car with the money.

const ROOM_FOR := {"romano": "harbor_vault", "kim": "midnight_menu", "hernandez": "border_crossing"}
var TS := 32.0
const W := 44
const H := 26
const BLEED := 30.0
const GUARD_HP := 2
const SAVE_KEY := "heist_result"
## Santo Perro story job. Live when Missions.cfg() is not empty (or a test sets `story` before adding the node). cfg keys, all optional:
##   room "id" (an Interiors.ROOMS room with a heist; default: the gang's), floors 1..3, title "text",
##   goal_text (the HUD line until you are there)
##   goal "crack" (crack the safe, then get out; default) | "reach_vault" (win on stepping into the vault) | "reach" (just get out) | "escort" (get out with the escort alive),
##   loadout {armed: false = no gun, ammo: spare mags, coins, flash, smoke, hp}, noise_scale (0.5 = quiet shots),
##   caught_fails (true: the first guard who is sure of you ends the job), escort {name, id, hp}, guards (max per floor), tier (-1..+1 shift), alert (true: they start alerted), crew [ids], crack_secs, why_fail "text".
## Result goes back through Missions.finish_action(ok, {why, flags: {alarm, escort_ok}}) then Missions.leave.
const PERRO := true
const CRACK_BASE := 50.0 # seconds of holding E on the safe (the vault is slow on purpose)
const PANEL_BASE := 6.0 # seconds to cut the alarm panel (the stealth option)
const NOWHERE := Vector2(-9999, -9999)
const ENEMY_FOR_TIER := ["guard", "beat_cop", "swat"] # stats come from Arms (scripts/world/arms.gd)
const TIER_HP := [2, 3, 4] # 0 security, 1 police, 2 SWAT
const TIER_NAME := ["Security", "Police", "SWAT"]

## Walls in tile units [x, y, w, h]: outer box, then the rooms (entrance, hall, vault).
const WALLS := [
	[0, 0, 44, 1], [0, 25, 44, 1], [0, 0, 1, 26], [43, 0, 1, 26],
	[10, 1, 1, 9], [10, 13, 1, 12], # entrance | hall (door gap 10..12)
	[32, 1, 1, 6], [32, 10, 1, 15], # hall | vault (door gap 7..9)
	[33, 13, 10, 1], # vault back room
]
const CRATES := [[15, 5, 2, 2], [15, 17, 2, 2], [20, 10, 3, 2], [26, 4, 2, 3], [26, 18, 2, 2], [21, 21, 2, 2], [36, 4, 2, 2]]
const EXIT := [1, 9, 4, 8] # the getaway car zone
const VAULT := [33, 1, 10, 12]
const SAFE := Vector2(40.5, 3.5)
const BACK_DOOR := Vector2(41.5, 20.5)

var walls: Array[Rect2] = []
var room := {} # the interiors thread's heist room (Interiors.ROOMS), when this gang has one
var exit_rect := Rect2()
var vault_rect := Rect2()
var safe_pos := Vector2.ZERO
var reinf_at: Array = []
var elapsed := 0.0
var floors: Array = [] # one dict per storey: {room, walls, guards, fx, exit, back, safe, vault, panel, up, down}
var fl := 0 # the storey you are on: 0 lobby, 1 offices, 2 vault floor
var view: Node2D
var alarm_off := false # the panel was cut: no alarm, no police
var panel_pos := Vector2.ZERO
var panel_t := 0.0
var back_rect := Rect2() # the service exit: quiet way out
var sneaking := false
var coins := 4 # thrown with C to lure guards
var flashbangs := 2 # thrown with G: guards nearby are stunned 3 s
var smokes_left := 2 # thrown with V: a cloud guards can't see through
var smokes: Array = [] # [{pos, t}]
var disguised := false # wearing a guard's uniform (U on a body): unaware guards only notice you up close, until the vault floor
const MAG := 8
const RELOAD := 1.4
var ammo := MAG
var reload_t := -1.0 # >= 0 while reloading (seconds in); tap R in the green window (40-65%) for a fast, perfect reload
var spare := 5 # spare magazines
const PLANS := {
	"quiet": {"name": "Quiet", "blurb": "6 coins, 3 smoke, 1 flashbang, 3 spare mags", "coins": 6, "smokes": 3, "flash": 1, "spare": 3},
	"balanced": {"name": "Balanced", "blurb": "4 coins, 2 smoke, 2 flashbangs, 5 spare mags", "coins": 4, "smokes": 2, "flash": 2, "spare": 5},
	"loud": {"name": "Loud", "blurb": "2 coins, no smoke, 3 flashbangs, 9 spare mags", "coins": 2, "smokes": 0, "flash": 3, "spare": 9},
}
var plan := "balanced"
var hp_max := 3
var _med_t := 0.0
var weapon_id := "pistol" # the best gun in your pockets (PlayerGear); one hitscan ray per shot
var plan_b_used := false # once the alarm trips you may switch plans (B): the other kit, minus 10% of the take
var planning := false # the plan board is up (not in headless runs)
var plan_label: Label
var melee_cd := 0.0
var hostage := -1 # index of the guard you are holding as a shield (H)
var focus := 1.0 # bullet time meter (hold Z); refills on kills
var focus_on := false
var hitstop := 0.0 # brief freeze on a kill
var drill_t := 0.0
var fx := CombatFx.new()
var actors: Node2D
var _t := 0.0
var _music := -1.0
var player := {}
var crew: Array = [] # [{id, name, pos, hp, down, bleed, state}]
var guards: Array = []
var tracers: Array = [] # [{a, b, t, col}]
var alarm := 0.0
var alarm_on := false
var step := 0 # 0 vault, 1 crack, 2 out
var crack := 0.0
var hold_e := 0.0
var dragging := -1
var trauma := 0.0
var over := false
var result := {}
var _shot_cd := 0.0
var bloom := 0.0 # aim spread from firing fast; settles when you stop
var kick := Vector2.ZERO # camera recoil
var hurt_t := 9.0 # seconds since you were hit (red screen edge)
var cam: Camera2D
var hud: Label
var hh: HeistHud
var banner: Label
var title := "The Heist"
var job := false # a Part 2 optional heist (scripts/world/heist_job.gd)
var CRACK := CRACK_BASE
var PANEL_TIME := PANEL_BASE
var noise_scale := 1.0
var story := {} # the mission cfg, {} for the old modes
var armed := true
var escort_i := -1 # index in crew of the person you are bringing out
var rng := RandomNumberGenerator.new()


func _ready() -> void:
	rng.randomize()
	var h: Dictionary = Game._chap("heist") if Game.has_method("_chap") else {}
	title = h.get("title", "The Heist")
	job = HeistJob.active(Game)
	if story.is_empty():
		story = FightCfg.read()
		if FightCfg.auto_win(get_tree(), not story.is_empty(), story):
			set_process(false)
			set_process_unhandled_input(false)
			return
	if not story.is_empty():
		job = false
		title = str(story.get("title", "The Job"))
		noise_scale = float(story.get("noise_scale", 1.0))
		CRACK = float(story.get("crack_secs", CRACK_BASE))
		var lo: Dictionary = story.get("loadout", {})
		armed = bool(lo.get("armed", true))
		coins = int(lo.get("coins", coins))
		flashbangs = int(lo.get("flash", flashbangs))
		smokes_left = int(lo.get("smoke", smokes_left))
		spare = int(lo.get("ammo", spare))
	elif job:
		title = HeistJob.TARGETS[HeistJob.plan(Game).target].name
		CRACK = CRACK_BASE * HeistJob.crack_scale(Game)
		PANEL_TIME = HeistJob.panel_time(Game)
		noise_scale = HeistJob.noise_scale(Game)
	weapon_id = PlayerGear.weapon(Game, true)
	var rid: String = str(story.get("room", ROOM_FOR.get(Game.gang, "")))
	if Interiors.ROOMS.has(rid) and Interiors.ROOMS[rid].has("heist"):
		_from_room(Interiors.ROOMS[rid])
	else:
		_default_level()
	if job and not floors.is_empty():
		HeistJob.tune_guards(Game, floors, TIER_HP)
		guards = floors[0].guards
	if not story.is_empty():
		_story_setup()
	hp_max = int(player.hp)
	for id in _crew_ids():
		var cp: Vector2 = player.pos + Vector2(-30, 30 * crew.size() + 30)
		if not room.is_empty() and crew.size() < room.heist.crew.size():
			cp = _tc(room.heist.crew[crew.size()])
		crew.append({"id": id, "name": Game.person_name(id).get_slice(" ", 0), "pos": cp, "hp": 3, "down": false, "bleed": BLEED, "cd": 1.0, "state": "fine", "look": _look(id), "floor": 0, "cover": Vector2.ZERO, "has_cover": false, "ct": 0.0, "peek": 0.0, "peek_vec": Vector2.ZERO, "fired": false, "said": false, "shot_t": 9.0, "hit_t": 9.0, "face": Vector2.UP})
	_add_escort()
	actors = Node2D.new()
	add_child(actors)
	actors.draw.connect(_draw_actors)
	if room.is_empty():
		var mod := CanvasModulate.new()
		mod.color = Clock.light(23.0).lerp(Color.WHITE, 0.35)
		add_child(mod)
	cam = Camera2D.new()
	cam.zoom = Vector2(1.1, 1.1)
	add_child(cam)
	var layer := CanvasLayer.new()
	add_child(layer)
	hud = Retro.label("", 18)
	hud.position = Vector2(20, 14)
	hud.size = Vector2(1100, 120)
	layer.add_child(hud)
	hh = HeistHud.new()
	layer.add_child(hh)
	banner = Retro.label("", 30, Retro.EDGE, true)
	banner.position = Vector2(400, 380)
	banner.size = Vector2(800, 200)
	banner.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	layer.add_child(banner)
	_flash("%s\nWASD move, mouse aim, click to shoot" % title)
	Audio.heist_start()
	if story.is_empty() and DisplayServer.get_name() != "headless" and not job:
		planning = true
		var pp := Retro.panel() # the plan board: a real panel, centred
		pp.set_anchors_preset(Control.PRESET_CENTER)
		pp.grow_horizontal = Control.GROW_DIRECTION_BOTH
		pp.grow_vertical = Control.GROW_DIRECTION_BOTH
		plan_label = Retro.label(_plan_text(), 24, Retro.TEXT, true)
		plan_label.custom_minimum_size = Vector2(760, 0)
		pp.add_child(plan_label)
		var dim := ColorRect.new() # darken the half-seen map behind the plan board
		dim.color = Color(0, 0, 0, 0.55)
		dim.set_anchors_preset(Control.PRESET_FULL_RECT)
		dim.mouse_filter = Control.MOUSE_FILTER_IGNORE
		layer.add_child(dim)
		layer.add_child(pp)
		pp.tree_exiting.connect(dim.queue_free)


func _tc(t: Vector2i) -> Vector2:
	return (Vector2(t) + Vector2(0.5, 0.5)) * TS


func _guard(p: Vector2, q: Vector2, alert := false, tier := 0, kind := "") -> Dictionary:
	if kind == "":
		kind = ENEMY_FOR_TIER[tier]
	var st: Dictionary = Arms.enemy(kind)
	var cols := [Color("2e2e3a"), Color("1c3a7a"), Color("101014")]
	return {"tier": tier, "pos": p, "a": p, "b": q, "to_b": true, "kind": kind, "spd": float(st.speed), "acc": float(st.acc), "sight": float(st.sight), "sniper": kind == "swat_sniper", "hp": float(st.hp), "armor": str(st.armor), "helmet": bool(st.helmet), "alert": alert, "seen": player.get("pos", p), "cd": 1.0, "dead": false, "face": Vector2.DOWN,
		"look": PixelPerson.look_extra(cols[tier], Color(["e8c4a0", "c8946a", "7a4a2e", "eccaa4"][guards.size() % 4])), "shot_t": 9.0, "hit_t": 9.0, "fall": 0.0}


## Build the three-storey building from the interiors thread's room (its furniture is the top, vault floor).
func _from_room(r: Dictionary) -> void:
	TS = 48.0
	room = r.duplicate()
	player = {"pos": _tc(r.heist.player[0]), "hp": Shops.heist_hp(Game), "down": false, "bleed": BLEED, "shot_t": 9.0, "hit_t": 9.0, "face": Vector2.UP}
	var nfl := clampi(int(story.get("floors", 3)), 1, 3)
	for i in nfl:
		floors.append(_build_floor(r, i, nfl))
	view = load("res://scripts/view/interior_view.gd").new()
	view.player_pos = Vector2(-9999, -9999) # we draw the fighters ourselves
	add_child(view)
	_load_floor(0)


## Nearest open spot to a wanted position (furniture can be in the way).
func _free_near(p: Vector2) -> Vector2:
	for r in range(0, 8):
		for k in 8:
			var q := p + Vector2.RIGHT.rotated(k * TAU / 8.0) * r * TS * 0.5
			if not _blocked(q, 14.0):
				return q
	return p


func _stair_rect(t: Vector2i) -> Rect2:
	return Rect2(_free_near(_tc(t)) - Vector2(TS, TS), Vector2(TS * 2.0, TS * 2.0))


func _filler(i: int, sz: Vector2i) -> Array:
	var sx := sz.x
	var sy := sz.y
	if i == 0: # lobby
		return [[Rect2i(3, 4, 4, 1), "counter"], [Rect2i(sx - 8, 5, 3, 1), "couch"], [Rect2i(sx / 2 - 1, 6, 3, 1), "barrier"],
			[Rect2i(5, sy - 4, 2, 2), "crates"], [Rect2i(sx - 7, sy - 4, 2, 2), "crates"]]
	return [[Rect2i(3, 5, 2, 2), "table"], [Rect2i(8, 4, 2, 2), "table"], [Rect2i(13, 5, 2, 2), "table"], # offices
		[Rect2i(sx - 8, 7, 3, 1), "shelf"], [Rect2i(4, sy - 4, 3, 1), "shelf"], [Rect2i(sx / 2, sy - 5, 3, 1), "counter"]]


## One storey: its walls, cover, guards (tougher higher up) and the pieces that live there.
func _build_floor(base: Dictionary, idx: int, count := 3) -> Dictionary:
	var i := 2 if idx == count - 1 else (0 if idx == 0 else 1) # layout kind: lobby, offices, vault floor. A one-floor job is a vault floor with a way out
	var solo := count == 1
	var rm: Dictionary = base.duplicate(true)
	rm.people = {}
	rm.extras = []
	var sz: Vector2i = rm.size
	var ex: Vector2i = rm.exit
	if i < 2:
		rm.furniture = _filler(i, sz)
	var w: Array[Rect2] = [Rect2(0, 0, sz.x * TS, TS), Rect2(0, 0, TS, sz.y * TS), Rect2((sz.x - 1) * TS, 0, TS, sz.y * TS)]
	if i == 0 or solo:
		w.append(Rect2(0, (sz.y - 1) * TS, ex.x * TS, TS))
		w.append(Rect2((ex.x + 1) * TS, (sz.y - 1) * TS, (sz.x - ex.x - 1) * TS, TS))
	else:
		w.append(Rect2(0, (sz.y - 1) * TS, sz.x * TS, TS))
	for f in rm.furniture:
		var fr: Rect2i = f[0]
		w.append(Rect2(Vector2(fr.position) * TS, Vector2(fr.size) * TS).grow(-4))
	walls = w
	var gs: Array = []
	guards = gs
	var d := {"room": rm, "walls": w, "guards": gs, "fx": CombatFx.new(), "exit": Rect2(), "back": Rect2(), "safe": NOWHERE, "vault": Rect2(), "panel": NOWHERE, "up": Rect2(), "down": Rect2()}
	var u1 := Vector2i(sz.x - 4, 2)
	var u2 := Vector2i(3, 2)
	if i == 0:
		d.exit = Rect2(Vector2(ex) * TS + Vector2(-TS, -TS * 0.3), Vector2(TS * 3, TS * 1.3))
		d.back = Rect2(_free_near(_tc(Vector2i(1, sz.y / 2))) - Vector2(TS, TS * 1.2), Vector2(TS * 2, TS * 2.4))
		d.up = _stair_rect(u1)
	elif i == 1:
		d.down = _stair_rect(u1)
		d.up = _stair_rect(u2)
		d.panel = _free_near(_tc(Vector2i(2, sz.y - 3)))
	else:
		if solo:
			d.exit = Rect2(Vector2(ex) * TS + Vector2(-TS, -TS * 0.3), Vector2(TS * 3, TS * 1.3))
			d.back = Rect2(_free_near(_tc(Vector2i(1, sz.y / 2))) - Vector2(TS, TS * 1.2), Vector2(TS * 2, TS * 2.4))
		elif count == 2:
			d.down = _stair_rect(u1) # two storeys: the stairs meet where the lobby's stairs go up
		else:
			d.down = _stair_rect(u2)
		d.safe = _tc(base.heist.loot)
		d.vault = Rect2(d.safe - Vector2(TS * 3, TS * 2), Vector2(TS * 6, TS * 4.5))
	var spots: Array = []
	var tiers: Array = []
	if i == 0:
		spots = [Vector2(0.25, 0.3), Vector2(0.7, 0.3), Vector2(0.45, 0.32), Vector2(0.82, 0.45)] # none within a few tiles of the front door
		tiers = [0, 0, 0, 0]
	elif i == 1:
		spots = [Vector2(0.2, 0.25), Vector2(0.5, 0.3), Vector2(0.66, 0.62), Vector2(0.35, 0.7)] # none on the stairs you arrive by
		tiers = [0, 1, 1, 1]
	else:
		for e in base.heist.enemies:
			spots.append(Vector2((e.x + 0.5) / sz.x, (e.y + 0.5) / sz.y))
			tiers.append(1)
		for k in 2: # the vault's own guards: elite
			spots.append(Vector2(d.safe.x / TS + (k * 2 - 1) * 3.0, d.safe.y / TS + 2.5) / Vector2(sz))
			tiers.append(2)
		spots.append(Vector2(0.92, 0.12)) # the overwatch marksman in the far corner, covering the vault
		tiers.append(3)
	for k in spots.size():
		var a := _free_near(Vector2(spots[k].x * sz.x, spots[k].y * sz.y) * TS)
		var b := _free_near(a + Vector2(TS * 3, 0))
		if b.x > (sz.x - 2) * TS or b.distance_to(a) < TS:
			b = _free_near(a - Vector2(TS * 3, 0))
		if tiers[k] == 3:
			guards.append(_guard(a, a, false, 2, "swat_sniper")) # stands still: a long red laser is your warning
		elif tiers[k] == 2 and k % 2 == 1:
			guards.append(_guard(a, b, false, 2, "swat_heavy")) # riot gear, slow, soaks pistol rounds
		else:
			guards.append(_guard(a, b, false, tiers[k]))
	return d


func _load_floor(i: int) -> void:
	fl = i
	var d: Dictionary = floors[i]
	room = d.room
	walls = d.walls
	guards = d.guards
	fx = d.fx
	exit_rect = d.exit
	back_rect = d.back
	safe_pos = d.safe
	vault_rect = d.vault
	panel_pos = d.panel
	view.room = room
	view.queue_redraw()


func _unhandled_input_stairs() -> void:
	if floors.is_empty() or player.down or over:
		return
	var d: Dictionary = floors[fl]
	if d.up.has_point(player.pos):
		_goto_floor(fl + 1)
	elif d.down.has_point(player.pos):
		_goto_floor(fl - 1)


func _goto_floor(n: int) -> void:
	if hostage >= 0: # he can't follow you up the stairs: he slumps, knocked out
		guards[hostage].dead = true
		guards[hostage].held = false
		hostage = -1
	var from := fl
	Audio.play_sfx("stairs")
	_load_floor(n)
	var at: Rect2 = floors[n].down if n > from else floors[n].up
	player.pos = _free_near(at.get_center() + Vector2(0, TS * 1.4))
	tracers.clear()
	var left := ""
	for k in crew.size():
		var c: Dictionary = crew[k]
		if c.state != "fine":
			continue
		if c.down and dragging != k:
			left = c.name
			continue
		c.floor = n
		c.pos = _free_near(player.pos + Vector2(-26 + 26 * (k % 2), 22 + 18 * k))
		c.has_cover = false
		c.peek = 0.0
		if dragging == k:
			c.pos = player.pos
	if alarm_on:
		for g in guards:
			g.alert = true
			g.seen = player.pos
	_flash("Floor %d%s" % [n + 1, ("\n%s is down back on floor %d!" % [left, from + 1]) if left != "" else ""])


func _default_level() -> void:
	for w in WALLS + CRATES:
		walls.append(Rect2(w[0] * TS, w[1] * TS, w[2] * TS, w[3] * TS))
	exit_rect = _zone(EXIT)
	vault_rect = _zone(VAULT)
	safe_pos = SAFE * TS
	reinf_at = [BACK_DOOR * TS]
	panel_pos = Vector2(3, 3) * TS
	back_rect = Rect2(Vector2(40, 22) * TS, Vector2(3, 3) * TS)
	player = {"pos": Vector2(3, 12) * TS, "hp": Shops.heist_hp(Game), "down": false, "bleed": BLEED, "shot_t": 9.0, "hit_t": 9.0, "face": Vector2.RIGHT}
	for g in [[[14, 3], [14, 22]], [[19, 8], [29, 8]], [[24, 14], [24, 23]], [[29, 15], [18, 15]], [[35, 10], [41, 10]], [[38, 6], [34, 2]]]:
		guards.append(_guard(Vector2(g[0][0], g[0][1]) * TS, Vector2(g[1][0], g[1][1]) * TS))


## Story job: thin or toughen the guards, start alert, set the player's hp, add the escort (after the crew is built).
func _story_setup() -> void:
	var lo: Dictionary = story.get("loadout", {})
	if lo.has("hp"):
		player.hp = int(lo.hp)
	var shift: int = int(story.get("tier", 0))
	for d in floors:
		var gs: Array = d.guards
		if story.has("guards"):
			while gs.size() > maxi(int(story.guards), 0):
				gs.pop_back()
		for g in gs:
			g.tier = clampi(int(g.tier) + shift, 0, 2)
			g.hp = float(TIER_HP[g.tier]) if g.kind in ENEMY_FOR_TIER else g.hp
			if story.get("alert", false):
				g.alert = true
	if story.get("alert", false):
		for g in guards:
			g.alert = true
	if str(story.get("goal", "crack")) in ["reach", "escort"]:
		step = 2
	var left := FightCfg.MAX_ARMED # never more than 16 armed people in the building
	for d in floors if not floors.is_empty() else [{"guards": guards}]:
		var gs: Array = d.guards
		while gs.size() > left:
			gs.pop_back()
		left -= gs.size()


func _add_escort() -> void:
	var e: Dictionary = story.get("escort", {})
	if e.is_empty() and str(story.get("goal", "")) != "escort":
		return
	var id := str(e.get("id", "escort"))
	var cp: Vector2 = player.pos + Vector2(-30, 30)
	crew.append({"id": id, "name": str(e.get("name", "Your man")), "pos": cp, "hp": int(e.get("hp", 3)), "down": false, "bleed": BLEED, "cd": 1.0, "state": "fine", "look": _look(id), "floor": 0, "cover": Vector2.ZERO, "has_cover": false, "ct": 0.0, "peek": 0.0, "peek_vec": Vector2.ZERO, "fired": false, "said": false, "shot_t": 9.0, "hit_t": 9.0, "face": Vector2.UP, "escort": true})
	escort_i = crew.size() - 1


func _escort_ok() -> bool:
	return escort_i < 0 or crew[escort_i].state == "saved" or (crew[escort_i].state == "fine" and not crew[escort_i].down and (exit_rect.has_point(crew[escort_i].pos) or back_rect.has_point(crew[escort_i].pos)))


func _look(id: String) -> Dictionary:
	if Game.PEOPLE.has(id):
		return PixelPerson.look_for(id)
	var h: Dictionary = Game.facts.get("hires", {}).get(id, {})
	return PixelPerson.look_extra(Color(h.get("suit", "5a4a3a")), Color(h.get("skin", "e0b48c")))


func _crew_ids() -> Array:
	var out := []
	if not story.is_empty():
		return story.get("crew", []).duplicate()
	if job:
		return HeistJob.plan(Game).crew.duplicate()
	if Game.crew != null:
		for id in Game.crew.alive_ids():
			if out.size() < 2:
				out.append(id)
	if out.is_empty():
		var buddy: String = {"romano": "tony", "kim": "han", "hernandez": "mateo"}.get(Game.gang, "")
		if buddy != "" and Game.alive(buddy):
			out.append(buddy)
	return out


func _flash(t: String) -> void:
	banner.text = t
	banner.modulate.a = 1.0
	var tw := create_tween()
	tw.tween_interval(2.0)
	tw.tween_property(banner, "modulate:a", 0.0, 0.8)


# ---------- geometry ----------
func _blocked(p: Vector2, r := 10.0) -> bool:
	for w in walls:
		if w.grow(r).has_point(p):
			return true
	return false


func _move(e: Dictionary, v: Vector2) -> void:
	var p: Vector2 = e.pos
	if not _blocked(p + Vector2(v.x, 0)):
		p.x += v.x
	if not _blocked(p + Vector2(0, v.y)):
		p.y += v.y
	e.pos = p


func _los(a: Vector2, b: Vector2) -> bool:
	var n := int(a.distance_to(b) / 8.0)
	for i in range(1, n):
		var p := a.lerp(b, float(i) / n)
		for w in walls:
			if w.has_point(p):
				return false
	return true


func _ray_end(a: Vector2, dir: Vector2, max_d := 900.0) -> Vector2:
	var p := a
	var d := 0.0
	while d < max_d:
		p = a + dir * d
		for w in walls:
			if w.has_point(p):
				return p
		d += 6.0
	return p


func _zone(z: Array) -> Rect2:
	return Rect2(z[0] * TS, z[1] * TS, z[2] * TS, z[3] * TS)


# ---------- loop ----------
## Apply a plan's kit. Used by the plan board at the start, and by Plan B mid-job (adds to what you have left).
func apply_plan(id: String, mid_job := false) -> void:
	var k: Dictionary = PLANS[id]
	plan = id
	if mid_job:
		coins = maxi(coins, int(k.coins))
		smokes_left = maxi(smokes_left, int(k.smokes))
		flashbangs = maxi(flashbangs, int(k.flash))
		spare = maxi(spare, int(k.spare))
	else:
		coins = k.coins
		smokes_left = k.smokes
		flashbangs = k.flash
		spare = k.spare


## Plan B (B): only after the alarm is on, once. Switches to the opposite kit (quiet <-> loud) and costs 10% of the take.
func plan_b() -> bool:
	if over or plan_b_used or not alarm_on:
		return false
	plan_b_used = true
	apply_plan("loud" if plan != "loud" else "quiet", true)
	_flash("PLAN B: %s kit. The Don will take 10%% off the top." % PLANS[plan].name)
	return true


func _plan_text() -> String:
	var t := "%s

Pick your plan:
" % title
	var i := 1
	for id in ["quiet", "balanced", "loud"]:
		t += "
  %d  %s: %s" % [i, PLANS[id].name, PLANS[id].blurb]
		i += 1
	return t + "

If the alarm trips you can switch to Plan B (B): the opposite kit, 10% less pay."


func _process(delta: float) -> void:
	if planning: # the plan board shows the whole room, centred, instead of the empty corner
		var box := Rect2()
		for w in walls:
			box = w if box.size == Vector2.ZERO else box.merge(w)
		if box.size != Vector2.ZERO:
			cam.position = box.get_center()
	if over or planning:
		return
	if hitstop > 0.0: # a kill freezes the world for a heartbeat
		hitstop -= delta
		cam.offset = Vector2(rng.randf_range(-1, 1), rng.randf_range(-1, 1)) * 14.0 * trauma * trauma + kick
		return
	melee_cd = maxf(0.0, melee_cd - delta)
	_med_t = maxf(0.0, _med_t - delta)
	if reload_t >= 0.0:
		reload_t += delta
		if reload_t >= RELOAD:
			_finish_reload()
	focus_on = Input.is_physical_key_pressed(KEY_Z) and focus > 0.0 and not player.down
	focus = clampf(focus - delta * 0.5, 0.0, 1.0) if focus_on else minf(1.0, focus + delta * 0.02)
	var gd := delta * (0.35 if focus_on else 1.0) # guards, crew and bullets slow down; you don't
	_player(delta)
	_crew_ai(gd)
	_guards(gd)
	_objective(delta)
	elapsed += delta
	var level := 2.0 if alarm_on else (1.0 if guards.any(func(g): return g.alert and not g.dead) else 0.0)
	if level != _music:
		_music = level
		Audio.set_heist_intensity(level)
	for t in tracers:
		t.t -= delta
	tracers = tracers.filter(func(t): return t.t > 0.0)
	trauma = maxf(0.0, trauma - delta * 1.8)
	_t += delta
	for e in [player] + crew + guards:
		e.shot_t = float(e.get("shot_t", 9.0)) + delta
		e.hit_t = float(e.get("hit_t", 9.0)) + delta
		if e.has("kick"):
			e.kick_age = float(e.get("kick_age", 0.0)) + delta
		if e.get("dead", false):
			if e.has("kick") and not e.has("kick_dead") and float(e.get("kick_age", 0.0)) > 0.3:
				e.erase("kick") # killed some other way than by the shot that shoved him
			e["kick_dead"] = true
			e.fall = minf(1.0, float(e.get("fall", 0.0)) + delta * 3.0)
	if dragging >= 0 and int(_t * 10.0) % 3 == 0:
		fx.add_smear(crew[dragging].pos, crew[dragging].pos + Vector2(2, 2))
	actors.queue_redraw()
	cam.position = player.pos
	kick = kick.lerp(Vector2.ZERO, minf(1.0, delta * 14.0))
	hurt_t += delta
	cam.offset = Vector2(rng.randf_range(-1, 1), rng.randf_range(-1, 1)) * 14.0 * trauma * trauma + kick
	_hud()
	queue_redraw()


func _player(delta: float) -> void:
	if player.down:
		player.bleed -= delta
		if player.bleed <= 0.0:
			_end(false, "You bled out on the warehouse floor. Everything goes quiet.")
		return
	var d := Vector2.ZERO
	if Input.is_physical_key_pressed(KEY_A) or Input.is_physical_key_pressed(KEY_LEFT): d.x -= 1
	if Input.is_physical_key_pressed(KEY_D) or Input.is_physical_key_pressed(KEY_RIGHT): d.x += 1
	if Input.is_physical_key_pressed(KEY_W) or Input.is_physical_key_pressed(KEY_UP): d.y -= 1
	if Input.is_physical_key_pressed(KEY_S) or Input.is_physical_key_pressed(KEY_DOWN): d.y += 1
	sneaking = Input.is_physical_key_pressed(KEY_SHIFT) and dragging < 0
	var spd := 170.0 if player.hp >= 3 else 115.0
	if sneaking:
		spd *= 0.55
	if dragging >= 0:
		spd = 85.0
	if hostage >= 0:
		spd = minf(spd, 100.0)
	_move(player, d.normalized() * spd * delta)
	player.face = (get_global_mouse_position() - player.pos).normalized()
	if dragging >= 0:
		var c: Dictionary = crew[dragging]
		c.pos = c.pos.lerp(player.pos - d.normalized() * 26.0, 0.25)
	_shot_cd -= delta
	bloom = maxf(0.0, bloom - delta * 1.6)
	if (Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT) or Input.is_physical_key_pressed(KEY_SPACE)) and _shot_cd <= 0.0:
		shoot(get_global_mouse_position())
	var e := Input.is_physical_key_pressed(KEY_E)
	var near := _near_downed()
	if e and near >= 0 and step != 1:
		hold_e += delta
		if hold_e >= 2.5:
			hold_e = 0.0
			stabilize(near)
	elif not (e and step == 1):
		hold_e = 0.0


func _unhandled_input(ev: InputEvent) -> void:
	if not result.is_empty() and ev.is_pressed() and not ev.is_echo() and (ev is InputEventKey or ev is InputEventMouseButton):
		_leave_pressed = true # the heist is over: any click or key leaves the result screen
		return
	if planning:
		if ev is InputEventKey and ev.pressed and not ev.echo and ev.physical_keycode in [KEY_1, KEY_2, KEY_3]:
			apply_plan(["quiet", "balanced", "loud"][ev.physical_keycode - KEY_1])
			planning = false
			plan_label.get_parent().queue_free()
		return
	if ev is InputEventKey and ev.pressed and not ev.echo and ev.physical_keycode == KEY_B:
		plan_b()
	elif ev is InputEventKey and ev.pressed and not ev.echo and ev.physical_keycode == KEY_F:
		toggle_drag()
	elif ev is InputEventKey and ev.pressed and not ev.echo and ev.physical_keycode == KEY_E:
		_unhandled_input_stairs()
	elif ev is InputEventKey and ev.pressed and not ev.echo and ev.physical_keycode == KEY_Q and result.is_empty():
		takedown()
	elif ev is InputEventKey and ev.pressed and not ev.echo and ev.physical_keycode == KEY_C and result.is_empty():
		throw_coin(get_global_mouse_position())
	elif ev is InputEventKey and ev.pressed and not ev.echo and ev.physical_keycode == KEY_G and result.is_empty():
		throw_flashbang(get_global_mouse_position())
	elif ev is InputEventKey and ev.pressed and not ev.echo and ev.physical_keycode == KEY_V and result.is_empty():
		throw_smoke(get_global_mouse_position())
	elif ev is InputEventKey and ev.pressed and not ev.echo and ev.physical_keycode == KEY_X and result.is_empty():
		melee()
	elif ev is InputEventKey and ev.pressed and not ev.echo and ev.physical_keycode == KEY_M and result.is_empty():
		use_medkit()
	elif ev is InputEventKey and ev.pressed and not ev.echo and ev.physical_keycode == KEY_R and result.is_empty():
		reload_press()
	elif ev is InputEventKey and ev.pressed and not ev.echo and ev.physical_keycode == KEY_U and result.is_empty():
		take_uniform()
	elif ev is InputEventKey and ev.pressed and not ev.echo and ev.physical_keycode == KEY_H and result.is_empty():
		toggle_hostage()


## Silent takedown (Q): a guard who hasn't noticed you and has his back to you goes down with no shot and no noise.
## Returns true on success. Crouching (Shift) isn't needed, but walking up from the front won't work.
func takedown() -> bool:
	if over or dragging >= 0:
		return false
	for g in guards:
		var stunned: float = float(g.get("stun_t", 0.0))
		if g.dead or (g.alert and stunned <= 0.0) or g.pos.distance_to(player.pos) > 34.0:
			continue
		var to_player: Vector2 = (player.pos - g.pos).normalized()
		if stunned <= 0.0 and g.face.dot(to_player) > -0.1:
			continue # he is facing you (a blinded guard can be taken from any side)
		g.dead = true
		g.hp = 0
		g.hit_t = 0.0
		player.face = -to_player
		Audio.body_fall()
		fx.add_blood(g.pos, to_player * -1.0, 1)
		_flash("Silent takedown")
		_kill_feel(g)
		return true
	return false


## Flashbang (G): blinds every guard within ~150 px of the spot for 3 s (he can't see or shoot, and can be taken down
## from any side). Bright, and a bang heard nearby, but not an alarm by itself. You carry 2.
func throw_flashbang(at: Vector2) -> bool:
	if over or flashbangs <= 0 or at.distance_to(player.pos) > 340.0 or player.down:
		return false
	flashbangs -= 1
	tracers.append({"a": player.pos, "b": at, "t": 0.2, "col": Color(1, 1, 1)})
	trauma = minf(1.0, trauma + 0.35)
	var n := 0
	for g in guards:
		if not g.dead and g.pos.distance_to(at) < 150.0 and _los(at, g.pos):
			g.stun_t = 3.0
			g.aim = 0.0
			n += 1
	for g in guards: # the bang is heard, not seen, by those who weren't caught in it
		if not g.dead and float(g.get("stun_t", 0.0)) <= 0.0 and not g.alert and g.pos.distance_to(at) < 220.0:
			g.lure = at
			g.lure_t = 4.0
	_flash("Bang! %d guard%s blinded. Flashbangs left: %d" % [n, "" if n == 1 else "s", flashbangs])
	return true


## Pistol-whip (X): a loud-ish smack on the nearest guard within 40 px, in front of you. A guard facing away or blinded
## is knocked out cold; an alerted guard is stunned 1.5 s and shoved back (no kill, no gunshot noise, a small thud).
func melee() -> bool:
	if over or player.down or melee_cd > 0.0:
		return false
	var best := -1
	var bd := 40.0
	for i in guards.size():
		var g: Dictionary = guards[i]
		var d: float = g.pos.distance_to(player.pos)
		if not g.dead and d < bd and (player.face.dot((g.pos - player.pos).normalized()) > 0.2 or d < 18.0):
			bd = d
			best = i
	melee_cd = 0.7
	if best < 0:
		return false
	var g: Dictionary = guards[best]
	var behind: bool = g.face.dot((player.pos - g.pos).normalized()) < -0.1
	Audio.punch()
	_noise(player.pos, 90.0)
	if float(g.get("stun_t", 0.0)) > 0.0 or (behind and not g.alert):
		g.dead = true
		g.hit_t = 0.0
		_kill_feel(g)
		_flash("Out cold.")
	else:
		g.stun_t = 1.5
		g.aim = 0.0
		g.hit_t = 0.0
		_move(g, (g.pos - player.pos).normalized() * 14.0)
		fx.add_blood(g.pos, (g.pos - player.pos).normalized(), 1)
		trauma = minf(1.0, trauma + 0.2)
	return true


## Reload (R): press to start, press again inside the green window for a perfect (instant finish); a mistimed press fumbles
## and adds 0.6 s. Walking away from it is fine. Returns true if something happened.
func use_medkit() -> bool:
	if over or player.down or player.hp >= hp_max or _med_t > 0.0 or not PlayerGear.use_medkit(Game):
		return false
	player.hp = mini(hp_max, int(player.hp) + 1) # a heist has few HP: a kit is +1 here, +2 in street fights
	_med_t = 1.0
	Audio.reload_done()
	_flash("Medkit. HP %d. (%d left)" % [player.hp, PlayerGear.medkits(Game)])
	return true


func reload_press() -> bool:
	if over or player.down:
		return false
	if reload_t < 0.0:
		if ammo >= MAG or spare <= 0:
			return false
		reload_t = 0.0
		Audio.reload_start()
		_flash("Reloading...")
		return true
	var f := reload_t / RELOAD
	if f >= 0.4 and f <= 0.65:
		_finish_reload()
		Audio.reload_done()
		_flash("Perfect reload!")
	else:
		reload_t = maxf(0.0, reload_t - 0.6)
		Audio.menu_error()
		_flash("Fumbled it.")
	return true


func _finish_reload() -> void:
	reload_t = -1.0
	spare -= 1
	ammo = MAG


## Disguise (U): strip a guard's body you're standing over. Unaware guards only notice you within ~60 px, except on the
## top (vault) floor, which sees through it. Firing a shot or an alarm ends it.
func take_uniform() -> bool:
	if over or disguised or player.down:
		return false
	for g in guards:
		if g.dead and not g.get("stripped", false) and g.pos.distance_to(player.pos) < 30.0:
			g.stripped = true
			disguised = true
			_flash("Uniform on. Guards won't look twice, unless you're close or on the vault floor.")
			return true
	return false


const SMOKE_R := 85.0

## Smoke grenade (V): a cloud for 8 s. Guards can't spot anyone standing in it, and can't see out of it either.
func throw_smoke(at: Vector2) -> bool:
	if over or smokes_left <= 0 or at.distance_to(player.pos) > 340.0 or player.down:
		return false
	smokes_left -= 1
	smokes.append({"pos": at, "t": 8.0, "fl": fl})
	tracers.append({"a": player.pos, "b": at, "t": 0.2, "col": Color(0.7, 0.7, 0.75)})
	_flash("Smoke out. Smoke left: %d" % smokes_left)
	return true


func in_smoke(p: Vector2) -> bool:
	for sm in smokes:
		if sm.fl == fl and sm.pos.distance_to(p) < SMOKE_R:
			return true
	return false


## Hostage (H): grab an unaware or blinded guard from behind and walk him as a shield. Guards who see you hold their fire
## while you have him. H again lets him go (knocked out quietly). Moving is slower. Shooting is still fine.
func toggle_hostage() -> bool:
	if over or player.down or dragging >= 0:
		return false
	if hostage >= 0:
		guards[hostage].dead = true
		guards[hostage].held = false
		hostage = -1
		_flash("You let him drop.")
		return true
	for i in guards.size():
		var g: Dictionary = guards[i]
		if g.dead or g.pos.distance_to(player.pos) > 34.0:
			continue
		var stunned: float = float(g.get("stun_t", 0.0))
		var to_player: Vector2 = (player.pos - g.pos).normalized()
		if (g.alert and stunned <= 0.0) or (stunned <= 0.0 and g.face.dot(to_player) > -0.1):
			continue
		g.held = true
		g.alert = true # he's awake and shouting, but he can't do anything about it
		hostage = i
		_flash("Got him. Guards won't shoot while you've got a gun to his head. (H to let go)")
		return true
	return false


## Kill feel: a short freeze and a focus refill.
func _kill_feel(g: Dictionary) -> void:
	hitstop = 0.06
	focus = minf(1.0, focus + 0.3)
	trauma = minf(1.0, trauma + 0.15)


## Coin throw (C): a clink at the mouse that pulls unaware guards near it over to look for a few seconds.
## It makes no alarm. You carry 4. Returns true if thrown.
func throw_coin(at: Vector2) -> bool:
	if over or coins <= 0 or at.distance_to(player.pos) > 360.0:
		return false
	coins -= 1
	tracers.append({"a": player.pos, "b": at, "t": 0.25, "col": Color(0.95, 0.85, 0.3)})
	for g in guards:
		if not g.dead and not g.alert and g.pos.distance_to(at) < 260.0:
			g.lure = at
			g.lure_t = 5.0
	_flash("Clink. Coins left: %d" % coins)
	return true


func _near_downed() -> int:
	for i in crew.size():
		var c: Dictionary = crew[i]
		if c.down and c.state != "dead" and c.floor == fl and c.pos.distance_to(player.pos) < 48.0:
			return i
	return -1


func toggle_drag() -> void:
	if dragging >= 0:
		dragging = -1
		return
	dragging = _near_downed()


func stabilize(i: int) -> void:
	var c: Dictionary = crew[i]
	c.down = false
	c.hp = 1
	c.bleed = BLEED
	if dragging == i:
		dragging = -1
	_flash("%s is back on his feet. Barely." % c.name)


## Player shot: hitscan to the first guard on the line, or the wall.
func shoot(at: Vector2) -> void:
	if not armed:
		_shot_cd = 0.6
		_flash("No gun on this job.")
		return
	if reload_t >= 0.0:
		return
	if ammo <= 0:
		_shot_cd = 0.4
		if spare > 0:
			reload_press()
		else:
			_flash("Click. Out of ammo.")
		return
	_shot_cd = 0.22 if weapon_id == "pistol" else clampf(1.0 / maxf(float(Arms.weapon(weapon_id).get("rate", 4.0)), 0.5), 0.12, 0.6)
	disguised = false
	if rng.randf() < GunRange.jam_chance(Game): # the Hand-Me-Down jams; the Tidy .38 hardly does
		_shot_cd = 1.1
		_flash("Jam! Racking the slide..." if not GunRange.has_revolver(Game) else "Click. Thumbing the hammer...")
		return
	ammo -= 1
	var dir: Vector2 = (at - player.pos).normalized().rotated(rng.randf_range(-0.04, 0.04) * Shops.aim_spread(Game) * (1.0 if weapon_id == "pistol" else float(Arms.weapon(weapon_id).get("spread", 0.05)) / 0.05) * (1.0 if player.hp >= 3 else 3.0) * (1.0 + bloom) * (0.5 if sneaking else 1.0))
	var end := _ray_end(player.pos, dir)
	var hit := -1
	var best: float = player.pos.distance_to(end)
	for i in guards.size():
		var g: Dictionary = guards[i]
		if g.dead:
			continue
		var to: Vector2 = g.pos - player.pos
		var along := to.dot(dir)
		if along > 0.0 and along < best and (to - dir * along).length() < 13.0:
			best = along
			hit = i
	end = player.pos + dir * best
	tracers.append({"a": player.pos, "b": end, "t": 0.08, "col": Color(1, 0.9, 0.5)})
	player.shot_t = 0.0
	player.face = dir
	trauma = minf(1.0, trauma + 0.12)
	bloom = minf(2.0, bloom + 0.45)
	kick = -dir * 9.0
	_noise(player.pos, 520.0)
	Audio.gunshot("pistol")
	if hit >= 0:
		_hurt_guard(hit)


func _hurt_guard(i: int) -> void:
	var g: Dictionary = guards[i]
	var roll := rng.randf()
	var zone := "head" if roll < 0.12 else ("limb" if roll > 0.88 else "chest")
	g.hp -= Arms.hit_damage(weapon_id, zone, str(g.get("armor", "none")), bool(g.get("helmet", false)))
	g.hit_t = 0.0
	g["kick_age"] = 0.0
	g["kick"] = (g.pos - player.pos).normalized() * Ragdoll.kick_for(str(Arms.weapon(weapon_id).get("class", "pistol")))
	g.aim = 0.0 # a hit breaks his aim
	g.cd = maxf(g.cd, 0.5)
	_move(g, (g.pos - player.pos).normalized() * 7.0)
	fx.add_blood(g.pos, (g.pos - player.pos).normalized(), 3)
	g.alert = true
	g.seen = player.pos
	if g.hp <= 0:
		g.dead = true
		Audio.body_fall()
		_kill_feel(g)
	else:
		Audio.hit()


func _noise(p: Vector2, radius: float) -> void:
	radius *= noise_scale
	alarm = minf(100.0, alarm + 4.0)
	for g in guards:
		if not g.dead and g.pos.distance_to(p) < radius:
			g.alert = true
			g.seen = p


func _targets() -> Array: # things guards shoot at
	var out := []
	if not player.get("down", false):
		out.append(player)
	for c in crew:
		if not c.down and c.state != "dead" and c.floor == fl:
			out.append(c)
	return out


func _crew_ai(delta: float) -> void:
	for i in crew.size():
		var c: Dictionary = crew[i]
		if c.state == "dead" or c.state == "saved":
			continue
		if c.down:
			if dragging != i:
				c.bleed -= delta
			if c.bleed <= 0.0:
				c.state = "dead"
				c.down = false
				if dragging == i:
					dragging = -1
				_flash("%s is gone." % c.name)
			elif dragging == i and (exit_rect.has_point(c.pos) or back_rect.has_point(c.pos)):
				c.state = "saved"
				c.down = false
				dragging = -1
				_flash("%s is in the car. He'll live." % c.name)
			continue
		# a friend picks you up if you go down
		if player.down and c.floor == fl:
			if c.pos.distance_to(player.pos) > 30.0:
				_move(c, (player.pos - c.pos).normalized() * 150.0 * delta)
			else:
				c.cd -= delta
				if c.cd <= -2.0:
					player.down = false
					player.hp = 1
					player.bleed = BLEED
					c.cd = 1.0
					_flash("%s drags you up. \"Not tonight.\"" % c.name)
			continue
		var threat := {} if c.get("escort", false) else _threat_for(c)
		if threat.is_empty():
			c.has_cover = false
			c.peek = 0.0
			var slot: Vector2 = player.pos + Vector2(-34, -24 + 48 * i)
			if _blocked(slot, 10.0) or not _los(slot, player.pos):
				slot = _free_near(player.pos + Vector2(-30, 30 * (i + 1)))
			if c.pos.distance_to(slot) > 20.0:
				var before: Vector2 = c.pos
				_move(c, (slot - c.pos).normalized() * minf(175.0, c.pos.distance_to(slot) * 4.0) * delta)
				# pinned behind furniture for 2s while far from you: pop him next to you
				var pinned: bool = c.pos.distance_to(before) < delta * 20.0 and c.pos.distance_to(player.pos) > 90.0
				c.stuck = float(c.get("stuck", 0.0)) + delta if pinned else 0.0
				if c.stuck > 2.0:
					c.stuck = 0.0
					c.pos = _free_near(player.pos + Vector2(-30, 30))
			continue
		_crew_fight(c, i, threat, delta)


## The nearest alerted guard within reach of this friend, or {}.
func _threat_for(c: Dictionary) -> Dictionary:
	var best := {}
	var bd := 460.0
	for g in guards:
		if not g.dead and g.alert:
			var d: float = c.pos.distance_to(g.pos)
			if d < bd:
				bd = d
				best = g
	return best


## Gunfight: take cover behind furniture, lean out to shoot, and when hurt stay hidden or fall back to the car.
func _crew_fight(c: Dictionary, i: int, threat: Dictionary, delta: float) -> void:
	var low: bool = c.hp <= 1
	if low and not c.said:
		c.said = true
		_flash("%s is hurt and keeps his head down." % c.name)
	c.ct -= delta
	if c.ct <= 0.0 or not c.has_cover:
		c.ct = 0.7
		var cv := _find_cover(c, i, threat.pos, low)
		c.has_cover = cv != Vector2.INF
		if c.has_cover:
			c.cover = cv
	if c.peek > 0.0: # leaning out: out and back along the peek vector
		c.peek -= delta
		var k: float = 1.0 - absf(1.0 - c.peek / 0.3)
		c.pos = c.cover + c.peek_vec * clampf(k, 0.0, 1.0)
		if not c.fired and c.peek <= 0.3:
			c.fired = true
			_crew_shoot(c, threat, 0.5)
		if c.peek <= 0.0:
			c.pos = c.cover
		return
	if not c.has_cover:
		if low: # nowhere to hide: back off toward the car
			_move(c, (exit_rect.get_center() - c.pos).normalized() * 190.0 * delta)
		else:
			c.cd -= delta
			if c.cd <= 0.0 and _los(c.pos, threat.pos):
				c.cd = 1.1
				_crew_shoot(c, threat, 0.45)
		return
	if c.pos.distance_to(c.cover) > 6.0:
		_move(c, (c.cover - c.pos).normalized() * (200.0 if low else 180.0) * delta)
		if c.pos.distance_to(c.cover) < 10.0:
			c.pos = c.cover
		return
	c.face = (threat.pos - c.pos).normalized()
	c.cd -= delta
	if c.cd > 0.0:
		return
	if low and c.pos.distance_to(threat.pos) > 140.0:
		c.cd = 1.0 # hurt: stays behind the cover unless the guard is on top of him
		return
	c.cd = 1.2 if c.hp >= 3 else 1.9
	for sgn in [1.0, -1.0]:
		var v: Vector2 = (threat.pos - c.cover).normalized().rotated(PI * 0.5 * sgn) * 30.0
		if not _blocked(c.cover + v, 8.0) and _los(c.cover + v, threat.pos):
			c.peek_vec = v
			c.peek = 0.6
			c.fired = false
			return


func _crew_shoot(c: Dictionary, g: Dictionary, acc: float) -> void:
	if g.dead or not _los(c.pos, g.pos):
		return
	var hitp: bool = rng.randf() < acc
	tracers.append({"a": c.pos, "b": g.pos if hitp else g.pos + Vector2(rng.randf_range(-30, 30), rng.randf_range(-30, 30)), "t": 0.08, "col": Color(1, 0.9, 0.5)})
	c.shot_t = 0.0
	Audio.gunshot("pistol")
	c.face = (g.pos - c.pos).normalized()
	if hitp:
		g.hp -= 1
		g.hit_t = 0.0
		g.dead = g.hp <= 0
		if g.dead:
			Audio.body_fall()
		fx.add_blood(g.pos, c.face, 3)


## A spot beside furniture that hides this friend from the threat. Healthy: close to the fight. Hurt: as far from it as possible.
func _find_cover(c: Dictionary, i: int, tp: Vector2, low: bool) -> Vector2:
	var best := Vector2.INF
	var bs := 1e9
	for w in walls:
		if maxf(w.size.x, w.size.y) > TS * 10.0:
			continue
		for f in [0.2, 0.5, 0.8]:
			for p in [Vector2(w.position.x - 24.0, w.position.y + w.size.y * f), Vector2(w.end.x + 24.0, w.position.y + w.size.y * f),
					Vector2(w.position.x + w.size.x * f, w.position.y - 24.0), Vector2(w.position.x + w.size.x * f, w.end.y + 24.0)]:
				var dc: float = c.pos.distance_to(p)
				if dc > 380.0 or _blocked(p, 10.0):
					continue
				var dt: float = p.distance_to(tp)
				if dt < 70.0 or (not low and (dt > 400.0 or p.distance_to(player.pos) > 360.0)):
					continue
				var taken := false
				for j in crew.size():
					if j != i and crew[j].get("has_cover", false) and crew[j].cover.distance_to(p) < 40.0:
						taken = true
				if taken or _los(p, tp):
					continue
				var sc: float = dc - (dt * 0.6 if low else 0.0)
				if sc < bs:
					bs = sc
					best = p
	return best


func _guards(delta: float) -> void:
	if hostage >= 0 and (hostage >= guards.size() or guards[hostage].dead): # shot, or otherwise gone
		hostage = -1
	for sm in smokes:
		sm.t -= delta
	smokes = smokes.filter(func(sm): return sm.t > 0.0)
	for g in guards:
		if g.dead:
			continue
		if g.get("held", false):
			g.pos = g.pos.lerp(player.pos - player.face * 20.0, 0.3)
			g.face = player.face
			g.aim = 0.0
			continue
		if float(g.get("stun_t", 0.0)) > 0.0:
			g.stun_t -= delta # blinded: stands there rubbing his eyes
			g.aim = 0.0
			continue
		var tg := {}
		var best: float = 99999.0
		for t in _targets():
			var d: float = g.pos.distance_to(t.pos)
			var in_cone: bool = g.alert or g.face.dot((t.pos - g.pos).normalized()) > 0.45
			if in_smoke(t.pos) or in_smoke(g.pos):
				continue # smoke: he can't see you in it, or out of it
			var sight := 420.0 if g.alert else 230.0
			if g.get("sniper", false):
				sight = float(g.sight)
			if t == player and disguised and not g.alert and (floors.is_empty() or fl < floors.size() - 1):
				sight = 60.0
			if t == player and sneaking and not g.alert:
				sight = 120.0
			if d < sight and in_cone and d < best and _los(g.pos, t.pos):
				best = d
				tg = t
		if not tg.is_empty():
			if not g.alert:
				# he needs a beat to be sure: closer and out in the open is faster, sneaking buys time
				g.sus = float(g.get("sus", 0.0)) + delta * (2.4 if best < 110.0 else 1.3)
				g.face = (tg.pos - g.pos).normalized()
				if g.sus < 1.0:
					if g.sus > 0.45 and not g.get("warned", false) and bool(story.get("caught_fails", false)):
						g.warned = true
						_flash("A guard is looking right at you. Get out of his sight!")
					continue
				g.alert = true
				_noise(g.pos, 300.0) # "HEY!"
				if bool(story.get("caught_fails", false)) and not over: # a pure sneak job: one guard who is sure of you ends it
					_end(false, "")
					return
			g.seen = tg.pos
			alarm = minf(100.0, alarm + 9.0 * delta)
			g.face = (tg.pos - g.pos).normalized()
			if best > 160.0:
				_move(g, g.face * 70.0 * float(g.get("spd", 1.0)) * delta)
			g.cd -= delta
			if g.get("aim", 0.0) <= 0.0 and g.cd <= 0.0:
				g.aim = 1.2 if g.get("sniper", false) else [0.4, 0.34, 0.28][g.get("tier", 0)] # red laser line: your cue to move
				g.cd = rng.randf_range(2.0, 2.8) if g.get("sniper", false) else rng.randf_range(0.8, 1.3) * [1.0, 0.85, 0.65][g.get("tier", 0)]
			elif g.get("aim", 0.0) > 0.0:
				g.aim -= delta
				if g.aim <= 0.0 and hostage >= 0:
					g.cd = 0.8 # won't risk hitting his friend
				elif g.aim <= 0.0:
					g.shot_t = 0.0
					Audio.gunshot("revolver")
					var hitp: bool = rng.randf() < minf(float(g.get("acc", 0.4)) * 0.8, 0.45 if g.get("sniper", false) else 0.6)
					tracers.append({"a": g.pos, "b": tg.pos if hitp else tg.pos + Vector2(rng.randf_range(-40, 40), rng.randf_range(-40, 40)), "t": 0.08, "col": Color(1, 0.5, 0.4)})
					if hitp:
						_hit(tg, g.pos, str(g.get("kind", "")))
		elif g.alert:
			g.aim = 0.0
			var to: Vector2 = g.seen - g.pos
			if to.length() > 12.0:
				g.face = to.normalized()
				_move(g, g.face * (0.0 if g.get("sniper", false) else 110.0) * float(g.get("spd", 1.0)) * delta)
		elif float(g.get("lure_t", 0.0)) > 0.0:
			g.lure_t -= delta # a coin clinked: go and look, then wait a moment, then back to the patrol
			var lp: Vector2 = g.lure
			if g.pos.distance_to(lp) > 12.0:
				g.face = (lp - g.pos).normalized()
				_move(g, g.face * 70.0 * delta)
		else:
			g.sus = maxf(0.0, float(g.get("sus", 0.0)) - delta * 0.6)
			var goal: Vector2 = g.b if g.to_b else g.a
			if g.pos.distance_to(goal) < 6.0:
				g.to_b = not g.to_b
			else:
				g.face = (goal - g.pos).normalized()
				_move(g, g.face * 55.0 * float(g.get("spd", 1.0)) * delta)
	if alarm_off:
		alarm = 0.0
	elif alarm >= 100.0 and not alarm_on:
		alarm_on = true
		disguised = false
		Audio.alarm_start()
		_flash("ALARM! The whole building is awake. Get out!")
		for f in floors:
			for g in f.guards:
				g.alert = true
				g.seen = player.pos


func _hit(t: Dictionary, from := Vector2.ZERO, kind := "") -> void:
	if t == player and kind != "" and PlayerGear.armor(Game) != "vest" and PlayerGear.soaks(Game, rng, kind): # (a plain vest is already +1 HP here)
		hurt_t = 0.5
		trauma = maxf(trauma, 0.2)
		Audio.play_sfx("hit_punch", 6.0, -6.0) # your vest takes it
		return
	t.hp -= 1
	t.hit_t = 0.0
	if from != Vector2.ZERO and not t.get("down", false):
		_move(t, (t.pos - from).normalized() * 10.0)
	if t == player:
		hurt_t = 0.0
	fx.add_blood(t.pos, Vector2.DOWN, 3)
	Audio.hit()
	trauma = 1.0 if t == player else maxf(trauma, 0.3)
	if t.hp <= 0:
		t.down = true
		t.bleed = BLEED
		fx.add_pool(t.pos)
		if t == player:
			_flash("You're down! Hang on...")
		else:
			_flash("%s is down! Hold E to patch him up, or F to drag him to the car." % t.name)


func _objective(delta: float) -> void:
	_panel(delta)
	if escort_i >= 0 and crew[escort_i].state == "dead" and not over:
		_end(false, "%s didn't make it." % crew[escort_i].name)
		return
	match step:
		0:
			if vault_rect.has_point(player.pos) and str(story.get("goal", "")) == "reach_vault":
				_end(true, "")
			elif vault_rect.has_point(player.pos):
				step = 1
				_flash("The safe. Hold E to crack it.")
		1:
			if Input.is_physical_key_pressed(KEY_E) and player.pos.distance_to(safe_pos) < TS * 1.8:
				crack_tick(delta)
			else:
				crack = maxf(0.0, crack - delta * 0.4)
		2:
			if (exit_rect.has_point(player.pos) or back_rect.has_point(player.pos)) and not player.down and _escort_ok():
				_end(true, "")


## Hold E at the alarm panel before anyone raises the alarm: no alarm, no police.
func _panel(delta: float) -> void:
	if alarm_off or alarm_on or player.down:
		return
	if Input.is_physical_key_pressed(KEY_E) and player.pos.distance_to(panel_pos) < TS * 1.6:
		panel_t += delta
		if panel_t >= PANEL_TIME:
			alarm_off = true
			_flash("Alarm panel cut. No police tonight. Stay quiet.")
	else:
		panel_t = maxf(0.0, panel_t - delta)


func crack_tick(delta: float) -> void:
	crack += delta
	drill_t += delta
	if drill_t >= 8.0: # the drill is loud
		drill_t = 0.0
		_noise(safe_pos, 320.0)
	if crack >= CRACK:
		step = 2
		_noise(safe_pos, 260.0)
		_flash("Got it! Get to the car, or slip out the back door.")


# ---------- end ----------
## Result: {"ok": bool, "alarm": bool, "crew": {id: fine|hurt|saved|dead|left}}
func _end(ok: bool, why: String) -> void:
	over = true
	var cr := {}
	for c in crew:
		var st: String = c.state
		if st == "fine":
			if c.down:
				st = "left"
			elif c.hp < 3:
				st = "hurt"
		cr[c.id] = st
	result = {"ok": ok, "alarm": alarm_on, "crew": cr, "plan_b": plan_b_used}
	Audio.alarm_stop()
	Audio.heist_end()
	result["escort_ok"] = escort_i < 0 or crew[escort_i].state != "dead"
	var msg: String = "" if not story.is_empty() else (HeistJob.finish(Game, result, rng) if job else Game.heist_done(result))
	if not story.is_empty():
		msg = "Clean. You're out." if ok else str(story.get("why_fail", why if why != "" else "It went wrong."))
	banner.modulate.a = 1.0
	banner.text = (why + "\n" if why != "" else "") + msg
	banner.text += "\n\n(click or press a key to continue)"
	await get_tree().create_timer(0.6).timeout # only so a stray click from the action doesn't skip the result
	while not _leave_pressed:
		await get_tree().process_frame
	if not story.is_empty():
		FightCfg.finish(get_tree(), ok, why if why != "" else msg, {"alarm": alarm_on, "escort_ok": bool(result.escort_ok), "quiet": ok and not alarm_on})
		return
	if ok and alarm_on and not job:
		Game.facts["chase_pay"] = int(Game._chap("heist").get("pay", 450000)) # the cops follow you out: a short getaway chase
		get_tree().change_scene_to_file("res://scenes/chase.tscn")
		return
	get_tree().change_scene_to_file("res://scenes/city.tscn")


var _leave_pressed := false


func _hud() -> void:
	var goal: String = ((["Climb up to the vault floor: stairs up (E). Offices have an alarm panel (hold E). Shift sneaks.", "Hold E at the safe. Stay alive.", "Back down to the lobby and out: front door car, or the back door."] if not floors.is_empty() else ["Find the money.", "Hold E at the money.", "Get out the door!"]) if not room.is_empty() else ["Get into the vault (far right).", "Hold E at the safe.", "Get to the car (far left)!"])[step]
	if step == 0 and story.has("goal_text"): # a story job that is not a safe job says what it is
		goal = str(story.goal_text)
	if floors.size() > 1:
		goal = "FLOOR %d/%d   " % [fl + 1, floors.size()] + goal
	goal += "   %d:%02d" % [int(elapsed) / 60, int(elapsed) % 60]
	if sneaking:
		goal += "   (sneaking)"
	goal += "   AMMO %d/%d (+%d)%s" % [ammo, MAG, spare, "  RELOADING" if reload_t >= 0.0 else ""]
	goal += "   [C coin %d · G flash %d · V smoke %d · H hostage · U uniform%s · Z focus %d%%%s]" % [coins, flashbangs, smokes_left, " ON" if disguised else "", int(focus * 100.0), " · M medkit %d" % PlayerGear.medkits(Game) if PlayerGear.medkits(Game) > 0 else ""]
	var hint := ""
	if _near_downed() >= 0:
		hint = "Hold E: patch him up   ·   F: drag him"
	elif not floors.is_empty() and (floors[fl].up.has_point(player.pos) or floors[fl].down.has_point(player.pos)):
		hint = "E: take the stairs " + ("up" if floors[fl].up.has_point(player.pos) else "down")
	var exposed := -1 # -1 quiet, 0 in cover, 1 someone has a clear shot at you
	for g in guards:
		if not g.dead and g.alert and g.pos.distance_to(player.pos) < 420.0:
			exposed = maxi(exposed, 1 if _los(g.pos, player.pos) else 0)
	if player.down:
		hint = "You're down. A friend will pull you up if he can reach you." if crew.any(func(c): return not c.down and c.state == "fine") else "You're down with nobody left to help."
	hud.text = ""
	hh.set_state({"title": title, "goal": goal, "hp": int(player.hp), "down": player.down, "bleed": player.bleed, "alarm": alarm, "alarm_on": alarm_on,
		"crew": crew, "exposed": exposed, "hurt": clampf(1.0 - hurt_t * 1.5, 0.0, 1.0), "crack": crack / CRACK if step == 1 else 0.0, "hint": hint})


static func _facing(v: Vector2) -> int:
	if absf(v.x) > absf(v.y):
		return 3 if v.x > 0 else 2
	return 0 if v.y > 0 else 1


func _state(e: Dictionary) -> String:
	if e.get("dead", false) or e.get("state", "") == "dead":
		return "dead" if float(e.get("fall", 1.0)) >= 1.0 else "fall"
	if e.get("down", false):
		return "down"
	if float(e.get("shot_t", 9.0)) < 0.12:
		return "shoot"
	if int(e.get("hp", 3)) < 3:
		return "wounded"
	return "aim"


func _fighter(e: Dictionary, look: Dictionary) -> void:
	var f := _facing(e.get("face", Vector2.DOWN))
	var st := _state(e)
	var tip := PixelPerson.draw_combat(actors, e.pos + Ragdoll.shot_offset(e.get("kick", Vector2.ZERO), float(e.get("kick_age", 9.0)), e.get("dead", false)), look, f, st, _t, clampf(1.0 - float(e.hit_t) * 8.0, 0.0, 1.0), float(e.get("fall", 0.0)), _t * 10.0)
	if float(e.shot_t) < 0.06:
		CombatFx.muzzle_flash(actors, tip, f, float(e.shot_t))


## A guard's field of view: a faint wedge with a dotted edge, so you can read where he can see you (dots dim while he is unaware).
func _cone(cv: CanvasItem, pos: Vector2, face: Vector2, len: float, fill: float) -> void:
	var l: Vector2 = face.rotated(0.5) * len
	var r: Vector2 = face.rotated(-0.5) * len
	cv.draw_colored_polygon(PackedVector2Array([pos, pos + l, pos + r]), Color(1, 1, 0.7, fill))
	var dot := Color(1, 0.95, 0.6, 0.55)
	for k in range(1, 9):
		var t := k / 8.0
		cv.draw_circle(pos + l * t, 1.6, dot)
		cv.draw_circle(pos + r * t, 1.6, dot)
	for k in range(0, 9): # the far arc
		cv.draw_circle(pos + face.rotated(0.5 - k * 0.125) * len, 1.6, dot)


func _draw_actors() -> void:
	if room.is_empty():
		return
	fx.draw(actors)
	for sm in smokes:
		if sm.fl == fl:
			var a := minf(0.55, sm.t * 0.3)
			actors.draw_circle(sm.pos, SMOKE_R, Color(0.75, 0.75, 0.78, a))
			actors.draw_circle(sm.pos + Vector2(20, -10), SMOKE_R * 0.6, Color(0.8, 0.8, 0.82, a * 0.8))
	var items: Array = []
	for g in guards:
		items.append([g.pos.y, g, g.look])
	for c in crew:
		if c.state != "saved" and c.floor == fl:
			items.append([c.pos.y, c, c.look])
	items.append([player.pos.y, player, PixelPerson.look_for("player")])
	items.sort_custom(func(a, b): return a[0] < b[0])
	for it in items:
		var e: Dictionary = it[1]
		if e.has("alert") and not e.dead and not e.alert:
			_cone(actors, e.pos, e.face, 160.0, 0.06)
		_fighter(e, it[2])
		if e.has("alert") and not e.dead and not e.alert and float(e.get("sus", 0.0)) > 0.05:
			actors.draw_string(ThemeDB.fallback_font, e.pos + Vector2(-4, -58), "?", HORIZONTAL_ALIGNMENT_LEFT, -1, 16 + int(e.sus * 8.0), Color(1, 0.85, 0.3))
		if e.has("alert") and e.alert and not e.dead and float(e.get("aim", 0.0)) > 0.0:
			actors.draw_line(e.pos, e.seen, Color(1, 0.2, 0.15, 0.85), 1.5)
		if e.has("alert") and e.alert and not e.dead:
			actors.draw_string(ThemeDB.fallback_font, e.pos + Vector2(-4, -58), "!", HORIZONTAL_ALIGNMENT_LEFT, -1, 22, Pal.RED)
	for t in tracers:
		CombatFx.tracer(actors, t.a, t.b, 0.08 - float(t.t))
	if step < 2:
		actors.draw_arc(safe_pos, 26.0 + sin(_t * 4.0) * 3.0, 0, TAU, 24, Color(1, 0.85, 0.3, 0.7), 2.0)
	actors.draw_rect(exit_rect, Color(0.4, 1, 0.5, 0.12 if step == 2 else 0.04))
	actors.draw_rect(back_rect, Color(0.4, 0.8, 1, 0.16 if step == 2 else 0.05))
	if back_rect.size != Vector2.ZERO:
		actors.draw_string(ThemeDB.fallback_font, back_rect.position + Vector2(0, -4), "BACK DOOR", HORIZONTAL_ALIGNMENT_LEFT, -1, 12, Color(0.6, 0.85, 1))
	for k in 2:
		var sr: Rect2 = floors[fl].up if k == 0 else floors[fl].down
		if sr.size != Vector2.ZERO:
			actors.draw_rect(sr, Color(0.8, 0.7, 0.4, 0.25))
			for j in 6:
				actors.draw_line(sr.position + Vector2(0, sr.size.y * j / 6.0), sr.position + Vector2(sr.size.x, sr.size.y * j / 6.0), Color(0.9, 0.8, 0.5, 0.5), 2.0)
			actors.draw_string(ThemeDB.fallback_font, sr.position + Vector2(2, -4), "STAIRS UP" if k == 0 else "STAIRS DOWN", HORIZONTAL_ALIGNMENT_LEFT, -1, 12, Color(1, 0.9, 0.6))
	if not alarm_off and not alarm_on and panel_pos != NOWHERE:
		actors.draw_arc(panel_pos, 18.0 + sin(_t * 3.0) * 2.0, 0, TAU, 20, Color(0.5, 0.8, 1, 0.8), 2.0)
		actors.draw_string(ThemeDB.fallback_font, panel_pos + Vector2(-26, -24), "ALARM PANEL" if panel_t <= 0.0 else "CUTTING %d%%" % int(panel_t / PANEL_TIME * 100.0), HORIZONTAL_ALIGNMENT_LEFT, -1, 12, Color(0.6, 0.85, 1))


func _draw() -> void:
	if not room.is_empty() or player.is_empty(): # drawn once before the heist is set up
		return
	if walls.is_empty():
		return # an auto-won headless step never built the level
	draw_rect(Rect2(0, 0, W * TS, H * TS), Color("3a342c"))
	draw_rect(_zone(VAULT), Color("4a4238"))
	var ex := exit_rect
	draw_rect(ex, Color("2b2b30"))
	draw_rect(Rect2(ex.position + Vector2(18, 70), Vector2(80, 130)), Color("1e1e24")) # the car
	draw_rect(Rect2(ex.position + Vector2(26, 80), Vector2(64, 34)), Color("5a6e8a"))
	for i in mini(WALLS.size(), walls.size()):
		draw_rect(walls[i], Color("1c1814"))
	for i in range(WALLS.size(), walls.size()):
		draw_rect(walls[i], Color("8a6a3a"))
		draw_rect(walls[i].grow(-4), Color("a07a44"))
	draw_circle(safe_pos, 14.0, Color("6a6a70") if step < 2 else Color("2a2a2a"))
	for l in [Vector2(6, 4), Vector2(20, 4), Vector2(20, 20), Vector2(37, 7)]:
		draw_circle(l * TS, 90.0, Color(1, 0.85, 0.5, 0.06)) # hanging lamps
	for g in guards:
		var col: Color = Color("555555") if g.dead else (Color("c0392b") if g.alert else [Color("2e4a7a"), Color("1c3a9a"), Color("202024")][g.get("tier", 0)])
		draw_circle(g.pos, 11.0, col)
		if not g.dead:
			draw_line(g.pos, g.pos + g.face * 18.0, Color.BLACK, 3.0)
			if not g.alert:
				_cone(self, g.pos, g.face, 120.0, 0.05)
	for c in crew:
		if c.state == "saved":
			continue
		var cc := Color("444444") if c.state == "dead" else (Color("b08040") if c.down else Color("e9c46a"))
		draw_circle(c.pos, 11.0, cc)
	var pc := Color("b08040") if player.get("down", false) else Color("f4ead5")
	draw_circle(player.pos, 12.0, pc)
	if not player.down:
		draw_line(player.pos, player.pos + (get_global_mouse_position() - player.pos).normalized() * 22.0, Color.BLACK, 4.0)
	for t in tracers:
		draw_line(t.a, t.b, t.col, 2.0)
