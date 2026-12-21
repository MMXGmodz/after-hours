class_name PhonePanel
extends ModalPanel
## In-game phone: deals, messages, contacts, tasks, map, recipe book,
## supplier app, finances.

var tabs: TabContainer
var deals_box: VBoxContainer
var msgs_box: VBoxContainer
var contacts_box: VBoxContainer
var quests_box: VBoxContainer
var finance_box: VBoxContainer
var map_box: VBoxContainer
var recipes_box: VBoxContainer
var supplier_box: VBoxContainer
var order: Dictionary = {}  # item -> qty in the supplier cart
const SUPPLIER := "vex"

func setup() -> void:
	build_frame(Loc.t("phone.title"), Vector2(980, 660))
	tabs = TabContainer.new()
	tabs.custom_minimum_size = Vector2(940, 560)
	tabs.theme = UIKit.theme()
	body.add_child(tabs)
	deals_box = _tab(Loc.t("phone.deals"))
	msgs_box = _tab(Loc.t("phone.messages"))
	contacts_box = _tab(Loc.t("phone.contacts"))
	quests_box = _tab(Loc.t("phone.tasks"))
	map_box = _tab(Loc.t("phone.map"))
	recipes_box = _tab(Loc.t("phone.recipes"))
	supplier_box = _tab(Loc.t("phone.supplier"))
	finance_box = _tab(Loc.t("phone.finance"))
	var mv := MapView.new()
	mv.world = root_ui.world if root_ui != null else null
	map_box.add_child(mv)
	UIKit.label(map_box, Loc.t("phone.map_legend"), 14, UIKit.DIM, 900)
	Game.session.orders_changed.connect(refresh)
	Game.session.deals_changed.connect(refresh)
	Game.session.message_received.connect(func(_m: Dictionary) -> void: refresh())
	refresh()
	tabs.get_tab_bar().grab_focus()

func _tab(title_text: String) -> VBoxContainer:
	var sc := ScrollContainer.new()
	sc.name = title_text
	tabs.add_child(sc)
	var v := UIKit.vbox(sc, 8)
	v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	return v

func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("phone"):
		get_viewport().set_input_as_handled()
		close()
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
		var what := Loc.t("family." + x.family)
		if x.req_effect != "":
			what += " · " + Effects.display(Game.db, x.req_effect)
		UIKit.label(v, "%s — %d× %s @ $%d = $%d" % [s.contact_name(x.customer), x.qty, what, x.price, x.total()], 18, UIKit.ACCENT, 880)
		UIKit.label(v, Loc.t("phone.deal_detail", {"grade": Loc.t(DataDB.quality_grade(x.min_quality)), "q": x.min_quality,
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
		UIKit.label(msgs_box, "[%s %s] %s" % [Loc.t("day.short", {"d": t / 1440 + 1}), s._fmt_time(t), s.contact_name(String(m["from"]))], 14, UIKit.DIM)
		UIKit.label(msgs_box, GameSession.message_text(m), 16, UIKit.TEXT, 880)
	# --- contacts
	UIKit.clear(contacts_box)
	UIKit.label(contacts_box, "Mara — " + Loc.t("contact.mara.desc"), 16, UIKit.TEXT, 880)
	for cid in s.customers:
		var c: CustomerState = s.customers[cid]
		if not c.unlocked:
			continue
		var d: Dictionary = Game.db.customers[cid]
		UIKit.label(contacts_box, "%s — %s" % [String(d["name"]), Loc.t(String(d["bio_key"]))], 17, UIKit.ACCENT)
		UIKit.label(contacts_box, Loc.t("phone.contact_stats", {"trust": int(c.trust * 100), "grade": Loc.t(DataDB.quality_grade(int(d["min_quality"]))),
			"from": int(d["active_from"]), "to": int(d["active_to"]), "done": c.deals_done, "missed": c.deals_missed,
			"branded": Loc.t("ui.yes") if bool(d.get("likes_branded", false)) else Loc.t("ui.no")}), 15, UIKit.TEXT, 880)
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
	# --- finance
	UIKit.clear(finance_box)
	var w := s.wallet
	UIKit.label(finance_box, Loc.t("phone.fin_summary", {"cash": w.cash, "earned": w.total_earned, "spent": w.total_spent, "debt": s.debt}), 17, UIKit.TEXT, 880)
	UIKit.label(finance_box, Loc.t("phone.fin_today"), 17, UIKit.ACCENT)
	var today := w.summary_by_category(s.clock.day())
	if today.is_empty():
		UIKit.label(finance_box, "—", 15)
	for cat in today:
		UIKit.label(finance_box, "%s: %+d $" % [Loc.t("cat." + String(cat)), int(today[cat])], 15)
	UIKit.label(finance_box, Loc.t("phone.fin_rent", {"rent": GameSession.RENT_PER_DAY}), 14, UIKit.DIM)

func _refresh_recipes() -> void:
	var s := Game.session
	UIKit.clear(recipes_box)
	UIKit.label(recipes_box, Loc.t("phone.additives"), 17, UIKit.ACCENT2)
	for id in Game.db.items:
		var it: Dictionary = Game.db.items[id]
		if String(it.get("category", "")) == "additive":
			UIKit.label(recipes_box, "%s → %s" % [Game.db.item_name(id), Effects.display(Game.db, String(it["effect"]))], 15, UIKit.TEXT)
	UIKit.label(recipes_box, Loc.t("phone.recipes_hint"), 14, UIKit.DIM, 880)
	for fam in ["lumen", "pulse"]:
		UIKit.label(recipes_box, Loc.t("family." + fam), 17, UIKit.ACCENT2)
		var found: Array = s.discovered.get(fam, [])
		if found.is_empty():
			UIKit.label(recipes_box, Loc.t("phone.nothing_found"), 15, UIKit.DIM)
		for v in found:
			var name := Loc.t("phone.plain") if String(v) == "" else Effects.display(Game.db, String(v))
			UIKit.label(recipes_box, "• %s  ×%.2f" % [name, Effects.value_mult(Game.db, String(v))], 15, UIKit.TEXT)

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
