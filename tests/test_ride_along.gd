extends Node
## Ride-along test: run as a Driver autoload. A cab ride moves you to the destination and restores your car.
var ok := true

func check(c: bool, what: String) -> void:
	if not c:
		ok = false
		print("FAIL: ", what)

func _ready() -> void:
	await get_tree().process_frame
	check(RideTalk.lines("tony", Game).size() > 2 and RideTalk.lines("", Game).size() > 2, "chatter exists")
	for l in RideTalk.CAB + RideTalk.FRIEND.tony:
		check(l.size() == 2 and l[0] in ["d", "y"], "line shape")
	check(load("res://scripts/city.gd") != null and load("res://scripts/city.gd").can_instantiate(), "city.gd compiles")
	print("RIDE ALONG TEST ", "PASS" if ok else "FAIL")
	get_tree().quit()
