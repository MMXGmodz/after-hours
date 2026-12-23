class_name EstatePanel
extends ModalPanel
## Harbour Estates: every garage, flat and house with a picture, what is in
## it, and buttons to rent it by the day or buy it for good.

const FEATURES := {"bed": "estate.bed", "safe": "estate.safe"}

var info: Label
var list: GridContainer
var focus := ""
var _sure := ""                # property waiting for a second click on "buy"

func setup(p_focus: String = "") -> void:
	focus = p_focus
	build_frame(Loc.t("phone.estate"), Vector2(1180, 670))
	info = UIKit.label(body, "", 17, UIKit.ACCENT2, 1120)
	var sc := ScrollContainer.new()
	sc.custom_minimum_size = Vector2(1140, 560)
	sc.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	body.add_child(sc)
	list = GridContainer.new()
	list.columns = 3
	list.add_theme_constant_override("h_separation", 12)
	list.add_theme_constant_override("v_separation", 12)
	sc.add_child(list)
	refresh()

func refresh() -> void:
	var s := Game.session
	info.text = Loc.t("bank.balances", {"cash": s.wallet.cash, "bank": s.wallet.bank}) + "   ·   " + Loc.t("estate.rent_sum", {"rent": _rent_sum()})
	UIKit.clear(list)
	var ids: Array = s.db.properties.keys()
	if focus != "":
		ids.erase(focus)
		ids.push_front(focus)
	for pid: String in ids:
		_card(pid)
	UIKit.focus_first(list)

func _rent_sum() -> int:
	var n := 0
	for pid in Game.session.properties:
		n += Game.session.rent_of(pid)
	return n

func _card(pid: String) -> void:
	var s := Game.session
	var pd: Dictionary = s.db.properties[pid]
	var p := UIKit.panel(list, Vector2(368, 0))
	if pid == focus:
		var sb := (UIKit.theme().get_stylebox("panel", "PanelContainer") as StyleBoxFlat).duplicate() as StyleBoxFlat
		sb.border_color = UIKit.ACCENT2
		p.add_theme_stylebox_override("panel", sb)
	var v := UIKit.vbox(p, 5)
	var pic := TextureRect.new()
	pic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	pic.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	pic.custom_minimum_size = Vector2(338, 150)
	var path := "res://assets/estate/%s.jpg" % pid
	if ResourceLoader.exists(path):
		pic.texture = load(path)
	v.add_child(pic)
	UIKit.label(v, Loc.t(String(pd["name_key"])), 20, UIKit.ACCENT)
	UIKit.label(v, Loc.t("property.%s.desc" % pid, {"deposit": int(pd["deposit"]), "rent": int(pd["rent_per_day"])}), 14, UIKit.DIM, 338)
	UIKit.label(v, features(pid), 14, UIKit.TEXT, 338)
	var rented: bool = s.properties.has(pid)
	if s.is_owned(pid):
		UIKit.label(v, Loc.t("estate.owned"), 17, Color(0.5, 1.0, 0.55))
		return
	if rented:
		UIKit.label(v, Loc.t("estate.rented", {"rent": s.rent_of(pid)}), 15, Color(1.0, 0.85, 0.4))
	elif s.rank < int(pd.get("min_rank", 0)):
		UIKit.label(v, Loc.t("estate.locked", {"rank": Loc.t(String(s.db.ranks[int(pd["min_rank"])]["name_key"]))}), 15, Color(1.0, 0.6, 0.5), 338)
		return
	var row := UIKit.hbox(v, 8)
	if not rented:
		UIKit.button(row, Loc.t("estate.rent", {"deposit": int(pd["deposit"]), "rent": int(pd["rent_per_day"])}), func() -> void: _do(s.rent_property(pid)), 176)
	UIKit.button(row, Loc.t("estate.sure" if _sure == pid else "estate.buy", {"price": s.price_of(pid)}), func() -> void: _buy(pid), 154)

static func features(pid: String) -> String:
	var pd: Dictionary = Game.db.properties[pid]
	var out: Array = []
	for k in FEATURES:
		if bool(pd.get(k, false)):
			out.append(Loc.t(FEATURES[k]))
	var n: Dictionary = {}
	for t in (pd.get("stations", {}) as Dictionary).values() + (pd.get("storages", {}) as Dictionary).values() + ([pd["storage"]] if pd.has("storage") else []):
		var key := String(Game.db.stations[t]["name_key"])
		n[key] = int(n.get(key, 0)) + 1
	for key in n:
		out.append(("%d × " % n[key] if n[key] > 1 else "") + Loc.t(key))
	return " · ".join(out)

func _buy(pid: String) -> void:
	if _sure != pid:
		_sure = pid
		refresh()
		return
	_sure = ""
	_do(Game.session.buy_property(pid))

func _do(r: Dictionary) -> void:
	Sfx.play(self, "done" if r["ok"] else "error")
	refresh()
	if not r["ok"]:
		info.text = Loc.t(String(r["err"]))
		Game.session.toast.emit(info.text)
