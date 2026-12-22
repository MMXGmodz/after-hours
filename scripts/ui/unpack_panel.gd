class_name UnpackPanel
extends ModalPanel
## Opening things by hand: cut the tape of a parcel, pull the zip of a bag,
## twist the lid off a jar. Holding the interact key does it slowly for you.

var kind := "parcel"
var item := ""
var on_done: Callable       # returns the text to show
var progress := 0.0
var opened := false
var view: Control
var result: Label
var _pour := 0.0
var _drag := false
var _last := 0.0
var _bits: Array = []
const SIZE := Vector2(620, 400)

func setup(p_kind: String, p_item: String, done: Callable) -> void:
	kind = p_kind
	item = p_item
	on_done = done
	build_frame(Loc.t("unpack." + kind), Vector2(680, 560))
	UIKit.label(body, Loc.t("unpack.help_" + kind, {"key": InputSetup.key_name("interact")}), 16, UIKit.DIM, 620)
	view = Control.new()
	view.custom_minimum_size = SIZE
	view.clip_contents = true
	view.draw.connect(_paint)
	view.gui_input.connect(_on_input)
	body.add_child(view)
	result = UIKit.label(body, "", 18, UIKit.ACCENT, 620)
	for i in 26:
		_bits.append([randf_range(-70, 70), randf_range(0, 1), randf_range(6, 13), randf()])
	if item != "":
		var ic := ItemIcon.make(view, item, 74)
		ic.position = Vector2(SIZE.x - 90, 12)

func tape() -> Array:
	return [Vector2(150, 176), Vector2(470, 176)]

func zip() -> Array:
	return [Vector2(195, 96), Vector2(425, 96)]

func _on_input(e: InputEvent) -> void:
	if opened:
		return
	if e is InputEventMouseButton and e.button_index == MOUSE_BUTTON_LEFT:
		_drag = e.pressed and _near(e.position)
		_last = (e.position - _lid()).angle()
	elif e is InputEventMouseMotion and _drag:
		drag_to(e.position)

func _lid() -> Vector2:
	return Vector2(310, 110)

func _near(p: Vector2) -> bool:
	if kind == "jar":
		return p.distance_to(_lid()) < 130.0
	var l: Array = tape() if kind == "parcel" else zip()
	return p.distance_to((l[0] as Vector2).lerp(l[1], progress)) < 46.0

## Mouse moved to p while holding the blade, slider or lid.
func drag_to(p: Vector2) -> void:
	if kind == "jar":
		var a := (p - _lid()).angle()
		var d := wrapf(a - _last, -PI, PI)
		_last = a
		_advance(maxf(0.0, d) / (TAU * 1.5))
		return
	var l: Array = tape() if kind == "parcel" else zip()
	var k := clampf((p.x - (l[0] as Vector2).x) / ((l[1] as Vector2).x - (l[0] as Vector2).x), 0.0, 1.0)
	# only forward, and not in one jump
	if k > progress and absf(p.y - (l[0] as Vector2).y) < 70.0:
		_advance(minf(k - progress, 0.12))

func _advance(d: float) -> void:
	if opened or d <= 0.0:
		return
	var before := int(progress * 8.0)
	progress = minf(1.0, progress + d)
	if int(progress * 8.0) != before:
		Sfx.play(self, "stir", 1.4)
	if progress >= 0.995:
		opened = true
		_drag = false
		Sfx.play(self, "done")
	view.queue_redraw()

func _process(delta: float) -> void:
	if view == null:
		return
	if not opened and Input.is_action_pressed("interact") and _held > 0.25:
		_advance(delta * 0.6)
	_held = _held + delta if Input.is_action_pressed("interact") else 0.0
	if opened and _pour < 1.0:
		_pour = minf(1.0, _pour + delta * 1.3)
		view.queue_redraw()
		if _pour >= 1.0:
			finish()

var _held := 0.0

func finish() -> void:
	if on_done.is_valid():
		var cb := on_done
		on_done = Callable()
		result.text = String(cb.call())
		UIKit.button(body, Loc.t("unpack.take"), close, 200).grab_focus()

func _paint() -> void:
	view.draw_rect(Rect2(Vector2.ZERO, SIZE), Color(0.2, 0.15, 0.12))
	for i in 7:
		view.draw_line(Vector2(0, i * 62 + 10), Vector2(SIZE.x, i * 62 + 10), Color(0.15, 0.11, 0.09), 3)
	match kind:
		"parcel": _paint_parcel()
		"bag": _paint_bag()
		_: _paint_jar()

func _paint_parcel() -> void:
	var c := Color("c2945c")
	view.draw_colored_polygon([Vector2(120, 176), Vector2(500, 176), Vector2(480, 350), Vector2(140, 350)], c.darkened(0.12))
	if opened:
		var o := smoothstep(0.0, 1.0, _pour)
		view.draw_colored_polygon([Vector2(120, 176), Vector2(500, 176), Vector2(470, 118), Vector2(150, 118)], Color(0.24, 0.17, 0.1))
		for s: float in [-1.0, 1.0]:
			var x: float = 310.0 + s * 190.0
			view.draw_colored_polygon([Vector2(x, 176), Vector2(x - s * 30.0, 118), Vector2(x + s * 80.0 * o, 96 + 20 * (1 - o)), Vector2(x + s * 100.0 * o, 158)], c.lightened(0.08))
		for i in 16:
			var b: Array = _bits[i]
			view.draw_circle(Vector2(310 + float(b[0]) * 1.8, 150 - 26 * o * float(b[1])), float(b[2]), Color(0.95, 0.93, 0.85))
	else:
		view.draw_colored_polygon([Vector2(120, 176), Vector2(500, 176), Vector2(470, 118), Vector2(150, 118)], c.lightened(0.1))
		view.draw_line(Vector2(135, 147), Vector2(485, 147), c.darkened(0.35), 2)
		var l := tape()
		var cut := (l[0] as Vector2).lerp(l[1], progress)
		view.draw_line(cut + Vector2(0, -29), (l[1] as Vector2) + Vector2(12, -29), Color(0.13, 0.46, 0.57), 24)
		view.draw_line((l[0] as Vector2) + Vector2(-12, -38), cut + Vector2(0, -38), Color(0.13, 0.46, 0.57, 0.8), 7)
		view.draw_line((l[0] as Vector2) + Vector2(-12, -20), cut + Vector2(0, -20), Color(0.13, 0.46, 0.57, 0.8), 7)
		# box cutter
		var k := cut + Vector2(0, -29)
		view.draw_colored_polygon([k, k + Vector2(14, -16), k + Vector2(24, -8)], Color(0.85, 0.88, 0.92))
		view.draw_colored_polygon([k + Vector2(12, -20), k + Vector2(74, -86), k + Vector2(92, -70), k + Vector2(28, -6)], Color(1.0, 0.7, 0.15))
	AppIcon.glyph(view, Vector2(210, 270), 34, "gullbox")
	view.draw_string(ThemeDB.fallback_font, Vector2(258, 282), "GULLBOX", HORIZONTAL_ALIGNMENT_LEFT, -1, 34, Color(0.13, 0.35, 0.44))

func _content() -> Color:
	return {"coke_brick": Color(0.97, 0.97, 0.98), "meth_brick": Color(0.45, 0.78, 0.98), "pulse_chip": Color(1.0, 0.85, 0.3), "lumen_vial": Color(0.25, 0.95, 0.85), "lumen_vial_branded": Color(0.25, 0.95, 0.85), "vape_pen": Color(0.95, 0.6, 0.85), "thc_vape": Color(0.9, 0.7, 0.25)}.get(item, Color(0.5, 0.8, 0.4))

func _paint_bag() -> void:
	var col := _content()
	var tip := smoothstep(0.0, 1.0, _pour) if opened else 0.0
	view.draw_colored_polygon([Vector2(180, 80), Vector2(440, 80), Vector2(452, 350), Vector2(168, 350)], Color(0.85, 0.92, 1.0, 0.22))
	view.draw_polyline([Vector2(180, 80), Vector2(168, 350), Vector2(452, 350), Vector2(440, 80)], Color(0.9, 0.95, 1.0, 0.6), 3)
	for i in 26:
		var b: Array = _bits[i]
		var p := Vector2(310 + float(b[0]) * 1.6, 335 - float(b[1]) * 110)
		if tip > 0.0:
			p = p.lerp(Vector2(90 + float(b[3]) * 90 + i * 2, 372 - float(b[1]) * 26), clampf(tip * 1.6 - float(b[3]) * 0.6, 0, 1))
		view.draw_circle(p, float(b[2]) + 4, col.darkened(0.15 * float(b[3])))
	var l := zip()
	var z := (l[0] as Vector2).lerp(l[1], progress)
	view.draw_line(z, (l[1] as Vector2) + Vector2(12, 0), Color(0.9, 0.25, 0.3), 9)
	view.draw_line((l[0] as Vector2) + Vector2(-12, -6 * progress), z, Color(0.9, 0.25, 0.3, 0.6), 4)
	view.draw_line((l[0] as Vector2) + Vector2(-12, 7 * progress), z, Color(0.9, 0.25, 0.3, 0.6), 4)
	view.draw_rect(Rect2(z.x - 11, z.y - 15, 22, 30), Color(0.95, 0.95, 0.97))
	view.draw_rect(Rect2(z.x - 11, z.y - 15, 22, 30), Color(0.3, 0.3, 0.35), false, 2)

func _paint_jar() -> void:
	var col := _content()
	view.draw_rect(Rect2(225, 215 - 60 * (0.0), 170, 130), Color(col, 0.85))
	view.draw_rect(Rect2(205, 150, 210, 205), Color(0.85, 0.95, 1.0, 0.2))
	view.draw_rect(Rect2(205, 150, 210, 205), Color(0.9, 0.97, 1.0, 0.65), false, 4)
	view.draw_line(Vector2(228, 170), Vector2(228, 335), Color(1, 1, 1, 0.45), 8)
	var up := (smoothstep(0.0, 1.0, _pour) if opened else 0.0)
	var lid := _lid() + Vector2(120 * up, -10 - 22 * progress - 40 * sin(up * PI) + 60 * up)
	var tilt := progress * 0.0 + up * 0.5
	view.draw_set_transform(lid, tilt)
	view.draw_rect(Rect2(-112, -26, 224, 58), Color(0.8, 0.24, 0.2))
	var turn := progress * TAU * 1.5
	for i in 12:
		var a := fposmod(turn + i * TAU / 12.0, TAU)
		if a < PI:
			view.draw_line(Vector2(-cos(a) * 108, -24), Vector2(-cos(a) * 108, 30), Color(0.55, 0.13, 0.11), 4)
	view.draw_set_transform(Vector2.ZERO)
	if not opened:
		view.draw_arc(_lid() + Vector2(0, -4), 142, -2.4, -0.7, 24, Color(1, 1, 1, 0.5), 4, true)
		var e := _lid() + Vector2(0, -4) + Vector2(cos(-0.7), sin(-0.7)) * 142
		view.draw_colored_polygon([e + Vector2(14, -2), e + Vector2(-8, -12), e + Vector2(2, 16)], Color(1, 1, 1, 0.7))
