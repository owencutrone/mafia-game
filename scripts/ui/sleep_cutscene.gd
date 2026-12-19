class_name SleepCutscene
extends CanvasLayer
## Sleep-until-morning: fade to dark, the clock runs on while a moon turns into a sun, wake up.
## Usage: var msg: String = await SleepCutscene.play(self)   (Game.sleep() runs while the screen is dark)

var _dim := ColorRect.new()
var _sky: Control
var _clock := Retro.label("", 40, Retro.EDGE, true)
var _sub := Retro.label("", 20, Retro.DIM)
var _t := 0.0 # 0 = night, 1 = morning


static func play(parent: Node) -> String:
	var c := SleepCutscene.new()
	parent.add_child(c)
	var msg: String = await c._run()
	c.queue_free()
	return msg


func _run() -> String:
	layer = 40
	_dim.color = Color.BLACK
	_dim.modulate.a = 0.0
	_dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	_dim.mouse_filter = Control.MOUSE_FILTER_STOP # swallows clicks so nothing happens mid-sleep
	add_child(_dim)
	_sky = Control.new()
	_sky.set_anchors_preset(Control.PRESET_FULL_RECT)
	_sky.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_sky.modulate.a = 0.0
	_sky.draw.connect(_draw_sky)
	add_child(_sky)
	var col := VBoxContainer.new()
	col.set_anchors_preset(Control.PRESET_CENTER)
	col.grow_horizontal = Control.GROW_DIRECTION_BOTH
	col.position = get_viewport().get_visible_rect().size / 2 + Vector2(-150, 60)
	col.custom_minimum_size = Vector2(300, 0)
	_clock.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_sub.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	col.add_child(_clock)
	col.add_child(_sub)
	_sky.add_child(col)
	_set_time(0.0)
	var tw := create_tween()
	tw.tween_property(_dim, "modulate:a", 1.0, 1.0)
	tw.tween_property(_sky, "modulate:a", 1.0, 0.4)
	await tw.finished
	var msg := Game.sleep() # the day ticks over while the player sees the clock run
	var tw2 := create_tween()
	tw2.tween_method(_set_time, 0.0, 1.0, 3.2)
	await tw2.finished
	_sub.text = "Day %d" % Game.day
	await get_tree().create_timer(0.7).timeout
	var tw3 := create_tween()
	tw3.tween_property(_sky, "modulate:a", 0.0, 0.5)
	tw3.tween_property(_dim, "modulate:a", 0.0, 1.2)
	await tw3.finished
	return msg


func _set_time(t: float) -> void:
	_t = t
	var minutes := int(lerpf(23.0 * 60 + 30, 31.0 * 60 + 30, t)) % (24 * 60) # 11:30 PM -> 7:30 AM
	var h := minutes / 60
	var ap := "AM" if h < 12 else "PM"
	_clock.text = "%d:%02d %s" % [(h + 11) % 12 + 1, minutes % 60, ap]
	_sub.text = "Sleeping..." if t < 1.0 else "Day %d" % Game.day
	_dim.color = Color.BLACK.lerp(Color("2a1d18"), clampf((t - 0.7) * 3.3, 0.0, 1.0))
	if _sky:
		_sky.queue_redraw()


func _draw_sky() -> void:
	var vp := get_viewport().get_visible_rect().size
	var c := vp / 2 + Vector2(0, -40)
	var r := 56.0
	var sun := smoothstep(0.35, 0.8, _t)
	var col := Color("dfe3f0").lerp(Color("e9c46a"), sun)
	_sky.draw_circle(c + Vector2(0, -sun * 8), r, col)
	if sun < 1.0:
		var bite := Color(_dim.color.r, _dim.color.g, _dim.color.b, 1.0)
		_sky.draw_circle(c + Vector2(26, -12) * (1.0 - sun), r * 0.85 * (1.0 - sun), bite) # crescent bite fades
	if sun > 0.0:
		for i in 12:
			var a := TAU * i / 12.0
			_sky.draw_line(c + Vector2.from_angle(a) * (r + 10), c + Vector2.from_angle(a) * (r + 10 + 18 * sun), Color(col, sun), 4.0)
