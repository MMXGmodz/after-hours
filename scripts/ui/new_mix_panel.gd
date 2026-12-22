class_name NewMixPanel
extends ModalPanel
## "New mix discovered!": the product, a name you can type or roll, its
## effects in their colours and the market value per unit.

var item_id: String
var variant: String
var name_edit: LineEdit

func setup(p_item: String, p_variant: String, quality: int) -> void:
	item_id = p_item
	variant = p_variant
	var s := Game.session
	build_frame(Loc.t("mix.new"), Vector2(560, 520))
	var c := CenterContainer.new()
	body.add_child(c)
	ItemIcon.make(c, item_id, 150.0, variant)
	UIKit.label(body, Game.db.item_name(item_id), 16, UIKit.DIM).horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	var row := UIKit.hbox(body, 8)
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	UIKit.button(row, "🎲 " + Loc.t("mix.random"), _roll, 150)
	name_edit = LineEdit.new()
	name_edit.custom_minimum_size = Vector2(300, 40)
	name_edit.max_length = 28
	name_edit.text = s.variant_label(item_id, variant) if s.mix_names.has(s.mix_key(item_id, variant)) else s.random_mix_name(RandomNumberGenerator.new())
	name_edit.add_theme_font_size_override("font_size", 20)
	row.add_child(name_edit)
	var fx := UIKit.vbox(body, 2)
	for e in Effects.tags(variant):
		var d: Dictionary = Game.db.effects.get(e, {})
		var l := UIKit.label(fx, "• " + Loc.t(String(d.get("name_key", e))), 20, Color.html(String(d.get("color", "#ffffff"))))
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	var v := UIKit.label(body, Loc.t("mix.value", {"v": s.market_value(item_id, variant, quality)}), 22, Color(0.45, 0.95, 0.4))
	v.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	var done_row := CenterContainer.new()
	body.add_child(done_row)
	var b := UIKit.button(done_row, Loc.t("mix.done"), _done, 220)
	b.add_theme_color_override("font_color", Color(0.1, 0.08, 0.05))
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.95, 0.6, 0.15)
	sb.set_corner_radius_all(10)
	b.add_theme_stylebox_override("normal", sb)
	var sbh := sb.duplicate() as StyleBoxFlat
	sbh.bg_color = Color(1.0, 0.7, 0.25)
	b.add_theme_stylebox_override("hover", sbh)
	b.add_theme_stylebox_override("focus", sbh)
	b.grab_focus()

func _roll() -> void:
	name_edit.text = Game.session.random_mix_name(RandomNumberGenerator.new())

func _done() -> void:
	Game.session.name_mix(item_id, variant, name_edit.text)
	close()

func close() -> void:
	# closing any way keeps the shown name
	if name_edit != null and not Game.session.mix_names.has(Game.session.mix_key(item_id, variant)):
		Game.session.name_mix(item_id, variant, name_edit.text)
	super.close()
