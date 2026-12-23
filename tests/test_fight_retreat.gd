extends Node
## Regression (bug hunt): a hurt foe whose cover cannot be reached kept "retreating" for ever, so the fight never ended.
var ok := true


func _ready() -> void:
	_run.call_deferred()


func _run() -> void:
	Game.new_game("jackson", "", false, "perro")
	var f := StreetFight.new()
	f.cover = [Rect2(0, 0, 3000, 3000)] # the foe's retreat spot is inside a wall: unreachable
	f.player = {"pos": Vector2(200, 300), "hp": 4, "face": Vector2.RIGHT}
	f._spawn(Vector2(600, 300), "thug")
	f.foes[0].hp = 1.0
	f.foes[0].max_hp = 2.0
	var state := ""
	for i in 400: # 40 seconds
		f.step(0.1, Vector2.ZERO, Vector2.INF)
		state = str(f.foes[0].state)
	if state == "retreat":
		ok = false
		print("FAIL: foe still retreating after 40s with unreachable cover")
	print("PASS: fight retreat" if ok else "FAILED: fight retreat")
	f.free()
	get_tree().quit(0 if ok else 1)
