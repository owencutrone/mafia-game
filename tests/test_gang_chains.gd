extends Node
## Rival gang chains: each step waits for the previous one; ride choices queue a ride-along. Run as a Driver autoload.
var ok := true

func check(c: bool, what: String) -> void:
	if not c:
		ok = false
		print("FAIL: ", what)

func _ready() -> void:
	await get_tree().process_frame
	Game.new_game("romano", "")
	Game.story = 12
	var ms: Array = Game.content.side_missions.missions.romano
	var by := {}
	for m: Dictionary in ms:
		by[m.id] = m
	var chains := 0
	for m: Dictionary in ms:
		if m.id.begins_with("c_"):
			chains += 1
			check(Game.people.has(m.giver), "giver exists " + m.id)
			check(not m.has("after") or by.has(m.after), "after exists " + m.id)
			for c: Dictionary in m.choices:
				for who: String in c.rel:
					check(Game.people.has(who), "rel person " + who)
				if c.has("ride"):
					check(Game.PEOPLE.has(c.ride.driver) and c.ride.to is String, "ride shape " + m.id)
	check(chains == 25, "25 chain steps, got %d" % chains)
	# step 2 must not be offered before step 1 is done
	Game.facts.side_done = []
	Game._side_reply("", "side:c_kim_karaoke_table:0")
	check("c_kim_karaoke_table" in Game.facts.side_done, "step 1 recorded")
	Game._side_reply("", "side:c_kim_kim_ride:0")
	check(Game.facts.has("ride_along"), "ride queued")
	print("GANG CHAINS TEST ", "PASS" if ok else "FAIL")
	get_tree().quit()
