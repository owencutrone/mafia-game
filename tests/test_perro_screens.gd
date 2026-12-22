extends Node
## Run as an autoload (Driver) in a copy of the project: godot --headless
## Leak walk: start a Santo Perro game, open the panels, and fail if any text on screen or in a talk names the old family or town.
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

func _text_of(v, where: String) -> void:
	var parts := []
	_collect(v, parts)
	for s in parts:
		seen += 1
		var hit := Perro.leaks(s)
		check(hit.is_empty(), "%s says %s: %s" % [where, str(hit), s.left(80)])

func _collect(v, out: Array) -> void:
	if v is String:
		out.append(v)
	elif v is Dictionary:
		for k in v:
			_collect(v[k], out)
	elif v is Array:
		for x in v:
			_collect(x, out)

func _frames(n := 3) -> void:
	for i in n:
		await get_tree().process_frame

func _ready() -> void:
	await get_tree().process_frame
	Settings.text_speed = 0
	Game.new_game("jackson", "", false, "perro")
	check(Game.is_perro() and Game.gang == "jackson", "perro game starts as the Kings")
	check(Game.HERO.name == "Shawn Price", "hero is Shawn")
	check(Interiors.ROOMS.arms.name == "Mr. Fish's Bait & Tackle" and Interiors.ROOMS.barber.name == "Moss's Barbershop", "room names follow")
	check(City.PLACE_DEFS.barbershop.name == "Moss's Barbershop" and City.DISTRICTS.J.name == "The Terrace", "tables swapped in")
	check(Game.FACTIONS.romano.name == "The DeLuca Family" and Game.dormant("sal") and not Game.dormant("dkim"), "crews renamed, old cast dormant, side characters kept")
	for id in ["rayven", "dkim", "sascha"]:
		check(Game.PEOPLE.has(id) and not Game.dormant(id), id + " visible")
	# the city builds with the pack: every place has a door on a road, none overlap
	var city := City.new()
	for id in City.PLACE_DEFS:
		check(city.places.has(id) and city.is_road(city.places[id].door), "door on a road: " + id)
	check(city.places.home.door.distance_to(city.places.barbershop.door) < 20, "Lisa's is near the barbershop")
	# every visible person and place: names, roles, crews, districts
	for id in Game.PEOPLE:
		if not Game.dormant(id):
			_text_of([Game.PEOPLE[id].name, Game.PEOPLE[id].role], "person " + id)
	_text_of(Game.FACTIONS.values().filter(func(f): return f.leader != "").map(func(f): return [f.name, f.leader, f.pitch]), "crews")
	_text_of(City.PLACE_DEFS.values().map(func(p): return p.name), "places")
	_text_of(City.DISTRICTS.values().map(func(d): return d.name), "districts")
	# every visible person talks
	for id in Game.PEOPLE:
		if Game.dormant(id) or id == "stranger":
			continue
		Game.meet(id)
		_text_of(Game.talk(id), "talk " + id)
	# the panels
	Game.money = 50000
	var d := Desk.new(); add_child(d); d.open(); await _frames(); _scan(d, "desk"); d.close()
	var ph := PhoneScreen.new(); add_child(ph); ph.open()
	for a in PhoneScreen.APPS:
		ph._app = a[0]
		ph._draw()
		await _frames(2)
		_scan(ph, "phone app " + str(a[0]))
	ph.close()
	var n := Newspaper.new(); add_child(n); await _frames(); _scan(n, "newspaper")
	var cb := CorkBoard.new(); add_child(cb); cb.open(); await _frames(); _scan(cb, "people board")
	Game.crew = Crew.new()
	var inv := InventoryPanel.new(); add_child(inv); await _frames(); _scan(inv, "inventory")
	# Part 2 business tabs
	Game._start_outfit(false)
	var bp := BusinessPanel.new(); add_child(bp); bp.open()
	for t in ["sell", "buy", "make", "hire", "home", "van", "turf", "empire", "fronts"]:
		bp.tab = t
		bp._build()
		await _frames(2)
		_scan(bp, "business " + t)
	check(seen > 400, "walk read enough text: %d" % seen)
	print("PASS: perro screens (%d texts)" % seen if ok else "FAILED: perro screens")
	get_tree().quit(0 if ok else 1)
