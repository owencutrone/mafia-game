extends Node
## Medals test: run as a Driver autoload in a copy of the repo (like test_ranks.gd).
func _ready() -> void:
	await get_tree().process_frame
	var ok := true
	Game.new_game("romano", "wheelman")
	ok = ok and Medals.check(Game).is_empty()
	Game.day = 9
	Game._cash(30000, "t")
	var got := Medals.check(Game).map(func(d): return d.id)
	print("medals ", got)
	ok = ok and "first_week" in got and "cash_25k" in got and "cash_1k" in got
	ok = ok and Medals.check(Game).is_empty()
	ok = ok and int(Medals.life(Game).earned) >= 30000
	Game.save_game()
	print("MEDALS TEST ", "PASS" if ok else "FAIL")
	get_tree().quit()
