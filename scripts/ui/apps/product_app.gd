class_name ProductApp
extends HBoxContainer
## Product manager: everything you have made, sorted by family, with your
## asking price, whether it is on sale and how addictive it is.

var phone: PhonePanel
var current := ""
var _grid: VBoxContainer
var _detail: VBoxContainer

func setup(p_phone: PhonePanel) -> void:
	phone = p_phone
	add_theme_constant_override("separation", 14)
	size_flags_vertical = Control.SIZE_EXPAND_FILL
	var sc := ScrollContainer.new()
	sc.custom_minimum_size = Vector2(610, 520)
	sc.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	sc.size_flags_vertical = Control.SIZE_EXPAND_FILL
	sc.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	add_child(sc)
	_grid = UIKit.vbox(sc, 8)
	_grid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var p := UIKit.panel(self, Vector2(360, 500))
	_detail = UIKit.vbox(p, 8)

func refresh() -> void:
	var m := Game.session.market
	var made := m.made()
	UIKit.clear(_grid)
	if made.is_empty():
		current = ""
		UIKit.label(_grid, Loc.t("prod.none"), 16, UIKit.DIM, 560)
		UIKit.clear(_detail)
		return
	var favs: Array = []
	for f in made:
		for id: String in made[f]:
			if m.fav.has(id):
				favs.append(id)
	if not favs.is_empty():
		_section(Loc.t("prod.favs"), favs)
	for f in made:
		_section(Loc.t("family." + String(f)), made[f])
	if current == "":
		current = String((made.values()[0] as Array)[0])
	_show()

func _section(title_text: String, ids: Array) -> void:
	UIKit.label(_grid, title_text, 17, UIKit.ACCENT2)
	var fl := HFlowContainer.new()
	fl.add_theme_constant_override("h_separation", 8)
	fl.add_theme_constant_override("v_separation", 8)
	_grid.add_child(fl)
	for id: String in ids:
		_tile(fl, id)

func _tile(parent: Node, id: String) -> void:
	var m := Game.session.market
	var b := Button.new()
	b.custom_minimum_size = Vector2(92, 92)
	b.tooltip_text = Game.db.item_name(id)
	b.pressed.connect(func() -> void:
		Sfx.play(b, "click")
		current = id
		refresh())
	parent.add_child(b)
	if id == current:
		var sb := StyleBoxFlat.new()
		sb.bg_color = Color(0.12, 0.22, 0.28)
		sb.border_color = UIKit.ACCENT
		sb.set_border_width_all(3)
		sb.set_corner_radius_all(6)
		b.add_theme_stylebox_override("normal", sb)
	var c := CenterContainer.new()
	c.set_anchors_preset(Control.PRESET_FULL_RECT)
	c.mouse_filter = Control.MOUSE_FILTER_IGNORE
	b.add_child(c)
	ItemIcon.make(c, id, 70)
	var mark := Control.new()
	mark.set_anchors_preset(Control.PRESET_FULL_RECT)
	mark.mouse_filter = Control.MOUSE_FILTER_IGNORE
	b.add_child(mark)
	var on := m.listed(id)
	var star := m.fav.has(id)
	mark.draw.connect(func() -> void:
		var p := Vector2(16, mark.size.y - 16)
		mark.draw_circle(p, 11, Color("3fae5a") if on else Color("c8403c"))
		if on:
			AppIcon._txt(mark, p, "$", 17, Color.WHITE)
		else:
			mark.draw_line(p + Vector2(-5, -5), p + Vector2(5, 5), Color.WHITE, 3)
			mark.draw_line(p + Vector2(5, -5), p + Vector2(-5, 5), Color.WHITE, 3)
		if star:
			mark.draw_colored_polygon(star_points(Vector2(mark.size.x - 15, 15), 10), Color("ffd24a")))

static func star_points(c: Vector2, r: float) -> PackedVector2Array:
	var pts := PackedVector2Array()
	for i in 10:
		var a := -PI / 2.0 + TAU * i / 10.0
		pts.append(c + Vector2(cos(a), sin(a)) * (r if i % 2 == 0 else r * 0.45))
	return pts

func _show() -> void:
	UIKit.clear(_detail)
	var s := Game.session
	var m := s.market
	var id := current
	var top := UIKit.hbox(_detail, 10)
	ItemIcon.make(top, id, 76)
	var tv := UIKit.vbox(top, 2)
	UIKit.label(tv, Game.db.item_name(id), 21, UIKit.ACCENT, 210)
	UIKit.label(tv, Loc.t("family." + String(Game.db.item(id)["family"])), 14, UIKit.DIM)
	UIKit.button(_detail, Loc.t("prod.unfav" if m.fav.has(id) else "prod.fav"), func() -> void:
		m.toggle_fav(id)
		refresh())
	UIKit.label(_detail, Loc.t("prod.price"), 16, UIKit.TEXT)
	var row := UIKit.hbox(_detail, 6)
	var sug := m.suggested(id)
	var step := maxi(1, int(round(sug * 0.1)))
	for d: int in [-step, -1]:
		UIKit.button(row, "−%d" % absi(d), func() -> void: _price(id, d), 46)
	var pl := UIKit.label(row, "%d $" % m.price(id), 24, UIKit.ACCENT)
	pl.custom_minimum_size.x = 86
	pl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	for d: int in [1, step]:
		UIKit.button(row, "+%d" % d, func() -> void: _price(id, d), 46)
	var srow := UIKit.hbox(_detail, 8)
	UIKit.label(srow, Loc.t("prod.suggested", {"p": sug}), 14, UIKit.DIM)
	if m.price(id) != sug:
		UIKit.button(srow, Loc.t("prod.reset"), func() -> void: _price(id, sug - m.price(id)))
	var ra := m.ratio(id)
	if ra > 1.05:
		UIKit.label(_detail, Loc.t("prod.dear"), 14, Color(1.0, 0.7, 0.4), 320)
	elif ra < 0.95:
		UIKit.label(_detail, Loc.t("prod.cheap"), 14, Color(0.6, 0.95, 0.6), 320)
	var cb := CheckButton.new()
	cb.text = Loc.t("prod.list")
	cb.button_pressed = m.listed(id)
	cb.toggled.connect(func(on: bool) -> void:
		Sfx.play(phone, "click")
		m.set_listed(id, on)
		refresh.call_deferred())
	_detail.add_child(cb)
	UIKit.label(_detail, Loc.t("prod.effects"), 16, UIKit.TEXT)
	var fx: Array = _known_effects(id)
	if fx.is_empty():
		UIKit.label(_detail, "• " + Loc.t("prod.no_effects"), 15, UIKit.DIM)
	for e: String in fx.slice(0, 7):
		var ed: Dictionary = Game.db.effects.get(e, {})
		UIKit.label(_detail, "• " + Loc.t(String(ed.get("name_key", e))), 15, Color(String(ed.get("color", "#ffffff"))))
	UIKit.label(_detail, Loc.t("prod.addictive", {"p": int(round(m.addictiveness(id) * 100.0))}), 16, UIKit.TEXT)
	MeterBar.make(_detail, m.addictiveness(id), Color("d8568c"), 320)

## Effects you have discovered in this family.
func _known_effects(id: String) -> Array:
	var out: Array = []
	for v in Game.session.discovered.get(String(Game.db.item(id)["family"]), []):
		for tag in Effects.tags(String(v)):
			if not tag in out:
				out.append(tag)
	return out

func _price(id: String, d: int) -> void:
	var m := Game.session.market
	m.set_price(id, m.price(id) + d)
	refresh()
