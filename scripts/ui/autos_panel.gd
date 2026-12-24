class_name AutosPanel
extends ModalPanel
## Vesper Autos: pick a model and a colour, then buy it outright or lease
## it. Second page: your vehicles with buy-out, return and sale.

var sel := "pebble"
var color := 0
var garage := false
var cash: Label
var list: VBoxContainer
var view: Preview3D
var side: VBoxContainer
var page: HBoxContainer

func setup(model: String = "") -> void:
	if model != "":
		sel = model
	build_frame("Vesper Autos", Vector2(1180, 650))
	var top := UIKit.hbox(body, 10)
	cash = UIKit.label(top, "", 18, UIKit.ACCENT2)
	cash.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	UIKit.button(top, Loc.t("autos.offers"), func() -> void: _page(false), 170)
	UIKit.button(top, Loc.t("autos.mine"), func() -> void: _page(true), 190)
	page = UIKit.hbox(body, 14)
	refresh()

func _page(g: bool) -> void:
	garage = g
	refresh()

func refresh() -> void:
	var s := Game.session
	cash.text = Loc.t("bank.balances", {"cash": s.wallet.cash, "bank": s.wallet.bank})
	UIKit.clear(page)
	if garage:
		_garage()
		return
	list = UIKit.vbox(page, 5)
	list.custom_minimum_size.x = 250
	for id in s.db.cars:
		var mid: String = id
		var d: Dictionary = s.db.cars[id]
		var b := UIKit.button(list, "%s   $%d" % [d["name"], int(d["price"])], func() -> void: _pick(mid), 250)
		b.add_theme_font_size_override("font_size", 16)
		b.alignment = HORIZONTAL_ALIGNMENT_LEFT
		if id == sel:
			b.modulate = Color(1.0, 0.85, 0.5)
	var size := CarModels.size_of(sel)
	var far := size.z * 1.05 + 2.2
	view = Preview3D.new(Vector2(500, 470), Vector3(0, far * 0.36 + 0.4, far), Vector3(0, size.y * 0.42, 0), 40.0)
	view.stage.rotation.y = PI - 0.7
	page.add_child(view)
	CarModels.build(view.stage, sel, color)
	side = UIKit.vbox(page, 7)
	side.custom_minimum_size.x = 340
	var d: Dictionary = s.db.cars[sel]
	UIKit.label(side, String(d["name"]), 26, UIKit.ACCENT)
	UIKit.label(side, Loc.t("autos.cls." + String(d["cls"])), 16, UIKit.DIM)
	UIKit.label(side, Loc.t("autos.stats", {"v": int(float(d["speed"]) * 5.4), "t": int(d["trunk_slots"])}), 17, UIKit.TEXT, 340)
	for e in [["autos.speed", float(d["speed"]) / 27.0], ["autos.accel", float(d["accel"]) / 16.0], ["autos.turn", float(d["turn"]) / 2.0], ["autos.room", float(d["trunk_slots"]) / 96.0]]:
		var r := UIKit.hbox(side, 8)
		UIKit.label(r, Loc.t(e[0]), 14, UIKit.DIM, 130)
		var pb := ProgressBar.new()
		pb.custom_minimum_size = Vector2(190, 14)
		pb.show_percentage = false
		pb.max_value = 1.0
		pb.value = e[1]
		r.add_child(pb)
	var cr := UIKit.hbox(side, 6)
	for i: int in range((d["colors"] as Array).size()):
		var ci := i
		var b := UIKit.button(cr, "●" if i == color else " ", func() -> void: _color(ci), 60)
		var sb := StyleBoxFlat.new()
		sb.bg_color = CarModels.color_of(sel, i)
		sb.set_corner_radius_all(6)
		for st in ["normal", "hover", "pressed", "focus"]:
			b.add_theme_stylebox_override(st, sb)
	if s.rank < int(d["min_rank"]):
		UIKit.label(side, Loc.t("dealer.rank", {"rank": int(d["min_rank"])}), 17, Color(1.0, 0.6, 0.5), 330)
	else:
		UIKit.button(side, Loc.t("autos.buy", {"p": int(d["price"])}), func() -> void: _done(Game.session.fleet.buy(sel, color)), 330)
		UIKit.button(side, Loc.t("autos.lease", {"p": s.fleet.deposit(sel), "r": s.fleet.rate(sel)}), func() -> void: _done(Game.session.fleet.lease(sel, color)), 330)
	UIKit.label(side, Loc.t("autos.lease_help"), 14, UIKit.DIM, 330)

func _pick(id: String) -> void:
	sel = id
	color = 0
	refresh()

func _color(i: int) -> void:
	color = i
	refresh()

func _done(r: Dictionary) -> void:
	Sfx.play(self, "cash" if r["ok"] else "error")
	if not r["ok"]:
		Game.session.toast.emit(Loc.t(String(r["err"])))
	elif r.has("id"):
		garage = true
	refresh()

func _garage() -> void:
	var s := Game.session
	var v := UIKit.vbox(page, 8)
	if s.fleet.cars.is_empty():
		UIKit.label(v, Loc.t("autos.none"), 18, UIKit.DIM, 900)
	for c in s.fleet.cars:
		var id := int(c["id"])
		var p := UIKit.panel(v, Vector2(1120, 74))
		var r := UIKit.hbox(p, 12)
		var cr := ColorRect.new()
		cr.color = CarModels.color_of(c["model"], int(c["color"]))
		cr.custom_minimum_size = Vector2(26, 26)
		cr.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		r.add_child(cr)
		var t := String(s.fleet.model(c["model"])["name"]) + "\n"
		if bool(c["lease"]):
			t += Loc.t("autos.leased", {"r": s.fleet.rate(c["model"]), "paid": int(c["paid"])})
			if int(c["missed"]) > 0:
				t += "  " + Loc.t("autos.missed")
		else:
			t += Loc.t("autos.owned")
		var l := UIKit.label(r, t, 16, UIKit.TEXT)
		l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		if bool(c["lease"]):
			UIKit.button(r, Loc.t("autos.buyout", {"p": s.fleet.buyout_price(id)}), func() -> void: _done(Game.session.fleet.buy_out(id)), 220)
			UIKit.button(r, Loc.t("autos.return"), func() -> void: _done(Game.session.fleet.give_back(id)), 160)
		else:
			UIKit.button(r, Loc.t("autos.sell", {"p": s.fleet.resale(id)}), func() -> void: _done(Game.session.fleet.give_back(id)), 220)
