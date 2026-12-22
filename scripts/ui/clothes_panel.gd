class_name ClothesPanel
extends ModalPanel
## Clothes shop and mirror: your figure in the middle of it, pieces by slot,
## try on by pointing, buy, wear, take off, and free hair and skin choices.

const TABS := ["top", "jacket", "legs", "shoes", "head", "eyes", "face", "neck", "body"]
var tab := "top"
var view: Preview3D
var grid: GridContainer
var tab_row: HBoxContainer
var cash: Label
var info: Label
var _shown := "?"

func setup() -> void:
	build_frame(Loc.t("clothes.title"), Vector2(1120, 640))
	cash = UIKit.label(body, "", 18, UIKit.ACCENT2)
	tab_row = UIKit.hbox(body, 6)
	var main := UIKit.hbox(body, 16)
	var left := UIKit.vbox(main, 6)
	view = Preview3D.new(Vector2(320, 440), Vector3(0, 1.15, 3.6), Vector3(0, 1.0, 0), 40.0)
	view.stage.rotation.y = PI + 0.3
	left.add_child(view)
	info = UIKit.label(left, "", 15, UIKit.DIM, 320)
	var sc := ScrollContainer.new()
	sc.custom_minimum_size = Vector2(740, 490)
	sc.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	main.add_child(sc)
	grid = GridContainer.new()
	grid.columns = 4
	grid.add_theme_constant_override("h_separation", 8)
	grid.add_theme_constant_override("v_separation", 8)
	sc.add_child(grid)
	refresh()

func _show(extra: String) -> void:
	var w := Game.session.wardrobe
	var key := extra + str(w.worn) + str(w.body)
	if key == _shown:
		return
	_shown = key
	view.reset()
	Character.build(view.stage, w.look(extra))

func refresh() -> void:
	var s := Game.session
	var w := s.wardrobe
	cash.text = Loc.t("bank.balances", {"cash": s.wallet.cash, "bank": s.wallet.bank})
	info.text = Loc.t("clothes.style", {"n": w.style(), "p": "%.0f" % (w.charm() * 100.0)}) + "\n" + Loc.t("clothes.hint")
	UIKit.clear(tab_row)
	for id in TABS:
		var tid: String = id
		var b := UIKit.button(tab_row, Loc.t("slot." + id), func() -> void: _tab(tid), 100)
		b.add_theme_font_size_override("font_size", 16)
		if id == tab:
			b.modulate = Color(1.0, 0.85, 0.5)
	UIKit.clear(grid)
	if tab == "body":
		_body_options()
	else:
		for id in s.db.clothes:
			if String(s.db.clothes[id]["slot"]) == tab:
				_card(id)
	_show("")

func _tab(id: String) -> void:
	tab = id
	refresh()

func _card(id: String) -> void:
	var s := Game.session
	var w := s.wardrobe
	var d: Dictionary = s.db.clothes[id]
	var on: bool = w.worn.get(d["slot"], "") == id
	var p := UIKit.panel(grid, Vector2(176, 150))
	var v := UIKit.vbox(p, 4)
	var sw := UIKit.hbox(v, 3)
	for k in d["look"]:
		if d["look"][k] is String and String(d["look"][k]).begins_with("#"):
			var cr := ColorRect.new()
			cr.color = Color.html(String(d["look"][k]))
			cr.custom_minimum_size = Vector2(50, 20)
			cr.mouse_filter = Control.MOUSE_FILTER_IGNORE
			sw.add_child(cr)
	UIKit.label(v, Loc.t(String(d["name_key"])), 16, UIKit.ACCENT if on else UIKit.TEXT, 160)
	UIKit.label(v, "★".repeat(int(d["style"])) if int(d["style"]) > 0 else "–", 14, UIKit.ACCENT2)
	var cid := id
	if w.owned.has(id):
		UIKit.button(v, Loc.t("clothes.off" if on else "clothes.on"), func() -> void: _wear(cid), 150)
	else:
		UIKit.button(v, "$%d" % int(d["price"]), func() -> void: _buy(cid), 150)
	p.mouse_filter = Control.MOUSE_FILTER_PASS
	p.mouse_entered.connect(func() -> void: _show(cid if not on else ""))
	for c in v.get_children():
		if c is Button:
			(c as Button).mouse_entered.connect(func() -> void: _show(cid if not on else ""))
			(c as Button).focus_entered.connect(func() -> void: _show(cid if not on else ""))

func _wear(id: String) -> void:
	Game.session.wardrobe.wear(id)
	Sfx.play(self, "step")
	refresh()

func _buy(id: String) -> void:
	var r := Game.session.wardrobe.buy(id)
	Sfx.play(self, "cash" if r["ok"] else "error")
	if not r["ok"]:
		Game.session.toast.emit(Loc.t(String(r["err"])))
	refresh()

func _body_options() -> void:
	var w := Game.session.wardrobe
	for e in [["skin", Wardrobe.SKINS], ["hair", Wardrobe.HAIRS]]:
		for col in e[1]:
			var key: String = e[0]
			var val: String = col
			var b := UIKit.button(grid, Loc.t("body." + key), func() -> void: _set_body(key, val), 170)
			b.add_theme_color_override("font_color", Color.html(val).lightened(0.25))
	for st in Wardrobe.HAIR_STYLES:
		var val: String = st
		UIKit.button(grid, Loc.t("hair." + st), func() -> void: _set_body("hair_style", val), 170)
	for bs in ["none", "goatee", "full", "mustache"]:
		var val: String = bs
		UIKit.button(grid, Loc.t("beard." + bs), func() -> void:
			w.body["beard_style"] = val if val != "none" else "goatee"
			_set_body("beard", val != "none"), 170)

func _set_body(key: String, val: Variant) -> void:
	Game.session.wardrobe.set_body(key, val)
	_show("")
