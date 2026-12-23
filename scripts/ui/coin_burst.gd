class_name CoinBurst
## A fountain of gold coins that arc up and fall, plus an optional "+$250" pop. Pure decoration, never blocks the mouse.

static func spawn(host: Control, global_pos: Vector2, count: int, amount := 0) -> void:
	if host == null or not host.is_inside_tree() or count <= 0:
		return
	var origin: Vector2 = host.get_global_transform().affine_inverse() * global_pos
	for i in count:
		var coin := ColorRect.new()
		coin.color = Color("c9962b")
		coin.size = Vector2(12, 12)
		coin.mouse_filter = Control.MOUSE_FILTER_IGNORE
		var shine := ColorRect.new()
		shine.color = Color("f5d76e")
		shine.position = Vector2(2, 2)
		shine.size = Vector2(6, 6)
		shine.mouse_filter = Control.MOUSE_FILTER_IGNORE
		coin.add_child(shine)
		coin.position = origin
		coin.z_index = 50
		host.add_child(coin)
		var dx := randf_range(-140.0, 140.0)
		var up := randf_range(60.0, 150.0)
		var t := randf_range(0.55, 0.9)
		var tw := coin.create_tween()
		tw.set_parallel(true)
		tw.tween_property(coin, "position:x", origin.x + dx, t)
		tw.tween_property(coin, "position:y", origin.y - up, t * 0.4).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
		tw.chain().tween_property(coin, "position:y", origin.y + 60.0, t * 0.6).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
		tw.parallel().tween_property(coin, "modulate:a", 0.0, t * 0.6)
		tw.chain().tween_callback(coin.queue_free)
	if amount > 0:
		var l := Retro.label("+$%s" % Retro.fmt(amount), 30, Color("7fd18b"), true)
		l.add_theme_color_override("font_outline_color", Color.BLACK)
		l.add_theme_constant_override("outline_size", 6)
		l.mouse_filter = Control.MOUSE_FILTER_IGNORE
		l.position = origin + Vector2(-30, -50)
		l.z_index = 51
		host.add_child(l)
		var tw2 := l.create_tween().set_parallel(true)
		tw2.tween_property(l, "position:y", l.position.y - 60.0, 1.0).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
		tw2.tween_property(l, "modulate:a", 0.0, 0.6).set_delay(0.6)
		tw2.chain().tween_callback(l.queue_free)
