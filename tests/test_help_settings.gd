extends Node
## Help screen, settings (ambience bus, text speed). Run as a Driver autoload in a copy of the repo.
var ok := true

func check(c: bool, what: String) -> void:
	if not c:
		ok = false
		print("FAIL: ", what)

func _ready() -> void:
	await get_tree().process_frame
	Help.toggle()
	await get_tree().process_frame
	check(Help.panel.visible and Help.panel.size.y > 200, "help opens")
	Help.toggle()
	check(not Help.panel.visible, "help closes")
	check(AudioServer.get_bus_index("Ambience") != -1, "ambience bus exists")
	Settings.set_volume("Ambience", 0.3)
	check(is_equal_approx(Settings.volumes.Ambience, 0.3), "ambience volume")
	Audio.set_district("D")
	var sp := SettingsPanel.new(); add_child(sp)
	await get_tree().process_frame
	check(sp._body.get_child_count() > 6, "settings panel has text speed")
	Settings.text_speed = 2
	Game.new_game("romano", "")
	var db := DialogueBox.new(); add_child(db)
	db.open("lucia")
	await get_tree().process_frame
	check(db._text.visible_ratio < 1.0, "text types out at Normal speed")
	Settings.text_speed = 0
	print("PASS: help and settings" if ok else "FAILED")
	get_tree().quit(0 if ok else 1)
