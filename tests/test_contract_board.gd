extends Node
## Contracts board: extra offers wait behind the active one, expire, and promote. Run as a Driver autoload.
var ok := true

func check(c: bool, what: String) -> void:
	if not c:
		ok = false
		print("FAIL: ", what)

func _ready() -> void:
	await get_tree().process_frame
	var b := {"contract": {"good": "weed", "qty": 5, "mult": 1.25, "days": 1, "buyer": "x"},
		"contract_board": [{"good": "weed", "qty": 5, "mult": 1.25, "days": 4, "buyer": "y"}, {"good": "weed", "qty": 5, "mult": 1.25, "days": 1, "buyer": "z"}]}
	var msg := Contracts.tick(b)
	check(msg != "", "something expired")
	check(b.has("contract") and b.contract.buyer == "y", "next offer promoted, got %s" % str(b.get("contract")))
	check(b.contract_board.is_empty(), "board drained")
	print("CONTRACT BOARD TEST ", "PASS" if ok else "FAIL")
	get_tree().quit()
