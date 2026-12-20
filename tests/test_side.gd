extends Node
## Side events test: run as a Driver autoload in a copy of the repo (like test_opening.gd).
var ok := true

func check(c: bool, what: String) -> void:
	if not c:
		ok = false
		print("FAIL: ", what)

func _ready() -> void:
	await get_tree().process_frame
	for g in ["romano", "kim", "hernandez"]:
		Game.new_game(g, "")
		Game.story = 12
		var got := {}
		for i in 40:
			Game.pending_texts.clear()
			Game.sleep()
			for t in Game.pending_texts:
				if not t.options.is_empty() and str(t.options[0].key).begins_with("side:"):
					got = t
			if not got.is_empty():
				break
		check(not got.is_empty(), g + " side event texted")
		if got.is_empty():
			continue
		print(got.text)
		var before: int = Game.people[got.id].rel
		Game.text_replied.emit(got.id, got.options[0].key)
		check(Game.facts.get("side_done", []).size() == 1, g + " side event done")
		print(g, " rel ", before, " -> ", Game.people[got.id].rel)
	print("SIDE TEST ", "PASS" if ok else "FAIL")
	get_tree().quit()
