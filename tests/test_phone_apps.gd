extends Node
## Every phone app needs a title, a colour, an icon glyph and a page that fills with content.
## Run as an autoload (Driver) in a copy of the project: godot --headless
func _ready() -> void:
	_run.call_deferred()

func _fail(msg: String) -> void:
	print("FAIL: ", msg)
	get_tree().quit(1)

func _run() -> void:
	Game.new_game("romano", "")
	Game._start_outfit(true)
	var ph := PhoneScreen.new()
	add_child(ph)
	var seen := {}
	for a in PhoneScreen.APPS:
		var id: String = a[0]
		if seen.has(id): return _fail("duplicate app " + id)
		seen[id] = true
		if str(a[1]).strip_edges() == "": return _fail("app has no title: " + id)
		if not (a[2] is Color): return _fail("app has no colour: " + id)
		if not id in PhoneIcon.GLYPHS: return _fail("app has no icon glyph: " + id)
	var src := FileAccess.get_file_as_string("res://scripts/ui/phone_icon.gd")
	for g in PhoneIcon.GLYPHS:
		if src.find('"%s"' % g) < 0 or src.find('		"%s"' % g) < 0: return _fail("glyph not drawn: " + g)
	for a in PhoneScreen.APPS:
		var id: String = a[0]
		if id in PhoneScreen.SHOP_APPS:
			continue
		ph._app = id
		ph._svc = ""
		ph._draw()
		for i in 2: await get_tree().process_frame
		var found := false
		for c in ph._screen.get_children():
			if c is HBoxContainer and c.get_child_count() >= 3:
				var t: Node = c.get_child(c.get_child_count() - 1)
				if t is Label and (t as Label).text.to_upper() == str(a[1]).to_upper():
					found = true
		if not found: return _fail("page has no title bar: " + id)
		var scroll: ScrollContainer = null
		for c in ph._screen.get_children():
			if c is ScrollContainer:
				scroll = c
		if scroll == null or scroll.get_child(0).get_child_count() == 0: return _fail("page is empty: " + id)
	print("PHONE APPS PASS (%d apps)" % PhoneScreen.APPS.size())
	get_tree().quit(0)
