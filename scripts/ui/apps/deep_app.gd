class_name DeepApp
extends VBoxContainer
## Laptop only: tonight's lots of the night market, ordered to the locker.

var phone: PhonePanel

func setup(p_phone: PhonePanel) -> void:
	phone = p_phone
	add_theme_constant_override("separation", 8)
	size_flags_vertical = Control.SIZE_EXPAND_FILL

func refresh() -> void:
	UIKit.clear(self)
	var s := Game.session
	var b := s.night_market
	UIKit.label(self, Loc.t("deep.info"), 15, Color(0.6, 0.95, 0.6), 960)
	if s.rank < BlackMarket.RANK:
		UIKit.label(self, Loc.t("deep.locked"), 16, UIKit.DIM)
		return
	var g := GridContainer.new()
	g.columns = 2
	g.add_theme_constant_override("h_separation", 14)
	g.add_theme_constant_override("v_separation", 8)
	add_child(g)
	var st := b.stock()
	for i: int in st.size():
		var p := UIKit.panel(g, Vector2(480, 76))
		var row := UIKit.hbox(p, 10)
		ItemIcon.make(row, String(st[i]["id"]), 52)
		var l := UIKit.label(row, "%d × %s" % [int(st[i]["qty"]), Game.db.item_name(String(st[i]["id"]))], 16, UIKit.TEXT)
		l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		if b.is_sold(i):
			UIKit.label(row, Loc.t("deep.gone"), 15, UIKit.DIM)
		else:
			UIKit.button(row, "%d $" % b.app_price(i), func() -> void:
				phone._res(b.order(i))
				refresh(), 90)
