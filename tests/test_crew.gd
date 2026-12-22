extends Node
## Headless test: add as a Driver autoload (see other tests)

var fails := 0

func check(cond: bool, msg: String) -> void:
	if not cond:
		fails += 1
		print("FAIL: ", msg)

func _ready() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 42
	var c := Crew.new()
	c.hire("vince", 3, 4)
	c.hire("paulie", 5, 5)
	c.hire("tony", 8, 8)

	# risk formula
	check(is_equal_approx(c.death_chance("tony", 5), 0.02), "floor when danger <= skill")
	check(is_equal_approx(c.death_chance("vince", 6), 3 * 0.08 + 2 * 0.04), "formula")
	check(c.death_chance("vince", 10) == 0.4, "cap 0.4 (Owen)")
	check(Crew.rank(3) == "Green" and Crew.rank(8) == "Veteran", "ranks")

	# right hand needs skill
	check(not c.set_right_hand("vince"), "green grunt can't be right hand")
	check(c.set_right_hand("tony"), "tony is right hand")

	# training caps at 6
	c.hire("kid", 2, 3)
	c.train("kid", 100)
	check(c.get_member("kid")["skill"] == Crew.TRAIN_MAX_SKILL, "training cap")

	# green grunts die a lot on danger 7; tony rarely
	var vince_deaths := 0
	var tony_deaths := 0
	for i in 1000:
		var t := Crew.new()
		t.hire("vince", 3, 4); t.hire("tony", 8, 8); t.set_right_hand("tony")
		var r := t.send(["vince", "tony"], 7, rng, 0)
		if "vince" in r["dead"]: vince_deaths += 1
		if "tony" in r["dead"]:
			tony_deaths += 1
			check(r["right_hand_lost"] and r["loyalty_hit"] == -20, "right hand loss reported")
			if t.members["vince"]["alive"]:
				check(t.members["vince"]["loyalty"] == 30, "crew loyalty hit")
	print("danger 7 deaths /1000: vince ", vince_deaths, " tony ", tony_deaths)
	check(vince_deaths > 320 and vince_deaths < 480, "vince capped at 40%")
	check(tony_deaths < 50, "tony ~2%")

	# hurt members sit out; save/load round trip through JSON
	c.members["paulie"]["hurt_until_day"] = 5
	check(not c.is_available("paulie", 4), "hurt sits out")
	var r2 := c.send(["paulie"], 1, rng, 4)
	check(r2["results"].is_empty(), "hurt skipped")
	var c2 := Crew.from_dict(JSON.parse_string(JSON.stringify(c.to_dict())))
	check(c2.right_hand == "tony" and c2.members.size() == c.members.size(), "save round trip")
	check(c2.death_chance("vince", 6) == c.death_chance("vince", 6), "same after load")

	# gang relations
	var g := GangRelations.new()
	g.seed([{"id": "romano", "rivals": ["hernandez"], "allies": ["santos"]},
		{"id": "hernandez", "rivals": ["romano", "kim"], "allies": ["santos"]}])
	check(g.is_rival("romano", "hernandez") and g.is_ally("santos", "romano"), "seeded")
	g.apply("killing", "hernandez", "romano")
	check(g.is_war("romano", "hernandez"), "killing -> war")
	var base := GangRelations.new(); base.seed([{"id": "romano", "rivals": ["hernandez"]}])
	g.tick_day(10, base)
	check(g.get_rel("romano", "hernandez") == -69, "cools toward baseline")
	var g2 := GangRelations.from_dict(JSON.parse_string(JSON.stringify(g.to_dict())))
	check(g2.get_rel("hernandez", "romano") == -69, "gang save round trip")

	# grief and ambition
	var t2 := Crew.new()
	t2.hire("a", 3, 5); t2.hire("tony", 8, 8); t2.set_right_hand("tony")
	t2.members["a"]["grief_until_day"] = 3
	check(t2.death_chance("a", 6, 2) > t2.death_chance("a", 6, 9), "grief raises risk")
	for i in 8: t2.send(["tony"], 6, rng, 20 + i * 5)
	check(t2.right_hand == "" or t2.right_hand_restless(), "risked right hand gets restless")

	# ultimates
	var u := Crew.new()
	u.hire("tony", 8, 8, 50, "iron_nerve"); u.hire("vince", 3, 4, 50, "wheelman")
	check(not u.set_ultimate("tony", "lucky"), "ultimate is locked")
	if Crew.ABILITIES: # skipped while special abilities are off (flag Crew.ABILITIES)
		check(u.job_skill("vince", ["driving"]) == 5.0 and u.job_skill("vince") == 2.0, "wheelman edge/weakness")
		check(u.nerve("tony") == 10.0, "iron nerve edge")
		var saved := 0
		for i in 200:
			var v := Crew.new(); v.hire("t", 1, 1, 50, "iron_nerve")
			var r3 := v.send(["t"], 10, rng, 100)
			if r3["results"][0].get("moment", "") == "iron_nerve": saved += 1
			check(r3["dead"].is_empty(), "iron nerve survives first fatal")
		check(saved > 50, "iron nerve moment fires")
		var h := Crew.new(); h.hire("kid", 1, 1); h.hire("hen", 9, 9, 50, "mother_hen")
		var hen_saves := 0
		for i in 200:
			for k in ["kid", "hen"]:
				h.members[k]["alive"] = true; h.members[k]["hurt_until_day"] = -1
			var r4 := h.send(["kid", "hen"], 10, rng, 1000 + i * 10)
			if r4["results"][0].get("moment", "") == "mother_hen": hen_saves += 1
			check(not "kid" in r4["dead"], "mother hen saves kid")
		check(hen_saves > 40, "mother hen fires")
	var u2 := Crew.from_dict(JSON.parse_string(JSON.stringify(u.to_dict())))
	check(u2.members["tony"]["ultimate_id"] == "iron_nerve", "ultimate saved")

	var d := GangRelations.with_defaults()
	check(d.is_rival("ocampo", "romano") and d.is_ally("kim", "ocampo") and not d.is_rival("santos", "dixon"), "default roster")
	var k := Crew.new(); k.hire_known("tony")
	check(k.set_right_hand("tony") and k.members["tony"]["ultimate_id"] == "iron_nerve", "starters")

	print("PASS" if fails == 0 else "FAILED %d" % fails)
	get_tree().quit(fails)
