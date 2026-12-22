extends Node
## Hideout cutaway test: run as a Driver autoload in a copy of the repo (like test_production.gd).
var ok := true

func check(c: bool, what: String) -> void:
	if not c:
		ok = false
		print("FAIL: ", what)

func _ready() -> void:
	await get_tree().process_frame
	Game.new_game("romano", "")
	Game._start_outfit(false)
	var b: Dictionary = Game.facts.biz
	Game.money = 20000
	Business.upgrade(b, Game)
	check(Hideout.is_dug(b, 0, 0) and Hideout.is_dug(b, 0, 1), "two slots start dug")
	check(not Hideout.can_dig(b, 1, 3), "can't dig far away")
	check(Hideout.can_dig(b, 0, 2) and Hideout.can_dig(b, 1, 0), "can dig next to a room")
	var m0: int = Game.money
	Hideout.dig(b, Game, 0, 2)
	check(Hideout.is_dug(b, 0, 2) and Game.money == m0 - 300, "dig costs money")
	print(Hideout.place(b, Game, 0, 0, "weed"))
	check(Hideout.room_at(b, 0, 0).get("kind") == "weed" and Production.lines(b).size() == 1, "weed room makes a line")
	check(Hideout.place(b, Game, 0, 0, "gym").begins_with("Something"), "slot taken")
	check(Hideout.place(b, Game, 1, 0, "gym").begins_with("Dig"), "must dig first")
	Hideout.place(b, Game, 0, 1, "gym")
	check(Hideout.has_kind(b, "gym"), "gym built")
	check(Hideout.place(b, Game, 0, 2, "gym").begins_with("You only"), "one gym")
	Business.upgrade(b, Game)
	Game.money = 20000
	# an old line with no room gets housed
	print(Production.setup(b, Game, "pills"))
	Hideout.sync(b)
	check(Hideout.has_kind(b, "pills"), "old line housed")
	check(Hideout.status(b, 0, 0) == "idle", "no worker = idle")
	var cut := HideoutBuilder.new(b)
	add_child(cut)
	await get_tree().process_frame
	cut.queue_redraw()
	await get_tree().process_frame
	print("HIDEOUT_TEST ", "OK" if ok else "FAIL")
	get_tree().quit(0 if ok else 1)
