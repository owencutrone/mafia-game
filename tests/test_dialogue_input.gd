extends Node
## Dialogue keyboard + mouse: number keys pick replies, Enter finishes typing, clicks work. Driver autoload.
var ok := true

func check(c: bool, what: String) -> void:
	if not c:
		ok = false
		print("FAIL: ", what)

func key(code: Key) -> void:
	for pressed in [true, false]:
		var e := InputEventKey.new()
		e.keycode = code
		e.physical_keycode = code
		e.pressed = pressed
		Input.parse_input_event(e)
	await get_tree().process_frame
	await get_tree().process_frame

func _ready() -> void:
	await get_tree().process_frame
	Game.new_game("romano", "")
	Game.story = 12
	Settings.text_speed = 3 # slow, so typing is still running
	var db := DialogueBox.new()
	add_child(db)
	var who := "lucia"
	for id in Game.PEOPLE:
		if Game.people[id].alive and Game.talk(id).options.size() >= 2:
			who = id
			break
	db.open(who)
	await get_tree().process_frame
	await get_tree().process_frame
	print("who=", who, " options=", db._options.get_child_count())
	check(db.visible, "dialogue open")
	check(db._text.visible_ratio < 1.0, "text is typing")
	await key(KEY_ENTER)
	check(db._text.visible_ratio >= 1.0, "Enter finishes typing")
	var n := db._options.get_child_count()
	check(n >= 1, "has options")
	var first_text := db._text.text
	var last: Button = db._options.get_child(n - 1)
	check(last.text.strip_edges().begins_with("%d." % n), "options are numbered: " + last.text)
	if n >= 2:
		await key(KEY_1)
		await get_tree().process_frame
		check(db.visible, "choosing 1 keeps dialogue going")
		check(db._options.get_child_count() >= 1, "new options after choice")
		check(db._options.get_child(0).text.strip_edges().begins_with("1."), "renumbered from 1 after a choice")
	# mouse: click the last option (Goodbye usually closes)
	var guard := 0
	while db.visible and guard < 12:
		guard += 1
		var cnt := db._options.get_child_count()
		(db._options.get_child(cnt - 1) as Button).pressed.emit()
		await get_tree().process_frame
	check(not db.visible, "dialogue can be closed by clicking the last option (%d steps)" % guard)
	Settings.text_speed = 0
	print("PASS: dialogue input" if ok else "FAILED")
	get_tree().quit(0 if ok else 1)
