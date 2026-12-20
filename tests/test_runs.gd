extends Node
## Free runs never repeat, finishing a tier promotes you, street scenarios never repeat. Run as a Driver autoload like test_ranks.gd.
func _ready() -> void:
	await get_tree().process_frame
	var ok := true
	Game.new_game("romano", "wheelman")
	Game.story = 12
	var seen: Array = []
	var start_rank: int = Game.rank_index()
	for i in 5:
		var r: Dictionary = {"text": "", "options": []}
		Game._boss_work(r, "work", "sal")
		var k: String = str(Game.facts.get("run_key", ""))
		ok = ok and k != "" and not k in seen
		seen.append(k)
		var rd: Array = Game.facts.get("runs_done", [])
		rd.append(k)
		Game.facts.runs_done = rd
	var r2: Dictionary = {"text": "", "options": []}
	Game._boss_work(r2, "work", "sal")
	print("rank ", start_rank, " -> ", Game.rank_index(), " key ", Game.facts.get("run_key", ""))
	ok = ok and Game.rank_index() == start_rank + 1 and str(Game.facts.run_key).begins_with("1:")
	var n := 0
	for i in 60:
		if Game.start_encounter("R") and Game.facts.has("enc"):
			n += 1
			Game.facts.erase("enc")
	var s: Array = Game.facts.get("enc_seen", [])
	var uniq := {}
	for e in s:
		uniq[e] = true
	ok = ok and uniq.size() == s.size()
	print("RUNS TEST ", "PASS" if ok else "FAIL")
	get_tree().quit()
