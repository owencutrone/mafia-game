extends Node
## Coach tips show once per key. Run as a Driver autoload.
class FakeHud:
	extends Node
	var n := 0
	func show_news(_t: String) -> void: n += 1
func _ready() -> void:
	Game.new_game("romano", "wheelman")
	var h := FakeHud.new()
	var ok: bool = Coach.once("city", h) and not Coach.once("city", h) and h.n == 1 and not Coach.once("nope", h)
	var cl := Node.new()
	add_child(cl)
	ok = ok and Coach.banner(cl, "fight", Vector2.ZERO) and not Coach.banner(cl, "fight", Vector2.ZERO) and cl.get_child_count() == 1
	print("PASS: coach" if ok else "FAILED: coach")
	get_tree().quit(0 if ok else 1)
