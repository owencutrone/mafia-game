extends Node
## Draws bikes and ragdolls on a flat colour to /tmp/shots/bikes_ragdoll.png. Run as Driver autoload with a display.
class Canvas extends Node2D:
	func _draw() -> void:
		draw_rect(Rect2(0, 0, 400, 200), Color("3a3a40"))
		var rider := {"suit": Color("8a4f3a"), "skin": Color("d9a77e"), "hair": Color("1c1410")}
		CityLife.bike(self, Vector2(40, 40), false, 1.0, "moto", Color("b0303a"), rider, 0.0)
		CityLife.bike(self, Vector2(100, 40), false, 1.0, "moto", Color("2a5a9a"), rider, 1.0)
		CityLife.bike(self, Vector2(160, 40), true, 1.0, "bike", Color("2a9d8f"), rider, 0.0)
		CityLife.bike(self, Vector2(220, 40), false, -1.0, "bike", Color("e9c46a"), rider, -1.0, false)
		var look := PixelPerson.look_for("sal")
		for i in 5:
			PixelPerson.draw_ragdoll(self, Vector2(40 + i * 60, 120), look, i * 1.3, 0.15 * i + 0.1, i / 4.0)
func _ready() -> void:
	DirAccess.make_dir_recursive_absolute("/tmp/shots")
	get_window().size = Vector2i(800, 400)
	await get_tree().process_frame
	get_tree().current_scene.queue_free()
	var c := Canvas.new()
	c.scale = Vector2(3, 3)
	add_child(c)
	for i in 6: await get_tree().process_frame
	get_viewport().get_texture().get_image().save_png("/tmp/shots/bikes_ragdoll.png")
	get_tree().quit(0)
