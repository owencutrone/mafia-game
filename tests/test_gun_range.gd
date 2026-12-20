extends Node
## Gun range side mission: zones, grades, gating, scene order and a headless run. Run as a Driver autoload in a copy of the repo.
var ok := true

func check(c: bool, what: String) -> void:
	if not c:
		ok = false
		print("FAIL: ", what)

func _drive() -> void:
	for i in 3000:
		await get_tree().process_frame
		var cs: Cutscene = get_tree().get_first_node_in_group("cutscene")
		if cs == null:
			if Game.facts.get("first_gun", false):
				return
			continue
		if cs._asking:
			cs.pick(0)
		else:
			cs.advance()

func _key(k: Key) -> InputEventKey:
	var e := InputEventKey.new()
	e.keycode = k
	e.physical_keycode = k
	e.pressed = true
	return e

func _ready() -> void:
	await get_tree().process_frame
	Settings.text_speed = 0
	Game.new_game("romano", "wheelman")
	check(GunRange.zone(Vector2(0, -78)) == "head" and GunRange.zone(Vector2(0, -20)) == "chest" and GunRange.zone(Vector2(-30, -20)) == "limb" and GunRange.zone(Vector2(90, 0)) == "", "hit zones")
	check(GunRange.points("head") > GunRange.points("chest") and GunRange.damage("head") >= 2.0, "head hurts most")
	check(GunRange.grade(0, 0, 4) == 0 and GunRange.grade(40, 2, 0) == 2 and GunRange.grade(30, 0, 0) == 1, "grades")
	check(not GunRange.has_gun(Game) and GunRange.looseness(Game) == 1.5 and GunRange.jam_chance(Game) > 0.05, "starter pistol is weak")
	# story order: the range comes after the sit-down and before the offer, the heist and the gun shop
	var o: Array = StoryScenes.ORDER
	check(o.find("c3_sitdown_dooho") < o.find("c3_gun_range") and o.find("c3_gun_range") < o.find("c3_offer") and o.find("c3_gun_range") < o.find("c4_planning"), "range sits before the offer and the heist")
	Game.facts.chapter = 3
	check(not StoryScenes.ready("c3_gun_range"), "needs the sit-down first")
	Game.facts.scenes_seen = {"story_c3_sitdown_dooho": true}
	check(StoryScenes.ready("c3_gun_range") and not StoryScenes.ready("c3_sunday_dinner"), "range due, dinner waits")
	check(Game._range_pending(), "the big offer waits for the range")
	check(Shops.buy(Game, "arms", "sights").contains("Frankie"), "gun shop refuses before the range")
	for st: Dictionary in GunRange.data().stages:
		check(["paper", "reload", "silhouette", "cover"].has(st.kind) and st.has("before") and st.has("after"), "stage " + st.title)
	# every lane runs: fire, jam, reload, duck, finish, no script errors
	for st: Dictionary in GunRange.data().stages:
		var g := RangeGame.new()
		g.stage = st.duplicate()
		add_child(g)
		g.pos = Vector2(700, 810) if st.kind == "cover" else Vector2(800, 700)
		for i in 60:
			g._process(0.1)
			g._fire()
			if i % 7 == 0:
				g._reload()
			if i % 11 == 0:
				g.duck = not g.duck
		check(g.shots > 0 or st.kind == "paper", "lane fires: " + st.kind)
		var got := []
		g.finished.connect(func(r): got.append(r))
		g.finish()
		check(got.size() == 1 and got[0].has("score"), "lane reports: " + st.kind)
		g.queue_free()
	var d := {}
	var f := func(): d.ok = await StoryScenes.play(self, "c3_gun_range")
	f.call()
	await _drive()
	check(Game.facts.get("first_gun", false), "you leave with the pistol")
	check(Game.facts.has("range_grade"), "graded")
	check(not Game._range_pending(), "offer no longer waits")
	check(Game.people.sarge.rel > 0, "Sarge likes you")
	print("test_gun_range ", "OK" if ok else "FAILED")
	get_tree().quit(0 if ok else 1)
