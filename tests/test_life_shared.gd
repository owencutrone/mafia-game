extends Node
## facts.life is shared by Lifestyle and Medals: whichever touches it first must not break the other.
var fails := 0
func check(c: bool, m: String) -> void:
	if not c:
		fails += 1
		print("FAIL: ", m)
func _ready() -> void:
	await get_tree().process_frame
	Game.new_game("santoro", "wheelman")
	Game.facts.erase("life")
	Medals.life(Game) # medals first
	var s: Dictionary = Lifestyle.st(Game)
	check(s.has("owned") and s.has("later") and s.has("last") and s.has("stress"), "lifestyle defaults after medals")
	Game.facts.erase("life")
	Lifestyle.st(Game) # lifestyle first
	check(Medals.life(Game).has("earned"), "medals default after lifestyle")
	Game.sleep()
	check(Medals.life(Game).has("earned") and Lifestyle.st(Game).has("owned"), "sleep keeps both")
	print("PASS" if fails == 0 else "FAILED")
	get_tree().quit()
