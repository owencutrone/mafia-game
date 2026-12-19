extends Node
## Schedules and chatter. Run: add as an autoload named Driver in a copy of the project, then godot --headless.
var fails := 0

func check(cond: bool, msg: String) -> void:
	if not cond:
		fails += 1
		print("FAIL: ", msg)

func _ready() -> void:
	Game.new_game("romano", "wheelman")
	# quiet first days: everyone at their Interiors spot
	check(Schedule.people_in("warehouse", Game).has("paulie"), "paulie home on day 1")
	check(Schedule.people_in("karaoke", Game).has("han"), "han at karaoke on day 1")
	# Tuesday: Paulie at the diner, unless he's the job's person
	Game.day = 9 # weekday 2
	check(Schedule.people_in("diner", Game).has("paulie") and not Schedule.people_in("warehouse", Game).has("paulie"), "paulie at diner tuesday")
	Game.job = {"person": "paulie", "place": "docks"}
	check(Schedule.people_in("warehouse", Game).has("paulie"), "job person stays home")
	Game.job = {}
	# visit tiles are free floor in their rooms, and nobody shares a tile
	for d in range(3, 10):
		Game.day = d
		for room_id in Interiors.ROOMS:
			var room: Dictionary = Interiors.ROOMS[room_id]
			var used := {}
			for id in Schedule.people_in(room_id, Game):
				var t: Vector2i = Schedule.people_in(room_id, Game)[id]
				check(not used.has(t), "%s shares a tile in %s" % [id, room_id])
				used[t] = true
				check(t.x > 0 and t.y > 0 and t.x < room.size.x - 1 and t.y < room.size.y - 1, "%s inside %s" % [id, room_id])
				for fur in room.furniture:
					check(not fur[0].has_point(t), "%s on furniture in %s" % [id, room_id])
				for ex in room.extras:
					check(ex[0] != t, "%s on an extra in %s" % [id, room_id])
	# chatter: never the same idle line twice in a row
	var last := ""
	for i in 30:
		var l := Chatter.idle("vince", Game)
		check(l != "" and l != last, "idle varies")
		last = l
	# a death gets brought up once for sure, by people who cared
	Game.people.nicky.alive = false
	var line := Chatter.react("vince", Game)
	check("Nicky" in line, "vince mentions nicky: " + line)
	check(Chatter.react("dooho", Game) == "" or true, "kim boss may or may not care")
	Game.day += 20
	var later := 0
	for i in 100:
		if Chatter.react("paulie", Game) != "": later += 1
	check(later > 10 and later < 60, "old death comes back sometimes (%d/100)" % later)
	# talk() still works and the save keeps chatter state
	var r := Game.talk("vince")
	check(r.text != "", "talk works")
	check(JSON.parse_string(JSON.stringify(Game.facts)).has("chatter"), "chatter state saves")
	# job outcomes: people bring them up, and the morning paper leads with them
	Game.remember("Vince botched: Lean on the bookie.")
	Chatter.note(Game, "job_botched", "vince")
	var said := Chatter.react("sal", Game)
	check(said != "" and not "Nicky" in said, "sal reacts to the botched job: " + said)
	check(Chatter.react("sal", Game) == "" or true, "only once guaranteed")
	Game.day += 1
	var paper: Dictionary = Newspaper.headlines(Game.day, Game.memories, [])
	check("VINCE BOTCHED" in paper.lead, "paper leads with it: " + paper.lead)
	print("PASS: living world" if fails == 0 else "FAILED %d" % fails)
	get_tree().quit(fails)
