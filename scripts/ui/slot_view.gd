class_name SlotView
extends Control
## One inventory slot drawn as icon + quantity badge + quality grade +
## effect dots. The full text (name, grade, effects) is the tooltip.

var _holder: Control
var _qty: Label
var _grade: Label
var _num: Label
var _key := ""
var icon_px := 64.0

static func make(parent: Node, px: float, number: int = -1) -> SlotView:
	var v := SlotView.new()
	v.icon_px = px
	v.set_anchors_preset(Control.PRESET_FULL_RECT)
	v.mouse_filter = Control.MOUSE_FILTER_IGNORE
	parent.add_child(v)
	if number >= 0:
		v._num = v._corner_label(str(number), 13, UIKit.DIM, Control.PRESET_TOP_LEFT)
	return v

func _ready() -> void:
	_qty = _corner_label("", 16, UIKit.TEXT, Control.PRESET_BOTTOM_RIGHT)
	_grade = _corner_label("", 13, UIKit.ACCENT, Control.PRESET_BOTTOM_LEFT)

func _corner_label(text: String, fs: int, col: Color, preset: int) -> Label:
	var l := Label.new()
	l.text = text
	l.add_theme_font_size_override("font_size", fs)
	l.add_theme_color_override("font_color", col)
	l.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.9))
	l.add_theme_constant_override("outline_size", 4)
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(l)
	l.set_anchors_and_offsets_preset(preset, Control.PRESET_MODE_MINSIZE, 4)
	if preset == Control.PRESET_BOTTOM_RIGHT:
		l.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	return l

func set_stack(st: ItemStack) -> void:
	var key := "" if st == null else "%s|%s" % [st.id, st.variant]
	if key != _key:
		_key = key
		if _holder != null:
			_holder.queue_free()
			_holder = null
		if st != null:
			_holder = CenterContainer.new()
			_holder.set_anchors_preset(Control.PRESET_FULL_RECT)
			_holder.mouse_filter = Control.MOUSE_FILTER_IGNORE
			add_child(_holder)
			move_child(_holder, 0)
			ItemIcon.make(_holder, st.id, icon_px, st.variant)
	if st == null:
		_qty.text = ""
		_grade.text = ""
		tooltip_text = ""
		return
	_qty.text = "×%d" % st.qty
	var graded := bool(Game.db.item(st.id).get("has_quality", false)) and icon_px >= 60.0
	_grade.text = Loc.t(DataDB.quality_grade(st.quality)) if graded else ""
	tooltip_text = UIKit.stack_text(st)
