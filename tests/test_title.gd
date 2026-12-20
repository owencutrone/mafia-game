extends Node
## Title screen builds, slot summary reads a save, intro card plays. Run as a Driver autoload.
var ok := true

func check(c: bool, what: String) -> void:
	if not c:
		ok = false
		print("FAIL: ", what)

func _ready() -> void:
	await get_tree().process_frame
	Game.new_game("romano", "")
	Game.save_slot = 3
	Game.save_game()
	var d: Dictionary = Game.slot_summary(3)
	check(d.get("week", 0) == 1 and str(d.get("where", "")).begins_with("Chapter 1"), "summary: " + str(d))
	check(Game.slot_info(3).contains("Week 1"), "info " + Game.slot_info(3))
	var t: Node = load("res://scenes/title.tscn").instantiate()
	add_child(t)
	await get_tree().process_frame
	t._overlay(t._slots_panel)
	t._overlay(t._credits_panel)
	await get_tree().process_frame
	check(t.get_child_count() > 2, "title built")
	var card := IntroCard.new()
	add_child(card)
	card._skipped = true
	await card._run()
	Game.delete_slot(3)
	print("TITLE OK" if ok else "TITLE FAILED")
	get_tree().quit(0 if ok else 1)
