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
	Game.money = 200 # a replay file left by other tests adds a nest egg; this test wants the plain start
	Game.ledger = []
	Game.payout.connect(func(t, l): got = l)
	Game._gain(300, 3, "Test job")
	check(Game.money == 500 and Game.ledger.size() == 1, "gain logged")
	Game._cash(-5000, "Too much")
	check(Game.money == 0 and Game.ledger[-1].amount == -500, "spend clamps to purse")
	Game._envelope("Run", 40)
	check(got.size() == 3 and got[0][1] == 50 and got[1][1] == -10 and got[2][1] == 40, "cut is 20%% of gross: %s" % [got])
	print("money tests done, fails=", fails)
	get_tree().quit(fails)
