extends Node
## Rebinding city keys: defaults, swap on clash, reset, save round trip.
var ok := true

func check(c: bool, what: String) -> void:
	if not c:
		ok = false
		print("FAIL: ", what)

func _ready() -> void:
	await get_tree().process_frame
	Keys.reset()
	check(Keys.code("forward") == KEY_W and Keys.code("handbrake") == KEY_SPACE, "defaults")
	Keys.rebind("handbrake", KEY_SHIFT)
	check(Keys.code("handbrake") == KEY_SHIFT and Keys.name_of("handbrake") == "Shift", "rebind handbrake")
	Keys.rebind("enter", KEY_F) # clash with vehicle: the two swap
	check(Keys.code("enter") == KEY_F and Keys.code("vehicle") == KEY_E, "clash swaps")
	var cfg := ConfigFile.new()
	check(cfg.load(Settings.PATH) == OK and int(cfg.get_value("keys", "handbrake", 0)) == KEY_SHIFT, "saved")
	Keys.reset()
	check(Keys.code("enter") == KEY_E and Keys.name_of("handbrake") == "Space", "reset")
	var sp := SettingsPanel.new() # builds with the controls section
	add_child(sp)
	await get_tree().process_frame
	check(sp._key_btns.size() == Keys.ACTIONS.size(), "settings has a button per action")
	print("test_keys ", "PASS" if ok else "FAIL")
	get_tree().quit(0 if ok else 1)
