extends Node
## Driving challenges test (Driver autoload): street race checkpoints + rivals + places, drift scoring from real CarPhysics sliding,
## getaway win / timeout / busted, and payouts through SideGames.settle.
var ok := true

func check(c: bool, what: String) -> void:
	if not c:
		ok = false
		print("FAIL: ", what)

func _ready() -> void:
	await get_tree().process_frame
	Game.new_game("romano", "")
	var city := City.new()
	var home: Vector2i = city.places["home"].door
	var start := Pursuit.center_of(home)
	var car := CarPhysics.new()
	car.is_road = func(t: Vector2i) -> bool: return city.is_road(t)
	car.pos = start

	# street race: route exists, rivals follow roads, reaching every checkpoint finishes
	var ev := DriveEvents.new()
	ev.rng.seed = 5
	ev.start("street_race", city, start)
	check(ev.points.size() >= 2 and ev.rivals.size() == 3, "race has checkpoints and 3 rivals (%d)" % ev.points.size())
	var t := 0.0
	while ev.active() and ev.next < ev.points.size() and t < 300.0:
		car.pos = ev.target()
		ev.update(0.1, car)
		t += 0.1
	check(ev.phase == "done" and ev.score >= 0.0, "race finishes when all checkpoints reached")
	check(ev.place == 1 and ev.score == 1.0, "teleporting wins the race (place %d)" % ev.place)
	# starting on a kerb (not a road tile): rivals still follow the road and take real time to finish
	var kerb := start
	for d in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1), Vector2i(2, 0), Vector2i(0, 2), Vector2i(-2, 0), Vector2i(0, -2)]:
		if not city.is_road(home + d):
			kerb = Pursuit.center_of(home + d)
			break
	var evk := DriveEvents.new()
	evk.rng.seed = 5
	evk.start("street_race", city, kerb)
	for r in evk.rivals:
		check(float(r.len) > 200.0, "rival %s has a real route from a kerb start (len %.0f)" % [r.name, r.len])
	# a car that never moves loses
	var ev2 := DriveEvents.new()
	ev2.rng.seed = 5
	ev2.start("street_race", city, start)
	t = 0.0
	while ev2.active() and t < 300.0:
		ev2.update(0.5, car)
		t += 0.5
	check(ev2.phase == "done" and ev2.score < 0.6, "parked car loses the race (score %.2f)" % ev2.score)
	for r in ev2.rivals:
		check(r.finish_t > 0.0, "rival %s finishes" % r.name)

	# drift: slide a car on open ground; points grow, a wall hit costs, score caps at 1
	var open := CarPhysics.new()
	var dv := DriveEvents.new()
	dv.start("drift", city, start)
	t = 0.0
	while dv.active() and t < 80.0:
		open.throttle = 1.0 if open.speed < 200.0 else 0.4
		open.steer_input = 1.0 if int(t / 2.0) % 2 == 0 else -1.0
		open.handbrake = fmod(t, 2.0) < 0.9
		open.step(0.05)
		dv.update(0.05, open)
		t += 0.05
	check(dv.phase == "done", "drift challenge ends at its time limit")
	check(dv.drift_pts > 100.0, "sliding earns points (%.0f)" % dv.drift_pts)
	check(dv.score > 0.0 and dv.score <= 1.0, "drift score in range (%.2f)" % dv.score)
	var dv2 := DriveEvents.new()
	dv2.start("drift", city, start)
	dv2.drift_pts = 1000.0
	dv2.combo = 3.0
	open.last_impact = 200.0
	dv2.update(0.05, open)
	check(dv2.drift_pts < 1000.0 and dv2.combo == 1.0 and dv2.wall_hits == 1, "wall hit costs points and combo")
	open.last_impact = 0.0
	var dv3 := DriveEvents.new()
	dv3.start("drift", city, start)
	dv3.update(DriveEvents.DRIFT_TIME + 1.0, car)
	check(dv3.score == 0.0, "no sliding scores zero")

	# getaway: reaching the drop in time wins, running out of time loses, busted loses
	var gv := DriveEvents.new()
	gv.rng.seed = 2
	gv.start("getaway", city, start)
	check(gv.points.size() == 1 and gv.limit >= 40.0, "getaway has a drop and a time limit (%.0f)" % gv.limit)
	car.pos = gv.target()
	gv.update(0.1, car)
	check(gv.phase == "done" and gv.score >= 0.55, "reaching the drop passes (%.2f)" % gv.score)
	var gl := DriveEvents.new()
	gl.rng.seed = 2
	gl.start("getaway", city, start)
	car.pos = start
	gl.update(gl.limit + 1.0, car)
	check(gl.phase == "done" and gl.score < SideGames.GAMES.getaway.min, "timeout fails the test")
	var gb := DriveEvents.new()
	gb.rng.seed = 2
	gb.start("getaway", city, start)
	var pu := Pursuit.new()
	pu.busted = true
	gb.update(0.1, car, pu)
	check(gb.phase == "done" and gb.score == 0.0, "busted fails the test")

	# rewards go through settle
	Game.story = 3
	Game.money = 1000
	var m0: int = Game.money
	SideGames.settle(Game, "street_race", 1.0)
	check(Game.money > m0 + 300, "race win pays out (net %d)" % (Game.money - m0))
	m0 = Game.money
	SideGames.settle(Game, "drift", 1.0)
	check(Game.money > m0, "drift pays")
	m0 = Game.money
	SideGames.settle(Game, "getaway", 0.0)
	check(Game.money == m0, "failed getaway pays nothing")
	for id in DriveEvents.IDS:
		check(SideGames.GAMES.has(id) and id in SideGames.DRIVES, "%s registered" % id)
	check(DriveEvents.why_not(Game, "street_race") != "" or Game.vehicle != "", "no car, no event")

	if ok:
		print("test_drive_events OK")
	get_tree().quit(0 if ok else 1)
