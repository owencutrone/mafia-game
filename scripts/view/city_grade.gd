class_name CityGrade
extends CanvasLayer
## Screen-space polish over the city world (under the HUD): colour grade that follows the clock
## (golden hour, cool night), a soft vignette, and a light bloom on bright lights.
## Cheap: one full-screen shader. Call update(hour, night, rain) each frame.

const SHADER := """
shader_type canvas_item;
uniform sampler2D scr : hint_screen_texture, filter_linear_mipmap;
uniform vec3 tint = vec3(1.0);
uniform float warm = 0.0;
uniform float vignette = 0.25;
uniform float bloom = 0.0;
uniform float sat = 1.05;
uniform float flash = 0.0;
uniform float tilt = 0.0;   // tilt-shift: soft focus on the top and bottom strips (HD-2D look), 0 on Low graphics
uniform float split = 0.0;  // split-toning: shadows go cool violet, lights go warm (hue-shifted ramps)
void fragment() {
	vec3 c = texture(scr, SCREEN_UV).rgb;
	if (tilt > 0.0) {
		float edge = smoothstep(0.62, 1.0, abs(SCREEN_UV.y - 0.5) * 2.0) * tilt;
		c = mix(c, textureLod(scr, SCREEN_UV, 1.6).rgb, edge);
	}
	if (bloom > 0.0) {
		vec3 b = textureLod(scr, SCREEN_UV, 3.0).rgb;
		float bl = max(max(b.r, b.g), b.b);
		c += b * smoothstep(0.55, 1.0, bl) * bloom;
	}
	float l = dot(c, vec3(0.299, 0.587, 0.114));
	c = mix(vec3(l), c, sat);
	c *= tint;
	c = mix(c, c * mix(vec3(0.88, 0.9, 1.12), vec3(1.08, 1.03, 0.9), smoothstep(0.15, 0.7, l)), split);
	c += vec3(0.07, 0.035, -0.04) * warm * l;
	c = (c - 0.5) * 1.06 + 0.5;
	vec2 q = SCREEN_UV - 0.5;
	c *= 1.0 - smoothstep(0.25, 0.85, length(q * vec2(1.0, 1.15))) * vignette;
	c += vec3(0.75, 0.82, 1.0) * flash;
	COLOR = vec4(c, 1.0);
}
"""

var _mat := ShaderMaterial.new()
var _bolt := 6.0 # seconds to the next lightning
var _flash := 0.0


func _init() -> void:
	layer = 5
	var sh := Shader.new()
	sh.code = SHADER
	_mat.shader = sh
	var r := ColorRect.new()
	r.set_anchors_preset(Control.PRESET_FULL_RECT)
	r.mouse_filter = Control.MOUSE_FILTER_IGNORE
	r.material = _mat
	add_child(r)


func update(hour: float, night: float, rain: float, delta := 0.016) -> void:
	_storm(rain, delta)
	var h := fposmod(hour, 24.0)
	var golden := clampf(1.0 - absf(h - 17.5) / 2.0, 0.0, 1.0) + clampf(1.0 - absf(h - 7.0) / 1.5, 0.0, 1.0)
	_mat.set_shader_parameter("warm", clampf(golden, 0.0, 1.0))
	_mat.set_shader_parameter("tint", Vector3(1, 1, 1).lerp(Vector3(0.9, 0.97, 1.1), night * 0.8).lerp(Vector3(0.9, 0.95, 1.0), rain * 0.5))
	_mat.set_shader_parameter("vignette", 0.2 + night * 0.3 + rain * 0.1)
	var low: bool = Settings.low_graphics # Low graphics: no bloom, no tilt-shift (the two texture-heavy bits)
	_mat.set_shader_parameter("bloom", 0.0 if low else 0.2 + night * 0.5)
	_mat.set_shader_parameter("tilt", 0.0 if low else 0.85)
	_mat.set_shader_parameter("split", 0.55)
	_mat.set_shader_parameter("sat", 1.08 - rain * 0.2)


## Lightning in heavy rain: a double flash that fades fast, every few seconds.
func _storm(rain: float, delta: float) -> void:
	_flash = maxf(_flash - delta * 3.5, 0.0)
	if rain > 0.8:
		_bolt -= delta
		if _bolt <= 0.0:
			_bolt = randf_range(5.0, 14.0)
			_flash = 0.55
			get_tree().create_timer(0.14).timeout.connect(func(): _flash = 0.4)
	_mat.set_shader_parameter("flash", _flash * 0.35)
