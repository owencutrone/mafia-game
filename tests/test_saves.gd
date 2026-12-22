extends Node
## Saves: round trip, slot isolation, backup recovery, old (v1) save upgrade, future save refused.
## Run: copy the project, add this as autoload "Driver", then godot --headless.
func _ready() -> void:
	_run.call_deferred()

func _fail(msg: String) -> void:
	print("FAIL: ", msg)
	get_tree().quit(1)

func _run() -> void:
	Game.new_game("romano", "wheelman")
	Game.money = 777
	Game.ledger = [{"day": 5, "label": "x", "amount": 3}]
	Game.save_slot = 2
	if not Game.save_game(): return _fail("save slot 2")
	Game.money = 1
	Game.save_slot = 3
	Game.save_game()
	Game.money = 5
	if not Game.load_game(2) or Game.money != 777: return _fail("load slot 2 gave %d" % Game.money)
	if Game.ledger.size() != 1: return _fail("ledger not saved")
	if not Game.load_game(3) or Game.money != 1: return _fail("slot 3 mixed up")
	Game.money = 42
	Game.save_slot = 2
	Game.save_game() # slot 2's .bak is now the 777 save
	var f := FileAccess.open(Game.slot_path(2), FileAccess.WRITE)
	f.store_string("{not json")
	f.close()
	if not Game.load_game(2) or Game.money != 777: return _fail("backup recovery gave %d" % Game.money)
	var old := {"gang": "romano", "ultimate": "wheelman", "money": 90, "respect": 3, "day": 2, "story": 1, "item": "", "job": {}, "facts": {}, "people": {}, "reps": {}, "memories": [], "tile": [10, 14], "location": ""}
	Game._write_safely(Game.slot_path(1), JSON.stringify(old))
	if not Game.load_game(1) or Game.money != 90: return _fail("v1 save did not load")
	Game._write_safely(Game.slot_path(1), JSON.stringify({"version": 999, "money": 1}))
	if Game.load_game(1): return _fail("future save accepted")
	# a save missing most keys still loads with defaults instead of crashing
	Game._write_safely(Game.slot_path(1), JSON.stringify({"gang": "romano", "money": 12}))
	if not Game.load_game(1) or Game.money != 12 or Game.day != 1: return _fail("sparse save did not load")
	print("PASS: saves")
	get_tree().quit(0)
