extends Node
## Loads the chase and street-fight scenes for real (Driver autoload) and runs frames, to catch _ready/_process errors.
var ok := true
func check(c: bool, what: String) -> void:
	if not c:
		ok = false
		print("FAIL: ", what)

func _ready() -> void:
	await get_tree().process_frame
	Game.new_game("romano", "")
	for sc in ["res://scenes/chase.tscn", "res://scenes/street_fight.tscn"]:
		get_tree().change_scene_to_file(sc)
		for i in 5:
			await get_tree().process_frame
		var s = get_tree().current_scene
		check(s != null and s.scene_file_path == sc, "loaded " + sc)
		for i in 120:
			await get_tree().process_frame
		check(is_instance_valid(s), "still running " + sc)
	Game.facts["fight_mode"] = "raid"
	get_tree().change_scene_to_file("res://scenes/street_fight.tscn")
	for i in 60:
		await get_tree().process_frame
	check(get_tree().current_scene.raid and get_tree().current_scene.foes.size() == 3, "raid scene has 3 foes")
	print("COMBAT SCENES TEST ", "PASS" if ok else "FAIL")
	get_tree().quit()
