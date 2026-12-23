class_name AppIcon
extends Button
## Home-screen tile: a coloured rounded square with a glyph drawn from
## primitives, the app's name below and a red badge for new things.

var kind := ""
var tint := Color.WHITE
var badge := 0
var px := 84.0

static func make(parent: Node, p_kind: String, text_key: String, col: Color, cb: Callable, size_px: float = 84.0) -> AppIcon:
	var b := AppIcon.new()
	b.kind = p_kind
	b.tint = col
	b.px = size_px
	b.tooltip_text = Loc.t(text_key)
	b.custom_minimum_size = Vector2(size_px + 24.0, size_px + 32.0)
	b.flat = true
	var none := StyleBoxEmpty.new()
	for st in ["normal", "hover", "pressed", "focus", "disabled"]:
		b.add_theme_stylebox_override(st, none)
	b.pressed.connect(func() -> void:
		Sfx.play(b, "click")
		cb.call())
	for sig: Signal in [b.mouse_entered, b.mouse_exited, b.focus_entered, b.focus_exited]:
		sig.connect(b.queue_redraw)
	parent.add_child(b)
	return b

func _draw() -> void:
	var r := Rect2(Vector2((size.x - px) / 2.0, 2.0), Vector2(px, px))
	var hot := is_hovered() or has_focus()
	var sb := StyleBoxFlat.new()
	sb.bg_color = tint.lightened(0.12) if hot else tint
	sb.set_corner_radius_all(int(px * 0.24))
	sb.border_color = Color.WHITE if hot else tint.lightened(0.25)
	sb.set_border_width_all(3 if hot else 1)
	sb.shadow_color = Color(0, 0, 0, 0.35)
	sb.shadow_size = 4
	draw_style_box(sb, r)
	AppIcon.glyph(self, r.get_center(), px * 0.5, kind)
	var font := get_theme_default_font()
	var fs := 15
	var w := minf(font.get_string_size(tooltip_text, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x, size.x)
	draw_string(font, Vector2((size.x - w) / 2.0, px + 22.0), tooltip_text, HORIZONTAL_ALIGNMENT_LEFT, size.x, fs, UIKit.TEXT)
	if badge > 0:
		var c := r.position + Vector2(px - 6.0, 6.0)
		draw_circle(c, 12.0, Color(0.92, 0.2, 0.22))
		var t := str(mini(badge, 99))
		var bw := font.get_string_size(t, HORIZONTAL_ALIGNMENT_LEFT, -1, 14).x
		draw_string(font, c + Vector2(-bw / 2.0, 5.0), t, HORIZONTAL_ALIGNMENT_LEFT, -1, 14, Color.WHITE)

## u: half the glyph's size.
static func glyph(ci: CanvasItem, c: Vector2, u: float, k: String) -> void:
	var w := Color(1, 1, 1, 0.96)
	var d := Color(0, 0, 0, 0.45)
	var at := func(x: float, y: float) -> Vector2: return c + Vector2(x, y) * u
	var box := func(x: float, y: float, bw: float, bh: float, col: Color) -> void:
		ci.draw_rect(Rect2(c + Vector2(x, y) * u, Vector2(bw, bh) * u), col)
	var line := func(x0: float, y0: float, x1: float, y1: float, th: float, col: Color) -> void:
		ci.draw_line(c + Vector2(x0, y0) * u, c + Vector2(x1, y1) * u, col, th * u, true)
	match k:
		"deals":
			ci.draw_circle(at.call(0.0, 0.18), 0.56 * u, w)
			ci.draw_colored_polygon([at.call(-0.3, -0.35), at.call(0.3, -0.35), at.call(0.42, -0.75), at.call(-0.42, -0.75)], w)
			_txt(ci, at.call(0.0, 0.2), "$", 0.85 * u, d)
		"messages":
			box.call(-0.7, -0.55, 1.4, 0.9, w)
			ci.draw_colored_polygon([at.call(-0.4, 0.3), at.call(0.0, 0.3), at.call(-0.42, 0.72)], w)
			for i in 3:
				ci.draw_circle(at.call(-0.36 + 0.36 * i, -0.1), 0.1 * u, d)
		"contacts":
			_person(ci, c, u, w)
		"tasks":
			box.call(-0.5, -0.65, 1.0, 1.35, w)
			for i in 3:
				line.call(-0.12, -0.32 + 0.35 * i, 0.36, -0.32 + 0.35 * i, 0.09, d)
				line.call(-0.38, -0.34 + 0.35 * i, -0.31, -0.25 + 0.35 * i, 0.08, d)
				line.call(-0.31, -0.25 + 0.35 * i, -0.2, -0.44 + 0.35 * i, 0.08, d)
		"map":
			ci.draw_circle(at.call(0.0, -0.22), 0.45 * u, w)
			ci.draw_colored_polygon([at.call(-0.4, -0.05), at.call(0.4, -0.05), at.call(0.0, 0.72)], w)
			ci.draw_circle(at.call(0.0, -0.22), 0.19 * u, d)
		"recipes":
			ci.draw_colored_polygon([at.call(-0.16, -0.65), at.call(0.16, -0.65), at.call(0.16, -0.15), at.call(0.58, 0.65), at.call(-0.58, 0.65), at.call(-0.16, -0.15)], w)
			ci.draw_colored_polygon([at.call(-0.28, 0.2), at.call(0.28, 0.2), at.call(0.46, 0.55), at.call(-0.46, 0.55)], d)
			box.call(-0.25, -0.75, 0.5, 0.14, w)
		"supplier":
			box.call(-0.75, -0.42, 0.9, 0.75, w)
			ci.draw_colored_polygon([at.call(0.2, -0.15), at.call(0.52, -0.15), at.call(0.75, 0.1), at.call(0.75, 0.33), at.call(0.2, 0.33)], w)
			for x: float in [-0.42, 0.45]:
				ci.draw_circle(at.call(x, 0.38), 0.17 * u, w)
				ci.draw_circle(at.call(x, 0.38), 0.09 * u, d)
		"finance":
			for i in 3:
				var h := 0.4 + 0.35 * i
				box.call(-0.62 + 0.45 * i, 0.6 - h, 0.32, h, w)
			line.call(-0.6, -0.1, 0.55, -0.68, 0.1, w)
		"staff":
			_person(ci, c + Vector2(-0.32, 0.02) * u, u * 0.78, Color(1, 1, 1, 0.7))
			_person(ci, c + Vector2(0.28, 0.1) * u, u * 0.85, w)
		"dealers":
			_person(ci, c + Vector2(0, 0.08) * u, u, w)
			box.call(-0.34, -0.62, 0.68, 0.24, d)
			box.call(-0.02, -0.46, 0.56, 0.1, d)
		"products":
			ci.draw_colored_polygon([at.call(-0.6, -0.55), at.call(0.05, -0.6), at.call(0.68, 0.05), at.call(0.08, 0.68), at.call(-0.58, 0.02)], w)
			ci.draw_circle(at.call(-0.33, -0.3), 0.12 * u, d)
			line.call(-0.05, 0.2, 0.28, -0.12, 0.09, d)
			line.call(0.1, 0.36, 0.42, 0.05, 0.09, d)
		"gullbox":
			box.call(-0.62, -0.05, 1.24, 0.7, w)
			line.call(-0.62, 0.2, 0.62, 0.2, 0.06, d)
			ci.draw_arc(at.call(-0.3, -0.18), 0.32 * u, PI * 1.05, PI * 1.95, 12, w, 0.13 * u, true)
			ci.draw_arc(at.call(0.3, -0.18), 0.32 * u, PI * 1.05, PI * 1.95, 12, w, 0.13 * u, true)
		"bank":
			ci.draw_colored_polygon([at.call(-0.75, -0.25), at.call(0.0, -0.72), at.call(0.75, -0.25)], w)
			for i in 4:
				box.call(-0.58 + 0.34 * i, -0.15, 0.15, 0.55, w)
			box.call(-0.72, 0.46, 1.44, 0.17, w)
		"weather":
			ci.draw_circle(at.call(0.22, -0.2), 0.36 * u, Color(1.0, 0.86, 0.3))
			for e in [[-0.38, 0.22, 0.27], [0.0, 0.08, 0.36], [0.36, 0.24, 0.25]]:
				ci.draw_circle(at.call(e[0], e[1]), float(e[2]) * u, w)
			box.call(-0.38, 0.2, 0.74, 0.29, w)
		"estate":
			ci.draw_colored_polygon([at.call(-0.78, -0.02), at.call(0.0, -0.72), at.call(0.78, -0.02)], w)
			box.call(-0.55, -0.02, 1.1, 0.68, w)
			box.call(-0.14, 0.22, 0.28, 0.44, d)
			ci.draw_circle(at.call(0.0, -0.3), 0.12 * u, d)
		"deep":
			ci.draw_colored_polygon([at.call(-0.68, -0.35), at.call(0.68, -0.35), at.call(0.55, 0.2), at.call(0.22, 0.32), at.call(0.0, 0.1), at.call(-0.22, 0.32), at.call(-0.55, 0.2)], w)
			for x: float in [-0.33, 0.33]:
				ci.draw_circle(at.call(x, -0.08), 0.15 * u, d)

static func _person(ci: CanvasItem, c: Vector2, u: float, col: Color) -> void:
	ci.draw_circle(c + Vector2(0, -0.3) * u, 0.32 * u, col)
	var pts := PackedVector2Array()
	for i in 13:
		var a := PI + PI * i / 12.0
		pts.append(c + Vector2(cos(a) * 0.58, 0.68 + sin(a) * 0.62) * u)
	ci.draw_colored_polygon(pts, col)

static func _txt(ci: CanvasItem, c: Vector2, text: String, fs: float, col: Color) -> void:
	var font := ThemeDB.fallback_font
	var w := font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, int(fs)).x
	ci.draw_string(font, c + Vector2(-w / 2.0, fs * 0.36), text, HORIZONTAL_ALIGNMENT_LEFT, -1, int(fs), col)
