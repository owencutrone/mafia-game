extends Node
## Chase rules test (Driver autoload): staying put loses to roadblocks/cops over time; the sim ends either way.
var ok := true
func check(c: bool, what: String) -> void:
	if not c:
		ok = false
		print("FAIL: ", what)

func _ready() -> void:
	await get_tree().process_frame
	var c := Chase.new()
	c.rng.seed = 7
	c.msg = Label.new()
	var n := 0
	while not c.done and n < 5000:
		c.step(0.02, Vector2.ZERO)
		n += 1
	check(c.done, "chase ends")
	check(c.t <= Chase.DURATION + 0.1, "within duration")
	# a bot that dodges to the nearest gap should usually survive
	var c2 := Chase.new()
	c2._spawn = 9999.0 # roadblocks only: a bot that steers through the gaps must win
	c2.rng.seed = 7
	c2.msg = Label.new()
	n = 0
	while not c2.done and n < 5000:
		var tx := 320.0
		for b in c2.blocks:
			if b.y < c2.car.y + 40.0:
				tx = b.gap
		var threats := c2.cops.filter(func(cp): return float(cp.get("lunge", 9.0)) < 0.7)
		if tx == 320.0 and not threats.is_empty():
			var bestd := -1.0
			for cx in [160.0, 220.0, 280.0, 340.0, 400.0, 460.0]:
				var dmin := 999.0
				for cp in threats:
					dmin = minf(dmin, absf(cp.pos.x - cx))
				dmin -= absf(cx - c2.car.x) * 0.05
				if dmin > bestd:
					bestd = dmin
					tx = cx
		c2.step(0.02, Vector2(clampf((tx - c2.car.x) / 20.0, -1, 1), 0))
		n += 1
	print("dodger hp=", c2.hp, " won=", c2.won)
	check(c2.done and c2.won, "a gap-finding bot clears the roadblocks")
	# PIT cop: pulls alongside and shoves; handbrake leaves marks; big hit freezes briefly
	var c3 := Chase.new()
	c3.rng.seed = 3
	c3.msg = Label.new()
	c3.t = 13.0
	c3._spawned = 3
	c3._spawn = 0.0
	c3.step(0.02, Vector2.ZERO)
	check(c3.cops.size() == 1 and c3.cops[0].pit, "fourth cop after 12s is a PIT cop")
	var hp0 := c3.hp
	for i in 400:
		c3.step(0.02, Vector2.ZERO)
		if c3.hp < hp0:
			break
	check(c3.hp < hp0, "PIT cop shoves you")
	c3.vel.x = 200.0
	c3.step(0.02, Vector2(1, 0), true)
	check(not c3.marks.is_empty(), "handbrake leaves tire marks")
	print("CHASE TEST ", "PASS" if ok else "FAIL")
	get_tree().quit()
