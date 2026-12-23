class_name MenuBackdrop
extends Control
## Night street behind the main menu: a picture taken in the game (look tour
## view "m_menu") that drifts slowly, with flickering light and a dark side
## for the menu, plus the glowing title.

const PICTURE := "res://assets/menu/street.webp"
const SHADER := "shader_type canvas_item;
uniform float shape = 1.7778;
void fragment() {
	// slow drift and breathing zoom; cover the window at any shape
	vec2 p = UV - 0.5;
	float k = shape / 1.7778;
	p *= k > 1.0 ? vec2(1.0, 1.0 / k) : vec2(k, 1.0);
	float z = 0.93 + 0.025 * sin(TIME * 0.09);
	p = p * z + vec2(0.02 * sin(TIME * 0.07) + (k < 1.0 ? 0.1 * (1.0 - k) : 0.0), 0.008 * sin(TIME * 0.11));
	vec3 c = texture(TEXTURE, p + 0.5).rgb;
	// neon hum in the bright parts, vignette, dark side behind the menu
	float hot = smoothstep(0.55, 1.0, max(c.r, max(c.g, c.b)));
	c *= 1.0 + hot * 0.06 * sin(TIME * 7.0) * sin(TIME * 2.3);
	float v = length((UV - vec2(0.6, 0.5)) * vec2(0.9, 1.0));
	c *= 1.0 - 0.55 * smoothstep(0.35, 0.85, v);
	c *= mix(0.32, 1.0, smoothstep(0.12, 0.56, UV.x));
	COLOR = vec4(c, 1.0);
}"

var _pic: TextureRect

func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_pic = TextureRect.new()
	_pic.texture = load(PICTURE) as Texture2D
	_pic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_pic.stretch_mode = TextureRect.STRETCH_SCALE
	_pic.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var sh := Shader.new()
	sh.code = SHADER
	var m := ShaderMaterial.new()
	m.shader = sh
	_pic.material = m
	add_child(_pic)
	_pic.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	resized.connect(_fit)
	_fit()

func _fit() -> void:
	(_pic.material as ShaderMaterial).set_shader_parameter("shape", size.x / maxf(size.y, 1.0))

## Neon lettering: a pale core inside soft coloured halos.
static func neon(parent: Node, text: String, px: int, color: Color) -> Control:
	var box := Control.new()
	box.custom_minimum_size = Vector2(0, px * 1.25)
	box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	parent.add_child(box)
	for i in 8:
		var l := Label.new()
		var ls := LabelSettings.new()
		ls.font_size = px
		ls.font_color = color.lerp(Color.WHITE, 0.75) if i == 7 else Color(color, 0.0)
		ls.outline_size = [44, 36, 28, 21, 15, 10, 5, 0][i]
		ls.outline_color = Color(color, [0.035, 0.045, 0.055, 0.07, 0.1, 0.16, 0.5, 0.0][i])
		l.label_settings = ls
		l.text = text
		box.add_child(l)
	var tw := box.create_tween().set_loops()
	for a in [0.93, 1.0, 0.97, 1.0, 0.72, 1.0]:
		tw.tween_property(box, "modulate:a", a, 0.06 if a < 0.8 else 1.1)
	return box
