extends Node
## Hiring test: run as a Driver autoload in a copy of the repo (like test_opening.gd).
var ok := true

func check(c: bool, what: String) -> void:
	if not c:
		ok = false
		print("FAIL: ", what)

func _ready() -> void:
	await get_tree().process_frame
	check(Hiring.CANDIDATES.size() >= 12, "12+ candidates")
	for c in Hiring.CANDIDATES:
		check(Crew.ULTIMATES.has(c.ult) and c.a.size() == Hiring.PROMPTS.size(), "candidate data " + c.id)
	Game.new_game("hernandez", "")
	Game._start_outfit(false)
	Game.money = 5000
	var p: Array = Hiring.pool(Game)
	check(p.size() == 3 and p == Hiring.pool(Game), "3 faces, same all week")
	var id: String = p[0]
	var before := Hiring.report(Game, id)
	print(before)
	for k in ["why", "worst", "want", "never"]:
		print(Hiring.ask(Game, id, k))
	check(Hiring.asked(Game, id).size() == 3, "max 3 questions")
	print(Hiring.report(Game, id))
	print(Hiring.hire(Game, id))
	check(Game.crew != null and Game.crew.members.has(id) and Game.crew.members[id].ultimate_id != "", "hired with locked Ultimate")
	check(not id in Hiring.pool(Game), "hired leave the pool")
	check(Game.person_name(id) == Hiring.get_c(id).name, "name of a hire")
	Game.sleep()
	var mline := Hiring.morning(Game)
	print(mline)
	check(mline != "" and Hiring.roster(Game).size() == 1, "first week at the hideout")
	var panel := BusinessPanel.new()
	add_child(panel)
	panel.open()
	panel.tab = "hire"
	panel._build()
	await get_tree().process_frame
	check(panel.get_child_count() > 0, "hire tab builds")
	print("HIRING TEST ", "PASS" if ok else "FAIL")
	get_tree().quit()
