extends CanvasLayer
## Autoload "Help": press H anywhere to see the controls and a few tips. H or Esc closes it.

const CONTROLS := [
	["On the city map", ""],
	["{forward} / {back}", "Accelerate / brake and reverse (on foot: walk)"],
	["{left} / {right}", "Steer"],
	["{handbrake}", "Handbrake: slide round corners (drift)"],
	["{enter}", "Go into the door you are at, or talk to the person next to you"],
	["Click a place", "Set a waypoint (click it again to clear). Drive there yourself"],
	["Shift + click", "Take a taxi: pay by distance, get there fast"],
	["Arrow keys / right-drag", "Move the camera.  Mouse wheel: zoom"],
	["K", "Phone: buy cars and buildings from anywhere on the map"],
	["{vehicle}", "Get out (park where you stopped) / get back in when you stand next to your car"],
	["J", "On foot beside traffic: steal the car (big heat)"],
	["R", "Car radio: change the station (while in a car)"],
	["T", "Territory map: who holds what, heat, disputes, unexplored areas"],
	["M", "City map: your properties, click a pin and drive there"],
	["B", "Your business (once you run your own outfit)"],
	["Tab", "Your desk: current job, rolodex, notebook"],
	["Inside buildings", ""],
	["{forward}{left}{back}{right}", "Walk"],
	["E / Space / Enter", "Talk to the person next to you, or use a bed, safe, coffin or front desk"],
	["G", "Play the tables (in the Golden Horseshoe casino)"],
	["In a heist", ""],
	["WASD / arrows", "Move.  Hold Shift to sneak (quieter, steadier aim)"],
	["Mouse + click / Space", "Aim and shoot. Firing fast spreads your aim"],
	["Red line from a guard", "He is about to fire: move or take cover"],
	["E", "Take stairs; hold at the safe, the alarm panel or a downed friend"],
	["Q", "Silent takedown: sneak up behind a guard who hasn't spotted you"],
	["C", "Throw a coin at the mouse: guards go look (4 per heist)"],
	["F", "Drag a downed friend to the car or back door"],
	["Anywhere", ""],
	["Esc", "Pause menu: save, load, settings (rebind city keys there), People & Gangs"],
	["H", "This help screen"],
]
const TIPS := [
	"Follow the gold marker: it always points at your current job.",
	"Sleep at your apartment to move the day on. Some news only happens overnight.",
	"People remember. Favors, insults and funerals all come back later.",
	"Sending green crew on dangerous work gets them killed. Train them, or go along yourself.",
	"Heat brings The detective. Lay low, pay her off, or buy a safe before the raid.",
	"Every business problem has more than one answer. Cheap is risky; safe is expensive.",
]

var panel: PanelContainer
var _owns_pause := false
var dim: ColorRect
var search: LineEdit
var rows: Array = []
var _key_labels: Array = [] # [Label, template] so rebinding shows up the next time help opens  # [Control, searchable text]


func _ready() -> void:
	layer = 40
	process_mode = Node.PROCESS_MODE_ALWAYS
	panel = PanelContainer.new()
	panel.add_theme_stylebox_override("panel", Retro.box(Color(0.078, 0.063, 0.05, 1.0))) # opaque: the screen behind must not bleed through the text
	panel.visible = false
	dim = ColorRect.new() # darkens the game behind the help
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	dim.color = Color(0, 0, 0, 0.55)
	dim.visible = false
	add_child(dim)
	add_child(panel)
	var scroll := ScrollContainer.new() # taller than a small window: scroll instead of running off the screen
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	scroll.custom_minimum_size = Vector2(860, 0)
	panel.add_child(scroll)
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 4)
	scroll.add_child(col)
	col.custom_minimum_size = Vector2(840, 0)
	col.add_child(Retro.label("Help  ·  Controls", 28, Retro.EDGE, true))
	search = LineEdit.new()
	search.placeholder_text = "Search help (type a key or a word)"
	search.text_changed.connect(filter)
	col.add_child(search)
	for c in CONTROLS:
		if c[1] == "":
			col.add_child(Retro.label(c[0], 17, Retro.EDGE))
		else:
			var row := HBoxContainer.new()
			var k := Retro.label("  " + _fill(c[0]), 16)
			_key_labels.append([k, c[0]])
			k.custom_minimum_size = Vector2(260, 0)
			row.add_child(k)
			var d := Retro.label(c[1], 16, Retro.DIM)
			d.custom_minimum_size = Vector2(560, 0) # autowrap labels collapse to one letter per line without a minimum width
			row.add_child(d)
			col.add_child(row)
			rows.append([row, (c[0] + " " + c[1]).to_lower()])
	col.add_child(Retro.label("Tips", 17, Retro.EDGE))
	for t in TIPS:
		var tl := Retro.label("  · " + t, 15, Retro.DIM)
		tl.custom_minimum_size = Vector2(820, 0)
		col.add_child(tl)
		rows.append([tl, t.to_lower()])
	var close := Retro.button("Close (H)", 200)
	close.pressed.connect(toggle)
	col.add_child(close)


## Show only the help lines that contain the query (empty shows all).
func filter(q: String) -> void:
	q = q.strip_edges().to_lower()
	for r in rows:
		r[0].visible = q == "" or q in r[1]


func _fill(t: String) -> String:
	for a in Keys.ACTIONS:
		t = t.replace("{%s}" % a[0], Keys.name_of(a[0]))
	return t


func toggle() -> void:
	for kl in _key_labels:
		kl[0].text = "  " + _fill(kl[1])
	panel.visible = not panel.visible
	dim.visible = panel.visible
	# the game freezes behind the help so WASD and clocks do not run under it (and unfreezes after, unless something else paused it)
	if panel.visible and not get_tree().paused:
		get_tree().paused = true
		_owns_pause = true
	elif not panel.visible and _owns_pause:
		get_tree().paused = false
		_owns_pause = false
	if panel.visible:
		search.text = ""
		filter("")
		panel.size = Vector2.ZERO
		await get_tree().process_frame
		var vp := get_viewport().get_visible_rect().size
		var scroll: ScrollContainer = panel.get_child(0)
		scroll.custom_minimum_size.y = minf(scroll.get_child(0).get_combined_minimum_size().y, vp.y - 80.0)
		panel.size = panel.get_combined_minimum_size()
		panel.position = (get_viewport().get_visible_rect().size - panel.size) / 2


## _input, not _unhandled_input: while the help is open it must win Esc over the pause menu, desk and phone
## underneath, and keep every other key (P, Tab, I, T...) from opening things behind it.
func _input(event: InputEvent) -> void:
	if not (event is InputEventKey and event.pressed and not event.echo):
		return
	var typing := search != null and search.has_focus()
	if panel.visible:
		if event.is_action_pressed("ui_cancel") or (event.physical_keycode == KEY_H and not typing):
			toggle()
			get_viewport().set_input_as_handled()
		elif not typing:
			get_viewport().set_input_as_handled()
	elif event.physical_keycode == KEY_H and not _text_focus():
		toggle()
		get_viewport().set_input_as_handled()


## True while the player is typing in some text box (so H is a letter, not the help key).
func _text_focus() -> bool:
	var f := get_viewport().gui_get_focus_owner()
	return f is LineEdit or f is TextEdit
