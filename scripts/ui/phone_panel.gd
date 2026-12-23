class_name PhonePanel
extends ModalPanel
## In-game phone: deals, messages, contacts, tasks, map, recipe book,
## supplier app, finances.

var tabs: TabContainer
var deals_box: VBoxContainer
var msgs_box: VBoxContainer
var contacts_box: VBoxContainer
var graph: ContactsGraph
var contact_detail: VBoxContainer
var quests_box: VBoxContainer
var finance_box: VBoxContainer
var staff_box: VBoxContainer
var map_view: MapView
var map_box: VBoxContainer
var recipes_box: VBoxContainer
var supplier_box: VBoxContainer
var dealers_box: VBoxContainer
var rep_box: VBoxContainer
var dealer_idx := 0
var order: Dictionary = {}  # item -> qty in the supplier cart
const SUPPLIER := "vex"


## [glyph, text key, colour, laptop only]; the index is the tab number.
const APPS := [
	["deals", "phone.deals", Color("2f9e63"), false],
	["messages", "phone.messages", Color("35b04e"), false],
	["contacts", "phone.contacts", Color("d58a2c"), false],
	["tasks", "phone.tasks", Color("7a5bd0"), false],
	["map", "phone.map", Color("3d86c6"), false],
	["recipes", "phone.recipes", Color("b0407e"), false],
	["supplier", "phone.supplier", Color("6b7a3a"), false],
	["finance", "phone.finance", Color("2a7f86"), false],
	["staff", "phone.staff", Color("8a5a3c"), false],
	["dealers", "phone.tab_dealers", Color("a03c3c"), false],
	["products", "phone.products", Color("c2447a"), false],
	["gullbox", "contact.gullbox", Color("1f6f8b"), false],
	["bank", "phone.bank", Color("3a4f8f"), true],
	["weather", "phone.weather", Color("4c9bd0"), true],
	["deep", "phone.deep", Color("1c1f26"), true],
]
const HOME := -1
var laptop := false
var app := HOME
var products: ProductApp
var gullbox: GullboxApp
var deep: DeepApp
var bank_box: VBoxContainer
var weather_box: VBoxContainer
var _home: VBoxContainer
var _icons: Dictionary = {}
var _bar: HBoxContainer
var _title: Label
var _clock_l: Label
var _wide: MarginContainer

func setup(p_laptop: bool = false) -> void:
	laptop = p_laptop
	theme = UIKit.theme()
	var dim := ColorRect.new()
	dim.color = Color(0, 0, 0, 0.45)
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(dim)
	var mid := UIKit.center(self)
	var col := UIKit.vbox(mid, 0)
	frame = PanelContainer.new()
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color("131722")
	sb.border_color = Color("2b2f3a") if laptop else Color("0a0b0e")
	sb.set_border_width_all(16)
	sb.set_corner_radius_all(18 if laptop else 40)
	sb.set_content_margin_all(26)
	sb.shadow_color = Color(0, 0, 0, 0.5)
	sb.shadow_size = 14
	frame.add_theme_stylebox_override("panel", sb)
	col.add_child(frame)
	if laptop:
		var deck := Panel.new()
		var ds := StyleBoxFlat.new()
		ds.bg_color = Color("3b404d")
		ds.corner_radius_bottom_left = 26
		ds.corner_radius_bottom_right = 26
		deck.add_theme_stylebox_override("panel", ds)
		deck.custom_minimum_size = Vector2(0, 22)
		col.add_child(deck)
	body = UIKit.vbox(frame, 8)
	var status := UIKit.hbox(body, 12)
	_clock_l = UIKit.label(status, "", 15, UIKit.TEXT)
	_clock_l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var sig := Control.new()
	sig.custom_minimum_size = Vector2(70, 18)
	status.add_child(sig)
	sig.draw.connect(func() -> void:
		for k in 4:
			sig.draw_rect(Rect2(k * 6, 13 - k * 3, 4, 3 + k * 3), Color.WHITE)
		sig.draw_rect(Rect2(34, 3, 26, 12), Color.WHITE, false, 1.5)
		sig.draw_rect(Rect2(36, 5, 18, 8), Color("6fd96a"))
		sig.draw_rect(Rect2(61, 6, 3, 6), Color.WHITE))
	UIKit.button(status, Loc.t("ui.close"), close)
	_build_home()
	_bar = UIKit.hbox(body, 12)
	UIKit.button(_bar, "‹  " + Loc.t("phone.home"), go_home, 110)
	_title = UIKit.label(_bar, "", 24, UIKit.ACCENT)
	_wide = MarginContainer.new()
	body.add_child(_wide)
	tabs = TabContainer.new()
	tabs.tabs_visible = false
	tabs.add_theme_stylebox_override("panel", StyleBoxEmpty.new())
	tabs.custom_minimum_size = Vector2(1000, 560)
	_wide.add_child(tabs)
	deals_box = _tab("deals")
	msgs_box = _tab("messages")
	contacts_box = _tab("contacts")
	quests_box = _tab("tasks")
	map_box = _tab("map")
	recipes_box = _tab("recipes")
	supplier_box = _tab("supplier")
	finance_box = _tab("finance")
	staff_box = _tab("staff")
	dealers_box = _tab("dealers")
	products = ProductApp.new()
	products.name = "products"
	tabs.add_child(products)
	products.setup(self)
	gullbox = GullboxApp.new()
	gullbox.name = "gullbox"
	tabs.add_child(gullbox)
	gullbox.setup(self)
	if laptop:
		bank_box = _tab("bank")
		weather_box = _tab("weather")
		deep = DeepApp.new()
		deep.name = "deep"
		tabs.add_child(deep)
		deep.setup(self)
	rep_box = UIKit.vbox(map_box, 2)
	var mv := MapView.new()
	mv.world = root_ui.world if root_ui != null else null
	map_box.add_child(mv)
	map_view = mv
	_forecast()
	UIKit.label(map_box, Loc.t("phone.map_legend"), 14, UIKit.DIM, 900)
	Game.session.orders_changed.connect(refresh)
	Game.session.deals_changed.connect(refresh)
	Game.session.message_received.connect(func(_m: Dictionary) -> void: refresh())
	Game.session.mail.changed.connect(refresh)
	refresh()
	go_home()

func _build_home() -> void:
	_home = UIKit.vbox(body, 14)
	var top := UIKit.vbox(_home, 0)
	var big := UIKit.label(top, "", 46 if not laptop else 40, UIKit.TEXT)
	big.name = "Big"
	big.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	var sub := UIKit.label(top, "", 17, UIKit.DIM)
	sub.name = "Sub"
	sub.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	var g := GridContainer.new()
	g.columns = 6 if laptop else 3
	g.add_theme_constant_override("h_separation", 26 if laptop else 4)
	g.add_theme_constant_override("v_separation", 12 if laptop else 6)
	g.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	_home.add_child(g)
	for i in APPS.size():
		var a: Array = APPS[i]
		if bool(a[3]) and not laptop:
			continue
		var idx := i
		_icons[i] = AppIcon.make(g, String(a[0]), String(a[1]), a[2], func() -> void: open_app(idx), 92.0 if laptop else 80.0)
	AppIcon.make(g, "estate", "phone.estate", Color("b8862c"), func() -> void: root_ui.open_estate(), 92.0 if laptop else 80.0)

func go_home() -> void:
	app = HOME
	_home.visible = true
	_bar.visible = false
	_wide.visible = false
	frame.custom_minimum_size = Vector2(1080, 640) if laptop else Vector2(410, 700)
	frame.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	_status()
	(_icons[0] as Control).grab_focus()

func open_app(i: int) -> void:
	if i < 0 or i >= tabs.get_tab_count():
		return
	app = i
	_home.visible = false
	_bar.visible = true
	_wide.visible = true
	_title.text = Loc.t(String(APPS[i][1]))
	_title.add_theme_color_override("font_color", (APPS[i][2] as Color).lightened(0.45))
	frame.custom_minimum_size = Vector2(1080, 680)
	tabs.current_tab = i
	if i == 1 and root_ui != null and root_ui.hud != null:
		root_ui.hud.mark_read()
	_refresh_app()
	UIKit.focus_first(_bar)

## Apps with their own scene parts are only rebuilt while they are open.
func _refresh_app() -> void:
	match app:
		10: products.refresh()
		11: gullbox.refresh()
		12: _refresh_bank()
		13: _refresh_weather()
		14: deep.refresh()

func _status() -> void:
	var s := Game.session
	_clock_l.text = "%s  %02d:%02d" % [Loc.t("weekday.%d" % s.clock.weekday()), s.clock.hour(), s.clock.minute_of_day() % 60]
	var top := _home.get_child(0)
	(top.get_node("Big") as Label).text = "%02d:%02d" % [s.clock.hour(), s.clock.minute_of_day() % 60]
	(top.get_node("Sub") as Label).text = "%s · %s · %s" % [Loc.t("weekday.%d" % s.clock.weekday()), Loc.t("day.short", {"d": s.clock.day() + 1}), Loc.t("weather." + s.weather.kind_at(s.clock.total_minutes))]
	var badge := func(i: int, n: int) -> void:
		if _icons.has(i) and (_icons[i] as AppIcon).badge != n:
			(_icons[i] as AppIcon).badge = n
			(_icons[i] as AppIcon).queue_redraw()
	badge.call(0, s.open_deals().size())
	badge.call(1, root_ui.hud.unread if root_ui != null and root_ui.hud != null else 0)
	badge.call(11, s.mail.parcels.filter(func(p: Dictionary) -> bool: return bool(p["there"])).size())

var _tick := 0.0
func _process(d: float) -> void:
	_tick -= d
	if _tick <= 0.0 and _home != null:
		_tick = 0.5
		_status()

func _refresh_bank() -> void:
	UIKit.clear(bank_box)
	var w := Game.session.wallet
	UIKit.label(bank_box, Loc.t("phone.bank_line", {"bank": w.bank, "left": maxi(0, Game.session.deposit_limit() - Game.session.deposited_today())}), 17, UIKit.ACCENT, 880)
	UIKit.label(bank_box, Loc.t("phone.statement"), 18, UIKit.ACCENT2)
	var g := GridContainer.new()
	g.columns = 3
	g.add_theme_constant_override("h_separation", 40)
	bank_box.add_child(g)
	for i in range(w.ledger.size() - 1, maxi(-1, w.ledger.size() - 41), -1):
		var e: Dictionary = w.ledger[i]
		var mi := int(e["min"])
		UIKit.label(g, "%s  %02d:%02d" % [Loc.t("day.short", {"d": int(e["day"]) + 1}), mi / 60, mi % 60], 15, UIKit.DIM)
		UIKit.label(g, Loc.t("cat." + String(e["cat"])), 15)
		var a := int(e["amount"])
		UIKit.label(g, "%+d $" % a, 15, Color(0.5, 1.0, 0.6) if a > 0 else Color(1.0, 0.6, 0.55))

func _refresh_weather() -> void:
	UIKit.clear(weather_box)
	var s := Game.session
	var row := UIKit.hbox(weather_box, 14)
	for e in s.weather.forecast(s.clock.total_minutes, 5):
		var now: bool = int(e[0]) <= s.clock.total_minutes
		var p := UIKit.panel(row, Vector2(180, 150))
		var v := UIKit.vbox(p, 10)
		UIKit.label(v, Loc.t("phone.now") if now else "%02d:00" % ((int(e[0]) / 60) % 24), 20, UIKit.ACCENT if now else UIKit.DIM)
		UIKit.label(v, Loc.t("weather." + String(e[1])), 22, UIKit.TEXT, 150)
	UIKit.label(weather_box, Loc.t("phone.weather_help"), 15, UIKit.DIM, 880)

## Weather now and for the next twelve hours.
func _forecast() -> void:
	var s := Game.session
	var row := UIKit.hbox(map_box, 14)
	UIKit.label(row, Loc.t("phone.weather") + ":", 16, UIKit.ACCENT2)
	for e in s.weather.forecast(s.clock.total_minutes, 5):
		var now: bool = int(e[0]) <= s.clock.total_minutes
		UIKit.label(row, ("%s %s" % ["▶" if now else "%02d:00" % ((int(e[0]) / 60) % 24), Loc.t("weather." + String(e[1]))]), 16, UIKit.ACCENT if now else UIKit.DIM)

func _tab(tab_name: String) -> VBoxContainer:
	var sc := ScrollContainer.new()
	sc.name = tab_name
	tabs.add_child(sc)
	var v := UIKit.vbox(sc, 8)
	v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	return v

func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("phone"):
		get_viewport().set_input_as_handled()
		close()
		return
	if app != HOME and (event.is_action_pressed("pause") or event.is_action_pressed("ui_cancel")):
		get_viewport().set_input_as_handled()
		go_home()
		return
	super(event)

func refresh() -> void:
	if tabs == null:
		return
	var s := Game.session
	# --- deals
	UIKit.clear(deals_box)
	for x in s.deals:
		if x.complaint != Deal.Complaint.OPEN:
			continue
		var cp := UIKit.panel(deals_box)
		var cv := UIKit.vbox(cp, 4)
		UIKit.label(cv, Loc.t("phone.complaint", {"name": s.contact_name(x.customer), "refund": x.refund, "t": s._fmt_time(x.complaint_until)}), 16, Color(1, 0.6, 0.5), 880)
		var crow := UIKit.hbox(cv)
		var cid: int = x.id
		UIKit.button(crow, Loc.t("phone.refund", {"refund": x.refund}), func() -> void: _res(s.refund_complaint(cid)))
		UIKit.button(crow, Loc.t("phone.ignore"), func() -> void: _res(s.ignore_complaint(cid)))
	var open := s.open_deals()
	if open.is_empty():
		UIKit.label(deals_box, Loc.t("phone.no_deals"), 16, UIKit.DIM, 880)
	for x in open:
		var p := UIKit.panel(deals_box)
		var v := UIKit.vbox(p, 4)
		var what := s.deal_product_name(x)
		if x.req_effect != "":
			what += " · " + Effects.display(Game.db, x.req_effect)
		UIKit.label(v, "%s — %d× %s @ $%d = $%d" % [s.contact_name(x.customer), x.qty, what, x.price, x.total()], 18, UIKit.ACCENT, 880)
		UIKit.label(v, Loc.t("phone.deal_detail", {"grade": Game.db.grade_text(x.product if x.product != "" else x.family, x.min_quality), "q": x.min_quality,
			"spot": Loc.t("spot." + x.spot), "from": s._fmt_time(x.window_start), "to": s._fmt_time(x.window_end),
			"have": s.deliverable_units(x)}), 15, UIKit.TEXT, 860)
		var row := UIKit.hbox(v)
		var id: int = x.id
		if x.status == Deal.Status.OFFERED:
			UIKit.label(v, Loc.t("phone.respond_by", {"t": s._fmt_time(x.respond_by)}), 14, UIKit.DIM)
			UIKit.button(row, Loc.t("phone.accept"), func() -> void: _res(s.accept_deal(id)))
			if not x.countered:
				for pct in [10, 25]:
					var np := int(ceil(x.price * (1.0 + pct / 100.0)))
					var chance := int(s.counter_chance(x, np) * 100)
					UIKit.button(row, Loc.t("phone.counter", {"price": np, "chance": chance}), func() -> void: _res(s.counter_deal(id, np)))
			UIKit.button(row, Loc.t("phone.decline"), func() -> void: _res(s.decline_deal(id)))
		else:
			UIKit.label(v, Loc.t("phone.accepted_status"), 15, UIKit.ACCENT2)
			UIKit.button(row, Loc.t("phone.cancel"), func() -> void: _res(s.decline_deal(id)))
	# --- messages
	UIKit.clear(msgs_box)
	var msgs := s.messages.duplicate()
	msgs.reverse()
	for m in msgs.slice(0, 40):
		var t := int(m["t"])
		var mrow := UIKit.hbox(msgs_box, 10)
		var lk := PortraitFactory.look_of(String(m["from"]))
		if not lk.is_empty():
			PortraitFactory.face_control(mrow, lk, 52)
		var mbox := UIKit.vbox(mrow, 2)
		UIKit.label(mbox, "[%s %s] %s" % [Loc.t("day.short", {"d": t / 1440 + 1}), s._fmt_time(t), s.contact_name(String(m["from"]))], 14, UIKit.DIM)
		UIKit.label(mbox, GameSession.message_text(m), 16, UIKit.TEXT, 820)
	# --- contacts
	_refresh_contacts()
	# --- quests
	UIKit.clear(quests_box)
	UIKit.label(quests_box, Loc.t("phone.main_track"), 17, UIKit.ACCENT2)
	var list := s.main_quests()
	var qi := int(s.quests.get("main", 0))
	for i in list.size():
		var q: Dictionary = list[i]
		var mark := "✔" if i < qi else ("▶" if i == qi else "·")
		UIKit.label(quests_box, "%s %s" % [mark, Loc.t(String(q["text_key"]))], 16, UIKit.ACCENT if i == qi else (UIKit.DIM if i < qi else UIKit.TEXT), 880)
	UIKit.label(quests_box, Loc.t("phone.side_track"), 17, UIKit.ACCENT2)
	var side := s.active_side_quests()
	if side.is_empty():
		UIKit.label(quests_box, Loc.t("phone.no_side"), 15, UIKit.DIM)
	for q in side:
		var rw: Dictionary = q.get("reward", {})
		UIKit.label(quests_box, "▶ %s  (%s)" % [Loc.t(String(q["text_key"])), Loc.t("phone.reward", {"cash": int(rw.get("cash", 0)), "xp": int(rw.get("xp", 0))})], 16, UIKit.TEXT, 880)
	for qid in s.quests.get("side_done", []):
		for q in Game.db.quests.get("side", []):
			if String(q["id"]) == String(qid):
				UIKit.label(quests_box, "✔ " + Loc.t(String(q["text_key"])), 15, UIKit.DIM, 880)
	UIKit.label(quests_box, Loc.t("phone.rank", {"rank": Loc.t(String(Game.db.ranks[s.rank]["name_key"])), "xp": s.xp}), 16, UIKit.ACCENT2)
	_refresh_recipes()
	_refresh_supplier()
	_refresh_staff()
	_refresh_dealers()
	_refresh_rep()
	_refresh_app()
	# --- finance
	UIKit.clear(finance_box)
	var w := s.wallet
	UIKit.label(finance_box, Loc.t("phone.fin_summary", {"cash": w.cash, "earned": w.total_earned, "spent": w.total_spent, "debt": s.debt}), 17, UIKit.TEXT, 880)
	UIKit.label(finance_box, Loc.t("phone.bank_line", {"bank": w.bank, "left": maxi(0, s.deposit_limit() - s.deposited_today())}), 17, UIKit.ACCENT, 880)
	UIKit.label(finance_box, Loc.t("phone.fin_today"), 17, UIKit.ACCENT)
	var today := w.summary_by_category(s.clock.day())
	if today.is_empty():
		UIKit.label(finance_box, "—", 15)
	for cat in today:
		UIKit.label(finance_box, "%s: %+d $" % [Loc.t("cat." + String(cat)), int(today[cat])], 15)
	UIKit.label(finance_box, Loc.t("phone.fin_rent", {"rent": GameSession.RENT_PER_DAY}), 14, UIKit.DIM)

func _refresh_rep() -> void:
	UIKit.clear(rep_box)
	var s := Game.session
	var row := HFlowContainer.new()
	row.add_theme_constant_override("h_separation", 18)
	rep_box.add_child(row)
	UIKit.label(row, Loc.t("phone.rep_title") + ":", 16, UIKit.ACCENT2)
	for dist in Game.db.districts:
		var col := UIKit.ACCENT if s.player_district == dist else UIKit.TEXT
		UIKit.label(row, Loc.t("phone.rep_line", {"district": Loc.t(String(Game.db.districts[dist]["name_key"])), "tier": Loc.t("rep.tier%d" % s.rep_tier(dist)),
			"rep": int(s.rep_of(dist)), "mult": "%.2f" % s.rep_price_mult(dist)}), 15, col)
	UIKit.label(rep_box, Loc.t("phone.rep_help"), 13, UIKit.DIM, 900)

func _refresh_contacts() -> void:
	if graph == null:
		UIKit.clear(contacts_box)
		_tabs_row = UIKit.hbox(contacts_box, 6)
		var row := UIKit.hbox(contacts_box, 12)
		graph = ContactsGraph.new()
		graph.custom_minimum_size = Vector2(620, 480)
		row.add_child(graph)
		var dp := UIKit.panel(row, Vector2(360, 480))
		contact_detail = UIKit.vbox(dp, 7)
		graph.selected.connect(func(_id: String) -> void: _show_contact())
		_contact_tabs()
	graph._layout()
	_show_contact()

var _tabs_row: HBoxContainer

func _contact_tabs() -> void:
	UIKit.clear(_tabs_row)
	for d: String in [""] + Game.db.districts.keys():
		var b := UIKit.button(_tabs_row, Loc.t("rel.all") if d == "" else Loc.t(String(Game.db.districts[d]["name_key"])), func() -> void: show_district(d))
		if d == graph.district:
			b.add_theme_color_override("font_color", UIKit.ACCENT)

func show_district(d: String) -> void:
	graph.district = d
	graph.current = ""
	graph._layout()
	_contact_tabs()
	_show_contact()

func _show_contact() -> void:
	UIKit.clear(contact_detail)
	var s := Game.session
	var id := graph.current
	var w := 325.0
	if id == "":
		return
	var cs: CustomerState = s.customers.get(id)
	if cs != null and not cs.unlocked:
		UIKit.label(contact_detail, Loc.t("phone.locked_title"), 22, UIKit.DIM)
		UIKit.label(contact_detail, _unlock_hint(id), 16, UIKit.TEXT, w)
		return
	var top := UIKit.hbox(contact_detail, 10)
	var look := PortraitFactory.look_of(id)
	if not look.is_empty() and DisplayServer.get_name() != "headless":
		top.add_child(HeadView.new(look, Vector2(112, 124)))
	var who := UIKit.vbox(top, 3)
	UIKit.label(who, s.contact_name(id), 21, UIKit.ACCENT, 200)
	if cs == null:
		UIKit.label(contact_detail, Loc.t("contact.%s.desc" % id), 16, UIKit.TEXT, w)
		return
	var d: Dictionary = Game.db.customers[id]
	UIKit.label(who, Loc.t(String(d["bio_key"])), 13, UIKit.DIM, 200)
	UIKit.label(contact_detail, Loc.t("phone.where_now", {"place": Loc.t("spot." + s.customer_place(id))}), 14, UIKit.TEXT, w)
	var rr := UIKit.hbox(contact_detail, 8)
	UIKit.label(rr, Loc.t("rel.title") + ":", 16)
	UIKit.label(rr, MeterBar.rel_word(cs.trust), 16, MeterBar.rel_color(cs.trust))
	MeterBar.make(contact_detail, cs.trust, Color.TRANSPARENT, w)
	UIKit.label(contact_detail, Loc.t("rel.addiction", {"p": int(round(cs.addiction * 100.0))}), 16)
	MeterBar.make(contact_detail, cs.addiction, Color("d8568c"), w)
	var q := int(d["min_quality"])
	var lvl := 0 if q < 25 else (1 if q < 40 else (2 if q < 55 else 3))
	var st := UIKit.hbox(contact_detail, 8)
	UIKit.label(st, Loc.t("rel.standards") + ":", 16)
	var star := Control.new()
	star.custom_minimum_size = Vector2(22, 22)
	st.add_child(star)
	var sc: Color = [Color("9aa0a8"), Color("74c46a"), Color("5aa8ee"), Color("e2a63a")][lvl]
	star.draw.connect(func() -> void: star.draw_colored_polygon(ProductApp.star_points(Vector2(11, 13), 11), sc))
	UIKit.label(st, Loc.t("std.%d" % lvl), 16, sc)
	UIKit.label(contact_detail, Loc.t("rel.fav_fx") + ":", 16)
	for e in d.get("likes_effects", []):
		var fx: Dictionary = Game.db.effects.get(String(e), {})
		UIKit.label(contact_detail, "  • " + Loc.t(String(fx.get("name_key", e))), 15, Color(String(fx.get("color", "#ffffff"))))
	UIKit.label(contact_detail, Loc.t("phone.contact_stats", {"trust": int(cs.trust * 100), "grade": Game.db.grade_text(String((d.get("families", ["lumen"]) as Array)[0]), q),
		"from": int(d["active_from"]), "to": int(d["active_to"]), "done": cs.deals_done, "missed": cs.deals_missed,
		"branded": Loc.t("ui.yes") if bool(d.get("likes_branded", false)) else Loc.t("ui.no")}), 13, UIKit.DIM, w)

func _unlock_hint(id: String) -> String:
	var s := Game.session
	var u := String(Game.db.customers[id].get("unlock", ""))
	if u.begins_with("referral:"):
		return Loc.t("phone.unlock.referral", {"name": s.contact_name(u.substr(9))})
	if u.begins_with("rank_"):
		return Loc.t("phone.unlock.rank", {"rank": Loc.t(String(Game.db.ranks[int(u.substr(5))]["name_key"]))})
	if u.begins_with("equip_"):
		var sid := u.substr(6) + "_basic"
		var nm := Loc.t(String(Game.db.stations[sid]["name_key"])) if Game.db.stations.has(sid) else u.substr(6)
		return Loc.t("phone.unlock.equip", {"name": nm})
	if u.begins_with("rep:"):
		var parts := u.split(":")
		return Loc.t("phone.unlock.rep", {"district": Loc.t(String(Game.db.districts.get(parts[1], {}).get("name_key", parts[1]))), "n": parts[2]})
	if u.begins_with("property_"):
		return Loc.t("phone.unlock.property", {"name": Loc.t("property." + u.substr(9))})
	if u == "" and bool(Game.db.customers[id].get("sample", false)):
		return Loc.t("phone.unlock.sample")
	return Loc.t("phone.unlock.quest", {"quest": Loc.t("quest." + u)})

func _refresh_staff() -> void:
	UIKit.clear(staff_box)
	var s := Game.session
	UIKit.label(staff_box, Loc.t("phone.staff_help"), 14, UIKit.DIM, 900)
	UIKit.label(staff_box, Loc.t("phone.staff_team"), 18, UIKit.ACCENT2)
	for wid in s.staff:
		var wd: Dictionary = Game.db.workers[wid]
		var w: Dictionary = s.staff[wid]
		var p := UIKit.panel(staff_box)
		var row := UIKit.hbox(p, 10)
		PortraitFactory.face_control(row, wd.get("look", {}), 72)
		var v := UIKit.vbox(row, 4)
		v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		UIKit.label(v, "%s — %s" % [String(wd["name"]), Loc.t(String(w["status"]))], 17, UIKit.ACCENT)
		var id := String(wid)
		var role := String(w.get("role", "produce"))
		var rrow := UIKit.hbox(v, 6)
		var roles: Array = []
		for r in GameSession.ROLES:
			roles.append([String(r), Loc.t("role." + String(r))])
		var role_pick := _pick(rrow, Loc.t("phone.staff_role"), roles, role)
		var so_all: Array = []
		for sid in s.storages:
			so_all.append([String(sid), storage_name(String(sid))])
		if role == "transport":
			var from_opts: Array = [["@outputs", Loc.t("phone.outputs")]] + so_all
			var from_pick := _pick(rrow, Loc.t("phone.staff_from"), from_opts, String(w.get("from", "")))
			var to_pick := _pick(rrow, Loc.t("phone.staff_to"), so_all, String(w.get("to", "")))
			var apply_t := func() -> void:
				if from_pick.selected < 0 or to_pick.selected < 0:
					return
				_res(s.assign_role(id, "transport", String(from_pick.get_item_metadata(from_pick.selected)), String(to_pick.get_item_metadata(to_pick.selected))))
				refresh()
			from_pick.item_selected.connect(func(_i: int) -> void: apply_t.call())
			to_pick.item_selected.connect(func(_i: int) -> void: apply_t.call())
			UIKit.label(v, Loc.t("phone.staff_moved", {"n": int(w.get("moved", 0))}), 14, UIKit.DIM)
		role_pick.item_selected.connect(func(i: int) -> void:
			var nr := String(role_pick.get_item_metadata(i))
			if nr == "transport":
				# sensible default route: finished goods to the first storage
				_res(s.assign_role(id, nr, "@outputs", String(w.get("storage", "room_shelf"))))
			else:
				_res(s.assign_role(id, nr))
			refresh())
		if role != "produce":
			UIKit.button(v, Loc.t("phone.staff_fire"), func() -> void:
				_res(s.fire(id))
				refresh(), 140).size_flags_horizontal = Control.SIZE_SHRINK_END
			continue
		var sel := UIKit.hbox(v, 6)
		var st_pick := _pick(sel, Loc.t("phone.staff_station"), _station_options(), String(w["station"]))
		var rc_opts := _recipe_options(String(w["station"]))
		var rc_pick := _pick(sel, Loc.t("phone.staff_recipe"), rc_opts, String(w["recipe"]))
		var so_pick := _pick(sel, Loc.t("phone.staff_storage"), so_all, String(w["storage"]))
		var apply := func() -> void:
			var st_id := String(st_pick.get_item_metadata(st_pick.selected)) if st_pick.selected >= 0 else ""
			var rc_id := String(rc_pick.get_item_metadata(rc_pick.selected)) if rc_pick.selected >= 0 else ""
			if st_id != String(s.staff[id]["station"]):
				rc_id = ""
			var so_id := String(so_pick.get_item_metadata(so_pick.selected)) if so_pick.selected >= 0 else "room_shelf"
			_res(s.assign(id, st_id, rc_id, so_id))
			refresh()
		st_pick.item_selected.connect(func(_i: int) -> void: apply.call())
		rc_pick.item_selected.connect(func(_i: int) -> void: apply.call())
		so_pick.item_selected.connect(func(_i: int) -> void: apply.call())
		UIKit.button(v, Loc.t("phone.staff_fire"), func() -> void:
			_res(s.fire(id))
			refresh(), 140).size_flags_horizontal = Control.SIZE_SHRINK_END
	UIKit.label(staff_box, Loc.t("phone.staff_candidates"), 18, UIKit.ACCENT2)
	for wid in Game.db.workers:
		if s.staff.has(wid):
			continue
		var wd: Dictionary = Game.db.workers[wid]
		var row := UIKit.hbox(staff_box, 10)
		PortraitFactory.face_control(row, wd.get("look", {}), 72)
		var v := UIKit.vbox(row, 2)
		v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		UIKit.label(v, String(wd["name"]) + " — " + Loc.t(String(wd["bio_key"])), 16, UIKit.TEXT, 560)
		UIKit.label(v, Loc.t("phone.staff_line", {"wage": int(wd["wage"]), "q": int(wd["quality_bonus"]), "i": int(wd["interval"])}), 14, UIKit.DIM)
		var id := String(wid)
		if s.rank < int(wd.get("min_rank", 0)):
			UIKit.label(row, Loc.t("ui.rank_needed", {"rank": Loc.t(String(Game.db.ranks[int(wd["min_rank"])]["name_key"]))}), 15, UIKit.DIM)
		else:
			UIKit.button(row, Loc.t("phone.staff_hire", {"wage": int(wd["wage"])}), func() -> void:
				_res(s.hire(id))
				refresh(), 200)

## Dealer management: switch between dealers, see their cash, cut and
## stock, and assign up to 8 customers each.
func _refresh_dealers() -> void:
	UIKit.clear(dealers_box)
	var s := Game.session
	var ids: Array = Game.db.dealers.keys()
	if ids.is_empty():
		return
	dealer_idx = wrapi(dealer_idx, 0, ids.size())
	var did := String(ids[dealer_idx])
	var dd: Dictionary = Game.db.dealers[did]
	UIKit.label(dealers_box, Loc.t("phone.dealers_title"), 20, UIKit.ACCENT)
	var nav_row := UIKit.hbox(dealers_box, 10)
	UIKit.button(nav_row, "<", func() -> void:
		dealer_idx -= 1
		Sfx.play(self, "click")
		_refresh_dealers(), 50)
	PortraitFactory.face_control(nav_row, dd.get("look", {}), 72)
	var nv := UIKit.vbox(nav_row, 2)
	nv.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	UIKit.label(nv, String(dd["name"]), 22, UIKit.TEXT)
	UIKit.label(nv, Loc.t("phone.dealer_pick", {"n": dealer_idx + 1, "total": ids.size()}), 14, UIKit.DIM)
	UIKit.button(nav_row, ">", func() -> void:
		dealer_idx += 1
		Sfx.play(self, "click")
		_refresh_dealers(), 50)
	UIKit.label(dealers_box, Loc.t("phone.dealer_where", {"where": Loc.t("place." + did)}), 15, UIKit.DIM, 900)
	if not s.dealers.has(did):
		if s.rank < int(dd.get("min_rank", 0)):
			UIKit.label(dealers_box, Loc.t("ui.rank_needed", {"rank": Loc.t(String(Game.db.ranks[int(dd["min_rank"])]["name_key"]))}), 16, UIKit.DIM)
		UIKit.button(dealers_box, Loc.t("phone.dealer_hire", {"cost": int(dd.get("hire_cost", 0)), "rank": int(dd.get("min_rank", 0))}), func() -> void:
			_res(s.hire_dealer(did)), 360)
		return
	var dl: Dictionary = s.dealers[did]
	var stats := UIKit.hbox(dealers_box, 30)
	UIKit.label(stats, "%s: %d $" % [Loc.t("phone.dealer_cash"), int(dl["cash"])], 18, UIKit.ACCENT)
	UIKit.label(stats, "%s: %d %%" % [Loc.t("phone.dealer_cut"), int(round(float(dd.get("cut", 0.2)) * 100.0))], 18, UIKit.TEXT)
	UIKit.label(dealers_box, Loc.t("phone.dealer_collect"), 13, UIKit.DIM)
	UIKit.label(dealers_box, Loc.t("phone.dealer_inv"), 17, UIKit.ACCENT2)
	var inv: Inventory = dl["inv"]
	var stock: Array = []
	for i in inv.size():
		var st := inv.get_slot(i)
		if st != null:
			stock.append("%d× %s" % [st.qty, Loc.t(String(Game.db.item(st.id).get("name_key", st.id)))])
	UIKit.label(dealers_box, ", ".join(stock) if not stock.is_empty() else Loc.t("phone.dealer_inv_empty"), 15, UIKit.TEXT, 900)
	var custs: Array = dl["customers"]
	var mx := int(dd.get("max_customers", 8))
	UIKit.label(dealers_box, Loc.t("phone.dealer_customers", {"n": custs.size(), "max": mx}), 17, UIKit.ACCENT2)
	var grid := GridContainer.new()
	grid.columns = 2
	grid.add_theme_constant_override("h_separation", 16)
	dealers_box.add_child(grid)
	for cid in custs:
		var row := UIKit.hbox(grid, 6)
		UIKit.label(row, s.contact_name(String(cid)), 16, UIKit.TEXT).custom_minimum_size = Vector2(300, 0)
		var c := String(cid)
		UIKit.button(row, "X", func() -> void: _res(s.dealer_unassign(did, c)), 40)
	if custs.size() < mx:
		var opts: Array = [["", Loc.t("phone.dealer_assign")]]
		for cid in s.customers:
			if (s.customers[cid] as CustomerState).unlocked and s.dealer_of(String(cid)) == "":
				opts.append([String(cid), s.contact_name(String(cid))])
		if opts.size() == 1:
			UIKit.label(dealers_box, Loc.t("phone.dealer_none"), 15, UIKit.DIM)
		else:
			var row := UIKit.hbox(dealers_box, 6)
			var ob := _pick(row, "", opts, "")
			ob.custom_minimum_size = Vector2(320, 0)
			ob.item_selected.connect(func(i: int) -> void:
				var c := String(ob.get_item_metadata(i))
				if c != "":
					_res(s.dealer_assign(did, c)))

func _pick(parent: Node, caption: String, options: Array, current: String) -> OptionButton:
	UIKit.label(parent, caption, 14, UIKit.DIM)
	var ob := OptionButton.new()
	ob.custom_minimum_size = Vector2(160, 0)
	ob.clip_text = true
	ob.add_theme_font_size_override("font_size", 14)
	for i in options.size():
		ob.add_item(String(options[i][1]))
		ob.set_item_metadata(i, String(options[i][0]))
		if String(options[i][0]) == current:
			ob.select(i)
	parent.add_child(ob)
	return ob

## Display name of a storage; furniture shelves are numbered.
static func storage_name(uid: String) -> String:
	var s := Game.session
	if s.furniture.has(uid):
		return "%s %s" % [Loc.t(String(Game.db.furniture[String(s.furniture[uid]["id"])]["name_key"])), uid.substr(1)]
	return Loc.t("storage." + uid)

func _station_options() -> Array:
	var out: Array = [["", Loc.t("phone.staff_none")]]
	for uid in Game.session.stations:
		var st: Station = Game.session.stations[uid]
		out.append([String(uid), Loc.t(String(st.definition().get("name_key", uid)))])
	return out

func _recipe_options(station_uid: String) -> Array:
	var out: Array = [["", Loc.t("phone.staff_none")]]
	var st: Station = Game.session.stations.get(station_uid)
	if st != null:
		for rid in st.recipes():
			out.append([String(rid), Loc.t(String(Game.db.recipes[rid]["name_key"]))])
	return out

func _refresh_recipes() -> void:
	var s := Game.session
	UIKit.clear(recipes_box)
	UIKit.label(recipes_box, Loc.t("phone.additives"), 17, UIKit.ACCENT2)
	for id in Game.db.items:
		var it: Dictionary = Game.db.items[id]
		if String(it.get("category", "")) == "additive" and not bool(it.get("flavor", false)):
			UIKit.label(recipes_box, "%s → %s" % [Game.db.item_name(id), Effects.display(Game.db, String(it["effect"]))], 15, UIKit.TEXT)
	UIKit.label(recipes_box, Loc.t("phone.recipes_hint"), 14, UIKit.DIM, 880)
	_effect_book()
	# flavours: which ones you have tasted so far (in any liquid or vape)
	var tasted: Array = []
	for fam in ["vape", "haze"]:
		for v in s.discovered.get(fam, []):
			for tag in Effects.tags(String(v)):
				if tag in Game.db.flavor_tags() and not (tag in tasted):
					tasted.append(tag)
	var all_flavors: Array = Game.db.flavor_tags()
	UIKit.label(recipes_box, Loc.t("phone.flavors", {"n": tasted.size(), "total": all_flavors.size()}), 17, UIKit.ACCENT2)
	UIKit.label(recipes_box, Loc.t("phone.flavors_hint"), 14, UIKit.DIM, 880)
	var fl := HFlowContainer.new()
	fl.add_theme_constant_override("h_separation", 8)
	fl.add_theme_constant_override("v_separation", 6)
	recipes_box.add_child(fl)
	for tag in all_flavors:
		var known: bool = tag in tasted
		var fx: Dictionary = Game.db.effects[tag]
		var chip := PanelContainer.new()
		var sb := StyleBoxFlat.new()
		sb.bg_color = Color(String(fx["color"])).darkened(0.55) if known else Color(0.12, 0.12, 0.15)
		sb.border_color = Color(String(fx["color"])) if known else Color(0.3, 0.3, 0.35)
		sb.set_border_width_all(2)
		sb.set_corner_radius_all(6)
		sb.content_margin_left = 10
		sb.content_margin_right = 10
		sb.content_margin_top = 4
		sb.content_margin_bottom = 4
		chip.add_theme_stylebox_override("panel", sb)
		fl.add_child(chip)
		var txt := "%s ×%.2f" % [Loc.t(String(fx["name_key"])), float(fx["mult"])] if known else "? ? ?"
		UIKit.label(chip, txt, 15, UIKit.TEXT if known else UIKit.DIM)
	for fam in ["lumen", "pulse", "haze", "vape", "shroom", "coke", "meth", "mdma", "xtc", "keta", "c2b", "pill", "smoke"]:
		UIKit.label(recipes_box, Loc.t("family." + fam), 17, UIKit.ACCENT2)
		var found: Array = s.discovered.get(fam, [])
		if found.is_empty():
			UIKit.label(recipes_box, Loc.t("phone.nothing_found"), 15, UIKit.DIM)
		for v in found:
			var name := Loc.t("phone.plain") if String(v) == "" else Effects.display(Game.db, String(v))
			UIKit.label(recipes_box, "• %s  ×%.2f" % [name, Effects.value_mult(Game.db, String(v))], 15, UIKit.TEXT, 880)

## Every effect found so far with its worth and the ways you know to get it.
func _effect_book() -> void:
	var s := Game.session
	var found := Effects.found(Game.db, s.discovered).filter(func(e: String) -> bool: return not bool(Game.db.effects[e].get("flavor", false)))
	var total := Game.db.effects.size() - Game.db.flavor_tags().size()
	UIKit.label(recipes_box, Loc.t("phone.effects", {"n": found.size(), "total": total}), 17, UIKit.ACCENT2)
	UIKit.label(recipes_box, Loc.t("phone.effects_hint", {"max": Game.db.effect_max_tags}), 14, UIKit.DIM, 880)
	if found.is_empty():
		return
	var grid := GridContainer.new()
	grid.columns = 2
	grid.add_theme_constant_override("h_separation", 24)
	recipes_box.add_child(grid)
	for e: String in found:
		var fx: Dictionary = Game.db.effects[e]
		UIKit.label(grid, "• %s  ×%.2f" % [Loc.t(String(fx["name_key"])), float(fx["mult"])], 15, Color(String(fx["color"])))
		UIKit.label(grid, _effect_ways(e, found), 14, UIKit.DIM, 600)

func _effect_ways(e: String, found: Array) -> String:
	var ways: Array = []
	for id: String in Game.db.items:
		var add := Game.db.additive_effect(id)
		if not Game.db.is_additive(id) or not add in found:
			continue
		if add == e:
			ways.append(Game.db.item_name(id))
		for from: String in Game.db.effect_changes.get(add, {}):
			if from in found and Game.db.effect_change(add, from) == e:
				ways.append(Loc.t("phone.effect_way", {"from": Effects.display(Game.db, from), "item": Game.db.item_name(id)}))
	return " / ".join(ways)

func _refresh_supplier() -> void:
	var s := Game.session
	UIKit.clear(supplier_box)
	var sd := s.shop_def(SUPPLIER)
	if s.rank < int(sd.get("min_rank", 0)):
		UIKit.label(supplier_box, Loc.t("phone.supplier_locked", {"rank": Loc.t(String(Game.db.ranks[int(sd.get("min_rank", 0))]["name_key"]))}), 16, UIKit.DIM, 880)
		return
	UIKit.label(supplier_box, Loc.t("phone.supplier_info", {"min": int(sd.get("min_order", 0)), "h": int(sd.get("delivery_minutes", 120)) / 60}), 15, UIKit.TEXT, 880)
	var total := 0
	for e in sd.get("items", []):
		var id := String(e["item"])
		var locked := s.rank < int(e.get("min_rank", 0))
		var row := UIKit.hbox(supplier_box)
		var q := int(order.get(id, 0))
		total += q * int(e["price"])
		var l := UIKit.label(row, "%s  $%d" % [Game.db.item_name(id), int(e["price"])], 16, UIKit.DIM if locked else UIKit.TEXT)
		l.custom_minimum_size.x = 300
		if locked:
			UIKit.label(row, Loc.t("err.rank_locked"), 14, UIKit.DIM)
			continue
		UIKit.button(row, "−5", func() -> void: _cart(id, -5))
		UIKit.button(row, "−1", func() -> void: _cart(id, -1))
		UIKit.label(row, "%d" % q, 16, UIKit.ACCENT).custom_minimum_size.x = 40
		UIKit.button(row, "+1", func() -> void: _cart(id, 1))
		UIKit.button(row, "+5", func() -> void: _cart(id, 5))
	var brow := UIKit.hbox(supplier_box)
	UIKit.label(brow, Loc.t("phone.order_total", {"total": total}), 17, UIKit.ACCENT)
	UIKit.button(brow, Loc.t("phone.order_send"), func() -> void:
		var r := s.place_order(SUPPLIER, order)
		if r["ok"]:
			order = {}
		_res(r))
	UIKit.label(supplier_box, Loc.t("phone.orders"), 17, UIKit.ACCENT2)
	if s.orders.is_empty():
		UIKit.label(supplier_box, "—", 15, UIKit.DIM)
	for i in range(s.orders.size() - 1, maxi(-1, s.orders.size() - 8), -1):
		var o: Dictionary = s.orders[i]
		UIKit.label(supplier_box, Loc.t("phone.order_line", {"id": int(o["id"]), "cost": int(o["cost"]), "t": s._fmt_time(int(o["ready_at"])),
			"status": Loc.t("order." + String(o["status"]))}), 15, UIKit.TEXT, 880)

func _cart(id: String, d: int) -> void:
	order[id] = maxi(0, int(order.get(id, 0)) + d)
	if int(order[id]) == 0:
		order.erase(id)
	Sfx.play(self, "click")
	_refresh_supplier()

func _res(r: Dictionary) -> void:
	if not r["ok"]:
		Sfx.play(self, "error")
		Game.session.toast.emit(Loc.t(String(r["err"])))
	else:
		Sfx.play(self, "click")
	refresh()
