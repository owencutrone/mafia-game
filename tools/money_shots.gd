extends Node
## Screenshots the money-feel effects (coins, milestone stamp, Day closed card). Driver autoload under xvfb; PNGs to /tmp/shots/.
func _snap(name: String, wait := 0.0) -> void:
	if wait > 0.0:
		await get_tree().create_timer(wait).timeout
	for i in 3:
		await get_tree().process_frame
	get_viewport().get_texture().get_image().save_png("/tmp/shots/%s.png" % name)

func _ready() -> void:
	DirAccess.make_dir_recursive_absolute("/tmp/shots")
	await get_tree().process_frame
	Game.new_game("romano", "")
	Game._start_outfit(false)
	get_tree().current_scene.queue_free()
	var bg := ColorRect.new()
	bg.color = Color("3a3a44")
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	get_tree().root.add_child(bg)
	var hud := Hud.new()
	get_tree().root.add_child(hud)
	await get_tree().process_frame
	Game.money = 600
	Game.changed.emit()
	await _snap("m0_before")
	Game._gain(1500, 1, "Sold")
	await _snap("m1_gain", 0.25)
	await _snap("m2_milestone", 0.4)
	await _snap("m3_later", 1.5)
	Game.recap.emit("Day 3: the books", [["Money in", 2400, "base"], ["Best payment", 900, "base"], ["Money out", -650, "cut"], ["Hot streak x3", 144, "base"], ["Day's profit", 1894, "total"]])
	await _snap("m4_recap", 3.5)
	Game.facts.biz.storage = 2
	Game.changed.emit()
	await _snap("m5_stage", 3.5)
	get_tree().quit()
