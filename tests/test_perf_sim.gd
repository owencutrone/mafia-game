extends Node
## Budget for the Part 2 day simulation: sleeping through 90 days must stay cheap and must not
## grow memory. Runs headless. Add as autoload "Driver" in a repo copy.
const AVG_MS := 15.0
const WORST_MS := 80.0
const GROWTH_MB := 8.0

func _ready() -> void:
	_run.call_deferred()

func _run() -> void:
	Game.new_game("romano", "wheelman")
	Game.facts.intro_seen = true
	Game.money = 1000000
	for i in 5: Game.sleep() # warm up caches
	var m0 := OS.get_static_memory_usage()
	var total := 0.0
	var worst := 0.0
	for d in 90:
		var t0 := Time.get_ticks_usec()
		Game.sleep()
		var ms := (Time.get_ticks_usec() - t0) / 1000.0
		total += ms
		worst = maxf(worst, ms)
	var grew := (OS.get_static_memory_usage() - m0) / 1048576.0
	print("90 days: avg %.1f ms, worst %.1f ms, memory +%.1f MB" % [total / 90.0, worst, grew])
	if total / 90.0 > AVG_MS or worst > WORST_MS or grew > GROWTH_MB:
		print("FAIL: day simulation over budget")
		get_tree().quit(1)
		return
	print("PASS: day simulation budget")
	get_tree().quit(0)
