class_name ShopPanel
extends ModalPanel
## Shop counter: icon grid with category tabs on the left, a cart with total
## on the right. Supplies go through the cart (one checkout, all or nothing),
## equipment is bought straight from its card.

const CATS := ["all", "grow", "ingredient", "additive", "packaging", "smokable", "drink", "tool", "equipment"]
const CARD := Vector2(148, 172)

var shop_id := "kessler"
var cash_label: Label
var tabs: HBoxContainer
var grid: GridContainer
var cart_list: VBoxContainer
var total_label: Label
var after_label: Label
var checkout_btn: Button
var category := "all"
var cart: Dictionary = {}  # item id -> qty, insertion order kept

func setup(p_shop: String = "kessler") -> void:
	shop_id = p_shop
	var def: Dictionary = Game.db.shops[shop_id]
	build_frame(Loc.t(String(def["name_key"])), Vector2(1180, 660))
	cash_label = UIKit.label(body, "", 18, UIKit.ACCENT2)
	tabs = UIKit.hbox(body, 6)
	var main := UIKit.hbox(body, 14)
	var sc := ScrollContainer.new()
	sc.custom_minimum_size = Vector2(800, 520)
	sc.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	main.add_child(sc)
	grid = GridContainer.new()
	grid.columns = 5
	grid.add_theme_constant_override("h_separation", 8)
	grid.add_theme_constant_override("v_separation", 8)
	sc.add_child(grid)
	var cart_panel := UIKit.panel(main, Vector2(330, 520))
	var cv := UIKit.vbox(cart_panel, 8)
	UIKit.label(cv, Loc.t("shop.cart"), 22, UIKit.ACCENT)
	var csc := ScrollContainer.new()
	csc.custom_minimum_size = Vector2(300, 330)
	csc.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	cv.add_child(csc)
	cart_list = UIKit.vbox(csc, 6)
	cart_list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	cv.add_child(HSeparator.new())
	total_label = UIKit.label(cv, "", 22)
	after_label = UIKit.label(cv, "", 15, UIKit.DIM)
	var btns := UIKit.hbox(cv, 8)
	UIKit.button(btns, Loc.t("shop.clear"), _clear_cart, 110)
	checkout_btn = UIKit.button(btns, Loc.t("shop.checkout"), _checkout, 170)
	Game.session.wallet.changed.connect(_update_cash)
	refresh()

func _update_cash() -> void:
	var def: Dictionary = Game.db.shops[shop_id]
	cash_label.text = Loc.t("ui.cash", {"cash": Game.session.wallet.cash}) + "    " + Loc.t("ui.hours", {"from": int(def["open_hour"]), "to": int(def["close_hour"])})
	if total_label != null:
		_refresh_cart()

func refresh() -> void:
	_update_cash()
	_build_tabs()
	_build_grid()
	_refresh_cart()
	UIKit.focus_first(grid)

func _build_tabs() -> void:
	UIKit.clear(tabs)
	var there := {"all": true}
	for e in Game.db.shops[shop_id]["items"]:
		there[ItemIcon.category_of(String(e["item"]))] = true
	if not Game.db.shops[shop_id].get("equipment", []).is_empty():
		there["equipment"] = true
	for c in CATS.filter(func(x: String) -> bool: return there.has(x)):
		var cat: String = c
		var b := UIKit.button(tabs, Loc.t("cat." + cat), func() -> void:
			category = cat
			_build_tabs()
			_build_grid(), 120)
		b.toggle_mode = true
		b.button_pressed = cat == category

func _build_grid() -> void:
	UIKit.clear(grid)
	var s := Game.session
	var def: Dictionary = Game.db.shops[shop_id]
	if not s.shop_open(shop_id):
		UIKit.label(grid, Loc.t("err.shop_closed"), 20, UIKit.ACCENT2)
		return
	for e in def["items"]:
		var id := String(e["item"])
		if category != "all" and category != ItemIcon.category_of(id):
			continue
		var locked := s.rank < int(e.get("min_rank", 0))
		var sub := Loc.t("shop.price", {"price": int(e["price"])})
		if locked:
			sub = Loc.t("ui.rank_needed", {"rank": _rank_name(int(e["min_rank"]))})
		_card(id, Game.db.item_name(id), sub, locked, func() -> void: _add_to_cart(id, 1))
	if category in ["all", "equipment"]:
		for e in def.get("equipment", []):
			var id := String(e["id"])
			var sd: Dictionary = Game.db.stations[id]
			var owned: bool = s.equipment.get(String(e["slot"]), "") == id
			var locked := s.rank < int(e.get("min_rank", 0))
			var sub := Loc.t("shop.price", {"price": int(e["price"])})
			if owned:
				sub = Loc.t("ui.owned")
			elif locked:
				sub = Loc.t("ui.rank_needed", {"rank": _rank_name(int(e["min_rank"]))})
			var card := _card(id, Loc.t(String(sd["name_key"])), sub, owned or locked, func() -> void: _buy_equipment(id))
			card.tooltip_text = Loc.t(String(sd["name_key"]) + ".desc")

func _rank_name(r: int) -> String:
	return Loc.t(String(Game.db.ranks[r]["name_key"]))

func _card(id: String, title_text: String, sub: String, disabled: bool, cb: Callable) -> Button:
	var b := Button.new()
	b.custom_minimum_size = CARD
	b.disabled = disabled
	b.pressed.connect(cb)
	grid.add_child(b)
	var v := VBoxContainer.new()
	v.set_anchors_preset(Control.PRESET_FULL_RECT)
	v.offset_left = 6
	v.offset_right = -6
	v.offset_top = 6
	v.offset_bottom = -6
	v.mouse_filter = Control.MOUSE_FILTER_IGNORE
	v.add_theme_constant_override("separation", 2)
	b.add_child(v)
	var ic_box := CenterContainer.new()
	ic_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	v.add_child(ic_box)
	var ic := ItemIcon.make(ic_box, id, 92.0)
	if disabled:
		ic.modulate = Color(1, 1, 1, 0.35)
	var n := UIKit.label(v, title_text, 15, UIKit.TEXT if not disabled else UIKit.DIM)
	n.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	n.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	n.custom_minimum_size = Vector2(CARD.x - 12, 0)
	n.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var p := UIKit.label(v, sub, 15, UIKit.ACCENT if not disabled else UIKit.DIM)
	p.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	p.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return b

# ---------------------------------------------------------------- cart

func _lines() -> Array:
	var out: Array = []
	for id in cart:
		out.append({"item": id, "qty": int(cart[id])})
	return out

func _add_to_cart(id: String, n: int) -> void:
	var q := int(cart.get(id, 0)) + n
	if q <= 0:
		cart.erase(id)
	else:
		cart[id] = mini(q, 99)
	Sfx.play(self, "click")
	_refresh_cart()

func _clear_cart() -> void:
	cart.clear()
	_refresh_cart()

func _refresh_cart() -> void:
	UIKit.clear(cart_list)
	if cart.is_empty():
		UIKit.label(cart_list, Loc.t("shop.cart_hint"), 15, UIKit.DIM, 290)
	var prices := {}
	for e in Game.db.shops[shop_id]["items"]:
		prices[String(e["item"])] = int(e["price"])
	for k in cart:
		var id := String(k)
		var row := UIKit.hbox(cart_list, 6)
		ItemIcon.make(row, id, 40.0)
		var info := UIKit.vbox(row, 0)
		info.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		UIKit.label(info, Game.db.item_name(id), 15)
		UIKit.label(info, Loc.t("shop.price", {"price": int(prices.get(id, 0)) * int(cart[id])}), 14, UIKit.ACCENT)
		UIKit.button(row, "−", func() -> void: _add_to_cart(id, -1), 34)
		UIKit.label(row, str(int(cart[id])), 17)
		UIKit.button(row, "+", func() -> void: _add_to_cart(id, 1), 34)
	var total := Game.session.cart_cost(_lines(), shop_id)
	total_label.text = "%s: %s" % [Loc.t("shop.total"), Loc.t("shop.price", {"price": total})]
	var after := Game.session.wallet.cash - total
	after_label.text = Loc.t("shop.after", {"cash": after})
	after_label.add_theme_color_override("font_color", UIKit.DIM if after >= 0 else UIKit.ACCENT2)
	checkout_btn.disabled = cart.is_empty() or after < 0

func _checkout() -> void:
	var r := Game.session.buy_cart(_lines(), shop_id)
	if r["ok"]:
		Sfx.play(self, "buy")
		Game.session.toast.emit(Loc.t("toast.bought_cart", {"units": r["units"], "cost": r["cost"]}))
		cart.clear()
		_refresh_cart()
	else:
		Sfx.play(self, "error")
		Game.session.toast.emit(Loc.t(String(r["err"])))

# Direct purchase, kept for the scripted E2E run and quick-buy.
func _buy(id: String, qty: int) -> void:
	var r := Game.session.buy(id, qty, shop_id)
	if r["ok"]:
		Sfx.play(self, "buy")
		Game.session.toast.emit(Loc.t("toast.bought", {"qty": qty, "name": Game.db.item_name(id), "cost": r["cost"]}))
	else:
		Sfx.play(self, "error")
		Game.session.toast.emit(Loc.t(String(r["err"])))

func _buy_equipment(id: String) -> void:
	var r := Game.session.buy_equipment(id, shop_id)
	if r["ok"]:
		Sfx.play(self, "done")
		refresh()
	else:
		Sfx.play(self, "error")
		Game.session.toast.emit(Loc.t(String(r["err"])))
