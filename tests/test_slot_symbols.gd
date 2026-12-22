extends Node
## Every Lucky Horseshoe symbol has 12x12 pixel art, with a name and colour, and the art uses only known palette keys.
var ok := true

func check(c: bool, what: String) -> void:
	if not c:
		ok = false
		print("FAIL: ", what)

func _ready() -> void:
	await get_tree().process_frame
	check(SlotSymbols.symbol_count() == SlotMachine.SYMS.size(), "one art entry per symbol")
	for i in SlotSymbols.symbol_count():
		var rows: Array = SlotSymbols.ART[i]
		check(rows.size() == 12, "symbol %d has 12 rows" % i)
		var filled := 0
		for r in rows:
			check(str(r).length() == 12, "symbol %d row is 12 wide: %s" % [i, r])
			for ch in str(r):
				if ch != ".":
					filled += 1
					check(SlotSymbols.PAL.has(ch), "symbol %d palette key %s" % [i, ch])
		check(filled > 30, "symbol %d is not blank" % i)
		check(i < SlotMachine.COLORS.size(), "symbol %d has a colour" % i)
	print("PASS" if ok else "FAILED")
	get_tree().quit(0 if ok else 1)
