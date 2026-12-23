class_name UIKit
extends RefCounted
## Shared look: dark glass panels with neon accents ("AFTER HOURS" style).

const ACCENT := Color(0.25, 0.95, 0.85)
const ACCENT2 := Color(1.0, 0.35, 0.75)
const BG := Color(0.04, 0.05, 0.09, 0.92)
const TEXT := Color(0.9, 0.93, 1.0)
const DIM := Color(0.6, 0.65, 0.75)

static var _theme: Theme

static func theme() -> Theme:
	if _theme != null:
		return _theme
	var t := Theme.new()
	t.default_font_size = 18
	var panel := StyleBoxFlat.new()
	panel.bg_color = BG
	panel.border_color = Color(ACCENT.darkened(0.2), 0.55)
	panel.set_border_width_all(1)
	panel.border_width_top = 3
	panel.set_corner_radius_all(12)
	panel.shadow_color = Color(0, 0, 0, 0.45)
	panel.shadow_size = 16
	panel.set_content_margin_all(14)
	t.set_stylebox("panel", "PanelContainer", panel)
	var btn := StyleBoxFlat.new()
	btn.bg_color = Color(0.1, 0.125, 0.2)
	btn.border_color = Color(0.22, 0.27, 0.38)
	btn.set_border_width_all(1)
	btn.border_width_bottom = 3
	btn.set_corner_radius_all(8)
	btn.set_content_margin_all(8)
	var hov := btn.duplicate()
	hov.bg_color = Color(0.14, 0.2, 0.3)
	hov.border_color = ACCENT
	var prs := hov.duplicate()
	prs.bg_color = ACCENT.darkened(0.62)
	var foc := hov.duplicate()
	foc.border_color = ACCENT2
	foc.set_border_width_all(2)
	var dis := btn.duplicate()
	dis.bg_color = Color(0.07, 0.07, 0.1)
	t.set_stylebox("normal", "Button", btn)
	t.set_stylebox("hover", "Button", hov)
	t.set_stylebox("pressed", "Button", prs)
	t.set_stylebox("focus", "Button", foc)
	t.set_stylebox("disabled", "Button", dis)
	t.set_color("font_color", "Button", TEXT)
	t.set_color("font_disabled_color", "Button", Color(0.4, 0.4, 0.45))
	t.set_color("font_color", "Label", TEXT)
	var bar_bg := StyleBoxFlat.new()
	bar_bg.bg_color = Color(0.08, 0.09, 0.14)
	bar_bg.set_corner_radius_all(5)
	var bar_fill := StyleBoxFlat.new()
	bar_fill.bg_color = ACCENT.darkened(0.15)
	bar_fill.set_corner_radius_all(5)
	t.set_stylebox("background", "ProgressBar", bar_bg)
	t.set_stylebox("fill", "ProgressBar", bar_fill)
	_theme = t
	return t

static func panel(parent: Node, min_size: Vector2 = Vector2.ZERO) -> PanelContainer:
	var p := PanelContainer.new()
	p.theme = theme()
	p.custom_minimum_size = min_size
	parent.add_child(p)
	return p

static func vbox(parent: Node, sep: int = 8) -> VBoxContainer:
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", sep)
	parent.add_child(v)
	return v

static func hbox(parent: Node, sep: int = 8) -> HBoxContainer:
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", sep)
	parent.add_child(h)
	return h

static func label(parent: Node, text: String, size: int = 18, color: Color = TEXT, wrap_w: float = 0.0) -> Label:
	var l := Label.new()
	l.text = text
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", color)
	if wrap_w > 0.0:
		l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		l.custom_minimum_size.x = wrap_w
	parent.add_child(l)
	return l

static func title(parent: Node, text: String) -> Label:
	return label(parent, text, 26, ACCENT)

static func button(parent: Node, text: String, cb: Callable, min_w: float = 0.0) -> Button:
	var b := Button.new()
	b.text = text
	b.custom_minimum_size.x = min_w
	b.pressed.connect(func() -> void:
		Sfx.play(b, "click")
		cb.call())
	parent.add_child(b)
	return b

static func clear(node: Node) -> void:
	for c in node.get_children():
		node.remove_child(c)
		c.queue_free()

static func center(parent: Control) -> CenterContainer:
	var c := CenterContainer.new()
	c.set_anchors_preset(Control.PRESET_FULL_RECT)
	parent.add_child(c)
	return c

## The effects of a mix as coloured names, side by side in columns.
static func effect_grid(parent: Node, variant: String, fs: int = 16, cols: int = 2) -> GridContainer:
	var grid := GridContainer.new()
	grid.columns = mini(cols, maxi(1, Effects.tags(variant).size()))
	grid.add_theme_constant_override("h_separation", 18)
	grid.add_theme_constant_override("v_separation", 2)
	grid.mouse_filter = Control.MOUSE_FILTER_IGNORE
	parent.add_child(grid)
	for tag: String in Effects.tags(variant):
		var fx: Dictionary = Game.db.effects.get(tag, {})
		label(grid, "• " + Loc.t(String(fx.get("name_key", tag))), fs, Color(String(fx.get("color", "#ffffff"))))
	return grid

## Card for a stack under the mouse: name (yours if you named the mix),
## grade and every effect in its colour.
static func stack_card(st: ItemStack) -> Control:
	var card := PanelContainer.new()
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.09, 0.1, 0.15)
	sb.border_color = Color(1, 1, 1, 0.35)
	sb.set_border_width_all(1)
	sb.set_corner_radius_all(8)
	sb.set_content_margin_all(12)
	card.add_theme_stylebox_override("panel", sb)
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 3)
	card.add_child(box)
	var title := Game.db.item_name(st.id)
	var named := String(Game.session.mix_names.get(Game.session.mix_key(st.id, st.variant), "")) if Game.session != null and st.variant != "" else ""
	label(box, named if named != "" else "%s ×%d" % [title, st.qty], 20, TEXT)
	if named != "":
		label(box, "%s ×%d" % [title, st.qty], 14, DIM)
	if bool(Game.db.item(st.id).get("has_quality", false)):
		label(box, "%s  %d" % [Game.db.grade_text(st.id, st.quality), st.quality], 16, Color(1.0, 0.85, 0.3))
	if st.variant != "":
		effect_grid(box, st.variant)
	return card

static func stack_text(st: ItemStack) -> String:
	if st == null:
		return "—"
	var s := "%s ×%d" % [Game.db.item_name(st.id), st.qty]
	if bool(Game.db.item(st.id).get("has_quality", false)):
		s += "\n%s %d" % [Game.db.grade_text(st.id, st.quality), st.quality]
	if st.variant != "":
		s += "\n" + Effects.display(Game.db, st.variant)
	return s

## The same on one line, for the hand label: a big mix only names a few effects.
static func stack_line(st: ItemStack) -> String:
	var s := stack_text(st).split("\n")
	if st.variant != "":
		s[s.size() - 1] = Effects.short(Game.db, st.variant)
	return " · ".join(s)

static func focus_first(node: Node) -> void:
	for c in node.find_children("*", "Button", true, false):
		var b := c as Button
		if b.visible and not b.disabled:
			b.grab_focus()
			return
