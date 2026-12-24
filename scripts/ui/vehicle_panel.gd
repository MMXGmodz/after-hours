class_name VehiclePanel
extends ModalPanel
## Pier Motors: one card per vehicle with price, speed and a buy button.
## Paid by card (bank first, then cash), like equipment.

var cash_label: Label
var row: HBoxContainer

func setup() -> void:
	build_frame(Loc.t("dealer.title"), Vector2(980, 520))
	cash_label = UIKit.label(body, "", 18, UIKit.ACCENT2)
	row = UIKit.hbox(body, 14)
	UIKit.label(body, Loc.t("dealer.help"), 14, UIKit.DIM, 920)
	refresh()
	UIKit.focus_first(body)

func refresh() -> void:
	var s := Game.session
	cash_label.text = Loc.t("bank.balances", {"cash": s.wallet.cash, "bank": s.wallet.bank})
	UIKit.clear(row)
	for vid in Game.db.vehicles:
		var vd: Dictionary = Game.db.vehicles[vid]
		var card := UIKit.panel(row, Vector2(300, 360))
		var v := UIKit.vbox(card, 6)
		var ic_wrap := UIKit.center(v)
		ItemIcon.make(ic_wrap, vid, 120)
		UIKit.label(v, Loc.t(String(vd["name_key"])), 20, UIKit.TEXT)
		UIKit.label(v, Loc.t("dealer.speed", {"speed": "%.0f" % (float(vd["speed"]) * 3.6)}), 15, UIKit.DIM)
		UIKit.label(v, Loc.t(String(vd["name_key"]) + ".desc"), 14, UIKit.DIM, 280)
		var spacer := Control.new()
		spacer.size_flags_vertical = Control.SIZE_EXPAND_FILL
		v.add_child(spacer)
		var vid_c: String = vid
		if s.vehicles.has(vid):
			UIKit.label(v, Loc.t("dealer.owned"), 16, UIKit.ACCENT)
		elif s.rank < int(vd.get("min_rank", 0)):
			UIKit.label(v, Loc.t("dealer.rank", {"rank": int(vd["min_rank"])}), 16, UIKit.DIM)
		else:
			UIKit.button(v, Loc.t("dealer.buy", {"price": int(vd["price"])}), func() -> void: _buy(vid_c), 260)

func _buy(vid: String) -> void:
	var r := Game.session.buy_vehicle(vid)
	if r["ok"]:
		Sfx.play(self, "cash")
	else:
		Sfx.play(self, "error")
		Game.session.toast.emit(Loc.t(String(r["err"])))
	refresh()
	UIKit.focus_first(body)
