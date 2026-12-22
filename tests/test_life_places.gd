extends Node
## Every Life room is reachable on the map and every Life item can be bought. Run as a Driver autoload.
var ok := true

func check(c: bool, what: String) -> void:
	if not c:
		ok = false
		print("FAIL: ", what)

func _ready() -> void:
	await get_tree().process_frame
	Game.new_game("romano", "")
	Game.facts.biz = Business.start(true, 9999)
	Game.money = 900000000
	var city := City.new()
	for rid in Interiors.ROOMS:
		var r: Dictionary = Interiors.ROOMS[rid]
		if r.has("life"):
			check(city.places.has(rid), "map has place " + rid)
			check(Lifestyle.CATS.has(r.life), "valid tab " + rid)
			check(r.exit is Vector2i and r.spawn is Vector2i, "room spawn " + rid)
	for id in Lifestyle.ITEMS:
		if Lifestyle.ITEMS[id].has("need"):
			Lifestyle.buy(Game, Lifestyle.ITEMS[id].need)
		var msg: String = Lifestyle.buy(Game, id)
		check(not msg.begins_with("$") and not msg.contains("Too soon"), "buy " + id + ": " + msg)
	for i in 30:
		Game.sleep()
	print("LIFE PLACES TEST ", "PASS" if ok else "FAIL")
	get_tree().quit()
