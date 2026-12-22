extends Node
## Part 2 opens with 4 business tabs; the rest unlock later. Run as a Driver autoload.
func _ready() -> void:
	var b := {"guide": 0, "heat": 0}
	var ok := true
	var day1 := ["sell", "buy", "make", "hire", "home", "van", "turf", "report", "heat", "empire", "fronts", "nightlife", "cutaway", "shake"]
	var n := 0
	for id in day1:
		if BusinessPanel.tab_unlocked(id, b, 1): n += 1
	ok = ok and n == 4
	ok = ok and BusinessPanel.tab_unlocked("home", {"guide": 2}, 1)
	ok = ok and BusinessPanel.tab_unlocked("turf", b, 4)
	ok = ok and BusinessPanel.tab_unlocked("fronts", b, 1, true)
	ok = ok and not BusinessPanel.tab_unlocked("empire", b, 6)
	print("PASS: tab unlock" if ok else "FAILED: tab unlock")
	get_tree().quit(0 if ok else 1)
