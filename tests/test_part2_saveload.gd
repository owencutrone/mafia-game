extends Node
## Part 2 state (business, fronts, tower, crew, money, day) must survive a save/load unchanged, and the game must keep running after.
var fails := 0
func check(c: bool, m: String) -> void:
	if not c:
		fails += 1
		print("FAIL: ", m)
func _ready() -> void:
	await get_tree().process_frame
	Game.dev_skip_to_business()
	for i in 20:
		Game.sleep()
	var b: Dictionary = Game.facts.biz
	Tower.tw(b).stage = 3 # touch lazily-created state too
	Fronts.st(b).props.append({"name": "Test", "d": "A", "paid": 1, "value": 2, "reno": 0, "rented": false})
	var before := JSON.stringify([Game.facts.biz, Game.money, Game.day, Game.respect], "", true)
	check(Game.save_game(), "save")
	Game.money += 12345 # change something so a no-op load would be noticed
	check(Game.load_game(), "load")
	var after := JSON.stringify([Game.facts.biz, Game.money, Game.day, Game.respect], "", true)
	check(before == after, "state changed over save/load")
	for i in 14:
		Game.sleep()
	check(Game.facts.biz.has("lots"), "still playable after load")
	print("PASS part2 saveload" if fails == 0 else "FAILED part2 saveload: %d" % fails)
	get_tree().quit()
