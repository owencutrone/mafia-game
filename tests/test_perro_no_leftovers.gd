extends Node
## Run as an autoload (Driver) in a copy of the project: godot --headless
## Guard: no old Made Man name (Santoro, Rocco, Nonna, Brennan, Little Harbor...) on any Part 2 business tab, the morning paper,
## the phone texts or the news after a week of play, in a Santo Perro game. Fails with the tab or text that leaks.
var ok := true
var seen := 0

func check(c: bool, what: String) -> void:
	if not c:
		ok = false
		print("FAIL: ", what)

func _scan(node: Node, where: String) -> void:
	var t := ""
	if node is Label or node is Button:
		t = node.text
	elif node is RichTextLabel:
		t = node.get_parsed_text()
	if node is Control and node.tooltip_text != "":
		t += " " + node.tooltip_text
	if t != "":
		seen += 1
		var hit := Perro.leaks(t)
		check(hit.is_empty(), "%s shows %s: %s" % [where, str(hit), t.left(80)])
	for c in node.get_children():
		_scan(c, where)

func _text(v, where: String) -> void:
	if v is String:
		seen += 1
		var hit := Perro.leaks(v)
		check(hit.is_empty(), "%s says %s: %s" % [where, str(hit), v.left(80)])
	elif v is Dictionary:
		for k in v:
			_text(v[k], where)
	elif v is Array:
		for x in v:
			_text(x, where)

func _frames(n := 2) -> void:
	for i in n:
		await get_tree().process_frame

func _ready() -> void:
	await get_tree().process_frame
	Settings.text_speed = 0
	for ending in ["A", "B", "C", "D"]:
		Game.new_game("jackson", "", false, "perro")
		Missions.reset()
		PerroBiz.start(ending)
		Game.money = 60000
		for i in 7:
			Game.sleep()
		_text(Game.text_log, "texts (%s)" % ending)
		_text(Game.pending_texts, "pending texts (%s)" % ending)
		var bp := BusinessPanel.new(); add_child(bp); bp.open()
		for t in ["sell", "buy", "make", "hire", "home", "van", "turf", "empire", "fronts", "nightlife", "report", "cutaway", "shake", "house", "heat"]:
			bp.tab = t
			bp._build()
			await _frames()
			_scan(bp, "business %s (%s)" % [t, ending])
		bp.queue_free()
		for sid in Services.LIST:
			_text([Services.LIST[sid].name, Perro.t(Services.LIST[sid].who), Perro.t(Services.LIST[sid].blurb)], "service " + sid)
			if not sid in ["evidence", "payoffs", "van"]:
				for o in Services.options(Game, sid):
					_text([Perro.t(str(o.name)), Perro.t(str(o.desc)), Perro.t(str(o.why))], "service option " + sid)
		var cab := str(Services.options(Game, "taxi"))
		check(not "Harbor Arms" in cab, "taxi stops use the Santo Perro shop name")
		var n := Newspaper.new(); add_child(n); await _frames(); _scan(n, "newspaper (%s)" % ending); n.queue_free()
	check(seen > 300, "walk read enough text: %d" % seen)
	print("PASS: no leftovers (%d texts)" % seen if ok else "FAILED: no leftovers")
	get_tree().quit(0 if ok else 1)
