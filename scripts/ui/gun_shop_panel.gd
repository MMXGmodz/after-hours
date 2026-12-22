class_name GunShopPanel
extends ModalPanel
## Counter of a gun shop: cards with stats and ammunition. The legal shop
## asks for your licence, the back room for cash.

var illegal := false
var info: Label
var grid: GridContainer

func setup(p_illegal: bool) -> void:
	illegal = p_illegal
	build_frame(Loc.t("map.keel" if illegal else "map.guns"), Vector2(1120, 640))
	info = UIKit.label(body, "", 17, UIKit.ACCENT2, 1060)
	grid = GridContainer.new()
	grid.columns = 4
	grid.add_theme_constant_override("h_separation", 12)
	grid.add_theme_constant_override("v_separation", 12)
	body.add_child(grid)
	UIKit.label(body, Loc.t("gun.help_illegal" if illegal else "gun.help_legal", {"key": InputSetup.key_name("reload")}), 14, UIKit.DIM, 1060)
	refresh()
	UIKit.focus_first(grid)

func refresh() -> void:
	var s := Game.session
	var g := s.guns
	info.text = Loc.t("bank.balances", {"cash": s.wallet.cash, "bank": s.wallet.bank}) + "   ·   " + (Loc.t("gun.cash_only") if illegal else Loc.t("gun.licence_yes" if g.licensed() else "gun.licence_no"))
	UIKit.clear(grid)
	for id: String in g.stock(illegal):
		var d := g.gun(id)
		var p := UIKit.panel(grid, Vector2(262, 268 if not d.is_empty() else 190))
		var v := UIKit.vbox(p, 4)
		ItemIcon.make(UIKit.center(v), id, 96 if not d.is_empty() else 64)
		UIKit.label(v, s.db.item_name(id), 17, UIKit.ACCENT, 236)
		if not d.is_empty():
			_bar(v, Loc.t("gun.damage"), float(d["damage"]) * int(d["pellets"]) / 110.0)
			_bar(v, Loc.t("gun.rate"), clampf(0.12 / float(d["cooldown"]), 0.05, 1.0))
			_bar(v, Loc.t("gun.range"), float(d["range"]) / 120.0)
			UIKit.label(v, Loc.t("gun.mag", {"n": int(d["mag"]), "ammo": s.db.item_name(String(d["ammo"]))}), 13, UIKit.DIM, 236)
		else:
			UIKit.label(v, Loc.t("gun.lot", {"n": Guns.AMMO_LOT, "have": s.player_inv.count(id)}), 14, UIKit.DIM)
		var idc := id
		UIKit.button(v, "%d $" % g.price(id, illegal), func() -> void: _buy(idc), 236)

func _bar(v: Node, text: String, k: float) -> void:
	var r := UIKit.hbox(v, 6)
	UIKit.label(r, text, 13, UIKit.TEXT).custom_minimum_size.x = 100
	MeterBar.make(r, k, Color("e0a030"), 128)

func _buy(id: String) -> void:
	var r := Game.session.guns.buy(id, illegal)
	Sfx.play(self, "cash" if r["ok"] else "error")
	if not r["ok"]:
		info.text = Loc.t(String(r["err"]))
		Game.session.toast.emit(info.text)
		return
	refresh()
