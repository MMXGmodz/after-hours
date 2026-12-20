class_name PhonePanel
extends ModalPanel
## In-game phone: messages, deals, contacts, tasks, finances.

var tabs: TabContainer
var deals_box: VBoxContainer
var msgs_box: VBoxContainer
var contacts_box: VBoxContainer
var quests_box: VBoxContainer
var finance_box: VBoxContainer

func setup() -> void:
	build_frame(Loc.t("phone.title"), Vector2(820, 640))
	tabs = TabContainer.new()
	tabs.custom_minimum_size = Vector2(780, 540)
	tabs.theme = UIKit.theme()
	body.add_child(tabs)
	deals_box = _tab(Loc.t("phone.deals"))
	msgs_box = _tab(Loc.t("phone.messages"))
	contacts_box = _tab(Loc.t("phone.contacts"))
	quests_box = _tab(Loc.t("phone.tasks"))
	finance_box = _tab(Loc.t("phone.finance"))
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
	var open := s.open_deals()
	if open.is_empty():
		UIKit.label(deals_box, Loc.t("phone.no_deals"), 16, UIKit.DIM, 720)
	for x in open:
		var p := UIKit.panel(deals_box)
		var v := UIKit.vbox(p, 4)
		UIKit.label(v, "%s — %d× @ $%d = $%d" % [s.contact_name(x.customer), x.qty, x.price, x.total()], 18, UIKit.ACCENT)
		UIKit.label(v, Loc.t("phone.deal_detail", {"grade": Loc.t(DataDB.quality_grade(x.min_quality)), "q": x.min_quality,
			"spot": Loc.t("spot." + x.spot), "from": s._fmt_time(x.window_start), "to": s._fmt_time(x.window_end),
			"have": s.deliverable_units(x)}), 15, UIKit.TEXT, 700)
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
		UIKit.label(msgs_box, GameSession.message_text(m), 16, UIKit.TEXT, 720)
	# --- contacts
	UIKit.clear(contacts_box)
	UIKit.label(contacts_box, "Mara — " + Loc.t("contact.mara.desc"), 16, UIKit.TEXT, 720)
	for cid in s.customers:
		var c: CustomerState = s.customers[cid]
		if not c.unlocked:
			continue
		var d: Dictionary = Game.db.customers[cid]
		UIKit.label(contacts_box, "%s — %s" % [String(d["name"]), Loc.t(String(d["bio_key"]))], 17, UIKit.ACCENT)
		UIKit.label(contacts_box, Loc.t("phone.contact_stats", {"trust": int(c.trust * 100), "grade": Loc.t(DataDB.quality_grade(int(d["min_quality"]))),
			"from": int(d["active_from"]), "to": int(d["active_to"]), "done": c.deals_done, "missed": c.deals_missed,
			"branded": Loc.t("ui.yes") if bool(d.get("likes_branded", false)) else Loc.t("ui.no")}), 15, UIKit.TEXT, 720)
	# --- quests
	UIKit.clear(quests_box)
	var list: Array = Game.db.quests.get("tutorial", [])
	for i in list.size():
		var q: Dictionary = list[i]
		var mark := "✔" if i < s.quest_index else ("▶" if i == s.quest_index else "·")
		UIKit.label(quests_box, "%s %s" % [mark, Loc.t(String(q["text_key"]))], 16, UIKit.ACCENT if i == s.quest_index else UIKit.TEXT, 720)
	UIKit.label(quests_box, Loc.t("phone.rank", {"rank": Loc.t(String(Game.db.ranks[s.rank]["name_key"])), "xp": s.xp}), 16, UIKit.ACCENT2)
	# --- finance
	UIKit.clear(finance_box)
	var w := s.wallet
	UIKit.label(finance_box, Loc.t("phone.fin_summary", {"cash": w.cash, "earned": w.total_earned, "spent": w.total_spent, "debt": s.debt}), 17, UIKit.TEXT, 720)
	UIKit.label(finance_box, Loc.t("phone.fin_today"), 17, UIKit.ACCENT)
	var today := w.summary_by_category(s.clock.day())
	if today.is_empty():
		UIKit.label(finance_box, "—", 15)
	for cat in today:
		UIKit.label(finance_box, "%s: %+d $" % [Loc.t("cat." + String(cat)), int(today[cat])], 15)
	UIKit.label(finance_box, Loc.t("phone.fin_rent", {"rent": GameSession.RENT_PER_DAY}), 14, UIKit.DIM)

func _res(r: Dictionary) -> void:
	if not r["ok"]:
		Sfx.play(self, "error")
		Game.session.toast.emit(Loc.t(String(r["err"])))
	else:
		Sfx.play(self, "click")
	refresh()
