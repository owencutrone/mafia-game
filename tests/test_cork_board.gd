extends Node
## Run as an autoload (Driver) in a copy of the project: godot --headless
func _ready() -> void:
	_run.call_deferred()

func _fail(msg: String) -> void:
	print("FAIL: ", msg)
	get_tree().quit(1)

func _run() -> void:
	var scr: GDScript = load("res://scripts/ui/cork_board.gd")
	if scr == null or not scr.can_instantiate(): return _fail("cork_board does not compile")
	Game.new_game("romano", "wheelman")
	var t := CorkBoard.tiers("romano")
	if t.boss != "sal" or t.right != "tony" or not ("paulie" in t.rest): return _fail("romano tiers " + str(t))
	if CorkBoard.tiers("santos").boss != "rosa": return _fail("santos boss should be found by role")
	if not CorkBoard.is_pinned("sal", "romano"): return _fail("own boss should be pinned from the start")
	if CorkBoard.is_pinned("paulie", "romano") == not Game.people.paulie.met: return _fail("unmet grunt pinned")
	if CorkBoard.is_pinned("gabriel", "hernandez"): return _fail("unmet rival boss should be a ?")
	Game.people.gabriel.met = true
	if not CorkBoard.is_pinned("gabriel", "hernandez"): return _fail("met rival boss should be pinned")
	var b := CorkBoard.new()
	add_child(b)
	b.open()
	for i in 3: await get_tree().process_frame
	for g in Game.FACTIONS.keys() + [""]:
		b.gang_id = g
		b._rebuild()
	for i in 2: await get_tree().process_frame
	b.close()
	print("PASS: cork board")
	get_tree().quit(0)
