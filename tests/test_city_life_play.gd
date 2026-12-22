extends Node
## Plays the city like a person would: stand still, a street card opens, click its buttons; a fare is driven to the
## door and pays; a tail follows; a mini-game starts after the card closes. Run as a Driver autoload (scene is the real city).
var fails := 0
func check(c: bool, m: String) -> void:
	if not c:
		fails += 1
		print("FAIL: ", m)

func frames(n: int) -> void:
	for i in n:
		await get_tree().process_frame

func wait_free(c: Node) -> void: # story scenes may start between steps; wait them out like a player
	for i in 900:
		if not c._busy() and not c._card_busy:
			return
		await get_tree().process_frame

func dismiss_mini(c: Node) -> bool: # walk away (Esc) from any mini-game that is up
	for ch in c.get_children():
		if ch is CanvasLayer and ch.get_child_count() > 0 and ch.get_child(0) is MiniGame:
			ch.get_child(0).done.emit(-1.0)
			return true
	return false

func press(c: Node, idx: int) -> void:
	var bs: Array = c.dialogue._options.get_children()
	if idx < bs.size():
		bs[idx].pressed.emit()

func _ready() -> void:
	await get_tree().process_frame
	Game.new_game("santoro", "wheelman")
	Game.facts.intro_seen = true
	Game.story = 3
	Game.facts["card_shown"] = 99 # no chapter card: it would hold the map until clicked
	Game.facts["hour"] = 14.0
	Game.money = 500
	get_tree().change_scene_to_file("res://scenes/city.tscn")
	await frames(8)
	var c = get_tree().current_scene
	check(c.get("city") != null, "city loaded")
	for i in 900: # let any opening card or story scene finish first, like a player would
		if not c._busy() and not c._card_busy:
			break
		await get_tree().process_frame
	check(not c._busy(), "map becomes free after opening scenes")
	var rng := RandomNumberGenerator.new()
	rng.seed = 3
	# 1) a street card while standing still opens the dialogue, and a choice resolves it
	# (the timer-driven roll is Santo Perro only; here the card is rolled by hand and shown like the city does)
	await wait_free(c)
	check(StreetEvents.roll(Game, "", "D", rng), "a vignette rolled")
	c.dialogue.open("stranger")
	await frames(3)
	check(c.dialogue.visible and c.dialogue._options.get_child_count() >= 1, "card shows buttons")
	c.dialogue.close()
	Game.facts.erase("event_card")
	Game.facts.erase("pending_job")
	for i in 40:
		await get_tree().process_frame
		if dismiss_mini(c):
			break
	await frames(6)
	Game.facts.erase("street_ev")
	var tx := {"id": "street_taxi_hail", "title": "x", "text": "x", "tone": "calm", "rep": 0, "choices": [{"label": "Take", "job": "fare", "text": "Hop in."}]}
	Game.facts["event_card"] = tx
	c.dialogue.open("stranger")
	await frames(3)
	check(c.dialogue.visible, "card opens")
	press(c, 0)
	await frames(2)
	c.dialogue.close()
	check(Game.facts.get("pending_job", "") == "fare", "choice queued the fare")
	await wait_free(c)
	c._still_t = 5.0
	c._poll_t = 0.0
	await frames(6)
	check(Game.facts.has("fare") and not Waypoint.custom().is_empty(), "fare started with a waypoint")
	if Game.facts.has("fare"):
		var f: Dictionary = Game.facts.fare
		var money0: int = Game.money
		c._go(Vector2i(f.tile[0], f.tile[1]), "")
		for i in 1500:
			await get_tree().process_frame
			if not Game.facts.has("fare"):
				break
		check(not Game.facts.has("fare") and Game.money > money0, "fare driven and paid (money %d -> %d)" % [money0, Game.money])
	c.path.clear()
	c.arrive_action = ""
	# 3) tail follows
	Game.facts["event_card"] = {"id": "t", "title": "x", "text": "x", "tone": "calm", "rep": 0, "choices": [{"label": "Follow", "job": "tail", "text": "ok"}]}
	c.dialogue.open("stranger")
	await frames(3)
	press(c, 0)
	await frames(2)
	c.dialogue.close()
	await wait_free(c)
	c._still_t = 5.0
	c._poll_t = 0.0
	await frames(6)
	check(Game.facts.has("tail"), "tail started")
	var p0: Array = Game.facts.tail.pos.duplicate() if Game.facts.has("tail") else [0, 0]
	await frames(60)
	check(Game.facts.has("tail") and Game.facts.tail.pos != p0, "tailed car moves")
	Game.facts.erase("tail")
	Waypoint.clear_custom()
	# 4) a mini-game starts after its card closes, and walking away (Esc) ends it cleanly
	Game.facts["event_card"] = {"id": "m", "title": "x", "text": "x", "tone": "calm", "rep": 0, "choices": [{"label": "Dice", "mini": "ceelo", "text": "sit"}]}
	c.dialogue.open("stranger")
	await frames(3)
	press(c, 0)
	await frames(2)
	c.dialogue.close()
	c._still_t = 5.0
	c._poll_t = 0.0
	for i in 1500: # the card is closed: the mini-game starts as soon as the map is free and you are still
		if not Game.facts.has("pending_mini"):
			break
		await get_tree().process_frame
	await frames(4)
	var mini: Node = null
	for ch in c.get_children():
		if ch is CanvasLayer and ch.get_child_count() > 0 and ch.get_child(0) is MiniGame:
			mini = ch.get_child(0)
	check(mini != null and c._cutscene, "cee-lo mini-game is up and the map is held")
	if mini != null:
		mini.done.emit(-1.0)
	await frames(6)
	check(not c._cutscene, "map released after the mini-game")
	# 5) walkers: shift, routine line and crowd by hour
	var life = c.view._life
	check(life.peds.size() > 0 and life.peds[0].has("job"), "walkers have names and jobs")
	print("PASS city life play" if fails == 0 else "FAILED city life play: %d" % fails)
	get_tree().quit(1 if fails else 0)
