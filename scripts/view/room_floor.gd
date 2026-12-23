extends Node2D
## The walls and floor of an indoor room, and when `full` also its still decor and furniture, drawn once and
## kept by the renderer (a child canvas item is only re-recorded when queue_redraw() is called on it).
## The room view redraws every frame, so everything that never changes lives here. Sits under the
## parent's drawing (z_index -1); wall props, animated furniture and people are drawn live by the view.
var room: Dictionary = {}
var view: Node2D
var full := false


func _draw() -> void:
	if room.is_empty():
		return
	InteriorStyle.walls(self, room, 0.0, false)
	InteriorStyle.floor(self, room)
	if full and view != null:
		view.draw_static(self)
