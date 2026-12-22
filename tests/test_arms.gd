extends SceneTree
## Headless: godot --headless -s tests/test_arms.gd  (Arms data sanity and balance bounds)
var fails := 0

func check(c: bool, m: String) -> void:
	if not c:
		fails += 1
		print("FAIL: ", m)

func _init() -> void:
	var guns := 0
	for id in Arms.WEAPONS:
		var w: Dictionary = Arms.WEAPONS[id]
		if w.class != "melee" and w.class != "thrown":
			guns += 1
		check(w.price <= 10000, id + " price under endgame cap")
		check(w.has("sold"), id + " has sold list")
	check(guns >= 15, "at least 15 guns, got %d" % guns)
	for id in Arms.ENEMIES:
		var e: Dictionary = Arms.ENEMIES[id]
		check(Arms.WEAPONS.has(e.weapon), id + " weapon exists")
		check(Arms.ARMOR.has(e.armor), id + " armor exists")
	# armor works and pen defeats it
	check(Arms.hit_damage("pistol", "chest", "vest") < Arms.hit_damage("pistol", "chest"), "vest soaks 9mm")
	check(Arms.hit_damage("ak", "chest", "vest") == Arms.hit_damage("ak", "chest"), "rifle ignores vest")
	check(Arms.hit_damage("pistol", "head", "none", true) < Arms.hit_damage("pistol", "head"), "helmet soaks head hit")
	check(Arms.hit_damage("bolt_sniper", "chest", "riot_gear", true) == 3.0, "sniper beats riot gear")
	# time-to-kill sanity
	check(Arms.shots_to_down("pistol", "thug") == 2, "pistol downs a thug in 2")
	check(Arms.shots_to_down("pistol", "swat_heavy") > 6 and Arms.shots_to_down("pistol", "swat_heavy") <= 10, "pistol is bad but not hopeless against heavy SWAT")
	check(Arms.shots_to_down("pistol", "swat") <= 6 and Arms.shots_to_down("pistol", "gang_lieutenant") <= 7, "pistol can win against SWAT and lieutenants")
	check(Arms.shots_to_down("bolt_sniper", "swat_heavy") <= 2, "sniper answers heavy SWAT")
	check(Arms.shots_to_down("deagle", "swat") < Arms.shots_to_down("pistol", "swat"), "deagle beats pistol on SWAT")
	check(Arms.police_for_heat(0.0) == "beat_cop" and Arms.police_for_heat(90.0, 0.5) == "swat_heavy", "heat escalation")
	check(Arms.stock("black").size() > Arms.stock("pawn").size(), "black market stocks most")
	check(Arms.weapon("nope").dmg == 1.0, "defaults for unknown ids")
	check(Arms.weapon("shotgun").name == "Pump shotgun", "old shotgun id aliases")
	for k in ["brawler", "gang_shotgunner", "gang_heavy", "gang_marksman"]:
		check(Arms.enemy(k).style != "shoot", k + " has its own fight style")
	check(Arms.shots_to_down("pistol", "gang_heavy") <= 12, "pistol can still drop a gang heavy")
	print("Arms test: ", "OK" if fails == 0 else "%d FAILED" % fails)
	quit(1 if fails else 0)
