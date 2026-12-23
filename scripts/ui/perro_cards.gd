class_name PerroCards
extends RefCounted
## Santo Perro story cards in the Made Man look (Retro palette, gold and cream on ink). Picked up by mission_driver.gd:
##   mission · chapter · choice · retry · story_end. Also: rep_sentence, redacted, page, kee_page, ending card.
## Dog art (Duque): assets/duque/duque_{sit,front,lie,back,curled,hackles}.png; the drawn silhouette is the fallback.

const BONE := Color("f4f0e6")
const GOLD := Color("f2c14e")
const RED := Color("c8283c")
const TEAL := Color("3fe0c8")
const GREEN := Color("7bd88f")
const BLACK := Color("0a0a0f")
const TAGS := {"force": ["FORCE", RED], "finesse": ["FINESSE", TEAL], "heart": ["HEART", GOLD]}
const NUMBERS := ["", "ONE", "TWO", "THREE", "FOUR"]
const CHAPTER_NAMES := ["", "TWO WEEKS", "THE OFFER", "THE WAR", "THE PEACE PAYMENT"]
## colour, edge colour (none = ""), dog pose
const CHAPTER_LOOK := {
	1: [BONE, "", "sit"],
	2: [GOLD, "", "lay_down"],
	3: [Color("b0605f"), "", "stand"], # red, desaturated
	4: [BONE, "7bd88f", "sit_forward"], # white with a green edge
}
const ENDINGS := {
	"the_terrace_saint": {"title": "THE TERRACE SAINT", "pose": "sit_forward", "lines": ["He came home with forty dollars.", "He left with the whole city."]},
	"the_king_of_the_perro": {"title": "THE KING OF THE PERRO", "pose": "lay_down", "lines": ["He didn't burn the leash.", "He took it."]},
	"the_ghost": {"title": "THE GHOST", "pose": "sit_away", "lines": ["He didn't save the city.", "He saved himself."]},
	"the_bookkeeper": {"title": "THE BOOKKEEPER", "pose": "curled", "lines": ["Everybody's safe.", "Everybody's safe."]},
}
const PROOFS := {"clipping": "The Clipping", "silence": "The Silence", "ball": "The Ball"}


# ---------- words ----------
## Reputation as a sentence, by chapter reached. The HUD fades it in when it changes.
static func rep_sentence() -> String:
	var ch := _chapter()
	return ["Who?", "Moss's new guy", "Shawn Price. The one who \u2014", "The Terrace Saint"][clampi(ch - 1, 0, 3)]


static func _chapter() -> int:
	var s := Missions.st()
	if s.get("ended", false):
		return 4
	var best := 1
	var m := Missions.mission()
	if not m.is_empty():
		best = int(m.get("chapter", 1))
	return best


## "The bonds are due in [[nine]] days" -> "The bonds are due in \u2588\u2588\u2588\u2588 days". The Bookkeeper's voice.
static func redacted(text: String) -> String:
	var out := ""
	var i := 0
	while i < text.length():
		var a := text.find("[[", i)
		var b := text.find("]]", a + 2) if a >= 0 else -1
		if a < 0 or b < 0:
			out += text.substr(i)
			break
		out += text.substr(i, a - i) + "\u2588".repeat(maxi(2, b - a - 2))
		i = b + 2
	return out


# ---------- building blocks ----------
static func _layer(parent: Node, z := 45) -> CanvasLayer:
	var l := CanvasLayer.new()
	l.layer = z
	parent.add_child(l)
	return l


static func _fill(layer: CanvasLayer, color: Color) -> ColorRect:
	var r := ColorRect.new()
	r.color = color
	r.set_anchors_preset(Control.PRESET_FULL_RECT)
	r.mouse_filter = Control.MOUSE_FILTER_STOP
	layer.add_child(r)
	return r


static func _big(text: String, size: int, color: Color) -> Label:
	var l := Retro.label(text, size, color, true)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.autowrap_mode = TextServer.AUTOWRAP_OFF
	return l


static func _spaced(text: String) -> String:
	return " ".join(text.split("")).replace("   ", "  ")


## The Santo Perro dog: art from the cast thread when it exists, otherwise a small flat silhouette.
class Dog extends Control:
	var pose := "sit"
	var color := PerroCards.BONE
	var _tex: Texture2D

	func _init(p := "sit", c := PerroCards.BONE, s := 96.0) -> void:
		pose = p
		color = c
		custom_minimum_size = Vector2(s * 1.4, s)
		mouse_filter = Control.MOUSE_FILTER_IGNORE
		var file: String = {"sit": "sit", "sit_forward": "front", "lay_down": "lie", "sit_away": "back", "curled": "curled", "stand": "hackles"}.get(p, "sit")
		for path in ["res://assets/duque/duque_%s.png" % file]:
			if ResourceLoader.exists(path):
				_tex = load(path)
				break

	func _draw() -> void:
		var w := size.x
		var h := size.y
		if _tex != null:
			draw_texture_rect(_tex, Rect2(Vector2.ZERO, size), false)
			return
		var u := h / 12.0
		var c := color
		match pose:
			"lay_down": # body low, head on paws
				draw_rect(Rect2(w * 0.15, h - 4 * u, 7 * u, 3 * u), c)
				draw_rect(Rect2(w * 0.15 + 6 * u, h - 5 * u, 3 * u, 3 * u), c)
				draw_rect(Rect2(w * 0.15 + 8 * u, h - 3 * u, 2 * u, u), c)
			"curled":
				draw_circle(Vector2(w * 0.5, h - 3 * u), 3.2 * u, c)
				draw_rect(Rect2(w * 0.5 - 4 * u, h - 3 * u, 3 * u, 2 * u), c)
			"stand": # four legs, hackles
				draw_rect(Rect2(w * 0.2, h - 7 * u, 8 * u, 3 * u), c)
				for x in [0.0, 1.5, 5.5, 7.0]:
					draw_rect(Rect2(w * 0.2 + x * u, h - 4 * u, u, 4 * u), c)
				draw_rect(Rect2(w * 0.2 + 7 * u, h - 9 * u, 3 * u, 3 * u), c)
				for k in 4:
					draw_rect(Rect2(w * 0.2 + (1 + k * 1.6) * u, h - 8 * u, u, u), c)
			_: # sitting; sit_away shows only the back (no ears), sit_forward has eyes
				draw_rect(Rect2(w * 0.4, h - 6 * u, 4 * u, 6 * u), c)
				draw_rect(Rect2(w * 0.4 + u, h - 10 * u, 3 * u, 4 * u), c)
				if pose != "sit_away":
					draw_rect(Rect2(w * 0.4 + u, h - 11 * u, u, u), c)
					draw_rect(Rect2(w * 0.4 + 3 * u, h - 11 * u, u, u), c)
				draw_rect(Rect2(w * 0.4 - 2 * u, h - 2 * u, 2 * u, u), c) # tail


## Fade a full-screen cover in, hold, fade out. The caller adds its content to `cover` first.
static func _hold(layer: CanvasLayer, cover: Control, seconds: float) -> void:
	cover.modulate.a = 0.0
	var tw := cover.create_tween()
	tw.tween_property(cover, "modulate:a", 1.0, 0.35)
	tw.tween_interval(maxf(0.1, seconds - 0.7))
	tw.tween_property(cover, "modulate:a", 0.0, 0.35)
	await tw.finished
	layer.queue_free()


# ---------- cards ----------
## 3 second mission title card with the dog.
static func mission(parent: Node, m: Dictionary) -> void:
	var layer := _layer(parent)
	var cover := _fill(layer, BLACK)
	var ch := int(m.get("chapter", 1))
	var col: Color = CHAPTER_LOOK.get(ch, CHAPTER_LOOK[1])[0]
	var box := VBoxContainer.new()
	box.set_anchors_preset(Control.PRESET_FULL_RECT)
	box.alignment = BoxContainer.ALIGNMENT_CENTER
	box.add_theme_constant_override("separation", 14)
	box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	cover.add_child(box)
	if m.get("side", false):
		box.add_child(_big(_spaced("SIDE JOB"), 18, GOLD))
	else:
		box.add_child(_big(_spaced("CHAPTER " + NUMBERS[clampi(ch, 1, 4)]), 18, DIM_()))
	var rule := ColorRect.new()
	rule.color = col
	rule.custom_minimum_size = Vector2(360, 3)
	rule.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	box.add_child(rule)
	box.add_child(_big(str(m.get("title", "")).to_upper(), 58, col))
	box.add_child(_big(Missions.day_label(), 17, DIM_()))
	var dog := Dog.new("sit", col, 80.0)
	dog.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	box.add_child(dog)
	box.add_child(_big("[ SANTO PERRO ]", 14, DIM_()))
	await _hold(layer, cover, 3.0)


static func DIM_() -> Color:
	return Color("8f8a7c")


## 4 second silent chapter card: no sound, no HUD, the dog bottom right.
static func chapter(parent: Node, number: int) -> void:
	Hud.hide_all(parent.get_tree(), "card")
	var layer := _layer(parent)
	var cover := _fill(layer, BLACK)
	var look: Array = CHAPTER_LOOK.get(number, CHAPTER_LOOK[1])
	if str(look[1]) != "":
		var edge := ColorRect.new()
		edge.color = Color(str(look[1]))
		edge.set_anchors_preset(Control.PRESET_FULL_RECT)
		edge.mouse_filter = Control.MOUSE_FILTER_IGNORE
		cover.add_child(edge)
		var inner := ColorRect.new()
		inner.color = BLACK
		inner.set_anchors_preset(Control.PRESET_FULL_RECT)
		inner.offset_left = 6
		inner.offset_right = -6
		inner.offset_top = 6
		inner.offset_bottom = -6
		inner.mouse_filter = Control.MOUSE_FILTER_IGNORE
		cover.add_child(inner)
	var box := VBoxContainer.new()
	box.set_anchors_preset(Control.PRESET_FULL_RECT)
	box.alignment = BoxContainer.ALIGNMENT_CENTER
	box.add_theme_constant_override("separation", 12)
	box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	cover.add_child(box)
	box.add_child(_big(_spaced("CHAPTER " + NUMBERS[clampi(number, 1, 4)]), 44, look[0]))
	box.add_child(_big(CHAPTER_NAMES[clampi(number, 1, 4)], 24, look[0]))
	var dog := Dog.new(str(look[2]), look[0], 90.0)
	dog.set_anchors_preset(Control.PRESET_BOTTOM_RIGHT)
	dog.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	dog.grow_vertical = Control.GROW_DIRECTION_BEGIN
	dog.offset_right = -40
	dog.offset_bottom = -30
	cover.add_child(dog)
	await _hold(layer, cover, 4.0)
	Hud.show_all(parent.get_tree(), "card")


## Ending card (Owen's exact words), dog by pose. Waits for a key at the end. Returns when closed.
static func ending(parent: Node, id: String) -> void:
	var data: Dictionary = ENDINGS.get(id, ENDINGS.the_terrace_saint)
	Hud.hide_all(parent.get_tree(), "ending")
	var layer := _layer(parent, 48)
	var cover := _fill(layer, BLACK)
	var box := VBoxContainer.new()
	box.set_anchors_preset(Control.PRESET_FULL_RECT)
	box.alignment = BoxContainer.ALIGNMENT_CENTER
	box.add_theme_constant_override("separation", 14)
	box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	cover.add_child(box)
	var parts: Array[Label] = [_big(_spaced("ENDING"), 18, DIM_()), _big(str(data.title), 48, BONE), _big(str(data.lines[0]), 22, BONE), _big(str(data.lines[1]), 22, BONE)]
	for p in parts:
		p.modulate.a = 0.0
		box.add_child(p)
	var dog := Dog.new(str(data.pose), BONE, 90.0)
	dog.set_anchors_preset(Control.PRESET_BOTTOM_RIGHT)
	dog.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	dog.grow_vertical = Control.GROW_DIRECTION_BEGIN
	dog.offset_right = -40
	dog.offset_bottom = -30
	dog.modulate.a = 0.0
	cover.add_child(dog)
	var tw := cover.create_tween()
	tw.tween_property(parts[0], "modulate:a", 1.0, 0.8)
	tw.tween_property(parts[1], "modulate:a", 1.0, 1.0)
	tw.tween_interval(1.0)
	tw.tween_property(parts[2], "modulate:a", 1.0, 1.0)
	tw.tween_property(parts[3], "modulate:a", 1.0, 1.0)
	tw.tween_property(dog, "modulate:a", 1.0, 0.8)
	await tw.finished
	await _wait_key(cover, 1.5)
	layer.queue_free()
	Hud.show_all(parent.get_tree(), "ending")


const PART2 := {
	"A": ["THE TERRACE SAINT", "The Foundation has your name on the door.", "The city expects things from you now."],
	"B": ["THE KING OF THE PERRO", "Four crews send you a cut every week.", "Not one of them loves you."],
	"C": ["THE GHOST", "Forty dollars and nobody who knows your name.", "Start small. Stay small. Stay alive."],
	"D": ["THE BOOKKEEPER", "Everybody is at peace.", "Keep it that way."],
}


## The card that opens Part 2, one per ending. Waits for a key or click.
static func part2(parent: Node, letter: String) -> void:
	var d: Array = PART2.get(letter, PART2.D)
	var layer := _layer(parent, 48)
	var cover := _fill(layer, BLACK)
	var box := VBoxContainer.new()
	box.set_anchors_preset(Control.PRESET_FULL_RECT)
	box.alignment = BoxContainer.ALIGNMENT_CENTER
	box.add_theme_constant_override("separation", 14)
	box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	cover.add_child(box)
	var parts: Array[Label] = [_big(_spaced("PART TWO"), 18, DIM_()), _big(str(d[0]), 44, BONE), _big(str(d[1]), 22, BONE), _big(str(d[2]), 22, BONE), _big("You and your business.", 18, DIM_())]
	for p in parts:
		p.modulate.a = 0.0
		box.add_child(p)
	var tw := cover.create_tween()
	for p in parts:
		tw.tween_property(p, "modulate:a", 1.0, 0.7)
	await tw.finished
	await _wait_key(cover, 1.0)
	layer.queue_free()


static func _wait_key(node: Node, delay: float) -> void:
	await node.get_tree().create_timer(delay).timeout
	var h := _Waiter.new()
	node.add_child(h)
	await h.done


class _Waiter extends Control:
	signal done

	func _ready() -> void:
		set_process_unhandled_input(true)
		process_mode = Node.PROCESS_MODE_ALWAYS

	func _input(e: InputEvent) -> void:
		if (e is InputEventKey or e is InputEventMouseButton) and e.pressed:
			get_viewport().set_input_as_handled()
			done.emit()


## The last card of the story: the ending, then the offer of Part 2. Returns true to start Part 2.
static func story_end(parent: Node, can_play_part2: bool) -> bool:
	var id := str(Missions.flag("ending"))
	if id == "" or id == "false" or not ENDINGS.has(id):
		id = "the_terrace_saint"
	await ending(parent, id)
	if not can_play_part2:
		return false
	return await _ask(parent, "Part 2: you and your business.", ["Keep exploring", "Start Part 2"]) == 1


## A pause in the Perro style: a plain panel with buttons (1, 2 keys work). Returns the button index.
static func retry(parent: Node, step: Dictionary, why: String, can_skip: bool) -> bool:
	var words := {"fight": "Skip this fight", "chase": "Skip this chase"}
	var buttons := ["Try again"]
	if can_skip:
		buttons.append(words.get(str(step.get("do", "")), "Skip this part"))
	return await _ask(parent, why if why != "" else "That didn't go well.", buttons) == 1


static func _ask(parent: Node, text: String, buttons: Array) -> int:
	var layer := _layer(parent, 46)
	var cover := _fill(layer, Color(0, 0, 0, 0.65))
	var center := CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	cover.add_child(center)
	var p := Retro.panel()
	center.add_child(p)
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 12)
	p.add_child(col)
	var l := Retro.label(text, 22, GOLD, true)
	l.custom_minimum_size = Vector2(460, 0)
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	col.add_child(l)
	var holder := _Pick.new()
	cover.add_child(holder)
	for i in buttons.size():
		var b := Retro.button("%d  %s" % [i + 1, buttons[i]], 460)
		b.pressed.connect(func(): holder.picked.emit(i))
		col.add_child(b)
	holder.count = buttons.size()
	var i: int = await holder.picked
	layer.queue_free()
	return i


class _Pick extends Control:
	signal picked(i: int)
	var count := 0

	func _ready() -> void:
		add_to_group("perro_pick") # tests and the bot press a button through this group

	func _input(e: InputEvent) -> void:
		if e is InputEventKey and e.pressed and not e.echo:
			var n: int = e.keycode - KEY_1
			if n >= 0 and n < count:
				get_viewport().set_input_as_handled()
				picked.emit(n)


# ---------- choices ----------
## The three-solution choice. Tag on each line (FORCE red, FINESSE teal, HEART gold), the hint line under the picked one,
## keys 1 2 3, a PROOF line in gold, and a 60 second clock when the step has "timer" (not with Settings.no_timer).
## Returns the option index, or -1 when the clock ran out.
static func choice(parent: Node, step: Dictionary, options: Array, _backdrop: Dictionary) -> int:
	var timed := step.has("timer") and not Settings.no_timer
	if timed:
		Hud.hide_all(parent.get_tree(), "standoff")
	var layer := _layer(parent, 44)
	var shade := _fill(layer, Color(0, 0, 0, 0.0))
	var dim := shade.create_tween()
	dim.tween_property(shade, "color:a", 0.55, 0.3)
	var anchor := VBoxContainer.new()
	anchor.set_anchors_preset(Control.PRESET_BOTTOM_WIDE)
	anchor.grow_vertical = Control.GROW_DIRECTION_BEGIN
	anchor.offset_left = 60
	anchor.offset_right = -60
	anchor.offset_bottom = -30
	anchor.add_theme_constant_override("separation", 6)
	shade.add_child(anchor)
	var panel := Retro.panel()
	anchor.add_child(panel)
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 8)
	panel.add_child(col)
	var prompt: Dictionary = step.get("prompt", {})
	var head := Retro.label(str(prompt.get("text", "What do you do?")), 22, BONE, true)
	head.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	head.custom_minimum_size = Vector2(600, 0)
	col.add_child(head)
	var clock := Retro.label("", 20, GOLD, true)
	clock.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	if timed:
		col.add_child(clock)
	var hint := Retro.label("", 16, Color("b8aa90"))
	hint.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	var pick := _Pick.new()
	pick.count = options.size()
	shade.add_child(pick)
	for i in options.size():
		var o: Dictionary = options[i]
		var proof := o.has("proof") or str(o.get("style", "")) == "proof" or str(o.get("tag", "")) == "PROOF"
		var tag := ""
		var tcol := BONE
		if proof:
			tag = "PROOF"
			tcol = GOLD
		elif TAGS.has(str(o.get("style", ""))):
			tag = TAGS[o.style][0]
			tcol = TAGS[o.style][1]
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 10)
		var b := Retro.button("%d   %s" % [i + 1, o.text], 0)
		b.alignment = HORIZONTAL_ALIGNMENT_LEFT
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		if proof:
			b.add_theme_color_override("font_color", GOLD)
			b.add_theme_color_override("font_hover_color", Color.WHITE)
		var h := str(o.get("hint", ""))
		b.mouse_entered.connect(func(): hint.text = h)
		b.focus_entered.connect(func(): hint.text = h)
		b.pressed.connect(func(): pick.picked.emit(i))
		row.add_child(b)
		if tag != "":
			var chip := Retro.chip(tag, tcol, 15)
			row.add_child(chip)
		col.add_child(row)
	col.add_child(hint)
	var left := [float(step.get("timer", 60)) if timed else 0.0] # in an array: a lambda copies plain variables, so a bare float would never count down
	var ticker: Timer = null
	if timed:
		ticker = Timer.new()
		ticker.wait_time = 1.0
		ticker.autostart = true
		shade.add_child(ticker)
		clock.text = _clock_text(left[0])
		ticker.timeout.connect(func():
			left[0] -= 1.0
			clock.text = _clock_text(left[0])
			if left[0] <= 10.0:
				clock.add_theme_color_override("font_color", RED)
			if left[0] <= 0.0:
				pick.picked.emit(-1))
	var i: int = await pick.picked
	layer.queue_free()
	if timed:
		Hud.show_all(parent.get_tree(), "standoff")
	return i


static func _clock_text(t: float) -> String:
	return "0:%02d" % int(maxf(0.0, t))


# ---------- pages ----------
## A sheet of paper with lines of text; "" is a blank line to be filled later. Click or any key closes it.
static func page(parent: Node, lines: Array) -> void:
	var layer := _layer(parent, 47)
	var cover := _fill(layer, Color(0, 0, 0, 0.7))
	var center := CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	cover.add_child(center)
	var paper := PanelContainer.new()
	paper.add_theme_stylebox_override("panel", Retro.box(Color("e9dfc4"), Color("5a4a30"), 4, 28))
	center.add_child(paper)
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 22)
	paper.add_child(col)
	for ln in lines:
		var t := str(ln)
		var l := Retro.label(t if t != "" else "_".repeat(34), 22, Color("2b2118") if t != "" else Color("8a7a5a"), true)
		l.autowrap_mode = TextServer.AUTOWRAP_OFF
		col.add_child(l)
	var hint := Retro.label("(press any key)", 16, Retro.DIM)
	hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	col.add_child(hint)
	await _wait_key(cover, 0.6)
	layer.queue_free()


## Kee's page: the three proofs, each a line that is blank until you hold it.
static func kee_page(parent: Node) -> void:
	var have: Array = Missions.st().get("proofs", [])
	var lines: Array = ["Rafael: what we know"]
	for id in PROOFS:
		lines.append(PROOFS[id] if id in have else "")
	await page(parent, lines)
