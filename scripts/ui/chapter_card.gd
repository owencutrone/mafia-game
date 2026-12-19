class_name ChapterCard
extends CanvasLayer
## Full-screen title card between chapters: "CHAPTER ONE" with the chapter's name and a one-line tagline.
## Usage: await ChapterCard.play(self, Game.chapter()). Any key or click skips after the fade-in.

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
	var top := Retro.label("CHAPTER " + NUMBERS[clampi(chapter, 0, NUMBERS.size() - 1)], 44, Retro.EDGE, true)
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
	var tw := create_tween()
	tw.tween_property(dim, "modulate:a", 1.0, 0.7)
	await tw.finished
	var t := 0.0
	while t < 2.4 and not _skipped:
		await get_tree().process_frame
		t += get_process_delta_time()
	var out := create_tween()
	out.tween_property(dim, "modulate:a", 0.0, 0.7)
	await out.finished


var _skipped := false


func _input(event: InputEvent) -> void:
	if (event is InputEventKey or event is InputEventMouseButton) and event.pressed:
		_skipped = true
		get_viewport().set_input_as_handled()
