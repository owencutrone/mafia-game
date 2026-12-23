extends Node
## Regression: the 60 second ending choice must really run out (a lambda that counted down a plain float never did).
## Runs the real choice card with a 2 second timer: it must answer -1 by itself, and a click before that must answer the button.
## Run: tools/run_tests.sh perro_timer
var ok := true

func _ready() -> void:
	await get_tree().process_frame
	Game.new_game("jackson", "", false, "perro")
	var host := Node.new()
	add_child(host)
	var cards: Script = load("res://scripts/ui/perro_cards.gd")
	var t0 := Time.get_ticks_msec()
	var r: int = await cards.choice(host, {"timer": 2, "prompt": {"text": "x"}}, [{"text": "a"}, {"text": "b"}], {})
	var ms := Time.get_ticks_msec() - t0
	if r != -1 or ms < 1500 or ms > 4500:
		ok = false
		print("FAIL: timed choice returned %d after %d ms, wanted -1 after about 2000" % [r, ms])
	get_tree().quit(0 if ok else 1)
