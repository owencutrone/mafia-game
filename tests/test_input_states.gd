extends Node
## Menus and keys: Esc/H/P/Tab in every layer, help over pause, title Esc back. Run as a Driver autoload.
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

## Press a key and wait for a condition, retrying up to 3 times: a headless run under CPU load can drop a synthetic key event.
func key_until(code: Key, cond: Callable) -> void:
	for i in 3:
		await key(code)
		if cond.call():
			return

func _ready() -> void:
	await get_tree().process_frame
	Game.new_game("romano", "")
	Game.story = 12
	var city: Node = load("res://scenes/city.tscn").instantiate()
	get_tree().root.add_child(city)
	await get_tree().process_frame
	await get_tree().process_frame
	var pause: PauseMenu = city.pause
	# Esc opens/closes pause
	await key(KEY_ESCAPE)
	check(pause.visible and get_tree().paused, "Esc opens pause")
	# help over pause: Esc closes help only
	await key(KEY_H)
	check(Help.panel.visible, "H opens help over pause")
	await key(KEY_P)
	check(not city.pause._phone or not city.pause._phone.visible, "P ignored under help")
	await key(KEY_ESCAPE)
	check(not Help.panel.visible and pause.visible, "Esc closes help, pause stays")
	await key(KEY_ESCAPE)
	check(not pause.visible and not get_tree().paused, "Esc closes pause, game unpaused")
	# help in plain game pauses and restores
	await key(KEY_H)
	check(Help.panel.visible and get_tree().paused, "help pauses game")
	await key(KEY_TAB)
	check(get_tree().paused and not pause.visible, "Tab does nothing under help")
	await key(KEY_H)
	check(not Help.panel.visible and not get_tree().paused, "H closes help and unpauses")
	# phone: P opens, Esc closes just the phone
	await key_until(KEY_P, func(): return pause._phone != null and pause._phone.visible)
	check(pause._phone != null and pause._phone.visible, "P opens phone")
	await key(KEY_ESCAPE)
	check(not pause._phone.visible and not pause.visible and not get_tree().paused, "Esc closes phone only")
	# desk
	await key_until(KEY_TAB, func(): return pause._desk != null and pause._desk.visible)
	check(pause._desk != null and pause._desk.visible, "Tab opens desk")
	await key(KEY_TAB)
	check(not pause._desk.visible and not get_tree().paused, "Tab closes desk")
	# inventory (pauses the game): P and Tab must not open phone/desk behind it, I/Esc closes it
	await key(KEY_I)
	check(get_tree().paused and city.get_children().any(func(n): return n is InventoryPanel), "I opens inventory")
	await key(KEY_P)
	check(not pause._phone.visible, "P ignored while inventory open")
	await key(KEY_TAB)
	check(not pause._desk.visible, "Tab ignored while inventory open")
	await key(KEY_ESCAPE)
	await get_tree().process_frame
	check(not get_tree().paused and not pause.visible, "Esc closes inventory only, game unpaused")
	# phone open: Tab must not stack the desk on it
	await key(KEY_P)
	await key(KEY_TAB)
	check(not pause._desk.visible, "Tab ignored while phone open")
	await key(KEY_P)
	check(not pause._phone.visible and not get_tree().paused, "P closes phone")
	# key mashing: after any storm, closing everything must leave the game unpaused
	var storm := [KEY_ESCAPE, KEY_H, KEY_P, KEY_TAB, KEY_I, KEY_ESCAPE, KEY_ESCAPE, KEY_H, KEY_I, KEY_P, KEY_TAB, KEY_TAB, KEY_ESCAPE, KEY_P, KEY_H, KEY_ESCAPE, KEY_I, KEY_I]
	for round in 3:
		for k in storm:
			await key(k)
		for i in 5: # unwind: Esc closes whatever is on top
			if get_tree().paused:
				await key(KEY_ESCAPE)
		check(not get_tree().paused, "storm round %d leaves the game unpaused" % round)
		check(not Help.panel.visible and not pause.visible and not pause._phone.visible and not pause._desk.visible, "storm round %d leaves no panel open" % round)
	print("PASS: input states" if ok else "FAILED")
	get_tree().quit(0 if ok else 1)
