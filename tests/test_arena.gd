extends SceneTree
## Headless: godot --headless -s tests/test_arena.gd  (DEV arena combat rules, scripted fight)
var fails := 0

func check(c: bool, m: String) -> void:
	if not c:
		fails += 1
		print("FAIL: ", m)

func _init() -> void:
	var s := ArenaSim.new()
	s.setup({"seed": 3, "player": {"weapon": "pistol", "medkits": 2}, "rooms": [
		{"enemies": ["fist"], "allies": 0, "cover": false},
		{"enemies": ["pistol", "pistol"], "allies": 1, "cover": true}]})
	var p: Dictionary = s.player()
	# fists: a close enemy loses hp
	s.set_weapon(p, "fist")
	var e: Dictionary = s.alive_enemies()[0]
	e.pos = p.pos + Vector2(26, 0)
	for i in 12:
		s.fire(p, e.pos)
		s.step(0.5)
	check(e.dead, "fists kill a 2hp enemy")
	check(s.room_clear() and s.next_room(), "room clear then next room")
	s.enemy_ai = false
	p.hp = 3.0
	# guns, reload, jam
	s.set_weapon(p, "pistol")
	check(p.ammo == 8, "pistol mag 8")
	p.ammo = 0
	check(not s.fire(p, p.pos + Vector2(100, 0)), "empty pistol clicks")
	s.reload(p)
	s.step(2.0)
	check(p.ammo == 8, "reload refills")
	p.jammed = true
	check(not s.fire(p, p.pos + Vector2(100, 0)), "jammed gun will not fire")
	s.reload(p)
	s.step(1.0)
	check(not p.jammed, "R clears a jam")
	s.set_weapon(p, "shotgun")
	check(p.ammo == 2, "shotgun mag 2")
	# vest soaks a chest hit, head hit hurts, limb scratches
	var foe: Dictionary = s.alive_enemies()[0]
	p.vest = true
	s.hit(p, "chest", 1.0, foe)
	check(p.hp == 3.0 and not p.vest, "vest soaks one chest hit")
	s.hit(p, "limb", 1.0, foe)
	check(is_equal_approx(p.hp, 2.5) and ArenaSim.state_of(p) == "wounded", "limb scratch wounds")
	# heal self
	p.action = {}
	check(s.start_action(p, "heal"), "heal starts")
	s.step(3.1)
	check(p.hp == 3.0 and p.medkits == 1, "medkit heals self")
	# down, ally revives player
	s.god = false
	s.hit(p, "head", 1.0, foe)
	s.hit(p, "head", 1.0, foe)
	check(p.down, "two head shots put the player down")
	var ally: Dictionary = {}
	for f in s.fighters:
		if f.team == "a":
			ally = f
	check(not ally.is_empty(), "room 2 has a teammate")
	p.pos = ally.pos + Vector2(20, 0)
	for i in 80:
		s.step(0.1)
	check(not p.down and p.hp > 0.0, "teammate revives player")
	# player revives and drags a downed ally
	s.hit(ally, "head", 1.0, foe)
	s.hit(ally, "head", 1.0, foe)
	check(ally.down, "ally down")
	ally.pos = p.pos + Vector2(30, 0)
	s.toggle_drag(p)
	check(p.dragging >= 0, "drag grabs him")
	p.face = Vector2.LEFT
	for i in 20:
		s.move(p, Vector2.LEFT * 4.0)
		s.step(0.1)
	check(ally.pos.distance_to(p.pos) < 60.0, "dragged ally follows")
	s.toggle_drag(p)
	var b0: float = ally.bleed
	s.step(1.0)
	check(ally.bleed < b0, "bleed resumes when let go")
	check(s.start_action(p, "revive"), "revive starts")
	s.step(2.6)
	check(not ally.down and ally.hp == 1.0, "player revives ally")
	# god mode and enemy AI
	s.god = true
	s.enemy_ai = true
	var shooter: Dictionary = s.alive_enemies()[0]
	shooter.pos = p.pos + Vector2(180, 0)
	shooter.cd = 0.0
	var hp0: float = p.hp
	for i in 200:
		s.step(0.05)
	check(p.hp == hp0, "god mode ignores damage")
	check(shooter.get("alert", false), "enemy AI noticed us")
	# bleed out
	var q: Dictionary = s.spawn("a", "pistol", Vector2(200, 200))
	s.hit(q, "head", 1.0, foe)
	s.hit(q, "head", 1.0, foe)
	s.step(31.0)
	check(q.dead, "unattended downed ally bleeds out")
	print("arena test: ", "OK" if fails == 0 else "%d FAILED" % fails)
	quit(1 if fails > 0 else 0)
