extends Node
## Run as an autoload (Driver) in a copy of the project: godot --headless
func _ready() -> void:
	_run.call_deferred()

func _fail(msg: String) -> void:
	print("FAIL: ", msg)
	get_tree().quit(1)

func _run() -> void:
	Game.new_game("romano", "wheelman")
	if Game.people.gabriel.met: return _fail("gabriel starts unmet")
	Game.meet("gabriel")
	if not Game.people.gabriel.met: return _fail("meet() should mark met")
	Game.meet_speakers("TONY: boss, a can.\nSAL: Ha!")
	if not Game.people.tony.met or not Game.people.sal.met: return _fail("scripted speakers should be met")
	Game._rel("paulie", 3)
	if not Game.people.paulie.met: return _fail("relationship change should mark met")
	if int(Game.people.gabriel.know) != 2: return _fail("meet gives know 2")
	Game.mention("Rosa Santos runs Uptown")
	if int(Game.people.rosa.know) != 1 or Game.people.rosa.met: return _fail("mention = heard of only")
	Game.meet("not_a_person") # must not crash
	print("PASS: met people")
	get_tree().quit(0)
