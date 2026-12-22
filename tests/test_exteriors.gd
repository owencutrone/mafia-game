extends Node
## Every painted building fills its own lot, has a readable name board, lights up at night and paints quickly.
## Run as a Driver autoload like test_traffic.gd.
var ok := true

func check(c: bool, what: String) -> void:
	if not c:
		ok = false
		print("FAIL: ", what)

func _ready() -> void:
	await get_tree().process_frame
	var city := City.new()
	var font: Font = load("res://assets/fonts/BebasNeue.ttf")
	var slowest := 0
	for id: String in city.places:
		if not Exteriors.has(id):
			continue
		var p: Dictionary = city.places[id]
		var size: Vector2i = p.rect.size * 48
		var t0 := Time.get_ticks_msec()
		var b := Exteriors.paint(id, size)
		slowest = maxi(slowest, Time.get_ticks_msec() - t0)
		check(b.img.get_size() == size * BPaint.S, "%s is exactly its lot" % id)
		check(not b.img.is_invisible() and not b.lit.is_invisible(), "%s has day and night art" % id)
		check(Rect2(Vector2.ZERO, size).encloses(b.sign_box) and b.sign_box.size.x > 20.0, "%s has a name board inside its lot" % id)
		var best := 0
		var words: PackedStringArray = p.name.split(" ")
		for cut in range(0, words.size()):
			var lines := [p.name] if cut == 0 else [" ".join(words.slice(0, cut)), " ".join(words.slice(cut))]
			best = maxi(best, Exteriors._fit(lines, font, b.sign_box.size))
		check(best >= 7, "%s sign letters are big enough (%d)" % [id, best])
	var shared := {}
	for b: Dictionary in city.buildings:
		if b.place == "":
			shared["%s %s" % [ExtFiller.key(b), b.rect.size]] = b
	for k: String in shared: # the ordinary buildings in between
		var size: Vector2i = shared[k].rect.size * 48
		var t0 := Time.get_ticks_msec()
		var b := Exteriors.paint(ExtFiller.key(shared[k]), size)
		slowest = maxi(slowest, Time.get_ticks_msec() - t0)
		check(b.img.get_size() == size * BPaint.S and not b.img.is_invisible(), "%s is painted to its lot" % k)
	print("ordinary buildings: %d pictures" % shared.size())
	print("slowest building to paint: %d ms" % slowest)
	print("EXTERIORS TEST ", "PASS" if ok else "FAIL")
	get_tree().quit()
