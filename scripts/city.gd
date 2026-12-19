extends Node2D
## The city map: scroll around (WASD, right-drag, mouse wheel), click a place to walk there,
## then pick what to do from its pop-up. Click a person on the street to talk to them.

const SPEED := 7.0 # tiles per second when walking the streets
const INTERIOR_SCENE := "res://scenes/interior.tscn"

var city := City.new()
var view: Node2D
var cam: Camera2D
var hud: Hud
var dialogue: DialogueBox
var pause: PauseMenu
var path: Array = []
var arrive_action := "" # "place:<id>" or "talk:<id>" once the walk ends
var _menu: PanelContainer
var _tip: Label
var _call: PanelContainer
var _bark_t := 12.0


func _ready() -> void:
	view = load("res://scripts/view/city_view.gd").new()
	add_child(view)
	view.set_city(city)
	view.street_people = City.STREET_PEOPLE
	view.player_pos = view.tile_center(Game.player_tile)
	cam = load("res://scripts/view/camera_controller.gd").new()
	cam.position = view.player_pos
	cam.zoom = Vector2(0.9, 0.9)
	cam.limit_left = -200
	cam.limit_top = -200
	cam.limit_right = int(view.size_px().x) + 200
	cam.limit_bottom = int(view.size_px().y) + 200
	add_child(cam)
	hud = Hud.new()
	add_child(hud)
	hud.hint.text = "Click a building to walk there.   WASD or right-drag to look around, mouse wheel to zoom."
	hud.menu_pressed.connect(func(): pause.open())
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
	_call = _call_card()
	layer.add_child(_call)
	Game.changed.connect(_refresh)
	_refresh()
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


## The incoming-call card: caller's face in a circle, Answer or Ignore.
func _call_card() -> PanelContainer:
	var p := Retro.panel()
	p.visible = false
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 14)
	p.add_child(row)
	var face := Portrait.new()
	face.name = "Face"
	face.round_frame = true
	face.custom_minimum_size = Vector2(96, 96)
	face.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	row.add_child(face)
	var col := VBoxContainer.new()
	col.custom_minimum_size = Vector2(260, 0)
	col.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_child(col)
	var tag := Retro.label("INCOMING CALL", 13, Retro.DIM)
	tag.autowrap_mode = TextServer.AUTOWRAP_OFF
	col.add_child(tag)
	var who := Retro.label("", 22, Retro.EDGE, true)
	who.name = "Who"
	who.autowrap_mode = TextServer.AUTOWRAP_OFF
	col.add_child(who)
	var btns := HBoxContainer.new()
	btns.add_theme_constant_override("separation", 8)
	col.add_child(btns)
	var answer := Retro.button("Answer", 120)
	answer.pressed.connect(func():
		var id: String = Game.pending_call.id
		p.visible = false
		dialogue.open(id, true))
	btns.add_child(answer)
	var ignore := Retro.button("Ignore", 120)
	ignore.pressed.connect(func():
		p.visible = false
		Game.ignore_call())
	btns.add_child(ignore)
	return p


func _ring() -> void:
	var id: String = Game.pending_call.id
	(_call.find_child("Face", true, false) as Portrait).person = id
	(_call.find_child("Who", true, false) as Label).text = Game.PEOPLE[id].name
	_call.visible = true
	_call.size = Vector2.ZERO
	var vp := get_viewport().get_visible_rect().size
	_call.position = Vector2(vp.x - 440, 70)
	Audio.popup()
	var tw := create_tween().set_loops(3)
	tw.tween_property(_call, "rotation", 0.03, 0.06)
	tw.tween_property(_call, "rotation", -0.03, 0.12)
	tw.tween_property(_call, "rotation", 0.0, 0.06)


## Overheard on the street: a line from content/barks.json for whoever owns this district.
func _street_bark() -> void:
	var dist: Dictionary = city.district_at(Game.player_tile)
	var barks: Dictionary = Game.content.get("barks", {})
	var key: String = "street_" + (dist.faction if dist.faction != "" else "neutral")
	var lines: Array = barks.get(key, barks.get("street_neutral", []))
	if lines.is_empty():
		return
	var line = lines[randi() % lines.size()]
	hud.show_news("Overheard in %s: \"%s\"" % [dist.name, str(line)])


func save_game() -> bool:
	return Game.save_game()


func _refresh() -> void:
	view.target_place = Game.job.get("place", "")


func _busy() -> bool:
	return dialogue.visible or pause.visible or _call.visible


func _process(delta: float) -> void:
	view.label_alpha = clampf((1.0 - cam.zoom.x) * 2.5 + 0.25, 0.0, 1.0)
	var ct: Vector2i = view.tile_at(cam.get_screen_center_position())
	if ct.x >= 0 and ct.y >= 0 and ct.x < City.W and ct.y < City.BH * City.BLOCK:
		Audio.set_district(city.district_key(Vector2i(ct.x / City.BLOCK, ct.y / City.BLOCK))) # ambience follows the camera
	if not Game.pending_call.is_empty() and not _call.visible and not _busy() and path.is_empty():
		_ring()
	_bark_t -= delta
	if _bark_t <= 0.0 and not _busy():
		_bark_t = randf_range(18.0, 30.0)
		_street_bark()
	if path.is_empty():
		return
	var target: Vector2 = view.tile_center(path[0])
	var spd := SPEED * (1.0 if Game.vehicle == "" else 2.2) * (1.4 if Game.ultimate == "wheelman" else 1.0) # driving beats walking
	view.player_pos = view.player_pos.move_toward(target, spd * 48.0 * delta)
	if view.player_pos.distance_to(target) < 1.0:
		Game.player_tile = path.pop_front()
		if path.is_empty():
			_arrive()



func _unhandled_input(event: InputEvent) -> void:
	if _busy():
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
			if pid != "":
				tip = city.places[pid].name + "  ·  " + tip
			for id in City.STREET_PEOPLE:
				if City.STREET_PEOPLE[id] == t and Game.people[id].alive:
					tip = Game.PEOPLE[id].name + "  ·  click to talk"
		_tip.text = tip
		_tip.position = event.position + Vector2(18, 18)
	elif event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		_menu.visible = false
		var t: Vector2i = view.tile_at(view.get_global_mouse_position())
		for id in City.STREET_PEOPLE:
			if City.STREET_PEOPLE[id] == t and Game.people[id].alive:
				_go(t + Vector2i.UP if city.is_road(t + Vector2i.UP) else t + Vector2i.DOWN, "talk:" + id)
				return
		var pid := city.place_at(t)
		if pid != "":
			_go(city.places[pid].door, "place:" + pid)
		elif city.is_road(t):
			_go(t, "")


func _go(to: Vector2i, action: String) -> void:
	path = city.road_path(Game.player_tile, to)
	if not path.is_empty() and path[0] == Game.player_tile:
		path.pop_front()
	arrive_action = action
	if path.is_empty():
		_arrive()


func _arrive() -> void:
	var a := arrive_action
	arrive_action = ""
	if a.begins_with("talk:"):
		dialogue.open(a.substr(5))
	elif a.begins_with("place:"):
		_open_place(a.substr(6))


func _open_place(pid: String) -> void:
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
	var any := false
	if p.interior != "":
		any = true
		var b := Retro.button("Go inside", 280)
		b.pressed.connect(func():
			Game.location = p.interior
			get_tree().change_scene_to_file(INTERIOR_SCENE))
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
			get_tree().change_scene_to_file(INTERIOR_SCENE))
		col.add_child(b)
	if pid == "home":
		any = true
		var b := Retro.button("Sleep until morning", 280)
		b.pressed.connect(func():
			_menu.visible = false
			hud.show_news(Game.sleep()))
		col.add_child(b)
	if not any:
		col.add_child(Retro.label("Nobody here wants to talk to you. Yet.", 16, Retro.DIM))
	var close := Retro.button("Close", 280)
	close.pressed.connect(func(): _menu.visible = false)
	col.add_child(close)
	_menu.visible = true
	_menu.size = Vector2.ZERO
	await get_tree().process_frame
	_menu.size = _menu.get_combined_minimum_size()
	var vp := get_viewport().get_visible_rect().size
	_menu.position = Vector2(vp.x - _menu.size.x - 24, vp.y / 2 - _menu.size.y / 2)
	Audio.ui_open()
