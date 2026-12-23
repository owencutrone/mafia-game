extends Node
## Roundabouts in TrafficAI: cars enter, circle anticlockwise, exit onto a street, yield to the ring.
var ok := true

func check(c: bool, what: String) -> void:
	if not c:
		ok = false
		print("FAIL: ", what)

func _ready() -> void:
	await get_tree().process_frame
	var city := City.new()
	var view: Node2D = load("res://scripts/view/city_view.gd").new()
	view.city = city
	var segs: Array = view._road_segments()
	var probe := TrafficAI.new()
	probe.setup(segs, 1)
	var centres: Array = []
	for n in probe.nodes:
		if centres.size() < 3 and (centres.is_empty() or n.pos.distance_to(centres[0]) > 600.0):
			centres.append(n.pos)
	var ai := TrafficAI.new()
	ai.set_rings(centres)
	ai.setup(segs, 2)
	var rng := RandomNumberGenerator.new()
	rng.seed = 5
	var cars: Array = []
	for i in 80:
		var c: Dictionary = {}
		var ctr: Vector2 = centres[i % centres.size()]
		var sg: Dictionary = segs[0]
		var cand: Array = segs.filter(func(s): return absf((s.line * 48.0 + 48.0) - (ctr.y if s.h else ctr.x)) < 2.0)
		sg = cand[rng.randi() % cand.size()]
		c = {"h": sg.h, "dir": 1.0 if i % 2 == 0 else -1.0, "speed": rng.randf_range(50, 90)}
		var along: float = ctr.x if sg.h else ctr.y
		c["at"] = clampf(along + (-1.0 if i % 2 == 0 else 1.0) * rng.randf_range(150, 500), maxf(sg.lo, 0.0), sg.hi)
		ai.set_seg(c, sg)
		cars.append(c)
	var entered := 0
	var max_dev := 0.0
	var ring_frames := 0
	var stuck_in_ring := 0
	var was := {}
	for step in 6000:
		ai.step(cars, 0.05, Vector2(-9000, -9000))
		for i in cars.size():
			var c: Dictionary = cars[i]
			if c.has("ring"):
				ring_frames += 1
				if not was.get(i, false):
					entered += 1
				was[i] = true
				var d: float = TrafficAI.pos(c).distance_to(c.ring.ctr)
				max_dev = maxf(max_dev, absf(d - TrafficAI.RING_R))
				c["rt"] = c.get("rt", 0) + 1
				if c.rt > 1200:
					stuck_in_ring += 1
			else:
				was[i] = false
				c.erase("rt")
	check(entered > 20, "cars enter the roundabouts (%d)" % entered)
	check(ring_frames > 300, "cars spend time circling (%d frames)" % ring_frames)
	check(max_dev < 90.0, "ring cars stay near the ring (%.0f px off)" % max_dev)
	check(stuck_in_ring == 0, "no car is stuck circling forever")
	# every car ends on a segment, in bounds
	for c in cars:
		if not c.has("ring"):
			check(c.at >= minf(c.lo, 0.0) - 1.0 and c.at <= c.hi + 1.0, "car back in its street after the ring")
	print("TRAFFIC RINGS TEST ", "PASS" if ok else "FAIL")
	get_tree().quit(0 if ok else 1)
