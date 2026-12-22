class_name Newspaper
extends CanvasLayer
## The morning paper, shown after sleeping. Lead story = the last thing you did yesterday
## (from Game.memories); the rest are silly headlines from content/barks.json ("newspaper").
## Usage: await Newspaper.play(parent)

const PAPER := Color("e8dcc0")
const INK := Color("2a1d14")
const POOL_FILE := "res://content/barks.json"
signal closed


## Pure and testable: returns {"lead": String, "rest": Array[String]} for a given day.
static func headlines(day: int, memories: Array, pool: Array) -> Dictionary:
	var lead := ""
	var prefix := "Day %d: " % (day - 1)
	for i in range(memories.size() - 1, -1, -1):
		if str(memories[i]).begins_with(prefix):
			lead = str(memories[i]).trim_prefix(prefix).trim_suffix(".").to_upper()
			break
	var rest: Array = []
	var n := pool.size()
	if n > 0:
		for i in 3:
			rest.append(str(pool[(day * 3 + i) % n]))
	if lead == "" and not rest.is_empty():
		lead = str(rest.pop_front()).to_upper()
	return {"lead": lead, "rest": rest}


static func load_pool() -> Array:
	var f := FileAccess.open(POOL_FILE, FileAccess.READ)
	if f == null:
		return []
	var d = JSON.parse_string(f.get_as_text())
	return d.get("newspaper", []) if d is Dictionary else []


static func play(parent: Node) -> void:
	var n := Newspaper.new()
	parent.add_child(n)
	await n.closed


func _ready() -> void:
	layer = 18
	process_mode = Node.PROCESS_MODE_ALWAYS
	var h: Dictionary = headlines(Game.day, Game.memories, load_pool())
	# yesterday's real news from your business, the casino and the detective go on top (Game.press)
	var press: Array = Game.facts.get("press", [])
	if not press.is_empty():
		var rest: Array = press.slice(1) + h.rest
		h = {"lead": str(press[0]).to_upper(), "rest": rest.slice(0, 3)}
		Game.facts.press = []
	var dim := ColorRect.new()
	dim.color = Color(0.05, 0.03, 0.02, 0.8)
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(dim)
	var center := CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	dim.add_child(center)
	var sheet := PanelContainer.new()
	var sb := Retro.box(PAPER, Color("b9a97f"), 2, 28)
	sheet.add_theme_stylebox_override("panel", sb)
	center.add_child(sheet)
	var col := VBoxContainer.new()
	col.custom_minimum_size = Vector2(560, 0)
	col.add_theme_constant_override("separation", 10)
	sheet.add_child(col)
	var mast := Retro.label("THE HARBOR GAZETTE", 38, INK, true)
	mast.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	col.add_child(mast)
	var date := Retro.label(Perro.t("Day %d  ·  Little Harbor  ·  5 cents") % Game.day, 15, INK.lightened(0.3))
	date.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	col.add_child(date)
	col.add_child(HSeparator.new())
	col.add_child(Retro.label(h.lead, 30, INK, true))
	col.add_child(HSeparator.new())
	for line in h.rest:
		col.add_child(Retro.label("• " + str(line), 18, INK))
	var b := Retro.button("Put it down", 200)
	b.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	b.pressed.connect(func():
		closed.emit()
		queue_free())
	col.add_child(b)
	sheet.rotation_degrees = -1.0
	Audio.ui_open()
