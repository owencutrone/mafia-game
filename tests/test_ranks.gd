extends Node
## Rank ladder test: run as a Driver autoload in a copy of the repo (like test_opening.gd).
func _ready() -> void:
	await get_tree().process_frame
	var ok := true
	Game.new_game("romano", "wheelman")
	Game.story = 11
	Game.respect = 20
	var r := Game.talk("sal", "")
	print("story12 crew null: ", Game.crew == null, " rank ", Game.rank(), " next ", Game.next_rank())
	ok = ok and Game.crew == null
	Game._gain(0, 60)
	print("at ", Game.respect, " ", Game.rank(), " crew ", Game.crew.members.keys() if Game.crew else [])
	ok = ok and Game.crew != null and Game.crew.members.keys() == ["vince"]
	Game._gain(0, 80)
	print("at ", Game.respect, " ", Game.rank(), " crew ", Game.crew.members.keys())
	ok = ok and Game.crew.members.size() == 2 and Game.rank() == "Capo" and Game.next_rank().is_empty()
	for g in ["romano", "kim", "hernandez", "jackson"]:
		print(g, " ", Game.hierarchy(g))
	Game.new_game("kim", "")
	print("kim rank ", Game.rank(), " ", Game.hierarchy("kim").size())
	print("RANK TEST ", "PASS" if ok else "FAIL")
	get_tree().quit()
