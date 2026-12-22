class_name Iris
extends RefCounted
## Iris wipe between city and interiors: the screen closes to a black dot, the scene swaps, and it
## opens again. The wipe lives on the tree root, so it survives the scene change.

const SHADER := """
shader_type canvas_item;
uniform float open = 1.0; // 1 = fully open, 0 = closed
uniform vec2 centre = vec2(0.5, 0.5);
uniform float aspect = 1.78;
void fragment() {
	vec2 d = (UV - centre) * vec2(aspect, 1.0);
	float r = open * 1.35;
	COLOR = vec4(0.0, 0.0, 0.0, smoothstep(r - 0.02, r, length(d)));
}
"""


static func go(tree: SceneTree, scene: String, centre := Vector2(0.5, 0.5)) -> void:
	var layer := CanvasLayer.new()
	layer.layer = 90
	var r := ColorRect.new()
	r.set_anchors_preset(Control.PRESET_FULL_RECT)
	r.mouse_filter = Control.MOUSE_FILTER_STOP
	var m := ShaderMaterial.new()
	var sh := Shader.new()
	sh.code = SHADER
	m.shader = sh
	var vs := tree.root.get_visible_rect().size
	m.set_shader_parameter("aspect", vs.x / maxf(vs.y, 1.0))
	m.set_shader_parameter("centre", centre)
	m.set_shader_parameter("open", 1.0)
	r.material = m
	layer.add_child(r)
	tree.root.add_child(layer)
	var close := layer.create_tween()
	close.tween_method(func(v: float): m.set_shader_parameter("open", v), 1.0, 0.0, 0.28)
	await close.finished
	tree.change_scene_to_file(scene)
	for i in 3:
		await tree.process_frame
	var open := layer.create_tween()
	open.tween_method(func(v: float): m.set_shader_parameter("open", v), 0.0, 1.0, 0.4)
	await open.finished
	layer.queue_free()
