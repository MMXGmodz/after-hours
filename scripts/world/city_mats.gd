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
// a zero-length normal would turn into one blinding pixel in the glow
vec3 safe_n(vec3 n, vec3 other) { float l = dot(n, n); return l > 0.0001 ? n / sqrt(l) : other; }
float hash(vec2 p) { return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453); }
float noise(vec2 p) {
	vec2 i = floor(p); vec2 f = fract(p); f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(i), hash(i + vec2(1.0, 0.0)), f.x), mix(hash(i + vec2(0.0, 1.0)), hash(i + vec2(1.0, 1.0)), f.x), f.y);
}
"

const GROUND_MAPS := "
uniform sampler2D map_a : source_color, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D map_n : hint_normal, repeat_enable, filter_linear_mipmap_anisotropic;
uniform float tile = 2.0;
// flat ground seen from above: +U = +X, image up = -Z
vec3 bump(vec2 uv, float k, mat4 view) {
	vec2 q = texture(map_n, uv).rg * 2.0 - 1.0;
	return normalize((view * vec4(normalize(vec3(q.x * k, 1.0, -q.y * k)), 0.0)).xyz);
}
"

const ASPHALT := "shader_type spatial;" + COMMON + GROUND_MAPS + "
void vertex() { wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; }
void fragment() {
	vec4 t = texture(map_a, wp.xz / tile);
	float big = noise(wp.xz * 0.21) * 0.6 + noise(wp.xz * 0.9 + 4.0) * 0.4;
	// patched road surface: darker repair squares here and there
	vec2 pc = floor(wp.xz / vec2(7.0, 4.0));
	vec2 pf = fract(wp.xz / vec2(7.0, 4.0));
	float ph = hash(pc + 3.0);
	vec2 pd = min(pf - vec2(0.12 + ph * 0.3, 0.2), vec2(0.62 + ph * 0.3, 0.82) - pf) * vec2(7.0, 4.0);
	float edge = min(pd.x, pd.y);
	float patch_in = step(0.8, ph) * smoothstep(0.0, 0.05, edge);
	float seam = step(0.8, ph) * smoothstep(0.07, 0.0, abs(edge));
	vec3 c = vec3(0.036, 0.037, 0.042) * t.rgb / 0.55 * mix(0.78, 1.3, big);
	c *= mix(1.0, 0.68, patch_in) * mix(1.0, 0.45, seam);
	float oil = smoothstep(0.72, 0.9, noise(wp.xz * 0.55 + 31.0));
	c *= 1.0 - oil * 0.4;
	float pud = smoothstep(0.5, 0.62, noise(wp.xz * 0.28 + 7.0)) * wet;
	ALBEDO = c * mix(1.0, 0.5, wet);
	ROUGHNESS = mix(mix(t.a - oil * 0.25, 0.4, wet), 0.03, pud);
	SPECULAR = mix(0.35, 0.6, wet);
	vec3 flat_n = normalize((VIEW_MATRIX * vec4(0.0, 1.0, 0.0, 0.0)).xyz);
	if (abs(dot(NORMAL, flat_n)) > 0.9) {
		NORMAL = normalize(mix(bump(wp.xz / tile, 1.0, VIEW_MATRIX), flat_n, pud));
	}
}"

const PAVE := "shader_type spatial;" + COMMON + GROUND_MAPS + "
void vertex() { wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; }
void fragment() {
	vec4 t = texture(map_a, wp.xz / tile);
	float tone = hash(floor(wp.xz));
	float big = noise(wp.xz * 0.33) * 0.6 + noise(wp.xz * 1.7) * 0.4;
	vec3 c = mix(vec3(0.125, 0.12, 0.118), vec3(0.17, 0.163, 0.152), tone) * t.rgb / 0.55 * mix(0.78, 1.18, big);
	float stain = smoothstep(0.7, 0.86, noise(wp.xz * 0.8 + 17.0));
	c *= 1.0 - stain * 0.28;
	float pud = smoothstep(0.6, 0.72, noise(wp.xz * 0.45 + 2.0)) * wet;
	ALBEDO = c * mix(1.0, 0.55, wet);
	ROUGHNESS = mix(mix(t.a, 0.32, wet), 0.05, pud);
	SPECULAR = 0.35;
	vec3 flat_n = normalize((VIEW_MATRIX * vec4(0.0, 1.0, 0.0, 0.0)).xyz);
	if (abs(dot(NORMAL, flat_n)) > 0.9) {
		NORMAL = normalize(mix(bump(wp.xz / tile, 1.0, VIEW_MATRIX), flat_n, pud));
	}
}"

## Lawn, sand, soil: vertex colour decides, green areas get the grass map.
const GROUND := "shader_type spatial;" + COMMON + GROUND_MAPS + "
uniform sampler2D dirt_a : source_color, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D dirt_n : hint_normal, repeat_enable, filter_linear_mipmap_anisotropic;
void vertex() { wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; }
void fragment() {
	float green = smoothstep(0.0, 0.035, COLOR.g - max(COLOR.r, COLOR.b));
	float n = noise(wp.xz * 0.23) * 0.55 + noise(wp.xz * 1.3) * 0.45;
	float bare = green * smoothstep(0.73, 0.82, noise(wp.xz * 0.42 + 9.0) * 0.75 + noise(wp.xz * 2.7) * 0.25);
	float g = green * (1.0 - bare);
	vec4 ga = texture(map_a, wp.xz / tile);
	vec4 da = texture(dirt_a, wp.xz / 2.6);
	vec3 lawn = COLOR.rgb * ga.rgb / 0.55 * mix(vec3(0.72, 0.8, 0.75), vec3(1.4, 1.28, 0.95), n);
	vec3 base = mix(COLOR.rgb, vec3(0.13, 0.085, 0.045), bare);
	vec3 soil = base * da.rgb / 0.55 * mix(0.82, 1.15, n);
	ALBEDO = mix(soil, lawn, g) * mix(1.0, 0.66, wet);
	ROUGHNESS = mix(mix(da.a, ga.a, g), 0.55, wet);
	SPECULAR = 0.2;
	vec3 flat_n = normalize((VIEW_MATRIX * vec4(0.0, 1.0, 0.0, 0.0)).xyz);
	if (dot(NORMAL, flat_n) > 0.9) {
		vec2 q = mix(texture(dirt_n, wp.xz / 2.6).rg, texture(map_n, wp.xz / tile).rg, g) * 2.0 - 1.0;
		NORMAL = normalize((VIEW_MATRIX * vec4(normalize(vec3(q.x, 1.0, -q.y)), 0.0)).xyz);
	}
}"

## Goes last in the fragment part of everything built from bevelled boxes.
const EDGE_GUARD := "
	// 4x MSAA shades hair-thin bevels at points outside the triangle; seen
	// edge-on the position there is not a number and one pixel lit up the glow
	bool off_edge = any(isnan(VERTEX)) || !(dot(VERTEX, VERTEX) < 1.0e8) || !(VERTEX.z < 0.0);
	LIGHT_VERTEX = off_edge ? vec3(0.0, 0.0, -10.0) : VERTEX;
	if (off_edge) {
		ALBEDO = vec3(0.15);
		EMISSION = vec3(0.0);
		ROUGHNESS = 0.8;
		METALLIC = 0.0;
		NORMAL = vec3(0.0, 0.0, 1.0);
	}
"

## Everything built from Batch shapes. Every instance brings its colour and,
## in INSTANCE_CUSTOM.x, its surface layer (Surf.SCALE order). Boxes arrive as
## a unit cube whose rounded edge keeps the same width at any size.
const PLACE := "
varying vec3 lp;          // position in metres in the shape's own frame
varying vec2 uv;
varying flat float wrapped;
varying vec3 dir_t;       // view-space direction of +U and of image-up
varying vec3 dir_b;
varying flat vec3 dims;
varying flat vec3 fn;
varying flat float seed;
varying flat vec4 cust;
varying flat mat3 rot;    // shape frame -> world
"

const PLACE_VERTEX := "
	mat4 model = MODEL_MATRIX;
	vec4 custom = INSTANCE_CUSTOM;
	vec3 v = VERTEX;
	vec3 n = NORMAL;
	vec2 tag = UV;
	dims = vec3(length(model[0].xyz), length(model[1].xyz), length(model[2].xyz));
	rot = mat3(model[0].xyz / dims.x, model[1].xyz / dims.y, model[2].xyz / dims.z);
	vec3 o = model[3].xyz;
	seed = hash(floor(o.xz * 7.0) + floor(o.y * 5.0) * 0.37);
	cust = custom;
	vec3 p;
	fn = n;
	wrapped = tag.x < -1.5 ? 1.0 : 0.0;
	if (tag.x > -0.5) {
		float r = abs(tag.y) > 1.5 ? 0.0 : min(0.024, min(dims.x, min(dims.y, dims.z)) * 0.2);
		p = sign(v) * (dims * 0.5 - r) + n * r;
		fn = vec3(0.0);
		fn[int(tag.x + 0.5)] = sign(tag.y);
	} else {
		p = v * dims;
		n = normalize(n / dims);
		fn = n;
	}
	vec3 q = p + vec3(0.0, o.y, 0.0);
	vec3 t = vec3(1.0, 0.0, 0.0);
	vec3 b = vec3(0.0, 0.0, -1.0);
	if (tag.x < -1.5) {                   // turned shapes: wrap around
		float a = tag.y * TAU;
		t = vec3(-sin(a), 0.0, cos(a));
		b = vec3(0.0, 1.0, 0.0);
		uv = vec2(tag.y * floor(PI * dims.x + 1.0), -q.y);
		if (abs(n.y) > 0.9) { uv = p.xz; t = vec3(1.0, 0.0, 0.0); b = vec3(0.0, 0.0, -1.0); }
	} else {
		if (abs(fn.y) < 0.96) {
			t = normalize(cross(vec3(0.0, 1.0, 0.0), fn));
			b = cross(fn, t);
		}
		uv = vec2(dot(q, t), -dot(q, b));
		if (custom.x > 3.5 && custom.x < 4.5 && abs(dot(dims, b)) > abs(dot(dims, t))) {
			uv = uv.yx;                   // wood grain follows the board
			vec3 s = t; t = -b; b = -s;
		}
	}
	uv.x += floor(seed * 16.0) * 0.5;
	lp = p;
	wp = rot * p + o;
	v = (VIEW_MATRIX * vec4(wp, 1.0)).xyz;
	mat3 vr = mat3(VIEW_MATRIX) * rot;
	n = normalize(vr * n);
	dir_t = vr * t;
	dir_b = vr * b;
	VERTEX = v;
	NORMAL = n;
"

const SOLID := "shader_type spatial; render_mode skip_vertex_transform;" + COMMON + PLACE + "
uniform sampler2DArray maps_a : source_color, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2DArray maps_n : repeat_enable, filter_linear_mipmap_anisotropic;
uniform float scales[24];
void vertex() {" + PLACE_VERTEX + "}
void fragment() {
	int k = int(cust.x + 0.5);
	vec3 at = vec3(uv / scales[k], float(k));
	vec4 t = texture(maps_a, at);
	vec2 m = texture(maps_n, at).rg * 2.0 - 1.0;
	vec3 wn = rot * fn;
	float side = 1.0 - smoothstep(0.3, 0.7, abs(wn.y));
	// large-scale tone drift, soot near the pavement, rain streaks
	vec2 wall = vec2(wp.x + wp.z, wp.y);
	float drift = noise(wall * 0.27) * 0.6 + noise(wall * 1.1) * 0.4;
	float soot = side * smoothstep(1.5, 0.0, wp.y + noise(wall * vec2(2.2, 0.6)) * 0.8) * 0.4;
	float streak = side * smoothstep(0.62, 0.9, noise(vec2(wall.x * 3.6, wall.y * 0.16))) * 0.16;
	vec3 c = COLOR.rgb * t.rgb / 0.55 * mix(0.86, 1.12, drift);
	c *= (1.0 - soot) * (1.0 - streak);
	float up = smoothstep(0.5, 0.9, wn.y);
	ALBEDO = c * mix(1.0, mix(0.8, 0.6, up), wet);
	ROUGHNESS = mix(t.a, min(t.a, mix(0.5, 0.2, up)), wet);
	METALLIC = k == 6 ? 0.25 : 0.0;
	SPECULAR = 0.4;
	vec3 nn = NORMAL + (dir_t * m.x + dir_b * m.y) * (k == 6 ? 0.3 : 1.1) * (wrapped > 0.5 ? 0.45 : 1.0);
	NORMAL = safe_n(nn, NORMAL);
" + EDGE_GUARD + "}"

## Windows. cust.x = lights on (0/1), cust.y = style: 0 home, 1 shop, 2 door
## pane. Behind the glass sits a small painted room that shifts with the
## view, with curtains, blinds, a lamp and furniture.
const WINDOW := "shader_type spatial; render_mode skip_vertex_transform;" + COMMON + PLACE + "
varying vec3 ro_dir;
void vertex() {
" + PLACE_VERTEX + "
	ro_dir = transpose(rot) * (wp - CAMERA_POSITION_WORLD);
}
float h1(float n) { return fract(sin(n * 127.1 + seed * 311.7) * 43758.5453); }
void fragment() {
	bool x_face = dims.x < dims.z;
	vec3 inw = -fn;
	vec2 half_s = vec2(x_face ? dims.z : dims.x, dims.y) * 0.5;
	bool pane = x_face ? abs(fn.x) > 0.5 : abs(fn.z) > 0.5;
	vec3 frame = vec3(0.62, 0.6, 0.55);
	if (!pane) {
		ALBEDO = frame * 0.5;
		ROUGHNESS = 0.7;
	} else {
		vec2 p = vec2(x_face ? lp.z : lp.x, lp.y);
		vec3 d = normalize(ro_dir);
		vec3 r = vec3(x_face ? d.z : d.x, d.y, dot(d, inw));
		r.z = max(r.z, 0.03);
		float lit = cust.x;
		bool shop = cust.y > 0.5 && cust.y < 1.5;
		float depth = shop ? 1.7 : 2.4;
		// room a little larger than the window
		vec2 lo = -half_s - vec2(0.35, shop ? 0.2 : 0.75);
		vec2 hi = half_s + vec2(0.35, 0.3);
		vec2 tw = (mix(lo, hi, step(0.0, r.xy)) - p) / (sign(r.xy) * max(abs(r.xy), 0.0005));
		float tz = depth / r.z;
		float tm = min(tz, min(tw.x, tw.y));
		vec3 hit = vec3(p, 0.0) + r * tm;
		float hue = h1(1.0);
		vec3 wall = mix(vec3(0.42, 0.33, 0.24), mix(vec3(0.2, 0.32, 0.36), vec3(0.42, 0.24, 0.2), step(0.66, hue)), step(0.4, hue));
		vec3 c = wall;
		if (tm == tz) {
			vec2 q = hit.xy - lo;
			if (shop) {
				float row = floor(q.y / 0.42);
				float col = floor(q.x / 0.17 + row * 0.4);
				float on = step(h1(col + row * 13.0), 0.82) * step(fract(q.y / 0.42), 0.35 + 0.45 * h1(col * 3.0 + row));
				vec3 goods = 0.5 + 0.5 * cos(6.28 * (h1(col * 7.0 + row * 3.0) + vec3(0.0, 0.33, 0.67)));
				c = mix(wall * 0.55, goods * 0.75, on * step(0.12, fract(q.x / 0.17 + row * 0.4)));
				c = mix(c, vec3(0.16, 0.1, 0.06), step(0.9, fract(q.y / 0.42)));
			} else {
				float sx = (hi.x - lo.x) * h1(4.0) * 0.6;
				float pic = step(sx, q.x) * step(q.x, sx + 0.5) * step(1.35, q.y) * step(q.y, 1.75);
				c = mix(c, 0.35 + 0.35 * cos(6.28 * (h1(9.0) + vec3(0.0, 0.33, 0.67))), pic);
				float shelf = step(0.45, h1(5.0)) * step(q.x, 0.75) * step(q.y, 1.55);
				vec3 books = 0.3 + 0.3 * cos(6.28 * (h1(floor(q.x / 0.06) + floor(q.y / 0.38) * 9.0) + vec3(0.0, 0.33, 0.67)));
				c = mix(c, mix(books, vec3(0.13, 0.07, 0.04), step(0.72, fract(q.y / 0.38))), shelf);
				c = mix(c, vec3(0.2, 0.12, 0.1) + 0.15 * h1(6.0), step(0.55, q.x) * step(q.y, 0.72));
			}
		} else if (tm == tw.y) {
			c = r.y > 0.0 ? wall * 1.25 : vec3(0.2, 0.13, 0.08);
		} else {
			c = wall * 0.75;
		}
		// light falls off from the ceiling lamp
		vec3 lampat = vec3((lo.x + hi.x) * 0.5, hi.y - 0.25, depth * 0.5);
		float dl = distance(hit, lampat);
		float lum = 1.7 / (0.5 + dl * dl * 0.55);
		c *= lum;
		vec3 lp_ray = vec3(p, 0.0) + r * (lampat.z / r.z);
		if (!shop && tm > lampat.z / r.z) { c = mix(c, vec3(3.0), smoothstep(0.17, 0.12, distance(lp_ray.xy, lampat.xy))); }
		// curtains or blinds just behind the glass
		float open = 1.0;
		float st = h1(12.0);
		if (cust.y < 0.5) {
			vec2 cp = p + r.xy / r.z * 0.12;
			float ex = half_s.x - abs(cp.x);
			if (st < 0.5) {
				float wd = half_s.x * mix(0.25, 0.8, h1(13.0));
				float fold = 0.72 + 0.28 * sin(cp.x * 46.0 + sin(cp.y * 2.0));
				vec3 cc = mix(vec3(0.75, 0.7, 0.6), 0.4 + 0.3 * cos(6.28 * (h1(14.0) + vec3(0.0, 0.33, 0.67))), step(0.5, h1(15.0)));
				float cur = step(ex, wd);
				c = mix(c, cc * fold * 0.5, cur);
				open = 1.0 - cur;
			} else if (st < 0.75) {
				float dn = half_s.y * 2.0 * h1(16.0);
				float bl = step(half_s.y - cp.y, dn);
				float slat = smoothstep(0.1, 0.4, fract(cp.y / 0.05)) ;
				c = mix(c, vec3(0.5, 0.47, 0.4) * (0.4 + 0.6 * slat) * 0.8, bl);
				open = 1.0 - bl;
			}
		}
		vec3 glow = COLOR.rgb;
		float inside = lit * mix(0.35, 1.9, night) * (cust.y > 1.5 ? 0.8 : 1.0);
		vec3 lit_c = c * glow * inside;
		// daylight that reaches the room
		vec3 day_c = c * 0.16 * (1.0 - night) * open + c * 0.3 * (1.0 - night) * (1.0 - open);
		float fres = pow(1.0 - clamp(dot(-normalize(ro_dir), fn), 0.0, 1.0), 3.0);
		ALBEDO = mix(vec3(0.012, 0.018, 0.022), c * 0.35, 1.0 - open);
		EMISSION = (lit_c + day_c) * (1.0 - fres * 0.7);
		ROUGHNESS = 0.06;
		SPECULAR = 0.75;
		METALLIC = 0.15;
		// slightly wavy panes, so reflections differ from window to window
		NORMAL = normalize(NORMAL + dir_t * (seed - 0.5) * 0.05 + dir_b * (h1(20.0) - 0.5) * 0.05);
		// glazing bars
		vec2 ed = half_s - abs(p);
		float bar = step(min(ed.x, ed.y), 0.045);
		if (cust.y < 0.5 && half_s.x > 0.36) {
			bar = max(bar, step(abs(p.x), 0.024));
			if (half_s.y > 0.5) { bar = max(bar, step(abs(p.y - half_s.y * (h1(21.0) < 0.5 ? 0.0 : 0.36)), 0.024)); }
		}
		if (bar > 0.5) {
			ALBEDO = cust.y > 0.5 ? vec3(0.05, 0.05, 0.055) : frame * mix(0.75, 1.0, seed);
			EMISSION = vec3(0.0);
			ROUGHNESS = 0.6;
			METALLIC = 0.0;
			SPECULAR = 0.4;
		}
	}
" + EDGE_GUARD + "}"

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

const NEON := "shader_type spatial;" + COMMON + "
void fragment() {
	ALBEDO = COLOR.rgb;
	EMISSION = COLOR.rgb * mix(0.35, 2.6, night);
" + EDGE_GUARD + "}"

## Leaves and grass: leaf cards (UV >= 0) or plain blades, sway in the wind.
const LEAF := "shader_type spatial; render_mode cull_disabled, specular_schlick_ggx;" + COMMON + "
uniform sampler2D card : source_color, filter_linear_mipmap_anisotropic, repeat_disable;
varying vec3 vn;
void vertex() {
	wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	float h = clamp(VERTEX.y + 0.5, 0.0, 1.5);
	float s = sin(TIME * (1.2 + wind) + wp.x * 0.35 + wp.z * 0.27) * 0.6 + sin(TIME * 3.1 + wp.x * 1.3) * 0.25 * wind;
	float fl = UV.x >= 0.0 ? sin(TIME * 4.7 + VERTEX.x * 21.0 + VERTEX.z * 17.0 + wp.x) * 0.16 : 0.0;
	VERTEX.x += (s * 0.09 * h + fl * 0.09) * wind;
	VERTEX.z += (s * 0.05 * h + fl * 0.07) * wind;
	VERTEX.y += fl * 0.06 * wind;
	vn = (MODELVIEW_MATRIX * vec4(NORMAL, 0.0)).xyz;
}
void fragment() {
	float n = noise(wp.xz * 1.7 + wp.y * 1.3);
	vec3 c = COLOR.rgb * mix(0.72, 1.22, n);
	if (UV.x >= 0.0) {
		vec4 t = texture(card, UV);
		if (t.a < 0.42) { discard; }
		c *= t.rgb * 2.4 + 0.12;
	}
	ALBEDO = c * mix(1.0, 0.82, wet);
	ROUGHNESS = mix(0.82, 0.45, wet);
	SPECULAR = 0.25;
	BACKLIGHT = c * 0.55;
	// leaves keep the soft round shading of the whole crown on both sides
	NORMAL = (!FRONT_FACING && UV.x < 0.0) ? -NORMAL : NORMAL;
	if (UV.x >= 0.0) { NORMAL = safe_n(vn, vec3(0.0, 0.0, 1.0)); }
}"

static func get_mat(kind: String) -> Material:
	if _m.has(kind):
		return _m[kind]
	if kind == "gloss":
		var sm := StandardMaterial3D.new()
		sm.vertex_color_use_as_albedo = true
		sm.vertex_color_is_srgb = false
		sm.roughness = 0.14
		sm.metallic_specular = 0.7
		_m[kind] = sm
		return sm
	var sh := Shader.new()
	sh.code = {"asphalt": ASPHALT, "pave": PAVE, "ground": GROUND, "water": WATER, "window": WINDOW, "neon": NEON, "leaf": LEAF, "fir": LEAF, "solid": SOLID}[kind]
	var m := ShaderMaterial.new()
	m.shader = sh
	match kind:
		"solid":
			var arr := Surf.arrays()
			if not arr.is_empty():
				m.set_shader_parameter("maps_a", arr[0])
				m.set_shader_parameter("maps_n", arr[1])
			var sc := PackedFloat32Array(Surf.SCALE.values())
			sc.resize(24)
			m.set_shader_parameter("scales", sc)
		"asphalt", "pave", "ground":
			var tn: String = {"asphalt": "asphalt", "pave": "paving", "ground": "grass"}[kind]
			m.set_shader_parameter("map_a", Surf.tex(tn, "a"))
			m.set_shader_parameter("map_n", Surf.tex(tn, "n"))
			m.set_shader_parameter("tile", float(Surf.SCALE[tn]))
			if kind == "ground":
				m.set_shader_parameter("dirt_a", Surf.tex("dirt", "a"))
				m.set_shader_parameter("dirt_n", Surf.tex("dirt", "n"))
		"leaf", "fir":
			m.set_shader_parameter("card", load("res://assets/surf/%s_card.webp" % kind))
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
