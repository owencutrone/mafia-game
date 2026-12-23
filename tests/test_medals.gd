extends Node
## Medals test: run as a Driver autoload in a copy of the repo (like test_ranks.gd).
func _ready() -> void:
	await get_tree().process_frame
	var ok := true
	Game.new_game("romano", "wheelman")
	ok = ok and Medals.check(Game).is_empty()
	Game.day = 9
	Game._cash(300000, "t")
	print("money ", Game.money, " campaign ", Game.campaign)
	var got := Medals.check(Game).map(func(d): return d.id)
	print("medals ", got)
	ok = ok and "first_week" in got and "cash_25k" in got and "cash_1k" in got
	ok = ok and Medals.check(Game).is_empty()
	ok = ok and int(Medals.life(Game).earned) >= 300000
	var pts := Perks.points(Game)
	print("points ", pts)
	ok = ok and pts >= 0
	Game.respect = 200
	print(Perks.spend(Game, "driving"))
	ok = ok and Perks.level(Game, "driving") == 1 and absf(Perks.driving_mult(Game) - 1.06) < 0.001
	var lg := Endgame.legacy(Game.facts.get("biz", {}), Game)
	print("legacy ", lg, " lines ", Endgame.epilogue(Game.facts.get("biz", {}), Game).size())
	ok = ok and lg >= 0 and lg <= 100
	Game.campaign = "perro"
	var st := Missions.st()
	st.proofs = ["clipping", "silence", "ball"]
	st.ended = true
	st.flags.ending = "the_ghost"
	var got2 := Medals.check(Game).map(func(d): return d.id)
	print("story medals ", got2, " cards ", Endgame.story_cards(Game))
	ok = ok and "story_proofs" in got2 and "story_the_ghost" in got2 and Endgame.story_cards(Game).size() == 3
	Game.save_game()
	print("MEDALS TEST ", "PASS" if ok else "FAIL")
	get_tree().quit()
