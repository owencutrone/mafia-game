extends Node
## Budget: 84 days of Part 2 with every front, every club and the tower lot owned (avg 15 ms, worst 80 ms).
## Runs headless. Add as autoload "Driver" in a repo copy.
func _ready() -> void:
	_run.call_deferred()
func _run() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 5
	Game.new_game("romano", "")
	Game.money = 50000000
	Game._start_outfit(false)
	var b: Dictionary = Game.facts.biz
	Game.crew = Crew.new()
	for id in ["tony", "paulie", "vince"]:
		Game.crew.hire_known(id)
	for id in Fronts.FRONTS.keys():
		var r = Fronts.buy(b, Game, id, rng)
	for id in Nightclub.CLUBS.keys():
		Nightclub.buy(b, Game, id)
	print("fronts owned %d, clubs owned %s" % [Fronts.owned(b).size(), Nightclub.CLUBS.keys().size()])
	Tower.buy_lot(b, Game)
	Tower.start_permit(b, Game)
	var total := 0.0
	var worst := 0.0
	var worst_day := 0
	for d in 84:
		Game.money = 50000000
		var a := Time.get_ticks_usec()
		Game.sleep()
		Game.facts.erase("wait_to")
		var ms := (Time.get_ticks_usec() - a) / 1000.0
		total += ms
		if ms > worst:
			worst = ms
			worst_day = d
	print("84 heavy days: avg %.1f ms, worst %.1f ms (day %d), mem %.0f MB" % [total / 84.0, worst, worst_day, OS.get_static_memory_usage() / 1048576.0])
	var st := Time.get_ticks_usec()
	Game.save_game()
	var save_ms := (Time.get_ticks_usec() - st) / 1000.0
	var save_kb := FileAccess.get_file_as_bytes(Game.SAVE_PATH).size() / 1024.0
	st = Time.get_ticks_usec()
	Game.load_game()
	print("heavy save: %.0f KB, write %.0f ms, load %.0f ms" % [save_kb, save_ms, (Time.get_ticks_usec() - st) / 1000.0])
	if save_kb > 400.0 or save_ms > 250.0:
		print("FAIL: heavy save too big or slow")
		get_tree().quit(1)
		return
	if total / 84.0 > 15.0 or worst > 80.0:
		print("FAIL: heavy Part 2 day simulation over budget")
		get_tree().quit(1)
		return
	print("PASS: heavy day simulation budget")
	get_tree().quit(0)
