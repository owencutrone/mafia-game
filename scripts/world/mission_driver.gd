class_name MissionDriver
extends Node
## Plays the Santo Perro story on screen. Added by city.gd and interior.gd in a perro game; all rules are in missions.gd.
## Starts something only when the player has stopped and nothing else is open (Owen: a scene never interrupts driving).
## Cards can be restyled without touching this file: any of these static funcs in scripts/ui/perro_cards.gd replaces the plain one:
##   mission(parent, mission) · chapter(parent, number) · choice(parent, step, options, backdrop) -> int (-1 = a timed choice ran out)
##   retry(parent, step, why, can_skip) -> bool (true = skip) · story_end(parent, can_play_part2) -> bool (true = start Part 2)

const CARDS := "res://scripts/ui/perro_cards.gd"
const SKIP_WORDS := {"fight": "Skip this fight", "chase": "Skip this chase"}

signal _picked(i: int) # a button on the plain card

var _host: Node
var _busy := false
var _poll := 0.0
var _still := 0.0


func _ready() -> void:
	_host = get_parent()
	Missions.ensure()
	if PerroConsole.allowed():
		add_child(PerroConsole.new())


func _process(delta: float) -> void:
	_still = _still + delta if _hands_off() else 0.0
	_poll -= delta
	if _poll > 0.0 or _busy or not _free():
		return
	_poll = 0.15
	_tick()


func _in_city() -> bool:
	return _host.has_method("can_interrupt")


func _hands_off() -> bool:
	for k in [KEY_W, KEY_A, KEY_S, KEY_D]:
		if Input.is_physical_key_pressed(k):
			return false
	return _host.path.is_empty()


func _free() -> bool:
	if get_tree().paused or get_tree().get_first_node_in_group("cutscene") != null:
		return false
	if _in_city():
		return _host.can_interrupt() and Game.location == "" and _host._pursuit.stars == 0 # cops on your tail: the story waits until you lose them
	var d := Missions.step()
	var just_arrive: bool = d.get("do", "") == "go" and str(d.get("person", "")) == "" # walking straight in counts: no need to stand still first
	return (_still >= 0.2 or just_arrive) and not _host._busy() and not _host._leaving


func _tick() -> void:
	_busy = true
	_hold(true)
	var stay := await _play()
	if not is_inside_tree():
		return
	if stay: # else another scene is loading: stay held and do nothing more here
		_hold(false)
		_busy = false


## Keep the player still while a card or scene is up.
var _block: Control

func _hold(on: bool) -> void:
	if _in_city():
		_host._card_busy = on
		_host._cutscene = on
	elif on:
		_block = Control.new()
		_host._intro = _block
	else:
		if _host._intro == _block:
			_host._intro = null
		_block.free()


## The ending the story picked, as the letter Part 2 starts from.
const ENDING_LETTER := {"the_terrace_saint": "A", "the_king_of_the_perro": "B", "the_ghost": "C", "the_bookkeeper": "D"}


## One thing at a time. False = the scene is changing.
func _play() -> bool:
	if Missions.take_move():
		return _reload()
	var s := Missions.st()
	if s.mission == "":
		if s.ended and not s.get("end_card", false):
			s.end_card = true
			await _story_end()
		return not Missions.take_move()
	if s.carded != s.mission:
		await _title_card(s)
		return true
	var d := Missions.step()
	match str(d.get("do", "")):
		"go":
			if _in_city():
				Missions.arrived(_host.nearby_place())
			else:
				Missions.arrived(str(_host.room.get("place", "")), Game.location)
		"scene":
			var res: Dictionary = await Cutscene.play(_host, Missions.shots(str(d.id)))
			Game.pass_time(float(res.hours))
			Missions.advance()
		"choice":
			var i := await _choice(d)
			if i < 0:
				Missions.time_out()
			else:
				Missions.choose(i)
		"ride":
			return await _ride(d)
		"fight", "stealth", "chase", "mini":
			return await _action(d)
	return true


func _reload() -> bool:
	Iris.go(get_tree(), "res://scenes/interior.tscn" if Game.location != "" else "res://scenes/city.tscn")
	return false


func _ride(d: Dictionary) -> bool:
	if not _in_city(): # step outside first; the ride starts on the street
		Game.location = ""
		Game.player_tile = City.new().places[_host.room.place].door
		return _reload()
	var to := str(d.get("to", ""))
	if _host.city.places.has(to):
		var who := str(d.get("driver", ""))
		await _host.ride_along(to, who if Game.PEOPLE.has(who) else "", d.get("lines", []))
	Missions.advance()
	return true


func _action(d: Dictionary) -> bool:
	if str(Missions.st().lost) != "": # lost last time: say why, then try again or skip
		if await _retry(d):
			Missions.skip_action()
			return true
	var to := Missions.launch()
	if to == "mini":
		var res: Dictionary = await Missions.mini_script().call("play_mission", _host, d.get("cfg", {}))
		Missions.finish_action(bool(res.get("ok", true)), res)
	elif to != "":
		get_tree().change_scene_to_file(to)
		return false
	return true


# ---------- cards ----------
func _card(fn: String) -> Script:
	if not ResourceLoader.exists(CARDS):
		return null
	var s: Script = load(CARDS)
	return s if s.get_script_method_list().any(func(m): return m.name == fn) else null


func _title_card(s: Dictionary) -> void:
	var m := Missions.mission()
	s.carded = s.mission
	var ch := int(m.get("chapter", 1))
	var chapter_cards := _card("chapter")
	if chapter_cards != null and not m.get("side", false) and ch > int(s.get("chapter_card", 0)):
		s.chapter_card = ch
		await chapter_cards.call("chapter", _host, ch)
	var c := _card("mission")
	if c != null:
		await c.call("mission", _host, m)
	else:
		await Cutscene.play(_host, [{"bg": "black"}, {"title": str(m.title).to_upper(), "sub": "Chapter %d" % ch}])


func _choice(d: Dictionary) -> int:
	var opts := Missions.options()
	var c := _card("choice")
	if c != null:
		return await c.call("choice", _host, d, opts, Missions.backdrop())
	var prompt: Dictionary = {"say": "", "text": "What do you do?"}
	prompt.merge(d.get("prompt", {}), true)
	Missions._name_hero(prompt)
	var words: Array = opts.map(func(o): return {"text": o.text + ("  (%s)" % o.hint if o.has("hint") else "")})
	while true:
		var res: Dictionary = await Cutscene.play(_host, [Missions.backdrop(), prompt, {"ask": words}])
		if not res.picks.is_empty() and int(res.picks[-1]) < opts.size():
			return int(res.picks[-1])
		# Esc skips scenes, never decisions: ask again
	return 0


func _retry(d: Dictionary) -> bool:
	var why := str(Missions.st().lost)
	var c := _card("retry")
	if c != null:
		return await c.call("retry", _host, d, why, Missions.can_skip())
	var buttons := ["Try again"]
	if Missions.can_skip():
		buttons.append(SKIP_WORDS.get(d.do, "Skip this part"))
	return await _ask_card(why, buttons) == 1


func _story_end() -> void:
	PerroKeep.mark_ending(str(Missions.flag("ending")))
	var pack: Script = load("res://scripts/world/perro.gd")
	var can := pack.get_script_method_list().any(func(m): return m.name == "start_part2")
	var c := _card("story_end")
	var go := false
	if c != null:
		go = await c.call("story_end", _host, can)
	else:
		var buttons := ["Keep exploring"]
		if can:
			buttons.append("Start Part 2: your business")
		go = await _ask_card("More of the story is coming.", buttons) == 1
	if go and can:
		pack.call("start_part2", ENDING_LETTER.get(str(Missions.flag("ending")), "D"))
		Missions._moved = true
		_reload()


## A plain card in the game's panel style. Returns the button picked.
func _ask_card(text: String, buttons: Array) -> int:
	var layer := CanvasLayer.new()
	layer.layer = 40
	_host.add_child(layer)
	var shade := ColorRect.new()
	shade.color = Color(0, 0, 0, 0.6)
	shade.set_anchors_preset(Control.PRESET_FULL_RECT)
	layer.add_child(shade)
	var center := CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	shade.add_child(center)
	var p := Retro.panel()
	center.add_child(p)
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 12)
	p.add_child(col)
	var l := Retro.label(text, 22, Retro.EDGE, true)
	l.custom_minimum_size = Vector2(460, 0)
	col.add_child(l)
	for i in buttons.size():
		var b := Retro.button(buttons[i], 460)
		b.pressed.connect(func(): _picked.emit(i))
		col.add_child(b)
	var i: int = await _picked
	layer.queue_free()
	return i
