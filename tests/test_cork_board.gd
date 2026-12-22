extends Node
## Run as an autoload (Driver) in a copy of the project: godot --headless
## The People board fills in from the real story flow, never shows your starting family, and shows your own outfit in Part 2.
var ok := true

func check(c: bool, what: String) -> void:
	if not c:
		ok = false
		print("FAIL: ", what)

func _ready() -> void:
	await get_tree().process_frame
	Settings.text_speed = 0
	Game.new_game("romano", "wheelman")
	# the starting family is yours: no tab, never pinned, not even when met
	check(not "romano" in CorkBoard.visible_gangs(), "no Santoro tab")
	Game.meet("sal")
	check(not CorkBoard.is_pinned("sal", "romano"), "Sal never pinned on the board")
	check(CorkBoard.visible_gangs().is_empty(), "no gangs before you meet any: %s" % str(CorkBoard.visible_gangs()))
	# a story scene: Rosa speaks (met, role and gang known) and names Tal (heard of only)
	check(Game.people.rosa.know == 0 and Game.people.tal.know == 0, "unknown to start")
	var holder := {}
	var f := func(): holder.ok = await StoryScenes.play(self, "c2_rosa")
	f.call()
	await _drive()
	check(Game.people.rosa.met and CorkBoard.know("rosa") >= 2, "Rosa met through the story scene")
	check(CorkBoard.know("tal") == 1 and not Game.people.tal.met, "Tal heard of through Rosa's words")
	check("santos" in CorkBoard.visible_gangs(), "Santos tab appears once Rosa is met")
	check("pastel" in CorkBoard.visible_gangs(), "Pastel tab appears once Tal is heard of")
	check(not "hernandez" in CorkBoard.visible_gangs(), "unmet gang stays off the board")
	# meeting again on another day teaches rank and ties
	Game.day += 1
	Game.meet("rosa")
	check(CorkBoard.know("rosa") == 3, "second meeting teaches rank and ties")
	# phone text and call mention people too
	Game.send_text("tony", "Gabriel Hernandez wants a word.")
	check(CorkBoard.know("gabriel") == 1, "text names Gabriel")
	# street regular
	Game.facts.street_met = ["hotdog"]
	check(CorkBoard.street_contacts().size() == 1, "street regular on the contacts board")
	# part 2: your own outfit gets a board with its hires
	Game.owns_gang = true
	Game.facts.hires = {"gigi": {"name": "Gigi Lombardi", "suit": "c06a8a", "skin": "f0c8a8", "secret": "", "day": 1}}
	check(CorkBoard.visible_gangs()[0] == CorkBoard.OWN, "own outfit tab in part 2")
	check("gigi" in CorkBoard.tiers(CorkBoard.OWN).rest, "hire on your board")
	var b := CorkBoard.new()
	add_child(b)
	b.open()
	for i in 3: await get_tree().process_frame
	var tabs: Array = CorkBoard.visible_gangs() + [""]
	for g: String in tabs:
		b.gang_id = g
		b._rebuild()
	for i in 2: await get_tree().process_frame
	b.close()
	Game.new_game("romano", "wheelman")
	print("PASS: cork board" if ok else "FAILED: cork board")
	get_tree().quit(0 if ok else 1)

func _drive() -> void:
	for i in 600:
		await get_tree().process_frame
		var cs: Cutscene = get_tree().get_first_node_in_group("cutscene")
		if cs == null:
			if i > 5: return
			continue
		if cs._asking:
			cs.pick(0)
		else:
			cs.advance()
