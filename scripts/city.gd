extends Node2D
## The city map: WASD drives the car freely (Space = handbrake drift) or walks on foot; F gets in and out; E enters a door or talks.
## Clicking a place sets a waypoint; shift-click takes a taxi (scripts/world/car_physics.gd is the drift model).

const SPEED := 7.0 # tiles per second when walking the streets
const INTERIOR_SCENE := "res://scenes/interior.tscn"

var city := City.new()
var view: Node2D
var cam: Camera2D
var hud: Hud
var dialogue: DialogueBox
var pause: PauseMenu
var path: Array = []
var _enter_hint: Label
var _hint_t := 0.0
var _e_buffer := 0.0 # seconds left in which an early E press still counts
var arrive_action := "" # "place:<id>" or "talk:<id>" once the walk ends
var _menu: PanelContainer
var biz: BusinessPanel
var _tip: Label
var phone: Phone
var _bark_t := 12.0
var _radio_t := 15.0
var territory: TerritoryOverlay
var waypoints: WaypointLayer
var _nb := {}


func _ready() -> void:
	Game.autosave() # a calm moment: you just arrived
	_dir_rng.randomize()
	view = load("res://scripts/view/city_view.gd").new()
	add_child(view)
	view.set_city(city)
	territory = TerritoryOverlay.new()
	view.add_child(territory)
	territory.setup(city)
	Game.sync_territory()
	territory.refresh()
	view.street_people = City.STREET_PEOPLE
	view.player_pos = view.tile_center(Game.player_tile)
	cam = load("res://scripts/view/camera_controller.gd").new()
	cam.position = view.player_pos
	cam.zoom = Vector2(0.9, 0.9)
	cam.limit_left = -700 # the camera drifts out over the forest and mountains: nothing blocks it, there is just nothing to drive to
	cam.limit_top = -700
	cam.limit_right = int(view.size_px().x) + 700
	cam.limit_bottom = int(view.size_px().y) + 500
	add_child(cam)
	hud = Hud.new()
	add_child(hud)
	Coach.once.call_deferred("city", hud)
	var mm := Minimap.new()
	mm.setup(city, cam, view)
	hud.add_minimap(mm)
	drive_hud = DriveHud.new()
	hud.add_drive_hud(drive_hud)
	var pins := LandmarkPins.new()
	view.add_child(pins)
	pins.setup(city, view)
	waypoints = WaypointLayer.new()
	view.add_child(waypoints)
	waypoints.setup(city, view)
	mm.waypoints = waypoints
	mm.waypoint_requested.connect(func(t: Vector2i): _set_waypoint(t))
	hud.objective = func(): return Waypoint.city_lines(city, _nbrs(), view.tile_at(view.player_pos))
	hud.arrows.provider = _arrow_targets
	hud.hint.text = _controls_line()
	hud.menu_pressed.connect(func(): pause.open())
	hud.phone_pressed.connect(func(): pause.open_phone())
	dialogue = DialogueBox.new()
	add_child(dialogue)
	dialogue.closed.connect(_refresh)
	pause = PauseMenu.new()
	add_child(pause)
	var layer := CanvasLayer.new()
	layer.layer = 12
	add_child(layer)
	_tip = Retro.label("", 16)
	_tip.autowrap_mode = TextServer.AUTOWRAP_OFF
	_tip.add_theme_color_override("font_outline_color", Color.BLACK)
	_tip.add_theme_constant_override("outline_size", 5)
	layer.add_child(_tip)
	_menu = Retro.panel()
	_menu.visible = false
	layer.add_child(_menu)
	biz = BusinessPanel.new()
	layer.add_child(biz)
	if Game.facts.has("biz") and not Game.facts.biz.has("guide"):
		biz.call_deferred("open") # first day as your own boss: the guided business menu
	phone = Phone.new()
	phone.blocked = func(): return dialogue.visible or pause.visible or not path.is_empty()
	phone.call_accepted.connect(func(id: String): dialogue.open(id, true))
	add_child(phone)
	Game.changed.connect(_refresh)
	Game.changed.connect(_maybe_chapter_card)
	Game.changed.connect(_maybe_mourn)
	Game.changed.connect(_maybe_funeral)
	Game.changed.connect(_maybe_story)
	_maybe_story.call_deferred()
	_maybe_mourn.call_deferred()
	_maybe_funeral.call_deferred()
	_maybe_chapter_card.call_deferred()
	_refresh()
	if Game.is_perro():
		add_child(MissionDriver.new())
	Audio.play_music("city")
	if Game.story == 0 and Game.location == "" and not Game.facts.has("intro_seen"):
		_intro_card()
	if Settings.load_on_start:
		Settings.load_on_start = false


## The opening card for families that start on the street (Hernandez).
func _intro_card() -> void:
	var intro: Dictionary = Game.content.get("intros", {}).get(Game.gang, {})
	var head := "SOUTHSIDE. AFTERNOON."
	var body: String = intro.get("setting", "") + "\n\n" + intro.get("beats", [{}])[0].get("text", "")
	var p := Retro.panel()
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 14)
	p.add_child(col)
	col.add_child(Retro.label(head, 30, Retro.EDGE, true))
	var t := Retro.label(body, 19)
	t.custom_minimum_size = Vector2(620, 0)
	col.add_child(t)
	var go := Retro.button("Climb out of the truck", 260)
	go.pressed.connect(func():
		Game.facts.intro_seen = true
		Game.facts.beat = 1
		p.queue_free())
	col.add_child(go)
	_menu.get_parent().add_child(p)
	await get_tree().process_frame
	var vp := get_viewport().get_visible_rect().size
	p.position = (vp - p.size) / 2


## Random street encounters: now and then, driving through rougher districts, something happens.
var _enc_cool := 20.0

var _dir_rng := RandomNumberGenerator.new()
var _pull_cool := 0.0
var _street_cool := 20.0
var _scenes := WorldScenes.new() ## live roaming scenes (scripts/world/world_scenes.gd)

## Storyteller cards and cop pull-overs open only once you have stopped (Owen: nothing interrupts driving).
func _maybe_event() -> void:
	if Game.facts.has("pending_job") and can_interrupt():
		_start_job(str(Game.facts["pending_job"]))
		Game.facts.erase("pending_job")
		return
	if Game.facts.has("pending_mini") and can_interrupt():
		var mid := str(Game.facts["pending_mini"])
		Game.facts.erase("pending_mini")
		_play_street_mini(mid)
		return
	if Game.story >= 2:
		_world_scene_tick(0.3) # the marker may appear while you drive; the card only opens once you stop
	if not can_interrupt() or Game.story < 2:
		return
	if Game.facts.has("event_card") and dialogue.visible:
		return
	if _enc_key != "":
		if _play_encounter():
			return
	if Game.facts.has("event_card"): # dialogue was closed without choosing: drop the stale card so events keep coming
		Game.facts.erase("event_card")
	_pull_cool -= 0.3
	if _pull_cool <= 0.0 and Game.facts.has("biz") and view.cop_near(90.0) and _pursuit.stars == 0 and Pursuit.stars_for_heat(view.wanted_heat()) < 2: # wanted men get chased, not politely pulled over
		_pull_cool = 90.0
		if Director.pullover(Game, _dir_rng):
			dialogue.open("stranger")
			return
	if Director.open_queued(Game):
		dialogue.open("stranger")
		return
	_street_cool -= 0.3 # a small street vignette once you have been standing a while (never while moving)
	if _street_cool <= 0.0 and _still_t >= 2.0 and Game.is_perro():
		_street_cool = randf_range(60.0, 110.0)
		var d: Dictionary = city.district_at(Game.player_tile)
		var dk := city.district_key(Vector2i(Game.player_tile.x / City.BLOCK, Game.player_tile.y / City.BLOCK))
		if StreetEvents.roll(Game, str(d.faction), dk, _dir_rng):
			dialogue.open("stranger")


## Roaming scenes: one spawns now and then near you (marker on the map); stop or walk up to it and its card opens.
func _world_scene_tick(delta: float) -> void:
	if not Game.is_perro() or Game.location != "" or _cutscene:
		return
	view.world_scene = _scenes
	if _scenes.is_active():
		var r := _scenes.tick(delta, Game.player_tile, can_interrupt())
		if r == "open" and _scenes.open_card(Game, _dir_rng):
			dialogue.open("stranger")
		elif r == "gone":
			_scenes.cooldown = randf_range(WorldScenes.SPAWN_MIN, WorldScenes.SPAWN_MAX)
		return
	_scenes.cooldown -= delta
	if _scenes.cooldown <= 0.0:
		_scenes.cooldown = randf_range(WorldScenes.SPAWN_MIN, WorldScenes.SPAWN_MAX)
		if not _busy() and _scenes.spawn(Game, city, Game.player_tile, _dir_rng, func(t: Vector2i) -> bool: return city.is_road(t)):
			hud.show_news("Something is going on nearby. Look for the orange marker.")


## A fare or a tail starts on the real map: the waypoint leads you (scripts/world/fares.gd).
func _start_job(kind: String) -> void:
	var from: Vector2i = Game.player_tile
	var line: String = Fares.start_fare(Game, city, from, _dir_rng) if kind == "fare" else Fares.start_tail(Game, city, from, _dir_rng)
	if line == "":
		hud.show_news("Nothing came of it.")
		return
	if kind == "fare":
		var f: Dictionary = Game.facts.fare
		Waypoint.set_custom(Vector2i(f.tile[0], f.tile[1]), "Fare: %s" % f.name)
	hud.show_news(line)


## Runs every frame: the tailed car moves (your waypoint rides on it), fares expire.
func _job_tick(delta: float) -> void:
	if Game.facts.has("tail"):
		var me: Vector2 = view.player_pos / 48.0
		var r: Dictionary = Fares.tail_tick(Game, me, delta)
		if Game.facts.has("tail"):
			var t: Dictionary = Game.facts.tail
			var tt := Vector2i(roundi(t.pos[0]), roundi(t.pos[1]))
			if Waypoint.custom().get("tile", Vector2i(-1, -1)) != tt: # only on a real move: set_custom refreshes the UI
				Waypoint.set_custom(tt, "The grey sedan")
		elif not r.is_empty():
			Waypoint.clear_custom()
			hud.show_news(str(r.line))
	elif Game.facts.has("fare"):
		var x: String = Fares.fare_expire(Game)
		if x != "":
			Waypoint.clear_custom()
			hud.show_news(x)


## A street challenge (dice, pool, race...) played as the real mini-game; the map waits while it runs.
func _play_street_mini(id: String) -> void:
	_cutscene = true
	var line: String = await SideGames.run(self, id)
	_cutscene = false
	if line != "":
		hud.show_news(line)


func _maybe_encounter() -> void:
	_enc_cool -= 1.0
	if _enc_cool > 0.0 or _busy() or Game.story < 2 or _enc_key != "":
		return
	var key := city.district_key(Vector2i(Game.player_tile.x / City.BLOCK, Game.player_tile.y / City.BLOCK))
	var chance: float = {"R": 0.08, "X": 0.05, "D": 0.04, "B": 0.05, "F": 0.05}.get(key, 0.02)
	if randf() < chance:
		_enc_cool = 40.0
		_enc_key = key # Owen's rule: nothing interrupts or cancels a drive. It waits until you have stopped.


var _enc_key := "" # a street encounter rolled while driving, played once you stop


func _play_encounter() -> bool:
	var key := _enc_key
	_enc_key = ""
	var heat_now: float = float(Game.facts.get("biz", {}).get("heat", 0.0)) if Game.facts.get("biz", null) is Dictionary else 0.0
	if Game.facts.get("first_gun", false) and heat_now >= 50.0 and randf() < 0.25:
		Game.facts["fight_mode"] = "raid" # high heat: the police come for you, tougher the hotter you are
		get_tree().change_scene_to_file("res://scenes/street_fight.tscn")
		return true
	if Game.facts.get("first_gun", false) and key in ["R", "X", "D"] and randf() < 0.2:
		var sw := Cover.witness(Game, RandomNumberGenerator.new(), "shoot", 1.0)
		if sw != "":
			Game.news.emit(sw)
		get_tree().change_scene_to_file("res://scenes/street_fight.tscn") # thugs with guns: a street shootout
		return true
	if Game.start_encounter(key):
		dialogue.open("stranger")
		return true
	return false


## Overheard on the street: a line from content/barks.json for whoever owns this district.
func _street_bark() -> void:
	var dist: Dictionary = city.district_at(Game.player_tile)
	if Game.is_perro():
		if randf() < 0.25:
			var hl := StreetEvents.hour_line(Game.hour(), _dir_rng)
			if hl != "":
				hud.show_news(hl)
				return
		var pl := PerroBarks.street(str(dist.faction), str(dist.name), RandomNumberGenerator.new())
		if pl != "":
			hud.show_news(pl)
		return
	var barks: Dictionary = Game.content.get("barks", {})
	var key: String = "street_" + (dist.faction if dist.faction != "" else "neutral")
	var lines: Array = barks.get(key, barks.get("street_neutral", []))
	if randf() < 0.25:
		var hl := StreetEvents.hour_line(Game.hour(), _dir_rng)
		if hl != "":
			hud.show_news(hl)
			return
	if lines.is_empty():
		return
	if randf() < 0.3:
		var sign_line := FamilyTouches.sign(Game)
		if sign_line != "":
			hud.show_news(sign_line)
			return
	var line = lines[randi() % lines.size()]
	var dk := city.district_key(Vector2i(Game.player_tile.x / City.BLOCK, Game.player_tile.y / City.BLOCK))
	var hello := Reputation.greeting(Game, dk) if randf() < 0.4 else ""
	if hello != "":
		hud.show_news("%s: %s" % [dist.name, hello])
		return
	hud.show_news("Overheard in %s: \"%s\"" % [dist.name, str(line)])


func save_game() -> bool:
	return Game.save_game()


func _nbrs() -> Dictionary:
	if _nb.is_empty():
		_nb = Territory.neighbors(city)
	return _nb


## Targets for the edge-of-screen arrows (world pixels).
func _arrow_targets() -> Array:
	var out: Array = []
	var me: Vector2i = view.tile_at(view.player_pos)
	for t in waypoints.targets:
		var tile: Vector2 = t.marker if t.known else t.area
		var d := Vector2(me).distance_to(tile)
		out.append({"world": tile * 48.0, "color": t.color, "label": "%s  %s" % [t.name if t.known else "???", Waypoint.fmt_dist(d)]})
	return out


## Set (or, on the same spot, clear) your own waypoint.
func _set_waypoint(t: Vector2i, nm := "") -> void:
	var w := Waypoint.click_target(city, t)
	if nm != "":
		w.name = nm
	var cur := Waypoint.custom()
	if not cur.is_empty() and cur.tile == w.tile:
		Waypoint.clear_custom()
		hud.show_news("Waypoint cleared.")
		return
	Waypoint.set_custom(w.tile, w.name)
	Audio.ui_open()
	var from: Vector2i = view.tile_at(view.player_pos)
	var tg: Array = Waypoint.targets(city, _nbrs()).filter(func(x): return x.kind == "wp")
	hud.show_news("Waypoint set: %s  ·  %s" % [w.name, Waypoint.how_far(city, from, tg[0])])


func _refresh() -> void:
	if Game.facts.has("biz"):
		FirstWeek.sync(Game.facts.biz, Game)
		EmpireGoals.sync(Game.facts.biz, Game)
	view.target_place = Game.job.get("place", "")


func _busy() -> bool:
	if not is_inside_tree(): # a late callback after the scene changed
		return true
	return _cutscene or get_tree().get_first_node_in_group("cutscene") != null or Game.facts.has("wait_to") or biz.visible or dialogue.visible or pause.visible or phone.ringing


## Like _busy(), but a ringing phone doesn't lock the map: you can keep driving and clicking while it rings.
func _input_busy() -> bool:
	return _cutscene or get_tree().get_first_node_in_group("cutscene") != null or Game.facts.has("wait_to") or biz.visible or dialogue.visible or pause.visible


func _process(delta: float) -> void:
	_still_t = _still_t + delta if _is_still() else 0.0
	_poll_t -= delta
	if _poll_t <= 0.0: # scenes that were held back while you drove fire once you have stopped
		_poll_t = 0.3
		_maybe_chapter_card()
		var td_msg := StreetLeague.test_drive_check(Game)
		if td_msg != "":
			Game.news.emit(td_msg)
			Game.changed.emit()
		var park_msg := Cars.parking_check(Game)
		if park_msg != "":
			Game.news.emit(park_msg)
			Game.changed.emit()
		_maybe_story()
		_maybe_mourn()
		_maybe_funeral()
		_maybe_event()
	view.label_alpha = clampf((1.0 - cam.zoom.x) * 2.5 + 0.25, 0.0, 1.0)
	var ct: Vector2i = view.tile_at(cam.get_screen_center_position())
	if ct.x >= 0 and ct.y >= 0 and ct.x < City.W and ct.y < City.BH * City.BLOCK:
		var amb := city.district_key(Vector2i(ct.x / City.BLOCK, ct.y / City.BLOCK))
		if amb == "E" and Vector2(ct).distance_to(Vector2(city.places.railyard.rect.get_center())) < 16.0:
			amb = "RAIL" # trains, brakes and horns near the yard
		Audio.set_district(amb) # ambience follows the camera
	if Game.facts.has("taxi_to") and not _busy() and not get_tree().paused:
		var to: String = Game.facts.taxi_to
		Game.facts.erase("taxi_to")
		if city.places.has(to):
			_taxi(to)
	if Game.facts.has("ride_along") and not _busy() and not get_tree().paused:
		var ra: Dictionary = Game.facts.ride_along
		Game.facts.erase("ride_along")
		if city.places.has(ra.get("to", "")):
			ride_along(ra.to, ra.get("driver", ""), ra.get("lines", []))
	_bark_t -= delta
	if _bark_t <= 0.0 and not _busy():
		_bark_t = randf_range(18.0, 30.0)
		_street_bark()
	_radio_t -= delta
	if _radio_t <= 0.0:
		_radio_t = randf_range(25.0, 40.0)
		if Game.vehicle != "" and not _busy():
			var rl := Radio.line(Game, RandomNumberGenerator.new())
			if rl != "":
				Game.news.emit(rl)
	_van_tick(delta)
	_turf_life_tick(delta)
	_job_tick(delta)
	_update_enter_hint(delta)
	_check_waypoint_reached()
	_free_drive(delta)
	_pursuit_tick(delta)
	_drive_event_tick(delta)
	var look := Vector2.ZERO # the camera leans toward where the car is heading
	if Game.vehicle != "" and not path.is_empty():
		look = view.player_dir * 48.0 * 1.5
	elif Game.vehicle != "":
		look = _car.velocity_world * 0.35
	cam.set("follow_pos", view.player_pos + look)
	cam.set("drive_speed", absf(_car.speed) if Game.vehicle != "" else 0.0)
	if drive_hud != null:
		drive_hud.update_from(_car, Game.vehicle != "", _pursuit)
	if path.is_empty() or _busy(): # never autopilot through a dialogue, menu, call or scene
		_throttle = 0.4
		return
	if dialogue.visible or biz.visible:
		return # a call you accepted mid-drive: the car waits while you talk
	var target: Vector2 = view.tile_center(path[0])
	_throttle = minf(1.0, _throttle + delta * 0.5 * Cars.accel(Game.vehicle, Game))
	_crash_check()
	var spd := SPEED * _vehicle_mult() * (1.4 if Game.ultimate == "wheelman" else 1.0)
	if path.size() == 1 and Game.vehicle != "": # ease off into the last block; a heavy car floats further. Never below 35%, so arrival always fires
		var run := 48.0 * Cars.brake(Game.vehicle, Game)
		spd *= clampf(view.player_pos.distance_to(target) / run, 0.35, 1.0)
	if target != view.player_pos:
		var nd: Vector2 = (target - view.player_pos).normalized()
		if Game.vehicle != "" and view.player_dir.dot(nd) < 0.3 and _throttle > 0.5: # sharp corner at speed
			var sk: float = Cars.skiddy(Game.vehicle)
			view.add_skid(view.player_pos, view.player_dir, sk, true)
			if sk >= 0.8:
				Audio.play_sfx("tire_screech", 0.0, -8.0)
			_throttle = maxf(0.4, _throttle - 0.3 * Cars.brake(Game.vehicle, Game))
		view.player_dir = nd
	view.player_pos = view.player_pos.move_toward(target, spd * 48.0 * delta)
	if view.player_pos.distance_to(target) < 1.0:
		_on_tile_entered(path.pop_front())
		if path.is_empty():
			if Game.vehicle != "" and _throttle > 0.8:
				view.add_skid(view.player_pos, view.player_dir, Cars.skiddy(Game.vehicle) * 0.6, true) # screeching halt
			_arrive()



func _on_tile_entered(tk: Vector2i) -> void:
	Game.player_tile = tk
	Game.pass_time(0.03) # about two minutes a block
	var _fl := CarTrouble.roll_flat(Game, _dir_rng)
	if _fl != "":
		Game.news.emit(_fl)
	Game.explore(city.district_key(Vector2i(clampi(tk.x / City.BLOCK, 0, City.BW - 1), clampi(tk.y / City.BLOCK, 0, City.BH - 1))))
	if tk in city.gates and not Game.facts.has("gate_toast"):
		hud.show_news("The road ends at a barricade. Past it is forest and mountains: there is nothing out there for you.")
		Game.facts["gate_toast"] = true
	_maybe_encounter()
	Director.roll(Game, city.district_key(Vector2i(clampi(tk.x / City.BLOCK, 0, City.BW - 1), clampi(tk.y / City.BLOCK, 0, City.BH - 1))), _dir_rng)


func _check_waypoint_reached() -> void:
	if Game.facts.has("fare"):
		var fl: String = Fares.fare_done(Game, view.player_pos / 48.0)
		if fl != "":
			Waypoint.clear_custom()
			hud.show_news(fl)
			return
	var w := Waypoint.custom()
	if w.is_empty() or Game.facts.has("tail"):
		return
	if Vector2(w.tile).distance_to(view.player_pos / 48.0) < 1.6 or Vector2(Waypoint.snap_road(city, w.tile)).distance_to(view.player_pos / 48.0) < 0.8:
		Waypoint.clear_custom()
		hud.show_news("You've reached your waypoint: %s." % w.name)


## Gang turf alive: colours/tags/lookouts follow Turf, gang cars follow turf mood and grudges, lookouts bark as you pass.
var _turf_t := 0.0
var _war_day_seen := -1
var _turf_bark_cd := 0.0
var _turf_rng := RandomNumberGenerator.new()

func _turf_life_tick(delta: float) -> void:
	_turf_t -= delta
	_turf_bark_cd -= delta
	if _turf_t > 0.0:
		return
	_turf_t = 0.5
	var here := city.district_key(Vector2i(clampi(Game.player_tile.x / City.BLOCK, 0, City.BW - 1), clampi(Game.player_tile.y / City.BLOCK, 0, City.BH - 1)))
	view.turf_owners = TurfLife.owners()
	view.gang_wants = TurfLife.car_wants(view.rival_vans, here) if Game.story >= 2 else []
	view._life.turf_owners = view.turf_owners
	if Game.day != _war_day_seen:
		_war_day_seen = Game.day
		var wg := TurfLife.war_gang(Game.facts.get("biz", {}), Game.day)
		if wg != "" and Game.story >= 2:
			hud.show_news("Gang war day: %s cars are out on the streets. Stay off their blocks, or buy a truce." % Game.FACTIONS[wg].name)
	if _turf_bark_cd > 0.0 or _busy():
		return
	var pb := Vector2i(clampi(Game.player_tile.x / City.BLOCK, 0, City.BW - 1), clampi(Game.player_tile.y / City.BLOCK, 0, City.BH - 1))
	for dy in range(-1, 2):
		for dx in range(-1, 2):
			var bx := pb.x + dx
			var by := pb.y + dy
			if bx < 0 or by < 0 or bx >= City.BW or by >= City.BH:
				continue
			var g: String = str(view.turf_owners.get(city.district_key(Vector2i(bx, by)), ""))
			if not TurfLife.is_gang(g):
				continue
			for sp: Vector2 in TurfLife.lookout_spots(bx, by):
				if sp.distance_to(view.player_pos) < TurfLife.LOOKOUT_RANGE:
					_turf_bark_cd = TurfLife.BARK_COOLDOWN
					hud.show_news(str(TurfLife.react(g, _turf_rng).line))
					return


## Your delivery van drives from Your Apartment to the market district, then the run resolves.
var _van_path: Array = []

func _van_tick(delta: float) -> void:
	var b: Dictionary = Game.facts.get("biz", {})
	view.rival_vans = RivalWar.map_vans(b, Game)
	if not b.has("van"):
		view.van_pos = Vector2.INF
		_van_path = []
		return
	if _van_path.is_empty():
		var home: Vector2i = city.places["home"].door
		var c: Vector2 = city.district_centers().get(b.van.to, Vector2(home))
		var target := home
		var best := 9999.0
		for y in range(int(c.y) - 4, int(c.y) + 5):
			for x in range(int(c.x) - 4, int(c.x) + 5):
				var t := Vector2i(x, y)
				if city.is_road(t) and Vector2(t).distance_to(c) < best:
					best = Vector2(t).distance_to(c)
					target = t
		_van_path = city.road_path(home, target)
		if _van_path.is_empty():
			_van_path = [home]
		view.van_pos = view.tile_center(_van_path[0])
	var goal: Vector2 = view.tile_center(_van_path[0])
	if goal != view.van_pos:
		view.van_dir = (goal - view.van_pos).normalized()
	view.van_pos = view.van_pos.move_toward(goal, 48.0 * 5.0 * float(Delivery.ROUTES[b.van.route].speed) * delta)
	if view.van_pos.distance_to(goal) < 1.0:
		_van_path.pop_front()
		if _van_path.is_empty():
			var rng := RandomNumberGenerator.new()
			rng.randomize()
			hud.show_news(Delivery.resolve(b, Game, rng))
			view.van_pos = Vector2.INF
			Game.changed.emit()


## Lent starter cars (Nonna's pizza car, Han's van, Mateo's truck) crawl, so bought cars feel like upgrades.
const LENT_CARS := ["pizza_car", "delivery_van", "produce_truck"]

var _throttle := 0.4   # eases up to 1.0 while driving; resets after stops or crashes

func _vehicle_mult() -> float:
	if Game.vehicle == "":
		return 1.0
	if Game.vehicle in LENT_CARS:
		return 0.3
	var bad: bool = Weather.rain(Game.day, Game.hour()) > 0.5 or Weather.fog(Game.day, Game.hour()) > 0.5
	return Cars.speed(Game, Game.vehicle) * Cars.damage_mult(Game, Game.vehicle) * CarTrouble.speed_mult(Game) * _throttle * (0.85 if bad else 1.0) # bought cars differ (scripts/world/cars.gd); rain and fog slow you


## Free driving (or walking): WASD steers, Space is the handbrake. A click route (autopilot, taxi, ride-along) owns
## the car until you touch a key. Collisions come from the road tiles: anything that is not road is a wall.
var _car := CarPhysics.new()
var drive_hud: DriveHud
var _pursuit := Pursuit.new()
var _drive_ev := DriveEvents.new()
var _pu_msg_cd := 0.0


## Cop pursuit (scripts/world/pursuit.gd): stars come from business heat, cops drive the same physics you do, hits shove your car.
func _pursuit_tick(delta: float) -> void:
	if view.pursuit == null:
		view.pursuit = _pursuit
		view.drive_event = _drive_ev
		_pursuit.is_road = func(t: Vector2i) -> bool: return city.is_road(t)
	if _drive_ev.active() and _drive_ev.id == "getaway":
		if not _input_busy():
			_pursuit.update(delta, _car, _drive_ev.wanted) # the test's own cops: no heat needed, no fine, no jail
		return
	if _input_busy() or _cutscene or Game.story < 2 or not Game.facts.has("biz"):
		return
	var pu := _pursuit
	var heat: float = view.wanted_heat()
	var want := 0
	if pu.stars > 0:
		want = pu.stars
	elif Pursuit.stars_for_heat(heat) > 0 and view.cop_near(320.0) and (Pursuit.stars_for_heat(heat) >= 2 or absf(_car.speed) > 140.0):
		want = Pursuit.stars_for_heat(heat) # a patrol car spots a wanted man (or a speeder): the chase starts
	var tk: Vector2i = view.tile_at(_car.pos)
	pu.hidden = city.is_hideout(tk)
	if Game.vehicle == "" and _car.velocity_world.length() < 20.0:
		pu.hidden = true # on foot and keeping still: cops cruise past
	var before := pu.stars
	pu.lose_rate = Cover.lose_rate(Game)
	if Game.facts.has("call_off"): # a cop on the payroll called the chase off (Cover)
		Game.facts.erase("call_off")
		if pu.stars > 0:
			pu.reset()
			Audio.chase_end()
			Game.facts.biz.heat = minf(float(Game.facts.biz.heat), 14.0)
			Game.news.emit("The chase is called off.")
		return
	pu.update(delta, _car, want)
	if pu.stars > 0:
		Game.facts["chase_stars"] = pu.stars
	elif Game.facts.has("chase_stars"):
		Game.facts.erase("chase_stars")
	if pu.stars > 0:
		Audio.siren_distance(pu.nearest_cop_dist(_car.pos))
	if pu.stars > 0 and before == 0:
		Audio.chase_start()
		Cover.chase_started(Game) # they have your car and plate now: swap cars, plates or disguise to shake it
		Game.news.emit("Sirens! The cops are after you (%d star%s). Lose them: break line of sight, hide, or outrun them." % [pu.stars, "" if pu.stars == 1 else "s"])
	for h in pu.hits:
		if Game.vehicle != "" and Cars.CARS.has(Game.vehicle):
			Cars.hit(Game, Game.vehicle, 5.0 * float(h.dmg))
		Audio.hit()
		Audio.play_sfx("fender_crash", 0.0, -6.0)
	for e in pu.events:
		match e:
			"block_up":
				Game.news.emit("Roadblock ahead! Turn off, or hit it fast to smash through.")
			"block_smashed":
				Game.news.emit("You smash through the roadblock!")
			"shot":
				Audio.gunshot("pistol")
			"star_down":
				Game.news.emit("Fewer cops on your tail (%d star%s)." % [pu.stars, "" if pu.stars == 1 else "s"])
				Game.facts.biz.heat = minf(float(Game.facts.biz.heat), pu.stars * 15.0 + 14.0)
			"lost":
				Audio.chase_end()
				Game.news.emit("You lost the cops. Keep your head down for a while.")
				Game.facts.biz.heat = minf(float(Game.facts.biz.heat), 14.0)
			"busted":
				_pursuit_busted()


## Street race, drift challenge and getaway test (scripts/world/drive_events.gd), started from the phone's Hustles app.
func _drive_event_tick(delta: float) -> void:
	if Game.facts.has("start_drive") and not _busy() and not get_tree().paused:
		var gid: String = Game.facts.start_drive
		Game.facts.erase("start_drive")
		_start_drive_event(gid)
	if not _drive_ev.active():
		return
	if Game.vehicle == "":
		_drive_ev.score = -1.0
		_end_drive_event(true)
		return
	if _input_busy():
		return
	_drive_ev.update(delta, _car, _pursuit)
	hud.hint.text = _drive_ev.hud_line(_car)
	for e in _drive_ev.events:
		match e:
			"checkpoint":
				Audio.ui_open()
			"wreck":
				Audio.play_sfx("fender_crash", 0.0, -8.0)
			"combo":
				Audio.play_sfx("tire_screech", 0.0, -12.0)
	if not _drive_ev.active():
		_end_drive_event(false)


func _start_drive_event(gid: String) -> void:
	var why := DriveEvents.why_not(Game, gid)
	if why != "":
		hud.show_news(why)
		return
	_pursuit.reset()
	_drive_ev.rng.randomize()
	_drive_ev.start(gid, city, view.player_pos)
	if _drive_ev.phase != "run" or (gid != "drift" and _drive_ev.points.is_empty()):
		hud.show_news("Nowhere to race from here. Try another street.")
		_drive_ev.phase = "idle"
		return
	Waypoint.clear_custom()
	Game.news.emit("%s: go!" % SideGames.GAMES[gid].name)


func _end_drive_event(walked_away: bool) -> void:
	var gid := _drive_ev.id
	_drive_ev.phase = "idle"
	hud.hint.text = _controls_line()
	if gid == "getaway":
		_pursuit.reset()
		Audio.chase_end()
	if walked_away:
		hud.show_news("You left the car. Challenge off.")
		return
	var line := SideGames.settle(Game, gid, _drive_ev.score)
	hud.show_news("%s %s" % [_drive_ev.result, line])


func _pursuit_busted() -> void:
	Audio.chase_end()
	var res := Pursuit.busted_result(Game, _pursuit.stars)
	_car.stop()
	_pursuit.reset()
	_cutscene = true
	var cl := CanvasLayer.new()
	cl.layer = 90
	add_child(cl)
	var bg := ColorRect.new()
	bg.color = Color(0, 0, 0, 0)
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	cl.add_child(bg)
	var lab := Label.new()
	lab.set_anchors_preset(Control.PRESET_FULL_RECT)
	lab.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	lab.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	lab.add_theme_font_size_override("font_size", 28)
	lab.modulate.a = 0.0
	lab.text = "BUSTED\n\n%s\n\n%d hours pass in a cell." % [str(res.line), int(res.hours)]
	cl.add_child(lab)
	Audio.play_sfx("fender_crash", 0.0, -8.0)
	var tw := create_tween()
	tw.tween_property(bg, "color:a", 0.9, 0.5)
	tw.tween_property(lab, "modulate:a", 1.0, 0.4)
	tw.tween_interval(2.6)
	tw.tween_property(bg, "color:a", 0.0, 0.5)
	tw.parallel().tween_property(lab, "modulate:a", 0.0, 0.5)
	await tw.finished
	Game.pass_time(float(res.hours))
	Game.news.emit(str(res.line))
	var door: Vector2i = city.places["police"].door if city.places.has("police") else Game.player_tile
	view.player_pos = view.tile_center(door) # they drop you at the precinct steps
	_car.pos = view.player_pos
	cl.queue_free()
	_cutscene = false


var _last_drift_fx := 0.0
var _hit_cd := 0.0
const WALK_SPEED := 130.0


func _free_drive(delta: float) -> void:
	_hit_cd -= delta
	Crash.heal(Game, delta * 0.12) # injuries mend: about 8 minutes of play from badly hurt to fine
	if _thrown_t > 0.0: # flung out of the saddle or the windscreen: a ragdoll for a moment, then back on your feet
		_thrown_t -= delta
		_car.stop()
		Audio.drive_stop()
		if _thrown_t <= 0.0:
			_end_throw()
		return
	if _input_busy():
		_car.stop()
		Audio.drive_stop()
		return
	var fwd := Keys.held("forward")
	var back := Keys.held("back")
	var left := Keys.held("left")
	var right := Keys.held("right")
	var keys := fwd or back or left or right
	if not path.is_empty():
		if not keys:
			if Game.vehicle != "":
				Audio.drive_update(_throttle * 0.7, 0.0, false)
			return # autopilot is driving
		path.clear() # steering by hand cancels the click route and its "and then go inside"
		arrive_action = ""
		_car.pos = view.player_pos
		_car.heading = view.player_dir.angle()
		_car.velocity_world = view.player_dir * 120.0
	elif view.player_pos != _car.pos:
		_car.pos = view.player_pos # moved by something else (taxi, travel, teleport): start fresh from there
		_car.stop()
		_car.heading = view.player_dir.angle() if view.player_dir != Vector2.ZERO else 0.0
	if keys:
		_menu.visible = false
		cam.set("follow", true)
	_car.is_road = func(t: Vector2i) -> bool: return city.is_road(t)
	_car.solid_rect = city.solid_rect
	_car.blockers = city.roundabouts
	if Game.vehicle != "":
		if not Game.facts.get("drive_tip_shown", false) and not dialogue.visible: # one-time driving tutorial on first car use
			Game.facts["drive_tip_shown"] = true
			Game.news.emit("Driving: %s accelerates, %s brakes, %s and %s steer, %s is the handbrake (drift). %s gets you out, and H lists every key." % [Keys.name_of("forward"), Keys.name_of("back"), Keys.name_of("left"), Keys.name_of("right"), Keys.name_of("handbrake"), Keys.name_of("vehicle")])
		_car.setup_for(Game.vehicle, Game, _free_mult())
		_car.throttle = 1.0 if fwd else 0.0
		_car.braking = 1.0 if back else 0.0
		_car.steer_input = (1.0 if right else 0.0) - (1.0 if left else 0.0)
		_car.handbrake = Keys.held("handbrake")
		_car.step(delta)
		if _car.last_impact > Crash.MIN_CLOSING and _hit_cd <= 0.0:
			_hit_cd = 1.2
			_report_crash(_car.last_impact, "wall", _car.pos)
		_crash_check()
		_hit_walkers(delta)
		_last_drift_fx -= delta
		if _car.is_sliding and absf(_car.speed) > 70.0 and _last_drift_fx <= 0.0:
			_last_drift_fx = 0.12
			view.add_skid(_car.pos, Vector2.from_angle(_car.heading), 0.5 if _car.is_drifting else 0.25, _car.is_drifting)
		var slip := clampf((absf(_car.drift_angle) - 0.18) / 0.5, 0.0, 1.0) if absf(_car.speed) > 70.0 else 0.0
		Audio.drive_update(absf(_car.speed) / maxf(_car.max_speed, 1.0), slip, back and _car.speed > 60.0)
		view.player_dir = Vector2.from_angle(_car.heading)
		_smash_props()
	else:
		Audio.drive_stop()
		var d := Vector2((1.0 if right else 0.0) - (1.0 if left else 0.0), (1.0 if back else 0.0) - (1.0 if fwd else 0.0))
		_car.walk(d, WALK_SPEED * Crash.body_mult(Game), delta)
		if d != Vector2.ZERO:
			view.player_dir = d.normalized()
			_car.heading = view.player_dir.angle()
	view.player_pos = _car.pos
	var tk: Vector2i = view.tile_at(_car.pos)
	if tk != Game.player_tile and city.is_road(tk):
		_on_tile_entered(tk)


## Lent starter cars crawl; damage, trouble and weather slow any car. (Top speed itself comes from Cars.speed in CarPhysics.setup_for.)
func _free_mult() -> float:
	var bad: bool = Weather.rain(Game.day, Game.hour()) > 0.5 or Weather.fog(Game.day, Game.hour()) > 0.5
	var m: float = Cars.damage_mult(Game, Game.vehicle) * CarTrouble.speed_mult(Game) * (0.85 if bad else 1.0) * Crash.body_mult(Game)
	if Game.vehicle in LENT_CARS:
		m *= 0.6
	if Game.ultimate == "wheelman":
		m *= 1.2
	return m


## Owen's rule: no cutscene ever interrupts movement. They wait until you have stopped (no route, no drive key, not about to enter a place).
var _still_t := 0.0
var _poll_t := 0.0


func _is_still() -> bool:
	if not path.is_empty() or arrive_action != "" or _car.velocity_world.length() > 12.0:
		return false
	for a in ["forward", "back", "left", "right"]:
		if Keys.held(a):
			return false
	return true


func can_interrupt() -> bool:
	return _still_t >= 0.5 and not _busy()


## One title card the first time each chapter starts.
var _card_busy := false
var _cutscene := false # a ride or story scene is playing


func _maybe_chapter_card() -> void:
	if _card_busy or Game.facts.get("card_shown", 0) >= Game.chapter() or Game.chapter() < 1 or not can_interrupt():
		return
	_card_busy = true
	Game.facts["card_shown"] = Game.chapter()
	if Game.is_perro() and PerroBiz.part2() != "": # Part 2 has its own card per ending, not the old chapter five
		Hud.hide_all(get_tree(), "card")
		await load("res://scripts/ui/perro_cards.gd").part2(self, PerroBiz.part2())
		Hud.show_all(get_tree(), "card")
	else:
		await ChapterCard.play(self, Game.chapter())
	await Rides.play_moment(Game, self, "chapter_open", str(Game.chapter()), "chapter_%d" % Game.chapter())
	_card_busy = false


## Rocco's story scenes (content/story_scenes.json): the next due one plays on the map when nothing else is going on.
func _maybe_story() -> void:
	StoryScenes.guide()
	if _card_busy or not can_interrupt() or Game.location != "" or not Game.facts.get("mourn", []).is_empty():
		return
	var id := StoryScenes.next(view.tile_at(view.player_pos), city)
	if id == "":
		return
	_card_busy = true
	_cutscene = true
	await StoryScenes.play(self, id)
	_cutscene = false
	_card_busy = false
	_maybe_story.call_deferred() # the next one in the chain, if due


## Someone died on a job: a quiet "in memory" scene the next time you're on the map and not mid-talk.
func _maybe_mourn() -> void:
	var list: Array = Game.facts.get("mourn", [])
	if list.is_empty() or _card_busy or not can_interrupt():
		return
	Game.facts.erase("mourn")
	_card_busy = true
	for id: String in list:
		var d: Dictionary = Game.PEOPLE.get(id, {})
		var fam: String = Game.FAMILY.get(id, "their family")
		var shots: Array = [{"bg": "black"}, {"title": str(d.get("name", id)).to_upper(), "sub": "Day %d" % Game.day},
			{"say": "", "text": "The job went wrong and %s didn't come home." % str(d.get("name", id)).split(" ")[0]},
			{"say": "", "text": "Somebody has to tell %s. Your desk has the paper and the pen." % fam}]
		await Cutscene.play(self, shots)
	_card_busy = false


## The day after someone close to you dies: the funeral (scripts/world/funeral.gd). Only once you have stopped, never mid-drive.
func _maybe_funeral() -> void:
	if _card_busy or not can_interrupt() or Game.location != "" or not Game.facts.get("mourn", []).is_empty():
		return
	var id := Funeral.due(Game)
	if id == "":
		return
	_card_busy = true
	_cutscene = true
	await Funeral.play(self, Game, id)
	_cutscene = false
	_card_busy = false


func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo and event.physical_keycode == KEY_M and open_map():
		return
	if event is InputEventKey and event.pressed and not event.echo and event.physical_keycode == KEY_T and not dialogue.visible:
		territory.toggle()
		return
	if event is InputEventKey and event.pressed and not event.echo and event.physical_keycode == KEY_V and Game.facts.has("biz") and not dialogue.visible and not get_tree().paused:
		HideoutCutaway.open(self)
		return
	if event is InputEventKey and event.pressed and not event.echo and event.physical_keycode == KEY_B and Game.facts.has("biz") and not dialogue.visible:
		if biz.visible:
			biz.visible = false
		else:
			_menu.visible = false
			biz.open()
		return
	if event is InputEventKey and event.pressed and not event.echo and event.physical_keycode == KEY_R and Game.vehicle != "" and not _input_busy() and not dialogue.visible:
		var rt := Radio.tune(Game)
		if rt != "":
			Game.news.emit(rt)
			_radio_t = 3.0
		return
	if event is InputEventKey and event.pressed and not event.echo and not _input_busy() and not dialogue.visible and event.physical_keycode == KEY_G and (Game.vehicle == "" or _car.velocity_world.length() < 20.0):
		Game.news.emit(Cars.next_owned(Game)) # G: the valet swaps in the next car in your garage ($150)
		_car.stop()
		Game.changed.emit()
		return
	if event is InputEventKey and event.pressed and not event.echo and not _input_busy() and not dialogue.visible and (Keys.pressed(event, "vehicle") or event.physical_keycode == KEY_J):
		var here: Vector2i = view.tile_at(view.player_pos)
		var msg := ""
		if Keys.pressed(event, "vehicle"):
			if Game.vehicle != "" and _car.velocity_world.length() > 90.0:
				Game.news.emit("Slow down first: you can't jump out at speed.")
				return
			Audio.car_door()
			if Game.vehicle == "":
				get_tree().create_timer(0.3).timeout.connect(Audio.engine_start)
				var near_car := parked_car_near()
				var pk: Dictionary = Game.facts.get("parked", {})
				msg = Cars.unpark(Game, here)
				if near_car and Game.vehicle != "": # you climb in where it stands, facing the way it was left
					view.player_pos = Cars.parked_pos(pk, view)
					view.player_dir = Vector2.from_angle(float(pk.get("ang", 0.0)))
			else:
				msg = Cars.park(Game, here, view.player_pos, view.player_dir.angle()) + " "
				var busy_curb: bool = city.district_key(Vector2i(clampi(here.x / City.BLOCK, 0, City.BW - 1), clampi(here.y / City.BLOCK, 0, City.BH - 1))) in ["D"]
				Cars.mark_parking(Game, busy_curb)
				if busy_curb and CarTrouble.enabled(Game):
					msg += "No parking downtown: ticket in %d hours, tow in %d." % [int(Cars.TICKET_HOURS), int(Cars.TOW_HOURS)]
				_car.stop()
		elif Game.vehicle == "" and not Game.facts.has("parked") and _near_traffic():
			var jr := RandomNumberGenerator.new()
			jr.randomize()
			var tgt := _jack_target()
			msg = Cars.jack_kind(Game, str(tgt.kind), str(tgt.color), jr)
			if Game.vehicle != "":
				Audio.car_door()
				var wm := Cover.witness(Game, jr, "jack", 1.4 if _near_traffic() else 1.0)
				if wm != "":
					msg += " " + wm
		if msg != "":
			Game.news.emit(msg)
			Game.changed.emit()
		return
	if _input_busy():
		return
	if event is InputEventKey and event.pressed and not event.echo and event.physical_keycode == Keys.code("enter"):
		if not enter_nearby():
			_e_buffer = 0.5 # pressed a hair early: enter as soon as you reach a door
		return
	if event is InputEventMouseMotion:
		var t: Vector2i = view.tile_at(view.get_global_mouse_position())
		var pid := city.place_at(t)
		view.hover_place = pid
		var tip := ""
		if t.x >= 0 and t.y >= 0 and t.x < City.W and t.y < City.H - 2:
			var dist: Dictionary = city.district_at(t)
			var owner := " (%s turf)" % Game.FACTIONS[dist.faction].name if dist.faction != "" else ""
			tip = dist.name + owner
			if not Game.knows_district(city.district_key(Vector2i(t.x / City.BLOCK, t.y / City.BLOCK))):
				tip = "Unknown part of town"
			if pid != "":
				tip = city.places[pid].name + "  ·  " + tip + "  ·  shift-click: taxi"
			for id in City.STREET_PEOPLE:
				if City.STREET_PEOPLE[id] == t and Game.people[id].alive and not Missions.away(id):
					tip = Game.PEOPLE[id].name + "  ·  click to talk"
		_tip.text = tip
		_tip.position = event.position + Vector2(18, 18)
	elif event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		_menu.visible = false
		var t: Vector2i = view.tile_at(view.get_global_mouse_position())
		if event.ctrl_pressed:
			if t.x >= 0 and t.y >= 0 and t.x < City.W and t.y < City.H - 2:
				_set_waypoint(t)
			return
		if Input.is_key_pressed(KEY_SHIFT):
			_click_tile(t) # shift-click: taxi (drives the route for you)
		else:
			_click_waypoint(t)


## A plain left click sets a waypoint (a marker and an arrow); you drive there yourself. Click it again to clear it.
func _click_waypoint(t: Vector2i) -> void:
	for id in City.STREET_PEOPLE:
		if City.STREET_PEOPLE[id] == t and Game.people[id].alive and not Missions.away(id):
			_set_waypoint(t, Game.PEOPLE[id].name)
			return
	var pid := city.place_at(t)
	if pid == "":
		for id in city.places:
			if city.places[id].rect.grow(1).has_point(t):
				pid = id
				break
	if pid != "":
		_set_waypoint(city.places[pid].door, city.places[pid].name)
	elif t.x >= 0 and t.y >= 0 and t.x < City.W and t.y < City.H - 2:
		_set_waypoint(t)


## A left click on a map tile: talk to the person there, go to the place there, or drive to the road tile.
func _click_tile(t: Vector2i) -> void:
	for id in City.STREET_PEOPLE:
		if City.STREET_PEOPLE[id] == t and Game.people[id].alive and not Missions.away(id):
			_go(t + Vector2i.UP if city.is_road(t + Vector2i.UP) else t + Vector2i.DOWN, "talk:" + id)
			return
	var pid := city.place_at(t)
	if pid != "":
		_go(city.places[pid].door, "place:" + pid)
	elif city.is_road(t):
		_go(t, "")
	else:
		# a click on the sidewalk, awning or sign next to a building still counts as that building
		for id in city.places:
			if city.places[id].rect.grow(1).has_point(t):
				_go(city.places[id].door, "place:" + id)
				return
		# otherwise drive to the nearest street within a few tiles instead of ignoring the click
		for r in range(1, 4):
			for dy in range(-r, r + 1):
				for dx in range(-r, r + 1):
					if maxi(absi(dx), absi(dy)) == r and city.is_road(t + Vector2i(dx, dy)):
						_go(t + Vector2i(dx, dy), "")
						return


## The place whose door you are standing at (or one tile from), or "".
func nearby_place() -> String:
	var here: Vector2i = view.tile_at(view.player_pos)
	var best := ""
	var best_d := 99
	for id in city.places:
		var d: Vector2i = city.places[id].door
		var dist := maxi(absi(d.x - here.x), absi(d.y - here.y))
		if dist <= 1 and dist < best_d: # two doors side by side: the nearer one wins
			best = id
			best_d = dist
	return best


## The street person within about a tile and a half, or "".
func nearby_person() -> String:
	for id in City.STREET_PEOPLE:
		if Game.people[id].alive and not Missions.away(id) and view.player_pos.distance_to(view.tile_center(City.STREET_PEOPLE[id])) < 72.0:
			return id
	return ""


## The parked car you could get into (px distance), or false.
func parked_car_near() -> bool:
	if Game.vehicle != "" or not Game.facts.has("parked"):
		return false
	var pk: Dictionary = Game.facts.parked
	return view.player_pos.distance_to(Cars.parked_pos(pk, view)) < 110.0


## E: go inside the building you're at. Cancels any auto-drive first. Returns true if it opened one.
func enter_nearby() -> bool:
	var pid := nearby_place()
	if pid == "":
		var who := nearby_person()
		if who == "" or dialogue.visible:
			return false
		path.clear()
		arrive_action = ""
		dialogue.open(who)
		return true
	path.clear()
	arrive_action = ""
	_open_place(pid)
	return true


func _controls_line() -> String:
	return "%s%s%s%s drive (%s = handbrake drift).   %s: get in / out of your car.   %s: enter a door or talk.   Click a place: set a waypoint.   H = help." % [Keys.name_of("forward"), Keys.name_of("left"), Keys.name_of("back"), Keys.name_of("right"), Keys.name_of("handbrake"), Keys.name_of("vehicle"), Keys.name_of("enter")]


func _update_enter_hint(delta: float) -> void:
	if _e_buffer > 0.0:
		_e_buffer -= delta
		if not _busy() and not _cutscene and nearby_place() != "":
			_e_buffer = 0.0
			enter_nearby()
			return
	_hint_t -= delta
	if _hint_t > 0.0:
		return
	_hint_t = 0.15
	if _enter_hint == null:
		_enter_hint = Retro.label("", 20)
		_enter_hint.autowrap_mode = TextServer.AUTOWRAP_OFF # a zero-width anchored label wrapped one letter per line
		_enter_hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		_enter_hint.custom_minimum_size = Vector2(420, 0)
		_enter_hint.add_theme_color_override("font_outline_color", Color.BLACK)
		_enter_hint.add_theme_constant_override("outline_size", 6)
		_enter_hint.set_anchors_preset(Control.PRESET_CENTER_BOTTOM)
		_enter_hint.position.y -= 130
		_enter_hint.grow_horizontal = Control.GROW_DIRECTION_BOTH
		_tip.get_parent().add_child(_enter_hint)
	var pid := "" if _input_busy() else nearby_place()
	var who := "" if _input_busy() else nearby_person()
	if pid != "":
		_enter_hint.text = "%s: enter %s" % [Keys.name_of("enter"), city.places[pid].name]
	elif who != "":
		_enter_hint.text = "%s: talk to %s" % [Keys.name_of("enter"), Game.PEOPLE[who].name]
	elif not _input_busy() and Game.vehicle == "" and parked_car_near():
		_enter_hint.text = "%s: get in your %s" % [Keys.name_of("vehicle"), Cars.CARS[Game.facts.parked.id].name.to_lower()]
	else:
		_enter_hint.text = ""


func _go(to: Vector2i, action: String) -> void:
	var here: Vector2i = view.tile_at(view.player_pos) # mid-drive, start from where the car really is
	if city.is_road(here):
		Game.player_tile = here
	path = city.road_path(Game.player_tile, to)
	if path.is_empty() and Game.player_tile != to:
		arrive_action = "" # no route: stop, don't keep driving the old one
		hud.show_news("No road leads there from here.")
		return
	if not path.is_empty() and path[0] == Game.player_tile:
		path.pop_front()
	arrive_action = action
	cam.set("follow", true) # the camera rides along with a click-drive too
	# shift-click = taxi: pay by distance, the clock jumps, you're there (the lent car is slow on the big map)
	if Input.is_key_pressed(KEY_SHIFT) and path.size() > 4:
		var fare := 8 + path.size() / 3
		if Game.money >= fare:
			Game._cash(-fare, "Taxi")
			Audio.play_sfx("taxi_fare")
			var hours := path.size() * 0.01
			var last: Vector2i = path[-1]
			path.clear()
			var dname := "downtown"
			var near := city.place_at(last)
			if near != "":
				dname = city.places[near].name
			_cutscene = true
			await Rides.play_ride(Game, self, "taxi", dname) # skippable; the clock moves either way
			_cutscene = false
			Game.pass_time(hours)
			Game.player_tile = last
			view.player_pos = view.tile_center(last)
			Game.explore(city.district_key(Vector2i(clampi(last.x / City.BLOCK, 0, City.BW - 1), clampi(last.y / City.BLOCK, 0, City.BH - 1))))
			hud.show_news("Taxi: $%s. The driver talked about his ex-wife the whole way." % Retro.fmt(int(fare)))
		else:
			hud.show_news("Not enough cash for a taxi ($%s). Driving it is." % Retro.fmt(int(fare)))
	if path.is_empty():
		_arrive()


func _arrive() -> void:
	var a := arrive_action
	arrive_action = ""
	if a.begins_with("talk:"):
		dialogue.open(a.substr(5))
	elif a.begins_with("place:"):
		_open_place(a.substr(6))


## Subway or bus: pay, fade out, come up at the other stop with the clock moved on. Your car stays put.
func _ride(from_id: String, to_id: String) -> void:
	var q: Dictionary = city.ride_cost(from_id, to_id)
	var line: String = "bus" if city.places[to_id].station == "bus" or city.places[from_id].station == "bus" else "subway"
	Game._cash(-int(q.fare), "Fare (%s)" % line)
	Audio.play_sfx("bus_travel" if line == "bus" else "taxi_fare")
	await _travel(to_id, float(q.hours), "transit", "You rode the %s to %s (%d min, $%s)." % [line, city.places[to_id].name, int(q.hours * 60), Retro.fmt(int(q.fare))])


## Phone taxi (Services app): already paid, so just fade, move you, and show the line.
func _taxi(to_id: String) -> void:
	await ride_along(to_id, "", [])


## You are the passenger: someone else drives, the camera follows the car through the real city and
## they talk (captions, no interruption of any controls). Space or Esc skips ahead. lines: [[speaker, text], ...]
func ride_along(to_id: String, driver: String, lines: Array) -> void:
	var door: Vector2i = city.places[to_id].door
	var here: Vector2i = view.tile_at(view.player_pos)
	if city.is_road(here):
		Game.player_tile = here
	var route: Array = city.road_path(Game.player_tile, door)
	path.clear()
	arrive_action = ""
	if route.size() < 3:
		Game.player_tile = door
		view.player_pos = view.tile_center(door)
		return
	if lines.is_empty():
		lines = RideTalk.lines(driver, Game)
	var who: String = "Driver" if driver == "" or not Game.PEOPLE.has(driver) else str(Game.PEOPLE[driver].name).split(" ")[0]
	_cutscene = true
	_pursuit.reset() # a lift is not a getaway: the cops do not follow the cab
	_car.stop()
	var saved: String = Game.vehicle
	Game.vehicle = "sedan"
	var layer := CanvasLayer.new()
	layer.layer = 55
	add_child(layer)
	var cap := Label.new()
	cap.set_anchors_preset(Control.PRESET_BOTTOM_WIDE)
	cap.offset_top = -90
	cap.offset_bottom = -30
	cap.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	cap.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	cap.add_theme_font_size_override("font_size", 20)
	cap.add_theme_color_override("font_color", Color("f1ede4"))
	cap.add_theme_color_override("font_outline_color", Color.BLACK)
	cap.add_theme_constant_override("outline_size", 6)
	layer.add_child(cap)
	var step := maxi(1, route.size() / (lines.size() + 1))
	var li := 0
	var skip := false
	for i in route.size():
		if i > 0 and i % step == 0 and li < lines.size():
			var ln: Array = lines[li]
			cap.text = "%s: %s" % [who if ln[0] == "d" else "You", ln[1]]
			li += 1
		var tgt: Vector2 = view.tile_center(route[i])
		if tgt != view.player_pos:
			view.player_dir = (tgt - view.player_pos).normalized()
		while view.player_pos.distance_to(tgt) > 1.0 and not skip:
			view.player_pos = view.player_pos.move_toward(tgt, 4.0 * 48.0 * get_process_delta_time())
			cam.set("follow_pos", view.player_pos)
			if Input.is_key_pressed(KEY_SPACE) or Input.is_key_pressed(KEY_ESCAPE):
				skip = true
			await get_tree().process_frame
		Game.pass_time(0.03)
		Game.player_tile = route[i]
		if skip:
			break
	Game.player_tile = door
	view.player_pos = view.tile_center(door)
	Game.explore(city.district_key(Vector2i(clampi(door.x / City.BLOCK, 0, City.BW - 1), clampi(door.y / City.BLOCK, 0, City.BH - 1))))
	Game.vehicle = saved
	_car.pos = view.player_pos
	_car.stop()
	layer.queue_free()
	_cutscene = false
	hud.show_news("%s drops you at %s." % [who, city.places[to_id].name])


## M: the business city map (scripts/ui/map_screen.gd). Returns true when it opened.
func open_map() -> bool:
	if _busy() or _pursuit.active() or get_tree().paused or get_tree().get_first_node_in_group("map_screen") != null:
		return false
	if Game.vehicle != "" and _car.velocity_world.length() > 90.0:
		hud.show_news("Slow down first: pull over to look at the map.")
		return true
	_menu.visible = false
	var m := MapScreen.open(self, city)
	m.add_to_group("map_screen")
	m.arrived.connect(_on_map_arrived)
	return true


func _on_map_arrived(pid: String, hours: float, news: String, ref: Array) -> void:
	path.clear()
	arrive_action = ""
	_car.stop()
	var door: Vector2i = city.places[pid].door
	Game.pass_time(hours)
	Game.player_tile = door
	view.player_pos = view.tile_center(door)
	_car.pos = view.player_pos
	cam.position = view.player_pos
	Game.explore(city.district_key(Vector2i(clampi(door.x / City.BLOCK, 0, City.BW - 1), clampi(door.y / City.BLOCK, 0, City.BH - 1))))
	hud.show_news(news)
	var room := MapTravel.interior_for(ref)
	if room != "":
		Game.location = room
		Audio.door_open()
		Iris.go(get_tree(), INTERIOR_SCENE)
		return
	_open_place(pid)


func _travel(to_id: String, hours: float, kind: String, news: String) -> void:
	path.clear()
	arrive_action = ""
	_cutscene = true
	await Rides.play_ride(Game, self, kind, city.places[to_id].name) # cab, lift or train: skippable, ends on black
	var layer := CanvasLayer.new()
	layer.layer = 60
	add_child(layer)
	var fade := ColorRect.new()
	fade.color = Color(0, 0, 0, 1)
	fade.set_anchors_preset(Control.PRESET_FULL_RECT)
	fade.mouse_filter = Control.MOUSE_FILTER_STOP
	layer.add_child(fade)
	var door: Vector2i = city.places[to_id].door
	Game.pass_time(hours)
	Game.player_tile = door
	view.player_pos = view.tile_center(door)
	Game.explore(city.district_key(Vector2i(door.x / City.BLOCK, door.y / City.BLOCK)))
	cam.position = view.player_pos
	await get_tree().create_timer(0.3).timeout
	var tw2 := create_tween()
	tw2.tween_property(fade, "color:a", 0.0, 0.5)
	await tw2.finished
	layer.queue_free()
	_cutscene = false
	hud.show_news(news)


func _open_place(pid: String) -> void:
	var haul_msg := Cars.haul_deliver(Game, pid)
	if haul_msg != "":
		Game.news.emit(haul_msg)
		Game.changed.emit()
	if Game.is_perro() and Missions.on_place(pid): # this is where the mission sent you
		if Game.location != "":
			Audio.door_open()
			Iris.go(get_tree(), INTERIOR_SCENE)
		return
	var p: Dictionary = city.places[pid]
	for c in _menu.get_children():
		c.queue_free()
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 8)
	col.custom_minimum_size = Vector2(300, 0)
	_menu.add_child(col)
	col.add_child(Retro.label(p.name, 24, Retro.EDGE, true))
	if p.faction != "":
		var f: Dictionary = Game.FACTIONS[p.faction]
		col.add_child(Retro.label("%s turf  ·  %s" % [f.name, Game.stance(Game.reps[p.faction])], 15, Color(f.color).lightened(0.2)))
	var memory := StreetEvents.shop_line(Game, pid) if Game.is_perro() else ""
	var prot := TurfLife.protection_line(city.district_key(Vector2i(city.places[pid].rect.position) / City.BLOCK))
	if prot != "":
		col.add_child(Retro.label(prot, 13, Retro.EDGE))
	if memory != "":
		col.add_child(Retro.label(memory, 14, Retro.EDGE))
	var any := false
	var wpb := Retro.button("Set waypoint here", 280)
	wpb.pressed.connect(func():
		_menu.visible = false
		_set_waypoint(p.door, p.name))
	col.add_child(wpb)
	if p.interior != "":
		any = true
		var b := Retro.button("Go inside", 280)
		b.pressed.connect(func():
			Game.location = Missions.interior_of(pid, p.interior)
			Audio.door_open()
			Iris.go(get_tree(), INTERIOR_SCENE))
		col.add_child(b)
	for id in p.people:
		if not Game.people[id].alive:
			continue
		any = true
		var b := Retro.button("Talk to %s" % Game.PEOPLE[id].name, 280)
		b.pressed.connect(func():
			_menu.visible = false
			dialogue.open(id))
		col.add_child(b)
	if pid == Boats.MARINA:
		any = true
		var mb := Retro.button("Browse boats", 280)
		mb.pressed.connect(func():
			_menu.visible = false
			ShopPanel.open_marina(self))
		col.add_child(mb)
	var extra_rooms := []
	if pid == "lucia" and Game.gang == "romano" and Game.story >= 12:
		extra_rooms.append(["Sunday dinner with the family", "sunday_dinner"])
	if pid == "docks" and Game.gang == "romano" and Game.people.values().any(func(x): return not x.alive):
		extra_rooms.append(["Visit the Wall of the Fallen", "wall"])
	for er in extra_rooms:
		any = true
		var b := Retro.button(er[0], 280)
		var room_id: String = er[1]
		b.pressed.connect(func():
			Game.location = room_id
			Audio.door_open()
			Iris.go(get_tree(), INTERIOR_SCENE))
		col.add_child(b)
	if p.station != "":
		any = true
		col.add_child(Retro.label("%s. Pick a stop." % ("The bus" if p.station == "bus" else "The subway"), 15, Retro.DIM))
		for other in city.stations():
			var dk: String = city.district_key(Vector2i(city.places[other].rect.position) / City.BLOCK)
			if other == pid or not Game.knows_district(dk):
				continue
			var q: Dictionary = city.ride_cost(pid, other)
			var rb := Retro.button("%s  ($%s, %d min)" % [city.places[other].name, Retro.fmt(int(q.fare)), int(q.hours * 60)], 280)
			rb.disabled = Game.money < q.fare
			var to_id: String = other
			rb.pressed.connect(func():
				_menu.visible = false
				_ride(pid, to_id))
			col.add_child(rb)
	if Game.facts.has("biz") and not PerroBiz.quiet(Game.facts.biz):
		var wb: Dictionary = Game.facts.biz
		var di: int = Warehouses.depot_at(wb, pid)
		if di >= 0:
			any = true
			var dp: Dictionary = Warehouses.depots(wb)[di]
			col.add_child(Retro.label("Your depot: %d staff, %.1f pallets a day, morale %d." % [Warehouses.slots_used(dp), Warehouses.depot_pallets(wb, dp), roundi(float(Warehouses.st(wb)["morale"]))], 14, Retro.EDGE))
			var enter := Retro.button("Walk the depot floor", 280)
			enter.pressed.connect(func():
				Game.location = "depot_%d" % di
				Audio.door_open()
				Iris.go(get_tree(), INTERIOR_SCENE))
			col.add_child(enter)
			var send := Retro.button("Send the manager round", 280)
			send.pressed.connect(func():
				_menu.visible = false
				Game.news.emit(Warehouses.dispatch(wb, Game, di)))
			col.add_child(send)
			var bizb := Retro.button("Staff, shifts and guards", 280)
			bizb.pressed.connect(func():
				_menu.visible = false
				biz.tab = "depots"
				biz.open())
			col.add_child(bizb)
		elif Warehouses.available(wb) and Warehouses.next_place(wb) == pid:
			any = true
			var nd: Dictionary = Warehouses.DEPOTS[Warehouses.count(wb)]
			var buyb := Retro.button("Buy as your next depot ($%s)" % Retro.fmt(int(nd["price"])), 280)
			buyb.pressed.connect(func():
				_menu.visible = false
				Game.news.emit(Warehouses.buy_depot(wb, Game))
				Game.changed.emit())
			col.add_child(buyb)
	if pid == "home" and Game.facts.has("hideout"):
		any = true
		var hb := Retro.button("Go inside the hideout", 280)
		hb.pressed.connect(func():
			Game.location = "hideout_" + (str(Business.storage(Game.facts.biz).id) if Game.facts.has("biz") else str(Game.facts.hideout))
			Audio.door_open()
			Iris.go(get_tree(), INTERIOR_SCENE))
		col.add_child(hb)
	if pid == "home" and Game.facts.has("biz"):
		for pr in [["beach_house", "Drive down to the beach house"], ["mansion", "Go up to the hilltop mansion"]]:
			if not Lifestyle.owned(Game, pr[0]):
				continue
			var pid2: String = pr[0]
			var pb := Retro.button(pr[1], 280)
			pb.pressed.connect(func():
				Game.location = pid2
				Audio.door_open()
				Iris.go(get_tree(), INTERIOR_SCENE))
			col.add_child(pb)
		for sid in Sites.owned(Game.facts.biz):
			var sidd: String = sid
			var sb := Retro.button("Visit the " + Sites.SITES[sid].name.to_lower(), 280)
			sb.pressed.connect(func():
				Game.location = "site_" + sidd
				Audio.door_open()
				Iris.go(get_tree(), INTERIOR_SCENE))
			col.add_child(sb)
	if pid == "home" and Game.facts.has("biz"):
		for fid in Fronts.owned(Game.facts.biz):
			if fid == "nightclub":
				continue # the nightclub has its own place (club workers)
			var ffid: String = fid
			var fb := Retro.button("Visit %s" % str(Fronts.st(Game.facts.biz).fronts[fid].name), 280)
			fb.pressed.connect(func():
				Game.location = "front_" + ffid
				Audio.door_open()
				get_tree().change_scene_to_file(INTERIOR_SCENE))
			col.add_child(fb)
	if pid == "home" and not Hiring.roster(Game).is_empty():
		col.add_child(Retro.label("Your people:\n" + "\n".join(Hiring.roster(Game)), 15, Retro.DIM))
	if pid == "home" and Game.facts.has("biz"):
		var bb := Retro.button("Run the business", 280)
		bb.pressed.connect(func():
			_menu.visible = false
			biz.open())
		col.add_child(bb)
	if pid == "home":
		any = true
		var b := Retro.button("Sleep until morning", 280)
		b.pressed.connect(func():
			_menu.visible = false
			var msg: String = await SleepCutscene.play(self)
			await Newspaper.play(self)
			hud.show_news(msg))
		col.add_child(b)
	if not any:
		col.add_child(Retro.label("Nobody here wants to talk to you. Yet.", 16, Retro.DIM))
	var close := Retro.button("Close", 280)
	close.pressed.connect(func(): _menu.visible = false)
	col.add_child(close)
	_menu.visible = true
	_menu.size = Vector2.ZERO
	await get_tree().process_frame
	if not is_inside_tree():
		return # a mission scene took the map away while the menu was opening
	_menu.size = _menu.get_combined_minimum_size()
	var vp := get_viewport().get_visible_rect().size
	_menu.position = Vector2(vp.x - _menu.size.x - 24, vp.y / 2 - _menu.size.y / 2)
	Audio.ui_open()


var _thrown_t := 0.0
var _throw_body: Dictionary = {}
var _walker_cd := 0.0


## A hard crash flings the rider off a bike, or the driver through the windscreen of a car at ejection speed.
func _maybe_throw(closing: float) -> void:
	if _thrown_t > 0.0 or not Ragdoll.thrown(Game, Game.vehicle, closing):
		return
	var bike := Ragdoll.is_bike(Game.vehicle)
	var fwd := Vector2.from_angle(_car.heading) * (1.0 if _car.speed >= 0.0 else -1.0)
	_throw_body = view.ragdolls.launch(_car.pos, fwd * minf(closing * 0.9, 460.0), PixelPerson.look_for("player"), "rider")
	view.player_hidden = true
	_thrown_t = 2.2 if bike else 1.8
	Crash.injure(Game, Ragdoll.thrown_injury(closing, bike))
	Audio.body_fall()
	Game.news.emit("You are thrown off the bike!" if bike else "You are thrown from the car!")


func _end_throw() -> void:
	view.player_hidden = false
	if not _throw_body.is_empty():
		_throw_body["hide"] = true
		_throw_body = {}


## Driving into walkers knocks them down (they lie a few seconds, then get up). No one dies; the cops do not like it.
func _hit_walkers(delta: float) -> void:
	_walker_cd -= delta
	if _walker_cd > 0.0 or not Ragdoll.walker_hit(_car.speed):
		return
	var fwd := Vector2.from_angle(_car.heading) * (1.0 if _car.speed >= 0.0 else -1.0)
	var hit: Array = view._life.knock_down(_car.pos + fwd * 8.0, 17.0)
	if hit.is_empty():
		return
	_walker_cd = 0.25
	for h in hit:
		view.ragdolls.launch(h.pos, Ragdoll.car_hit_velocity(_car.velocity_world, _car.pos, h.pos, Cars.weight(Game.vehicle)), h.look)
	Audio.body_fall()
	_car.apply_impulse(_car.velocity_world * 0.85, 0.0)
	view._life.gawk([_car.pos], 150.0)
	if Game.facts.get("biz", null) is Dictionary and Game.facts.biz.has("heat"):
		Game.facts.biz.heat = minf(100.0, float(Game.facts.biz.heat) + 3.0 * hit.size())
	Game.news.emit("You knocked down %s!" % ("a pedestrian" if hit.size() == 1 else "%d pedestrians" % hit.size()))


## Damage, injury, sound and bystanders for one impact (closing speed in px/s); the same rules for walls and cars.
var _cover_rng := RandomNumberGenerator.new()
func _report_crash(closing: float, what: String, at: Vector2) -> void:
	Juice.shake(closing / 260.0)
	view.add_sparks(at, (at - view.player_pos).normalized() if at != view.player_pos else Vector2.UP, closing / 200.0)
	if closing > 120.0:
		Juice.hitstop(0.05)
	if Game.vehicle == "" or not Cars.CARS.has(Game.vehicle):
		return
	var was := Crash.state(Cars.damage(Game, Game.vehicle))
	Cars.hit(Game, Game.vehicle, Crash.damage_for(closing)) # Cars.hit halves it for an armoured car
	var armored: bool = Cars.has_mod(Game, Game.vehicle, "armor")
	var hurt := Crash.injury_for(closing, armored)
	Crash.injure(Game, hurt)
	Audio.tire_screech()
	var st := Crash.state(Cars.damage(Game, Game.vehicle))
	if st in ["smoking", "wrecked"]:
		Audio.glass_break()
	if hurt > 0.0:
		Audio.body_fall()
	_maybe_throw(closing)
	view.add_skid(at, Vector2.from_angle(_car.heading), 0.8, true)
	view._life.gawk([at], 170.0) # walkers stop and stare at the noise
	var nm: String = Cars.CARS[Game.vehicle].name.to_lower()
	var msg := "Crunch! Your %s hit a %s (%d%% damage)." % [nm, what, int(Cars.damage(Game, Game.vehicle))]
	if st != was and st != "clean":
		msg += {"dented": " It is dented.", "smoking": " It is smoking.", "wrecked": " It is a wreck."}.get(st, "")
	var cw := Cover.witness(Game, _cover_rng, "crash", clampf(closing / 220.0, 0.3, 2.0))
	if cw != "":
		msg += " " + cw
	if hurt >= 20.0:
		msg += " You are badly hurt."
	elif hurt > 0.0:
		msg += " You are shaken up."
	Game.news.emit(msg)


## Driving into moving traffic: momentum is exchanged by mass, you take damage and a spin, and the other car is shoved and stalls.
var _crash_cd := 0.0
func _crash_check() -> void:
	_crash_cd -= get_process_delta_time()
	if Game.vehicle == "" or not Cars.CARS.has(Game.vehicle):
		return
	var hits: Dictionary = view.ai_hits()   # cops ramming, gang cars shooting from the side
	if hits.rams > 0 or hits.shots > 0:
		Cars.hit(Game, Game.vehicle, 10.0 * hits.rams / maxf(1.0, Cars.weight(Game.vehicle)))
		Cars.shot(Game, Game.vehicle, 4.0 * hits.shots)
		_throttle = minf(_throttle, 0.4)
		Audio.tire_screech()
		Juice.shake(0.35 if hits.rams > 0 else 0.2)
		Game.news.emit("%s! Your %s is taking damage (%d%%)." % ["A cop rams you" if hits.rams > 0 else "Shots from a rival car", Cars.CARS[Game.vehicle].name.to_lower(), int(Cars.damage(Game, Game.vehicle))])
	if _crash_cd > 0.0:
		return
	var free: bool = path.is_empty()
	var vp: Vector2 = _car.velocity_world if free else view.player_dir * 90.0
	for car in view._cars:
		var p: Vector2 = TrafficAI.pos(car)
		var off: Vector2 = view.player_pos - p
		if off.length() >= 20.0 or off == Vector2.ZERO:
			continue
		var axis := Vector2.RIGHT if car.h else Vector2.DOWN
		var vt: Vector2 = axis * car.dir * (0.0 if car.get("stun", 0.0) > 0.0 else car.speed) + axis * car.get("push", 0.0)
		var n: Vector2 = off.normalized()
		var mine := 1.15 if Cars.has_mod(Game, Game.vehicle, "armor") else 1.0
		var r := Crash.exchange(vp, mine, vt, Crash.mass_of(car.kind), n)
		if r.closing < 25.0:
			continue
		_crash_cd = 0.6
		_throttle = 0.2
		if free:
			_car.apply_impulse(r.va, Crash.spin_kick(_car.heading, n, r.closing) * 0.8)
			_car.nudge(n * (20.0 - off.length()))
		car.push = (r.vb as Vector2).dot(axis)
		car.stun = 2.5 + r.closing / 40.0
		car.dmg = float(car.get("dmg", 0.0)) + Crash.damage_for(r.closing) * 0.8
		_report_crash(r.closing, "%s" % car.kind, p)
		return


## The street car J takes: nearest moving or parked car (within 40 / 60 px). It leaves the street.
## Returns {kind, color hex}; kind "sedan" if none (only when called without a car near).
func _jack_target() -> Dictionary:
	var best := -1
	var best_d := 40.0
	for i in view._cars.size():
		var car: Dictionary = view._cars[i]
		if car.get("gang", false) or car.get("cop", false):
			continue
		var d := TrafficAI.pos(car).distance_to(view.player_pos)
		if d < best_d:
			best_d = d
			best = i
	if best >= 0:
		var c: Dictionary = view._cars[best]
		view._cars.remove_at(best)
		return {"kind": str(c.kind), "color": Color(c.color).to_html(false)}
	var pl: Array = view._life.parked
	var bp := -1
	var bpd := 60.0
	for i in pl.size():
		var d: float = pl[i].pos.distance_to(view.player_pos)
		if d < bpd:
			bpd = d
			bp = i
	if bp >= 0:
		var c: Dictionary = pl[bp]
		pl.remove_at(bp)
		return {"kind": str(c.kind), "color": Color(c.color).to_html(false)}
	return {"kind": "sedan", "color": ""}


func _near_traffic() -> bool:
	for c in view._life.parked:
		if c.pos.distance_to(view.player_pos) < 60.0:
			return true
	return _near_moving_traffic()


func _near_moving_traffic() -> bool:
	for car in view._cars:
		if car.get("gang", false) or car.get("cop", false):
			continue # same rule as _jack_target: you cannot jack a police or gang car, and J must not hand out a free sedan
		var p: Vector2 = TrafficAI.pos(car)
		if p.distance_to(view.player_pos) < 40.0:
			return true
	return false


## Cones, bins and fences along the kerb: drive through them and they fly (scripts/world/street_props.gd).
func _smash_props() -> void:
	if absf(_car.speed) < 40.0:
		return
	var hit := StreetProps.smash(view.street_props, _car.pos, _car.velocity_world)
	if hit.is_empty():
		return
	Audio.prop_smash(hit.kind, 0.0)
	_car.velocity_world *= StreetProps.drag(hit.kind)
	_car.speed = _car.velocity_world.dot(Vector2.from_angle(_car.heading))
	view.add_skid(_car.pos, Vector2.from_angle(_car.heading), 0.15, false)
	view._life.gawk([_car.pos], 120.0)
