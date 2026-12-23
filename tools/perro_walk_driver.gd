extends Node
# Real-screen walkthrough of Santo Perro: clicks buildings to travel, presses Space through scenes, aims the mouse in the range lane,
# photographs every scene to /tmp/run/shots. Fights, chases and stealth win at once. Prints STEP / TIME / ROUTE / STUCK lines.
# Run: tools/perro_walk.sh FIRST LAST [SPEED]   e.g. tools/perro_walk.sh m01 m06 6   (GODOT=path to godot; needs xvfb)
var style := "heart"; var t := 0.0; var last := ""; var ft := 0.0; var wait := 0.0; var started := false; var spd := 1.0
var first := "m01"; var lastm := "m26"; var clicked := -99.0; var shots := 0; var travel0 := 0.0; var said := 0
func _ready():
	process_mode = Node.PROCESS_MODE_ALWAYS
	style = OS.get_environment("STYLE"); spd = float(OS.get_environment("SPEED"))
	if OS.get_environment("FIRST") != "": first = OS.get_environment("FIRST")
	if OS.get_environment("LAST") != "": lastm = OS.get_environment("LAST")
	Engine.time_scale = spd
	begin.call_deferred()
func begin():
	Game.save_slot = 2
	Game.new_game("jackson", "", false, "perro")
	Missions.ensure()
	for n in 3000:
		if Missions.st().mission >= first: break
		var p := -1
		for i in Missions.options().size():
			if Missions.options()[i].get("style","") == style: p = i
		if Missions.step().do == "choice" and p < 0: p = 0
		Missions.sim_step(p)
	Missions._moved = false
	started = true
	get_tree().change_scene_to_file("res://scenes/city.tscn" if Game.location == "" else "res://scenes/interior.tscn")
var shot := {}
func snap(n: String):
	if shot.has(n): return
	shot[n] = true
	DirAccess.make_dir_recursive_absolute("/tmp/run/shots")
	get_viewport().get_texture().get_image().save_png("/tmp/run/shots/" + n + ".png")
func key_hold(k, down: bool):
	var e := InputEventKey.new(); e.keycode = k; e.physical_keycode = k; e.pressed = down; Input.parse_input_event(e)
func key(k):
	for p in [true,false]:
		var e := InputEventKey.new(); e.keycode = k; e.physical_keycode = k; e.pressed = p; Input.parse_input_event(e)
func _process(d):
	if not started: return
	var rd: float = d / spd # real seconds as a player feels them
	var s := Missions.st()
	var st := Missions.step()
	var sig := "%s:%d" % [s.mission, int(s.step)]
	if sig != last:
		if last != "": print("TIME %s %.0fs" % [last, ft])
		last = sig; ft = 0; said = 0; clicked = -99
		var o: Dictionary = Missions.objective()
		print("STEP ", sig, " ", st.get("do",""), " ", st.get("id", st.get("place", st.get("game",""))), " | obj: ", o.text.left(60))
		if st.get("do","") == "go":
			var c := Waypoint.shared_city()
			if not c.places.has(st.place): print("BAD place ", st.place)
			else:
				var tg: Dictionary = Waypoint.job_target(c)
				if tg.is_empty(): print("BAD no job target ", sig)
				elif not c.is_road(tg.dest): print("BAD dest not road ", sig, tg.dest)
				var r: Array = Waypoint.route(c, Game.player_tile, c.places[st.place].door)
				print("ROUTE ", sig, " len ", r.size(), " known ", Game.knows_district(c.district_key(Vector2i(c.places[st.place].door.x/City.BLOCK, c.places[st.place].door.y/City.BLOCK))))
	ft += rd; wait -= rd
	if s.mission == "" or s.mission > lastm:
		if ft > 6: print("END done ", s.done.size()); get_tree().quit()
		return
	if ft > 240: print("STUCK ", sig, " ", st, " loc '", Game.location, "' scene ", get_tree().current_scene.scene_file_path); get_tree().quit(1); return
	if wait > 0: return
	var sc := get_tree().current_scene
	if sc == null: return
	var cs = get_tree().get_first_node_in_group("cutscene")
	if cs != null:
		wait = 0.25
		if cs._asking:
			snap("%s-%02d-ask" % [s.mission, int(s.step)])
			return
		if cs._text.visible_ratio < 1.0: key(KEY_SPACE); return
		said += 1
		var walking: bool = cs._actors.values().any(func(a): return a.walking or a.get("delay", 0.0) > 0.0)
		if walking and said < 12: said -= 1; return
		if said >= 2: snap("%s-%02d-%s-a" % [s.mission, int(s.step), st.get("id", "x")])
		key(KEY_SPACE); return
	match str(st.do):
		"go":
			wait = 0.5
			if ft > 2.5: snap("%s-%02d-go-%s" % [s.mission, int(s.step), "room" if Game.location != "" else "city"])
			if Game.location != "" and Game.location != Missions.room_of(st) and ft > 3:
				Game.location = ""; get_tree().change_scene_to_file("res://scenes/city.tscn"); wait = 3; return
			if sc.has_method("can_interrupt"):
				if Game.location != "": return
				if sc.path.is_empty() and ft - clicked > 3.0 and Input.get_connected_joypads().size() == 0:
					clicked = ft
					
					sc._click_tile(Waypoint.shared_city().places[st.place].rect.position)
					var cc := Waypoint.shared_city(); var pp = cc.places[st.place]
					print("CLICK ", sig, " pathlen ", sc.path.size(), " at_pos ", cc.place_at(pp.rect.position), " door ", pp.door, " player ", Game.player_tile, " loc '", Game.location, "' arr '", sc.arrive_action, "'")
			elif Missions.wanted() != "":
				if ft < 3: return
				if sc.has_method("_busy") and not sc._busy(): Missions.on_talk(Missions.wanted())
			elif Game.location != "" and Game.location != Missions.room_of(st):
				Game.location = ""; get_tree().change_scene_to_file("res://scenes/city.tscn")
		"choice":
			wait = 1.5
			if ft < 2.5: return
			for i in Missions.options().size():
				if Missions.options()[i].get("style","") == style or (i == 0 and not Missions.options()[i].has("style")): key(KEY_1 + i)
		"fight","stealth","chase":
			if sc.scene_file_path.contains("street_fight") or sc.scene_file_path.contains("heist") or sc.scene_file_path.contains("chase"):
				if ft > 6: wait = 3; FightCfg.finish(get_tree(), true, "")
		"mini":
			wait = 0.7
			if ft > 3: snap("%s-%02d-mini-%s" % [s.mission, int(s.step), st.game])
			if ft > 90: print("MINI skip ", st.game); Missions.finish_action(true, {}); Missions.leave(get_tree()); return
			var rg = sc.find_children("*", "RangeGame", true, false)
			if rg.size() == 0: rg = get_tree().root.find_children("*", "RangeGame", true, false)
			if rg.size() > 0:
				var g = rg[0]
				if ft < 3.5: Input.action_press("ui_up") if false else key_hold(KEY_W, true); return
				key_hold(KEY_W, false)
				var tgt: Vector2 = Vector2(800, 330) + Vector2(randf_range(-30, 30), randf_range(-30, 30))
				var win_pos: Vector2 = get_viewport().get_final_transform() * (g._board.get_global_transform() * tgt)
				get_viewport().warp_mouse(win_pos)
				await get_tree().process_frame
				var e := InputEventMouseButton.new(); e.button_index = MOUSE_BUTTON_LEFT; e.position = win_pos; e.global_position = win_pos
				e.pressed = true; Input.parse_input_event(e); e = e.duplicate(); e.pressed = false; Input.parse_input_event(e)
				print("RANGE shots ", g.shots, " hits ", g.hits, " armed ", g.armed, " ammo ", g.ammo, " score ", g.score)
				return
			var seq := [KEY_SPACE, KEY_1, KEY_RIGHT, KEY_SPACE, KEY_E, KEY_2, KEY_DOWN, KEY_SPACE]
			key(seq[int(ft / 0.7) % seq.size()])
