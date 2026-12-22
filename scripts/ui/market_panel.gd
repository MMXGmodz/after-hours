class_name MarketPanel
extends ModalPanel
## The three stalls of the night market: lots, wholesale buyer, forger.

var kind := "goods"
var info: Label
var list: VBoxContainer

func setup(p_kind: String) -> void:
	kind = p_kind
	build_frame(Loc.t("market.sign_" + kind), Vector2(820, 560))
	info = UIKit.label(body, "", 17, UIKit.ACCENT2, 780)
	UIKit.label(body, Loc.t("market.help_" + kind), 15, UIKit.DIM, 780)
	var sc := ScrollContainer.new()
	sc.custom_minimum_size = Vector2(790, 400)
	sc.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	body.add_child(sc)
	list = UIKit.vbox(sc, 8)
	list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	refresh()
	UIKit.focus_first(list)

func refresh() -> void:
	var s := Game.session
	var m := s.night_market
	info.text = Loc.t("ui.cash", {"cash": s.wallet.cash})
	UIKit.clear(list)
	match kind:
		"goods":
			var st := m.stock()
			for i: int in st.size():
				var r := _row(String(st[i]["id"]), "%d × %s" % [int(st[i]["qty"]), s.db.item_name(String(st[i]["id"]))])
				if m.is_sold(i):
					UIKit.label(r, Loc.t("deep.gone"), 16, UIKit.DIM)
				else:
					UIKit.button(r, "%d $" % int(st[i]["price"]), func() -> void: _done(m.buy(i)), 120)
		"bulk":
			var any := false
			for i: int in s.player_inv.size():
				var it := s.player_inv.get_slot(i)
				if it == null or m.bulk_price(it) <= 0:
					continue
				any = true
				var each := m.bulk_price(it)
				var r := _row(it.id, "%d × %s\n%s" % [it.qty, s.db.item_name(it.id), Loc.t("market.each", {"p": each})])
				if it.qty >= 10:
					UIKit.button(r, "10  ·  %d $" % (each * 10), func() -> void: _done(m.sell_bulk(i, 10)), 130)
				UIKit.button(r, Loc.t("market.all", {"p": each * it.qty}), func() -> void: _done(m.sell_bulk(i, 999)), 150)
			if not any:
				UIKit.label(list, Loc.t("market.nothing"), 17, UIKit.DIM, 760)
		"papers":
			var lv := s.police.level()
			UIKit.label(list, Loc.t("market.file", {"n": lv}) if lv > 0 else Loc.t("err.papers_clean"), 19, UIKit.TEXT, 760)
			if lv > 0:
				UIKit.button(list, Loc.t("market.clear", {"p": m.papers_price()}), func() -> void: _done(m.buy_papers()), 420)

func _row(id: String, text: String) -> HBoxContainer:
	var p := UIKit.panel(list)
	var r := UIKit.hbox(p, 12)
	ItemIcon.make(r, id, 56)
	UIKit.label(r, text, 17).size_flags_horizontal = Control.SIZE_EXPAND_FILL
	return r

func _done(r: Dictionary) -> void:
	Sfx.play(self, "cash" if r["ok"] else "error")
	refresh()
	if not r["ok"]:
		info.text = Loc.t(String(r["err"]))
