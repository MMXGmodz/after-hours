class_name VehiclePanel
extends ModalPanel
## Pier Motors: a numbered list of skateboards (keys 1-6) with a detail
## card, and the other vehicles next to it. Paid by card (bank first).

var cash_label: Label
var list: VBoxContainer
var card: VBoxContainer
var row: HBoxContainer
var current := "skateboard"

func setup() -> void:
	build_frame(Loc.t("dealer.title"), Vector2(1240, 620))
	cash_label = UIKit.label(body, "", 18, UIKit.ACCENT2)
	var main := UIKit.hbox(body, 14)
	var lp := UIKit.panel(main, Vector2(400, 440))
	list = UIKit.vbox(lp, 6)
	card = UIKit.vbox(UIKit.panel(main, Vector2(300, 440)), 6)
	row = UIKit.hbox(main, 10)
	UIKit.label(body, Loc.t("dealer.help"), 14, UIKit.DIM, 1160)
	refresh()
	UIKit.focus_first(list)

static func boards() -> Array:
	return Game.db.vehicles.keys().filter(func(v: Variant) -> bool: return bool(Game.db.vehicles[v].get("board", false)))

func select(vid: String) -> void:
	current = vid
	refresh()

func refresh() -> void:
	var s := Game.session
	cash_label.text = Loc.t("bank.balances", {"cash": s.wallet.cash, "bank": s.wallet.bank})
	UIKit.clear(list)
	UIKit.label(list, Loc.t("dealer.boards"), 20, UIKit.ACCENT)
	var ids := boards()
	for i: int in ids.size():
		var vid := String(ids[i])
		var vd: Dictionary = Game.db.vehicles[vid]
		var price := Loc.t("dealer.owned") if s.vehicles.has(vid) else (Loc.t("dealer.found") if bool(vd.get("found", false)) else "%d $" % int(vd["price"]))
		var b := UIKit.button(list, "[%d]  %s   ·   %s" % [i + 1, Loc.t(String(vd["name_key"])), price], func() -> void: select(vid), 368)
		b.alignment = HORIZONTAL_ALIGNMENT_LEFT
		if vid == current:
			b.add_theme_color_override("font_color", UIKit.ACCENT)
	UIKit.clear(card)
	_card(card, current, 120)
	UIKit.clear(row)
	for vid: String in Game.db.vehicles:
		if not vid in ids:
			_card(UIKit.vbox(UIKit.panel(row, Vector2(152, 440)), 6), vid, 84, 130)

func _card(v: VBoxContainer, vid: String, px: float, w: float = 268.0) -> void:
	var s := Game.session
	var vd: Dictionary = Game.db.vehicles[vid]
	ItemIcon.make(UIKit.center(v), vid, px)
	UIKit.label(v, Loc.t(String(vd["name_key"])), 19 if w > 200 else 16, UIKit.TEXT, w)
	UIKit.label(v, Loc.t("dealer.speed", {"speed": "%.0f" % (float(vd["speed"]) * 3.6)}), 14, UIKit.DIM, w)
	if bool(vd.get("board", false)):
		var a := UIKit.hbox(v, 6)
		UIKit.label(a, Loc.t("dealer.fast"), 14).custom_minimum_size.x = 90
		MeterBar.make(a, float(vd["speed"]) / 12.0, UIKit.ACCENT, 160)
		var j := UIKit.hbox(v, 6)
		UIKit.label(j, Loc.t("dealer.jump"), 14).custom_minimum_size.x = 90
		MeterBar.make(j, float(vd.get("jump", 4.6)) / 6.5, UIKit.ACCENT2, 160)
	UIKit.label(v, Loc.t(String(vd["name_key"]) + ".desc"), 14 if w > 200 else 12, UIKit.DIM, w)
	var spacer := Control.new()
	spacer.size_flags_vertical = Control.SIZE_EXPAND_FILL
	v.add_child(spacer)
	if s.vehicles.has(vid):
		if String(vd["kind"]) != "ride":
			UIKit.label(v, Loc.t("dealer.owned"), 16, UIKit.ACCENT)
		elif s.best_ride() == vid:
			UIKit.label(v, Loc.t("dealer.in_use"), 16, UIKit.ACCENT, w)
		else:
			UIKit.button(v, Loc.t("dealer.use"), func() -> void:
				s.flags["ride"] = vid
				refresh(), w)
	elif bool(vd.get("found", false)):
		UIKit.label(v, Loc.t("dealer.find_it"), 14, UIKit.ACCENT2, w)
	elif s.rank < int(vd.get("min_rank", 0)):
		UIKit.label(v, Loc.t("dealer.rank", {"rank": int(vd["min_rank"])}), 15, UIKit.DIM, w)
	else:
		UIKit.button(v, Loc.t("dealer.buy", {"price": int(vd["price"])}), func() -> void: _buy(vid), w)

func _buy(vid: String) -> void:
	var r := Game.session.buy_vehicle(vid)
	if r["ok"]:
		Sfx.play(self, "cash")
	else:
		Sfx.play(self, "error")
		Game.session.toast.emit(Loc.t(String(r["err"])))
	refresh()

func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo:
		var k: int = event.keycode - KEY_1
		var ids := boards()
		if k >= 0 and k < ids.size():
			get_viewport().set_input_as_handled()
			select(String(ids[k]))
			return
	super(event)
