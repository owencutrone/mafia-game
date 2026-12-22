extends Node
## Ledger + envelope. Add as autoload "Driver" in a copy of the project, run godot --headless.
var fails := 0
var got: Array = []

func check(cond: bool, msg: String) -> void:
	if not cond:
		fails += 1
		print("FAIL: ", msg)

func _ready() -> void:
	await get_tree().process_frame
	Game.new_game("romano", "wheelman")
	Game.payout.connect(func(t, l): got = l)
	var m0: int = Game.money
	var n0: int = Game.ledger.size()
	Game._gain(30, 3, "Test job")
	check(Game.money == m0 + 30 and Game.ledger.size() == n0 + 1, "gain logged")
	var held: int = Game.money
	Game._cash(-held - 500, "Too much")
	check(Game.money == 0 and Game.ledger[-1].amount == -held, "spend clamps to purse")
	Game._envelope("Run", 40)
	check(got.size() == 3 and got[2][1] == 40 and got[0][1] + got[1][1] == 40, "cut is taken from the gross: %s" % [got])
	print("money tests done, fails=", fails)
	get_tree().quit(fails)
