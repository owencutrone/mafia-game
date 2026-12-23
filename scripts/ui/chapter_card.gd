class_name ChapterCard
extends CanvasLayer
## Full-screen title card between chapters: "CHAPTER ONE" with the chapter's name and a one-line tagline.
## Usage: await ChapterCard.play(self, Game.chapter()). Waits for a key or click after the fade-in.

const NUMBERS := ["", "ONE", "TWO", "THREE", "FOUR", "FIVE"]
const TAGLINES := {
	1: "Everybody starts by carrying something.",
	2: "Learn the streets before they learn you.",
	3: "The boss teaches. You decide what to keep.",
	4: "One night. One chance. Don't look back.",
	5: "Now the name on the door is yours.",
}


static func play(parent: Node, chapter: int) -> void:
	var c := ChapterCard.new()
	parent.add_child(c)
	await c._run(chapter)
	c.queue_free()


func _run(chapter: int) -> void:
	layer = 50
	var dim := ColorRect.new()
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	dim.color = Color(0.03, 0.02, 0.02, 1.0)
	dim.modulate.a = 0.0
	add_child(dim)
	var center := CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	dim.add_child(center)
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 14)
	center.add_child(box)
	var part2 := chapter >= 5
	if part2:
		var rule := ColorRect.new()
		rule.color = Retro.EDGE
		rule.custom_minimum_size = Vector2(420, 3)
		rule.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
		box.add_child(rule)
	var top := Retro.label("PART TWO" if part2 else "CHAPTER " + NUMBERS[clampi(chapter, 0, NUMBERS.size() - 1)], 56 if part2 else 44, Retro.EDGE, true)
	top.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	top.autowrap_mode = TextServer.AUTOWRAP_OFF
	box.add_child(top)
	var names: Array = Game.content.get("chapters", {}).get("names", [])
	var nm: String = names[chapter] if chapter < names.size() else ""
	if nm != "":
		var n := Retro.label(nm.to_upper(), 26, Retro.HOT, true)
		n.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		n.autowrap_mode = TextServer.AUTOWRAP_OFF
		box.add_child(n)
	var tag := Retro.label(TAGLINES.get(chapter, ""), 18, Retro.DIM)
	tag.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	tag.autowrap_mode = TextServer.AUTOWRAP_OFF
	box.add_child(tag)
	if part2:
		var p2: Dictionary = Game.content.get("chapters", {}).get(Game.gang, {}).get("part2", {})
		var line: String = p2.get("stay" if Game.facts.get("hideout", "") == "warehouse" else "leave", "")
		if line != "":
			var l2 := Retro.label("You walk away with: " + line, 17)
			l2.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
			l2.autowrap_mode = TextServer.AUTOWRAP_OFF
			box.add_child(l2)
		var dawn: String = Game.content.get("chapters", {}).get(Game.gang, {}).get("part2", {}).get("dawn", "")
		if dawn != "":
			var dl := Retro.label(dawn, 16, Retro.DIM)
			dl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
			dl.custom_minimum_size = Vector2(640, 0)
			box.add_child(dl)
		var l3 := Retro.label("No more bosses. No more story. Just you and the business.", 20, Retro.HOT, true)
		l3.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		l3.autowrap_mode = TextServer.AUTOWRAP_OFF
		box.add_child(l3)
	var tw := create_tween()
	tw.tween_property(dim, "modulate:a", 1.0, 0.7)
	await tw.finished
	var hint := Retro.label("Click to continue", 16, Retro.DIM)
	hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	hint.autowrap_mode = TextServer.AUTOWRAP_OFF
	box.add_child(hint)
	_skipped = false # a click during the fade-in should not skip the card
	while not _skipped: # never cut away on a timer: wait for a click or key
		if not is_inside_tree(): # the scene changed under the card
			return
		await get_tree().process_frame
	var out := create_tween()
	out.tween_property(dim, "modulate:a", 0.0, 0.7)
	await out.finished


var _skipped := false


func _input(event: InputEvent) -> void:
	if (event is InputEventKey or event is InputEventMouseButton) and event.pressed:
		_skipped = true
		get_viewport().set_input_as_handled()
