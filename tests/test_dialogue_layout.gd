extends Node
## Dialogue layout at several window sizes: name ribbon wider than tall, inside the screen,
## sitting above the text; portrait fully on screen. Driver autoload. Set SHOTS=1 env to save PNGs.
func _fail(msg: String) -> void:
	print("FAIL: ", msg)
	get_tree().quit(1)

func _ready() -> void:
	_run.call_deferred()

func _run() -> void:
	Game.new_game("romano", "wheelman")
	var d: DialogueBox = DialogueBox.new()
	add_child(d)
	for sz in [Vector2i(1280, 720), Vector2i(1024, 576), Vector2i(1920, 1080), Vector2i(1111, 650)]:
		get_window().size = sz
		get_window().content_scale_size = Vector2i.ZERO
		for i in 3: await get_tree().process_frame
		d.open("lucia")
		await get_tree().create_timer(0.5).timeout   # let the portrait slide-in finish
		var vp := get_viewport().get_visible_rect().size
		var r: Slab = d._ribbon
		var rr := r.get_global_rect()
		var nm := d._name.text
		if rr.size.x <= rr.size.y * 1.5: return _fail("ribbon not wide %s %s" % [str(sz), str(rr)])
		if d._name.size.x < d._name.get_minimum_size().x - 1: return _fail("name label squeezed " + str(sz))
		if rr.position.x < 0 or rr.end.x > vp.x or rr.position.y < 0: return _fail("ribbon off screen " + str(sz))
		var br := d._bar.get_global_rect()
		if rr.position.y < br.position.y: return _fail("ribbon above bar top is fine only if not overlapping text " + str(sz))
		var pr := d._portrait.get_global_rect()
		if pr.position.x < 0 or pr.position.y < 0 or pr.end.x > vp.x or pr.end.y > vp.y: return _fail("portrait off screen %s %s" % [str(sz), str(pr)])
		if not d._options.get_child(0).get_global_rect().intersection(Rect2(Vector2.ZERO, vp)).has_area(): return _fail("choices not visible " + str(sz))
		if OS.get_environment("SHOTS") != "":
			DirAccess.make_dir_recursive_absolute("/tmp/shots")
			get_viewport().get_texture().get_image().save_png("/tmp/shots/dlg_%d.png" % sz.x)
		print("ok ", sz, " ribbon ", rr, " name '", nm, "'")
		d.close()
	print("PASS: dialogue layout")
	get_tree().quit(0)
