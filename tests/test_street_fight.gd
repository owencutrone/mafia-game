extends Node
## Street fight (Driver autoload): thugs flank/retreat, call backup once, a standing player loses, the AI picks states.
var ok := true
func check(c: bool, what: String) -> void:
	if not c:
		ok = false
		print("FAIL: ", what)

func _ready() -> void:
	await get_tree().process_frame
	var f := StreetFight.new()
	f.msg = Label.new()
	f.rng.seed = 3
	for i in 4:
		f._spawn(Vector2(1020, 100 + i * 140))
	f.started = 4
	var me := {"pos": Vector2(120, 320)}
	var e1 := {"pos": Vector2(500, 320), "hp": 2.0, "max_hp": 2.0, "id": 1, "retreated": 0}
	check(EnemyAI.choose(e1, me, 4) == "flank", "odd id flanks")
	var e2 := {"pos": Vector2(500, 320), "hp": 2.0, "max_hp": 2.0, "id": 2, "retreated": 0}
	check(EnemyAI.choose(e2, me, 4) == "advance", "even id advances")
	e2.hp = 1.0
	check(EnemyAI.choose(e2, me, 4) == "retreat", "hurt retreats")
	check(EnemyAI.wants_backup(2, 4, false) and not EnemyAI.wants_backup(2, 4, true), "backup once")
	check(f.foes[0].kind == 'thug' and f.foes[2].kind == 'gang_soldier', 'enemy mix comes from Arms')
	check(f.foes[2].armor == 'vest', 'soldier wears a vest')
	var rf := StreetFight.new()
	rf.raid = true
	rf.rng.seed = 5
	Game.facts["biz"] = {"heat": 90.0}
	var rk := {}
	for i in 30:
		rk[rf._kind_for(0)] = true
	check(rk.has("swat") and not rk.has("swat_heavy") and not rk.has("swat_sniper"), "high-heat raid leads with SWAT, never a heavy: %s" % str(rk.keys()))
	check(rf._kind_for(1) in ["beat_cop", "detective"], "raid backups are ordinary cops")
	Game.facts["biz"] = {"heat": 5.0}
	check(rf._kind_for(0) == "beat_cop", "low heat: beat cops")
	Game.facts.erase("biz")
	# kill two of four: backup is called
	f.foes[0].dead = true
	f.foes[1].dead = true
	f.step(0.02, Vector2.ZERO, Vector2.INF)
	check(f.backup_called, "backup called")
	for k in 200:
		f.step(0.02, Vector2.ZERO, Vector2.INF)
	check(f.foes.size() == 6, "two more arrive")
	# a player who stands still loses within a minute
	var n := 0
	while not f.done and n < 6000:
		f.step(0.02, Vector2.ZERO, Vector2.INF)
		n += 1
	check(f.done and not f.won, "standing still loses")
	print("STREET FIGHT TEST ", "PASS" if ok else "FAIL")
	get_tree().quit()
