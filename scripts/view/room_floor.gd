extends Node2D
## The walls and floor of an indoor room, drawn once and kept by the renderer (a child canvas item is only re-recorded
## when queue_redraw() is called on it). The room view redraws every frame, so the many floor tiles
## and wall rects live here instead (wall signs no longer blink). Sits under the parent's drawing (z_index -1).
var room: Dictionary = {}


func _draw() -> void:
	if not room.is_empty():
		InteriorStyle.walls(self, room, 0.0)
		InteriorStyle.floor(self, room)
