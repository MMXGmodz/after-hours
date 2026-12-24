class_name CityMats
extends RefCounted
## Shared shader materials of the town. Day/night, rain and wind are plain
## shader parameters that World sets once per frame through set_all().

static var _m: Dictionary = {}
static var _vals: Dictionary = {}

const COMMON := "
uniform float night = 0.0;
uniform float wet = 0.0;
uniform float wind = 0.3;
uniform float snow = 0.0;
varying vec3 wp;
float hash(vec2 p) { return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453); }
float noise(vec2 p) {
	vec2 i = floor(p); vec2 f = fract(p); f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(i), hash(i + vec2(1.0, 0.0)), f.x), mix(hash(i + vec2(0.0, 1.0)), hash(i + vec2(1.0, 1.0)), f.x), f.y);
}
"

const ASPHALT := "shader_type spatial;" + COMMON + "
void vertex() { wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; }
void fragment() {
	float n = noise(wp.xz * 9.0) * 0.5 + noise(wp.xz * 0.35) * 0.5;
	vec3 c = mix(vec3(0.085, 0.087, 0.096), vec3(0.128, 0.128, 0.137), n);
	float crack = smoothstep(0.02, 0.0, abs(noise(wp.xz * 0.7) - 0.5));
	c *= 1.0 - crack * 0.25;
	float pud = smoothstep(0.5, 0.62, noise(wp.xz * 0.28 + 7.0)) * wet;
	ALBEDO = c * mix(1.0, 0.6, wet);
	ROUGHNESS = mix(mix(0.92, 0.45, wet), 0.04, pud);
	SPECULAR = mix(0.3, 0.7, wet);
	METALLIC = pud * 0.25;
}"

const PAVE := "shader_type spatial;" + COMMON + "
void vertex() { wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; }
void fragment() {
	vec2 g = wp.xz / 1.0;
	vec2 f = abs(fract(g) - 0.5);
	float line = smoothstep(0.465, 0.49, max(f.x, f.y));
	float t = hash(floor(g));
	vec3 c = mix(vec3(0.27, 0.265, 0.27), vec3(0.35, 0.345, 0.34), t * 0.6 + noise(wp.xz * 6.0) * 0.4);
	c *= 1.0 - line * 0.35;
	ALBEDO = c * mix(1.0, 0.62, wet);
	ROUGHNESS = mix(0.9, 0.3, wet);
}"

const GROUND := "shader_type spatial;" + COMMON + "
void vertex() { wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; }
void fragment() {
	float n = noise(wp.xz * 2.6) * 0.6 + noise(wp.xz * 11.0) * 0.4;
	ALBEDO = COLOR.rgb * mix(0.78, 1.18, n) * mix(1.0, 0.72, wet);
	ROUGHNESS = mix(0.97, 0.6, wet);
	SPECULAR = 0.2;
}"

const WATER := "shader_type spatial;" + COMMON + "
void vertex() { wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; }
void fragment() {
	vec2 p = wp.xz * 0.22;
	float a = noise(p + vec2(TIME * 0.22, TIME * 0.12)) + noise(p * 2.1 - vec2(TIME * 0.18, TIME * 0.3)) * 0.6;
	float e = 0.12;
	float ax = noise(p + vec2(e, 0.0) + vec2(TIME * 0.22, TIME * 0.12)) + noise((p + vec2(e, 0.0)) * 2.1 - vec2(TIME * 0.18, TIME * 0.3)) * 0.6;
	float az = noise(p + vec2(0.0, e) + vec2(TIME * 0.22, TIME * 0.12)) + noise((p + vec2(0.0, e)) * 2.1 - vec2(TIME * 0.18, TIME * 0.3)) * 0.6;
	vec3 n = normalize(vec3((a - ax) * 1.3, 1.0, (a - az) * 1.3));
	NORMAL = normalize((VIEW_MATRIX * vec4(n, 0.0)).xyz);
	float foam = smoothstep(1.24, 1.4, a);
	ALBEDO = mix(mix(vec3(0.03, 0.17, 0.24), vec3(0.015, 0.04, 0.09), night), vec3(0.75, 0.85, 0.88) * (1.0 - night * 0.7), foam * 0.3);
	ROUGHNESS = 0.12;
	SPECULAR = 0.6;
}"

## Lit windows: faint by day, bright at night.
const LIT := "shader_type spatial;" + COMMON + "
void fragment() {
	ALBEDO = mix(vec3(0.16, 0.22, 0.28), COLOR.rgb, 0.25 + night * 0.5);
	ROUGHNESS = 0.15;
	EMISSION = COLOR.rgb * mix(0.03, 1.5, night);
}"

const NEON := "shader_type spatial;" + COMMON + "
void fragment() {
	ALBEDO = COLOR.rgb;
	EMISSION = COLOR.rgb * mix(0.35, 2.6, night);
}"

## Leaves and grass: colour variation, sway in the wind.
const LEAF := "shader_type spatial; render_mode cull_disabled;" + COMMON + "
void vertex() {
	wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	float h = clamp(VERTEX.y + 0.5, 0.0, 1.5);
	float s = sin(TIME * (1.2 + wind) + wp.x * 0.35 + wp.z * 0.27) * 0.6 + sin(TIME * 3.1 + wp.x * 1.3) * 0.25 * wind;
	VERTEX.x += s * wind * 0.09 * h;
	VERTEX.z += s * wind * 0.05 * h;
}
void fragment() {
	float n = noise(wp.xz * 1.7 + wp.y * 1.3);
	ALBEDO = COLOR.rgb * mix(0.72, 1.22, n) * mix(1.0, 0.82, wet);
	ROUGHNESS = mix(0.95, 0.55, wet);
	SPECULAR = 0.2;
	BACKLIGHT = COLOR.rgb * 0.25;
	if (!FRONT_FACING) { NORMAL = -NORMAL; }
}"

static func get_mat(kind: String) -> Material:
	if _m.has(kind):
		return _m[kind]
	if kind == "solid" or kind == "gloss":
		var sm := StandardMaterial3D.new()
		sm.vertex_color_use_as_albedo = true
		sm.vertex_color_is_srgb = false
		sm.roughness = 0.85 if kind == "solid" else 0.18
		sm.metallic_specular = 0.35 if kind == "solid" else 0.7
		_m[kind] = sm
		return sm
	var sh := Shader.new()
	sh.code = {"asphalt": ASPHALT, "pave": PAVE, "ground": GROUND, "water": WATER, "lit": LIT, "neon": NEON, "leaf": LEAF}[kind]
	var m := ShaderMaterial.new()
	m.shader = sh
	for k in _vals:
		m.set_shader_parameter(k, _vals[k])
	_m[kind] = m
	return m

static func set_all(pname: String, v: float) -> void:
	if _vals.has(pname) and is_equal_approx(float(_vals[pname]), v):
		return
	_vals[pname] = v
	for k in _m:
		if _m[k] is ShaderMaterial:
			(_m[k] as ShaderMaterial).set_shader_parameter(pname, v)
	# plain props get darker and shinier in the rain, too
	if pname == "wet" and _m.has("solid"):
		(_m["solid"] as StandardMaterial3D).roughness = lerpf(0.85, 0.4, v)
