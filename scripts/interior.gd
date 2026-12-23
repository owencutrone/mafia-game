extends Node2D
## Inside a building: walk around in real time and talk to people.
## Walk with WASD. Stand next to a person and press E (or click them) to talk.
## Walk out through the door (the red mat) to go back to the city map.

const SPEED := 190.0
const CITY_SCENE := "res://scenes/city.tscn"

var room: Dictionary
var view: Node2D
var hud: Hud
var dialogue: DialogueBox
var pause: PauseMenu
var astar := AStarGrid2D.new()
var path: Array = []
var pending_talk := ""
var _intro: Control
var _step_t := 0.0
var casino: CasinoPanel # only in the casino room (scripts/ui/casino_panel.gd)
var _leaving := false
var actors: Actors


func _ready() -> void:
	Game.autosave() # a calm moment: you just arrived
	var depot_i: int = int(Game.location.substr(6)) if Game.location.begins_with("depot_") and Game.location.substr(6).is_valid_int() else -1
	if depot_i >= 0 and (not Game.facts.has("biz") or depot_i >= Warehouses.count(Game.facts.biz)):
		depot_i = -1
		Game.location = "" # a depot you no longer own
	if depot_i < 0 and not Interiors.ROOMS.has(Game.location): # opened directly, or a bad save: go to the city
		Game.location = ""
		get_tree().change_scene_to_file.call_deferred(CITY_SCENE)
		return
	room = DepotRooms.room(depot_i, Game) if depot_i >= 0 else Interiors.ROOMS[Game.location].duplicate()
	if Game.location == "apartment": # whatever you bought at Marconi's shows up here
		room.furniture = room.furniture.duplicate()
		for e in Shops.apartment_extras(Game):
			room.furniture.append([e[0], e[1]])
	room.people = Schedule.people_in(Game.location, Game) # who is here today (scripts/world/schedule.gd)
	if Game.is_perro():
		Missions.place_people(room, Game.location)
		if room.people.has("edie"):
			Audio.edie_motif() # Mama Edie is on screen
	room.extras = Schedule.extras_in(Game.location, Game) # crowd depends on day and hour
	if depot_i >= 0: # your own depot: the crowd is your payroll
		room.extras = DepotRooms.room(depot_i, Game).extras
	if Game.location.begins_with("front_"): # your own front: its sign, its staff and regulars stand around
		room = FrontRooms.fill(room, Game.location.substr(6), Game)
	if Game.location == "funeral_home" and not Rites.unburied(Game).is_empty(): # the photo by the coffin is whoever died last
		var wp: Array = room.wall_props.duplicate(true)
		for w in wp:
			if str(w[1]).begins_with("photo:"):
				w[1] = "photo:" + str(Rites.unburied(Game)[-1])
				break
		room.wall_props = wp
	view = load("res://scripts/view/interior_view.gd").new()
	view.room = room
	add_child(view)
	var grade := CityGrade.new() # same soft look as the street: cool shadows, warm lights, vignette (tilt-shift and bloom drop out on Low graphics)
	add_child(grade)
	grade.update(19.0, 0.35, 0.0)
	var cam := Camera2D.new()
	cam.position = Vector2(room.size) * 24.0
	add_child(cam)
	var tall: float = RoomShell.head(room) + RoomShell.CAP if room.get("art", "") in ["home", "biz"] else 0.0 # the tall walls need room above
	cam.zoom = Vector2.ONE * minf(1.6, minf(1500.0 / (room.size.x * 48.0), 670.0 / (room.size.y * 48.0 + tall)))
	cam.position.y -= tall / 2.0
	cam.position.y -= 85.0 / cam.zoom.y # sit the room below the job card, above the hint line (the HUD's top-left card is ~200px tall)
	_build_grid()
	view.player_pos = view.tile_center(room.spawn)
	if not Game.location in Schedule.SCRIPTED_ROOMS: # people go about their business (scripts/world/actors.gd)
		actors = Actors.new(room, astar)
		view.actors = actors
	hud = Hud.new()
	add_child(hud)
	Coach.once.call_deferred("room", hud)
	hud.hint.text = "%s   ·   WASD to walk, E next to a person (or a bed, safe, coffin or desk) to use it. Walk out the door to leave." % room.name
	hud.objective = func(): return Waypoint.room_lines(room, view.player_pos, view.person_px)
	hud.arrows.provider = _arrow_targets
	hud.menu_pressed.connect(func(): pause.open())
	hud.phone_pressed.connect(func(): pause.open_phone())
	var phone := Phone.new()
	phone.allow_calls = false # calls only ring on the city map; texts still arrive
	add_child(phone)
	dialogue = DialogueBox.new()
	add_child(dialogue)
	dialogue.closed.connect(_refresh_target)
	pause = PauseMenu.new()
	add_child(pause)
	if Game.location == "casino":
		var cl := CanvasLayer.new()
		cl.layer = 20
		add_child(cl)
		casino = CasinoPanel.new()
		cl.add_child(casino)
		hud.hint.text += "   ·   Walk up to a slot machine or table and press E (or G) to gamble. Open all hours."
		hud.show_news("The Golden Horseshoe never closes. Walk up to a machine or table and press E.")
	if Game.is_perro():
		Game.changed.connect(_refresh_target)
		add_child(MissionDriver.new())
		Missions.arrived(str(room.get("place", "")), Game.location) # stepping into the asked-for room counts at once, even if you walk straight back out
	_refresh_target()
	Audio.set_district("")
	Audio.room_tone(_tone_for(Game.location, room))
	tree_exiting.connect(Audio.room_tone_off)
	if Game.story == 0 and not Game.facts.has("intro_seen"):
		_show_intro()


func save_game() -> bool:
	return Game.save_game()


func _build_grid() -> void:
	astar.region = Rect2i(Vector2i.ZERO, room.size)
	astar.cell_size = Vector2(48, 48)
	astar.diagonal_mode = AStarGrid2D.DIAGONAL_MODE_ONLY_IF_NO_OBSTACLES
	astar.update()
	for y in room.size.y:
		for x in room.size.x:
			if x == 0 or y == 0 or x == room.size.x - 1 or y == room.size.y - 1:
				astar.set_point_solid(Vector2i(x, y), Vector2i(x, y) != room.exit)
	for f in room.furniture:
		var r: Rect2i = f[0]
		for y in range(r.position.y, r.end.y):
			for x in range(r.position.x, r.end.x):
				astar.set_point_solid(Vector2i(x, y))
	for e in room.extras:
		astar.set_point_solid(e[0])
	for id in room.people:
		if Game.people[id].alive:
			astar.set_point_solid(room.people[id])


## Arrow in the room: to the person you need, or to the door when the job is somewhere else.
func _arrow_targets() -> Array:
	var place: String = Game.job.get("place", "")
	if place == "":
		return []
	var person: String = Game.job.get("person", "")
	if place == room.place:
		if person != "" and room.people.has(person):
			return [{"world": view.person_px(person), "color": Waypoint.JOB_COL, "label": Game.person_name(person)}]
		return []
	return [{"world": view.tile_center(room.exit), "color": Waypoint.JOB_COL, "label": "Exit"}]


func _refresh_target() -> void:
	view.exit_hint = Game.job.get("place", "") != "" and Game.job.get("place", "") != room.place
	view.target_person = Game.job.person if Game.job.get("place", "") == room.place and room.people.has(Game.job.get("person", "")) else ""


func _busy() -> bool:
	return dialogue.visible or pause.visible or _intro != null or (casino != null and casino.visible)


func _tile_of(p: Vector2) -> Vector2i:
	return Vector2i(floori(p.x / 48.0), floori(p.y / 48.0))


func _person_at(world: Vector2) -> String:
	for id in room.people:
		if Game.people[id].alive and view.person_px(id).distance_to(world) < 28:
			return id
	return ""


func _unhandled_input(event: InputEvent) -> void:
	if casino != null and event is InputEventKey and event.pressed and not event.echo and event.keycode == KEY_G and not dialogue.visible:
		if casino.visible:
			casino._close()
		else:
			casino.open()
		return
	if _busy():
		return
	if casino != null and event is InputEventKey and event.pressed and not event.echo and event.keycode in [KEY_E, KEY_SPACE, KEY_ENTER]:
		var game := _casino_game_near()
		if game != "":
			casino.open(game)
			return
	if event is InputEventMouseMotion:
		view.hover_person = _person_at(view.get_global_mouse_position())
	elif event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		# walking is WASD only; clicking a person just talks if you are standing next to them
		var who := _person_at(view.get_global_mouse_position())
		if who != "" and _is_adjacent(who):
			_talk(who)
	elif event is InputEventKey and event.pressed and not event.echo and event.keycode in [KEY_E, KEY_SPACE, KEY_ENTER]:
		for id in room.people:
			if Game.people[id].alive and _is_adjacent(id):
				_talk(id)
				return
		var kind := _prop_near()
		if kind != "":
			_prop_menu(kind)


## Talk to someone; the stadium cousin mission (scripts/world/stadium_job.gd) may take over first.
func _talk(id: String) -> void:
	if Game.is_perro() and Missions.on_talk(id): # the mission takes it from here
		return
	if StadiumJob.wants(id):
		_intro = Control.new() # blocks walking while the scene plays
		await StadiumJob.talk(self, id)
		_intro.queue_free()
		_intro = null
		return
	if EndgameChains.wants(id): # The Skyline and The Candidate (scripts/world/endgame_chains.gd)
		_intro = Control.new()
		await EndgameChains.talk(self, id)
		_intro.queue_free()
		_intro = null
		return
	dialogue.open(id)


## Furniture next to you that does something (bed, safe, coffin, altar, front desk).
## Casino: which game the machine or table next to you plays ("" if none).
func _casino_game_near() -> String:
	var me := _tile_of(view.player_pos)
	for f in room.furniture:
		var r: Rect2i = f[0]
		if not r.grow(1).has_point(me):
			continue
		match str(f[1]):
			"slots": return "slots"
			"bar": return "lou"
			"pokertable": return "poker" if r.position.y >= 8 or r.position.x == 12 else "floor"
	return ""


func _prop_near() -> String:
	var me := _tile_of(view.player_pos)
	for f in room.furniture:
		var r: Rect2i = f[0]
		if not str(f[1]) in ["bed", "safe", "coffin", "altar", "counter", "register"] and SideGames.station(str(f[1]), Game.location) == "":
			continue
		if r.grow(1).has_point(me):
			return str(f[1])
	return ""


func _prop_menu(kind: String) -> void:
	var side := SideGames.station(kind, Game.location) # darts, pool, dice, bag, stove, barber chair (scripts/world/side_games.gd)
	if side != "":
		_intro = Control.new() # blocks walking while the game plays
		var line: String = await SideGames.run(self, side)
		_intro.queue_free()
		_intro = null
		if line != "":
			hud.show_news(line)
		return
	if kind == "register" and room.has("life"): # a Life place: the counter opens that Life tab (Lifestyle.CATS)
		ShopPanel.open_life(self, str(room.life))
		return
	if kind == "register" and room.has("shop"):
		if str(room.shop) == "cars":
			ShopPanel.open_cars(self, false)
		else:
			ShopPanel.open_store(self, str(room.shop))
		return
	var acts: Array = Rites.actions(kind, Game.location, Game)
	if acts.is_empty():
		return
	var cl := CanvasLayer.new()
	cl.layer = 25
	add_child(cl)
	var center := CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	cl.add_child(center)
	var p := Retro.panel()
	center.add_child(p)
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 8)
	p.add_child(col)
	_intro = center # blocks walking while the menu is open
	for a in acts:
		var id: String = a[1]
		var b := Retro.button(str(a[0]), 380)
		b.pressed.connect(func():
			cl.queue_free()
			_intro = null
			var msg := ""
			if id == "sleep":
				msg = await SleepCutscene.play(self)
				await Newspaper.play(self)
			else:
				msg = Rites.do(id, Game)
			hud.show_news(msg))
		col.add_child(b)
	var close := Retro.button("Never mind", 380)
	close.pressed.connect(func():
		cl.queue_free()
		_intro = null)
	col.add_child(close)


func _is_adjacent(id: String) -> bool:
	var at: Vector2i = room.people[id]
	var me := _tile_of(view.player_pos)
	return maxi(absi(me.x - at.x), absi(me.y - at.y)) <= 1


func _walk_to(t: Vector2i) -> void:
	if not astar.is_in_boundsv(t) or astar.is_point_solid(t):
		return
	var from := _tile_of(view.player_pos)
	path = Array(astar.get_point_path(from, t))
	if not path.is_empty():
		path.pop_front()
		path = path.map(func(p): return p + Vector2(24, 24))


func _walk_to_person(id: String) -> void:
	var at: Vector2i = room.people[id]
	var me := _tile_of(view.player_pos)
	if maxi(absi(me.x - at.x), absi(me.y - at.y)) <= 1:
		dialogue.open(id)
		return
	var best: Array = []
	for d in [Vector2i.DOWN, Vector2i.LEFT, Vector2i.RIGHT, Vector2i.UP, Vector2i(1, 1), Vector2i(-1, 1), Vector2i(1, -1), Vector2i(-1, -1)]:
		var t: Vector2i = at + d
		if not astar.is_in_boundsv(t) or astar.is_point_solid(t):
			continue
		var p := Array(astar.get_point_path(me, t))
		if not p.is_empty() and (best.is_empty() or p.size() < best.size()):
			best = p
	if best.is_empty():
		return
	best.pop_front()
	path = best.map(func(p): return p + Vector2(24, 24))
	pending_talk = id
	if path.is_empty():
		dialogue.open(id)
		pending_talk = ""


func _process(delta: float) -> void:
	if _busy() or _leaving:
		return
	if actors != null:
		actors.update(delta, view.player_pos)
	var dir := Vector2.ZERO
	if Input.is_physical_key_pressed(KEY_A) or Input.is_action_pressed("ui_left"): dir.x -= 1
	if Input.is_physical_key_pressed(KEY_D) or Input.is_action_pressed("ui_right"): dir.x += 1
	if Input.is_physical_key_pressed(KEY_W) or Input.is_action_pressed("ui_up"): dir.y -= 1
	if Input.is_physical_key_pressed(KEY_S) or Input.is_action_pressed("ui_down"): dir.y += 1
	var moving := false
	if dir != Vector2.ZERO:
		path.clear()
		pending_talk = ""
		var step := dir.normalized() * SPEED * delta
		for axis in [Vector2(step.x, 0), Vector2(0, step.y)]:
			var np: Vector2 = view.player_pos + axis
			var probe: Vector2 = np + (axis as Vector2).normalized() * 12
			if axis != Vector2.ZERO and not astar.is_point_solid(_tile_of(probe)) and astar.is_in_boundsv(_tile_of(probe)):
				view.player_pos = np
		moving = true
	elif not path.is_empty():
		var target: Vector2 = path[0]
		view.player_pos = view.player_pos.move_toward(target, SPEED * delta)
		if view.player_pos.distance_to(target) < 1.0:
			path.pop_front()
			if path.is_empty() and pending_talk != "":
				var who := pending_talk
				pending_talk = ""
				_talk(who)
		moving = true
	if moving:
		_step_t -= delta
		if _step_t <= 0:
			_step_t = 0.32
			Audio.step()
	if _tile_of(view.player_pos) == room.exit:
		_leave()


## Which room tone (Audio.room_tone) a room plays: by id first, then by what it is made of.
const ROOM_TONES := {"pub": "bar", "nightclub": "bar", "karaoke": "bar", "velvet_room": "bar", "alfredos": "kitchen", "diner": "kitchen", "front_pizzeria": "kitchen", "kitchen": "kitchen", "deli": "kitchen",
	"front_laundromat": "machines", "front_carwash": "machines", "front_vending": "machines", "church": "hall", "funeral_home": "hall", "front_funeral": "hall", "courtroom": "hall", "cityhall": "hush",
	"bank_mercantile": "hush", "bank_trust": "hush", "bank_savings": "hush", "exchange": "hush", "gallery": "hush", "police_station": "buzz", "bodyguards": "buzz", "warehouse": "buzz", "casino": ""}

func _tone_for(id: String, r: Dictionary) -> String:
	if ROOM_TONES.has(id):
		return ROOM_TONES[id]
	if r.has("shop") or r.has("life"):
		return "shop"
	return ""


func _leave() -> void:
	_leaving = true
	Audio.door_close()
	Game.location = ""
	Game.player_tile = City.new().places[room.place].door
	Iris.go(get_tree(), CITY_SCENE)


func _show_intro() -> void:
	var layer := CanvasLayer.new()
	layer.layer = 30
	add_child(layer)
	_intro = ColorRect.new()
	(_intro as ColorRect).color = Color(0.05, 0.03, 0.02, 0.88)
	_intro.set_anchors_preset(Control.PRESET_FULL_RECT)
	layer.add_child(_intro)
	var center := CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	_intro.add_child(center)
	var p := Retro.panel()
	center.add_child(p)
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 14)
	p.add_child(col)
	var head := "LITTLE HARBOR. FRIDAY, LATE."
	var body := "It's your family's restaurant, and you're family, so of course you wash the dishes. Nobody calls it a job. Good pasta, loud relatives, and a back room where men in nice suits never wait for a table.\n\nTonight the last plate is clean, and Nonna is looking at you the way she looks at a tomato she's deciding to buy."
	if Game.gang != "romano":
		var intro: Dictionary = Game.content.get("intros", {}).get(Game.gang, {})
		head = {"kim": "MIDTOWN. MIDNIGHT.", "hernandez": "SOUTHSIDE. AFTERNOON."}.get(Game.gang, "")
		body = intro.get("setting", "") + "\n\n" + intro.get("beats", [{}])[0].get("text", "")
	col.add_child(Retro.label(head, 30, Retro.EDGE, true))
	var t := Retro.label(body, 19)
	t.custom_minimum_size = Vector2(640, 0)
	col.add_child(t)
	var go := Retro.button({"kim": "Clear the last table", "hernandez": "Climb out of the truck"}.get(Game.gang, "Dry your hands"), 260)
	go.pressed.connect(func():
		Game.facts.intro_seen = true
		if Game.gang != "romano":
			Game.facts.beat = 1 # the setting card already showed the narrator's first line
		layer.queue_free()
		_intro = null)
	col.add_child(go)
