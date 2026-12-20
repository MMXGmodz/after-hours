class_name ShopPanel
extends ModalPanel
## Kessler Supply: consumables and equipment upgrades.

var shop_id := "kessler"
var list: VBoxContainer
var cash_label: Label

func setup(p_shop: String = "kessler") -> void:
	shop_id = p_shop
	var def: Dictionary = Game.db.shops[shop_id]
	build_frame(Loc.t(String(def["name_key"])), Vector2(860, 600))
	cash_label = UIKit.label(body, "", 18, UIKit.ACCENT2)
	var sc := ScrollContainer.new()
	sc.custom_minimum_size = Vector2(820, 470)
	body.add_child(sc)
	list = UIKit.vbox(sc, 6)
	list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	Game.session.wallet.changed.connect(_update_cash)
	refresh()

func _update_cash() -> void:
	var def: Dictionary = Game.db.shops[shop_id]
	cash_label.text = Loc.t("ui.cash", {"cash": Game.session.wallet.cash}) + "    " + Loc.t("ui.hours", {"from": int(def["open_hour"]), "to": int(def["close_hour"])})

func refresh() -> void:
	_update_cash()
	UIKit.clear(list)
	var s := Game.session
	var def: Dictionary = Game.db.shops[shop_id]
	if not s.shop_open(shop_id):
		UIKit.label(list, Loc.t("err.shop_closed"), 20, UIKit.ACCENT2)
		return
	UIKit.label(list, Loc.t("ui.supplies"), 20, UIKit.ACCENT)
	for e in def["items"]:
		var row := UIKit.hbox(list)
		var id := String(e["item"])
		var locked := s.rank < int(e.get("min_rank", 0))
		var l := UIKit.label(row, "%s  —  $%d" % [Game.db.item_name(id), int(e["price"])], 18)
		l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		if locked:
			UIKit.label(row, Loc.t("ui.rank_needed", {"rank": Loc.t(String(Game.db.ranks[int(e["min_rank"])]["name_key"]))}), 15, UIKit.DIM)
			continue
		for q in [1, 5, 10]:
			var qty: int = q
			UIKit.button(row, "+%d" % qty, func() -> void: _buy(id, qty), 64)
	UIKit.label(list, Loc.t("ui.equipment"), 20, UIKit.ACCENT)
	for e in def["equipment"]:
		var row := UIKit.hbox(list)
		var id := String(e["id"])
		var sd: Dictionary = Game.db.stations[id]
		var owned: bool = s.equipment.get(String(e["slot"]), "") == id
		var l := UIKit.label(row, "%s  —  $%d\n%s" % [Loc.t(String(sd["name_key"])), int(e["price"]), Loc.t(String(sd["name_key"]) + ".desc")], 16)
		l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		if owned:
			UIKit.label(row, Loc.t("ui.owned"), 16, UIKit.ACCENT)
		elif s.rank < int(e.get("min_rank", 0)):
			UIKit.label(row, Loc.t("ui.rank_needed", {"rank": Loc.t(String(Game.db.ranks[int(e["min_rank"])]["name_key"]))}), 15, UIKit.DIM)
		else:
			UIKit.button(row, Loc.t("ui.buy"), func() -> void: _buy_equipment(id), 100)
	UIKit.focus_first(list)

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
