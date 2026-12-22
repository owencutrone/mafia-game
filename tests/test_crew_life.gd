extends Node
## Headless: add as a Driver autoload (see other tests)
var fails := 0

func check(cond: bool, msg: String) -> void:
	if not cond:
		fails += 1
		print("FAIL: ", msg)

func _ready() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 7
	var c := Crew.new()
	c.hire_known("tony"); c.hire_known("paulie"); c.hire_known("vince")
	var l := CrewLife.new()

	# payday: generous vs short, envy gossip, promise kept or broken
	var pay := l.payday(c, 7, {"vince": "generous", "paulie": "short"})
	check(pay.cost == CrewLife.wage_for(8) + CrewLife.wage_for(3) * 3 / 2 + CrewLife.wage_for(5) / 2, "payday cost %d" % pay.cost)
	check("paid short (-8)" in l.reasons("paulie", 7), "named reason: " + str(l.reasons("paulie", 7)))
	check(pay.gossip.size() > 0 and "paulie knows" in pay.gossip[0], "paulie envies vince: " + str(pay.gossip))
	var pay2 := l.payday(c, 14, {"paulie": "short"})
	check(pay2.dispute.get("id", "") == "paulie", "broken promise dispute")
	check("you broke a promise (-12)" in l.reasons("paulie", 14), "broken promise reason")

	# moods: a death drops everyone; bands
	check(l.band(c, "tony", 14) == "Steady", "tony steady")
	l.on_job(c, "vince", "death", 15)
	c.members.vince.alive = false
	check("lost a friend (-15)" in l.reasons("paulie", 15), "friend died reason")
	check(l.band(c, "paulie", 15) == "Cracking", "paulie cracking: %d" % l.mood(c, "paulie", 15))
	check(l.band(c, "paulie", 40) != "Cracking", "thoughts fade")

	# wants turn ambition into loyalty
	l.set_want("tony", "seat")
	for w in 4: l.week_tick(c, 21 + w * 7, rng)
	check(c.members.tony.ambition >= 12, "unmet want grows ambition")
	var loy: int = c.members.tony.loyalty
	l.satisfy_want(c, "tony", 50)
	check(c.members.tony.ambition == 0 and c.members.tony.loyalty > loy, "want met")

	# skimming: a disloyal, ambitious man starts skimming and leaves clues
	c.members.paulie.loyalty = 20
	c.members.paulie.ambition = 30
	for w in 6: l.week_tick(c, 60 + w * 7, rng)
	check(l.people.paulie.skim.active, "paulie skims")
	var got := l.hand_in("paulie", 380, 102)
	check(got < 380, "skimmer hands in less")
	check(l.hand_in("tony", 200, 102) == 200, "honest man hands in all")
	var lines := l.ledger_lines(103)
	check(lines.size() == 2 and "(expected $380)" in lines[0] and not "expected" in lines[1], str(lines))
	check(l.flag("paulie", 103) and not l.flag("tony", 103), "flag finds the short line only")
	check(not l.audit("tony", 103) and "humiliated (-10)" in l.reasons("tony", 103), "auditing an honest man humiliates")
	l.mark_bills("paulie"); l.hand_in("paulie", 100, 104)
	check(l.evidence("paulie") == 3, "marked bills prove it")
	var conf := l.confront(c, "paulie", "demote", 105)
	check(conf.guilty and conf.loyalty_hit_to_others == 0, "guilty demote, no blowback")
	var wrong := l.confront(c, "tony", "exile", 105)
	check(not wrong.guilty and c.members.paulie.loyalty < 20, "wrongly punishing tony costs loyalty")

	# save round trip
	var l2 := CrewLife.from_dict(JSON.parse_string(JSON.stringify(l.to_dict())))
	check(l2.reasons("paulie", 105) == l.reasons("paulie", 105) and l2.ledger_lines(103) == l.ledger_lines(103), "save round trip")

	print("PASS: crew life" if fails == 0 else "FAILED %d" % fails)
	get_tree().quit(fails)
