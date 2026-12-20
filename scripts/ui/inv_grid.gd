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

func refresh() -> void:
	if get_child_count() == inv.size():
		for i in inv.size():
			(get_child(i) as Button).text = UIKit.stack_text(inv.get_slot(i))
		return
	UIKit.clear(self)
	for i in inv.size():
		var b := Button.new()
		b.custom_minimum_size = Vector2(130, 64)
		b.text = UIKit.stack_text(inv.get_slot(i))
		b.add_theme_font_size_override("font_size", 14)
		var idx := i
		b.pressed.connect(func() -> void: slot_clicked.emit(idx, false))
		b.gui_input.connect(func(ev: InputEvent) -> void:
			if ev is InputEventMouseButton and ev.pressed and ev.button_index == MOUSE_BUTTON_RIGHT:
				slot_clicked.emit(idx, true))
		add_child(b)
