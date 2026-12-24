class_name GullboxApp
extends HBoxContainer
## GULLBOX shop: catalogue tiles, cart, address and shipping, open parcels.

var phone: PhonePanel
var cat := "furniture"
var cart: Dictionary = {}
var express := false
var addr := "room"
var _left: VBoxContainer
var _right: VBoxContainer

const BRAND := Color("1f6f8b")
const YELLOW := Color("ffc93c")

func setup(p_phone: PhonePanel) -> void:
	phone = p_phone
	add_theme_constant_override("separation", 14)
	size_flags_vertical = Control.SIZE_EXPAND_FILL
	_left = UIKit.vbox(self, 8)
	_left.custom_minimum_size.x = 620
	_left.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var p := UIKit.panel(self, Vector2(350, 500))
	_right = UIKit.vbox(p, 6)

func refresh() -> void:
	UIKit.clear(_left)
	UIKit.clear(_right)
	var s := Game.session
	var tabs := HFlowContainer.new()
	_left.add_child(tabs)
	for c: String in MailOrder.CATS:
		var b := UIKit.button(tabs, Loc.t("cat." + c), func() -> void:
			cat = c
			refresh())
		if c == cat:
			b.add_theme_color_override("font_color", YELLOW)
	var sc := ScrollContainer.new()
	sc.size_flags_vertical = Control.SIZE_EXPAND_FILL
	sc.custom_minimum_size = Vector2(620, 470)
	sc.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_left.add_child(sc)
	var fl := HFlowContainer.new()
	fl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	fl.add_theme_constant_override("h_separation", 10)
	fl.add_theme_constant_override("v_separation", 10)
	sc.add_child(fl)
	for e: Dictionary in s.mail.catalog(cat):
		_tile(fl, e)
	_cart()

static func name_of(id: String) -> String:
	return Loc.t(String(Game.db.furniture[id]["name_key"])) if Game.db.furniture.has(id) else Game.db.item_name(id)

func _tile(parent: Node, e: Dictionary) -> void:
	var id := String(e["id"])
	var card := PanelContainer.new()
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.93, 0.94, 0.95)
	sb.set_corner_radius_all(8)
	sb.set_content_margin_all(8)
	card.add_theme_stylebox_override("panel", sb)
	card.custom_minimum_size = Vector2(192, 0)
	parent.add_child(card)
	var v := UIKit.vbox(card, 3)
	var cc := CenterContainer.new()
	v.add_child(cc)
	ItemIcon.make(cc, id, 88)
	var dark := Color(0.12, 0.14, 0.18)
	var nl := UIKit.label(v, name_of(id), 15, dark, 172)
	nl.custom_minimum_size.y = 42
	UIKit.label(v, "%d $" % int(e["price"]), 19, Color("b3321f"))
	var info := ""
	if e["furn"] and Game.db.furniture[id].has("storage"):
		info = Loc.t("gull.slots", {"n": int(Game.db.stations.get(String(Game.db.furniture[id]["storage"]), {}).get("slots", 0))})
	elif e["furn"]:
		info = Placement.note(Game.db.furniture[id])
	UIKit.label(v, info, 13, Color(0.35, 0.38, 0.42), 172)
	var row := UIKit.hbox(v, 4)
	if Game.session.rank < int(e["min_rank"]):
		UIKit.label(row, Loc.t("ui.rank_needed", {"rank": Loc.t(String(Game.db.ranks[int(e["min_rank"])]["name_key"]))}), 13, Color(0.5, 0.3, 0.3))
		return
	for n: int in ([1] if e["furn"] else [1, 10]):
		UIKit.button(row, "+%d" % n, func() -> void: add(id, n), 56)

func add(id: String, n: int) -> void:
	cart[id] = maxi(0, int(cart.get(id, 0)) + n)
	if int(cart[id]) == 0:
		cart.erase(id)
	refresh()

func _cart() -> void:
	var s := Game.session
	var m := s.mail
	UIKit.label(_right, Loc.t("gull.cart"), 19, YELLOW)
	if cart.is_empty():
		UIKit.label(_right, Loc.t("gull.empty"), 14, UIKit.DIM, 310)
	for id: String in cart:
		var row := UIKit.hbox(_right, 6)
		var l := UIKit.label(row, "%d × %s" % [int(cart[id]), name_of(id)], 14, UIKit.TEXT)
		l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		l.clip_text = true
		UIKit.button(row, "−", func() -> void: add(id, -(1 if m.entry(id)["furn"] else mini(10, int(cart[id])))), 34)
	UIKit.label(_right, Loc.t("gull.addr"), 14, UIKit.DIM)
	var ar := HFlowContainer.new()
	ar.custom_minimum_size.x = 310
	_right.add_child(ar)
	for a: String in m.addresses():
		var b := UIKit.button(ar, Loc.t("area." + a), func() -> void:
			addr = a
			refresh())
		if a == addr:
			b.add_theme_color_override("font_color", YELLOW)
	var cb := CheckButton.new()
	cb.text = Loc.t("gull.express", {"p": MailOrder.EXPRESS_COST})
	cb.button_pressed = express
	cb.toggled.connect(func(on: bool) -> void:
		express = on
		refresh.call_deferred())
	_right.add_child(cb)
	UIKit.label(_right, Loc.t("gull.eta", {"m": MailOrder.EXPRESS_MIN if express else MailOrder.SHIP_MIN, "c": MailOrder.EXPRESS_COST if express else MailOrder.SHIP_COST}), 13, UIKit.DIM, 310)
	UIKit.button(_right, Loc.t("gull.order", {"p": m.total(cart, express)}), func() -> void:
		var r := m.order(cart, addr, express)
		if r["ok"]:
			cart = {}
		phone._res(r)
		refresh())
	UIKit.label(_right, Loc.t("gull.parcels"), 16, YELLOW)
	if m.parcels.is_empty():
		UIKit.label(_right, "—", 14, UIKit.DIM)
	for p: Dictionary in m.parcels:
		var n := 0
		for k in p["items"]:
			n += int(p["items"][k])
		for k in p["furn"]:
			n += int(p["furn"][k])
		UIKit.label(_right, Loc.t("gull.there" if p["there"] else "gull.coming", {"n": n, "addr": Loc.t("area." + String(p["addr"])), "t": s._fmt_time(int(p["ready_at"]))}), 14, UIKit.ACCENT if p["there"] else UIKit.TEXT, 310)
	if not m.store.is_empty():
		var names: Array = []
		for f: String in m.store:
			names.append("%d × %s" % [int(m.store[f]), name_of(f)])
		UIKit.label(_right, Loc.t("gull.store", {"list": ", ".join(names)}), 14, UIKit.DIM, 310)
