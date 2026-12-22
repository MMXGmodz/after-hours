class_name WantedBadge
extends Control
## Wanted level of the Curfew Wardens: six police badges (shield shapes),
## filled ones flash red/blue while an officer can see you. Deliberately
## not stars, so it never mixes up with product quality (★).

var level := 0
var seen := false
var is_hidden := false
var party := ""
var _t := 0.0
var _title: Label
var _state: Label

const BADGE := Vector2(30, 34)
const GAP := 8.0

func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	custom_minimum_size = Vector2(6 * BADGE.x + 5 * GAP, 86)
	_title = _lbl(14, Color(0.75, 0.8, 0.95))
	_title.position = Vector2(0, 0)
	_state = _lbl(14, Color(1, 1, 1))
	_state.position = Vector2(0, 64)

func _lbl(fs: int, c: Color) -> Label:
	var l := Label.new()
	l.add_theme_font_size_override("font_size", fs)
	l.add_theme_color_override("font_color", c)
	l.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.9))
	l.add_theme_constant_override("outline_size", 5)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.size = Vector2(custom_minimum_size.x, 20)
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(l)
	return l

func _process(delta: float) -> void:
	_t += delta
	var s := Game.session
	if s == null:
		return
	level = s.police.level()
	seen = s.police.seen
	is_hidden = s.police.hidden
	visible = level > 0
	_title.text = Loc.t("hud.wanted")
	if seen:
		_state.text = Loc.t("hud.wanted_seen")
		_state.add_theme_color_override("font_color", Color(1.0, 0.45, 0.4))
	elif is_hidden:
		_state.text = Loc.t("hud.wanted_hidden")
		_state.add_theme_color_override("font_color", Color(0.5, 1.0, 0.6))
	else:
		_state.text = Loc.t("hud.wanted_cooling")
		_state.add_theme_color_override("font_color", Color(0.85, 0.88, 1.0))
	queue_redraw()

func _shield(o: Vector2) -> PackedVector2Array:
	var w := BADGE.x
	var h := BADGE.y
	return PackedVector2Array([o + Vector2(w * 0.5, 0), o + Vector2(w, h * 0.16), o + Vector2(w * 0.92, h * 0.62),
		o + Vector2(w * 0.5, h), o + Vector2(w * 0.08, h * 0.62), o + Vector2(0, h * 0.16)])

func _draw() -> void:
	var blink := int(_t * 5.0) % 2 == 0
	for i in 6:
		var o := Vector2(i * (BADGE.x + GAP), 24)
		var pts := _shield(o)
		var on := i < level
		var fill := Color(0.08, 0.09, 0.12, 0.7)
		if on:
			fill = Color(0.95, 0.85, 0.35)
			if seen:
				fill = Color(1.0, 0.2, 0.2) if (blink == (i % 2 == 0)) else Color(0.2, 0.4, 1.0)
		draw_colored_polygon(pts, fill)
		var outline := pts.duplicate()
		outline.append(pts[0])
		draw_polyline(outline, Color(0, 0, 0, 0.85) if on else Color(0.6, 0.65, 0.75, 0.8), 2.0, true)
		if on:
			draw_circle(o + Vector2(BADGE.x * 0.5, BADGE.y * 0.45), 4.0, Color(0, 0, 0, 0.55))
