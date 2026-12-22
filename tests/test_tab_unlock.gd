extends Node
## Part 2 opens with 4 business tabs; the rest unlock later. Run as a Driver autoload.
func _ready() -> void:
	var ok := true
	var b := {"guide": 0, "heat": 0}
	var shown := BusinessPanel.TABS.filter(func(t): return BusinessPanel.tab_unlocked(t[0], b, 1))
	ok = ok and shown.size() == 4
	ok = ok and BusinessPanel.tab_unlocked("home", {"guide": 2}, 1)
	ok = ok and BusinessPanel.tab_unlocked("turf", b, 4)
	ok = ok and BusinessPanel.tab_unlocked("heat", {"heat": 5}, 1)
	print("PASS: tab unlock" if ok else "FAILED: tab unlock")
	get_tree().quit(0 if ok else 1)
