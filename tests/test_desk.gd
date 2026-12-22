extends Node
## Run as an autoload (Driver) in a copy of the project: godot --headless
func _ready() -> void:
	_run.call_deferred()

func _fail(msg: String) -> void:
	print("FAIL: ", msg)
	get_tree().quit(1)

func _run() -> void:
	for path in ["res://scripts/ui/desk.gd", "res://scripts/ui/newspaper.gd", "res://scripts/ui/pause_menu.gd"]:
		var scr: GDScript = load(path)
		if scr == null or not scr.can_instantiate(): return _fail("does not compile: " + path)
	var pool := Newspaper.load_pool()
	if pool.size() < 5: return _fail("newspaper pool empty")
	var h := Newspaper.headlines(3, ["Day 2: Rose to Soldier."], pool)
	if h.lead != "ROSE TO SOLDIER" or h.rest.size() != 3: return _fail("lead/rest wrong: " + str(h))
	if Newspaper.headlines(4, [], pool).lead == "": return _fail("no fallback lead")
	if Desk.danger_stamp(1) != "EASY" or Desk.danger_stamp(9) != "UGLY": return _fail("stamp")
	Game.new_game("romano", "wheelman")
	Game.people.lucia.met = true
	var d := Desk.new()
	add_child(d)
	d.open()
	for i in 3: await get_tree().process_frame
	if not d.visible or d._body.get_child_count() < 4: return _fail("desk empty")
	Game.send_text("lucia", "Dinner at two.")
	d._tab = "phone"
	d.open()
	for i in 3: await get_tree().process_frame
	if Game.text_log.is_empty() or d._body.get_child_count() < 3: return _fail("phone tab empty")
	d.close()
	var ph := PhoneScreen.new()
	add_child(ph)
	ph.open()
	for a in PhoneScreen.APPS:
		ph._app = a[0]
		ph._draw()
		for i in 2: await get_tree().process_frame
	ph.close()
	var n := Newspaper.new()
	add_child(n)
	for i in 3: await get_tree().process_frame
	print("PASS: desk and newspaper")
	get_tree().quit(0)
