class_name InvGrid
extends GridContainer
## Button grid showing an Inventory. Left click / A = whole stack, right click = one.

signal slot_clicked(index: int, single: bool)

var inv: Inventory

func setup(p_inv: Inventory, cols: int = 3) -> void:
	inv = p_inv
	columns = cols
	add_theme_constant_override("h_separation", 6)
	add_theme_constant_override("v_separation", 6)
	inv.changed.connect(refresh)
	refresh()

## Shows the coloured stack card instead of a plain text tooltip.
class SlotButton extends Button:
	var stack: ItemStack
	func _make_custom_tooltip(_text: String) -> Object:
		return UIKit.stack_card(stack) if stack != null else null

const CELL := Vector2(92, 92)

func refresh() -> void:
	if get_child_count() != inv.size():
		_rebuild()
	for i in inv.size():
		var b := get_child(i) as Button
		var st := inv.get_slot(i)
		(b.get_child(0) as SlotView).set_stack(st)
		(b as SlotButton).stack = st
		b.tooltip_text = "" if st == null else UIKit.stack_text(st)

func _rebuild() -> void:
	UIKit.clear(self)
	for i in inv.size():
		var b := SlotButton.new()
		b.custom_minimum_size = CELL
		SlotView.make(b, 62.0)
		var idx := i
		b.pressed.connect(func() -> void: slot_clicked.emit(idx, false))
		b.gui_input.connect(func(ev: InputEvent) -> void:
			if ev is InputEventMouseButton and ev.pressed and ev.button_index == MOUSE_BUTTON_RIGHT:
				slot_clicked.emit(idx, true))
		add_child(b)
