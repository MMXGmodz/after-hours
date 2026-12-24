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
	staff_box = _tab(Loc.t("phone.staff"))
	dealers_box = _tab(Loc.t("phone.tab_dealers"))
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
	refresh()
	tabs.get_tab_bar().grab_focus()

## Weather now and for the next twelve hours.
func _forecast() -> void:
	var s := Game.session
	var row := UIKit.hbox(map_box, 14)
	UIKit.label(row, Loc.t("phone.weather") + ":", 16, UIKit.ACCENT2)
	for e in s.weather.forecast(s.clock.total_minutes, 5):
		var now: bool = int(e[0]) <= s.clock.total_minutes
		UIKit.label(row, ("%s %s" % ["▶" if now else "%02d:00" % ((int(e[0]) / 60) % 24), Loc.t("weather." + String(e[1]))]), 16, UIKit.ACCENT if now else UIKit.DIM)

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
		UIKit.label(msgs_box, "[%s %s] %s" % [Loc.t("day.short", {"d": t / 1440 + 1}), s._fmt_time(t), s.contact_name(String(m["from"]))], 14, UIKit.DIM)
		UIKit.label(msgs_box, GameSession.message_text(m), 16, UIKit.TEXT, 880)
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
		UIKit.label(contacts_box, Loc.t("phone.graph_help"), 14, UIKit.DIM, 900)
		var row := UIKit.hbox(contacts_box, 12)
		graph = ContactsGraph.new()
		graph.custom_minimum_size = Vector2(560, 470)
		row.add_child(graph)
		var dp := UIKit.panel(row, Vector2(350, 470))
		contact_detail = UIKit.vbox(dp, 8)
		graph.selected.connect(func(_id: String) -> void: _show_contact())
	graph._layout()
	_show_contact()

func _show_contact() -> void:
	UIKit.clear(contact_detail)
	var s := Game.session
	var id := graph.current
	var w := 320.0
	var cs: CustomerState = s.customers.get(id)
	if cs != null and not cs.unlocked:
		UIKit.label(contact_detail, Loc.t("phone.locked_title"), 22, UIKit.DIM)
		UIKit.label(contact_detail, _unlock_hint(id), 16, UIKit.TEXT, w)
		return
	UIKit.label(contact_detail, s.contact_name(id), 24, UIKit.ACCENT)
	if cs == null:
		UIKit.label(contact_detail, Loc.t("contact.%s.desc" % id), 16, UIKit.TEXT, w)
		return
	var d: Dictionary = Game.db.customers[id]
	UIKit.label(contact_detail, Loc.t(String(d["bio_key"])), 15, UIKit.DIM, w)
	var tr := UIKit.hbox(contact_detail, 8)
	UIKit.label(tr, Loc.t("phone.trust"), 15)
	var bar := ProgressBar.new()
	bar.max_value = 1.0
	bar.step = 0.01
	bar.value = cs.trust
	bar.custom_minimum_size = Vector2(200, 20)
	bar.show_percentage = false
	tr.add_child(bar)
	UIKit.label(tr, "%d %%" % int(cs.trust * 100), 15, UIKit.ACCENT)
	UIKit.label(contact_detail, Loc.t("phone.where_now", {"place": Loc.t("spot." + s.customer_place(id))}), 15, UIKit.TEXT, w)
	var likes: Array = d.get("likes_effects", [])
	if not likes.is_empty():
		var lr := UIKit.hbox(contact_detail, 6)
		UIKit.label(lr, Loc.t("phone.likes") + ":", 15)
		for e in likes:
			var fx: Dictionary = Game.db.effects.get(String(e), {})
			var chip := UIKit.label(lr, Loc.t(String(fx.get("name_key", e))), 14, Color(String(fx.get("color", "#ffffff"))))
			chip.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.9))
			chip.add_theme_constant_override("outline_size", 4)
	UIKit.label(contact_detail, Loc.t("phone.contact_stats", {"trust": int(cs.trust * 100), "grade": Game.db.grade_text(String((d.get("families", ["lumen"]) as Array)[0]), int(d["min_quality"])),
		"from": int(d["active_from"]), "to": int(d["active_to"]), "done": cs.deals_done, "missed": cs.deals_missed,
		"branded": Loc.t("ui.yes") if bool(d.get("likes_branded", false)) else Loc.t("ui.no")}), 14, UIKit.DIM, w)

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
		var face := Control.new()
		face.custom_minimum_size = Vector2(70, 70)
		row.add_child(face)
		face.draw.connect(func() -> void: _draw_face(face, wd.get("look", {})))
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
		var face := Control.new()
		face.custom_minimum_size = Vector2(56, 56)
		row.add_child(face)
		face.draw.connect(func() -> void: _draw_face(face, wd.get("look", {})))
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
	var face := Control.new()
	face.custom_minimum_size = Vector2(70, 70)
	nav_row.add_child(face)
	face.draw.connect(func() -> void: _draw_face(face, dd.get("look", {})))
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

## Same flat portrait as the contacts network.
func _draw_face(c: Control, look: Dictionary) -> void:
	ContactsGraph.portrait(c, c.size / 2.0, c.size.x * 0.42, look)

func _refresh_recipes() -> void:
	var s := Game.session
	UIKit.clear(recipes_box)
	UIKit.label(recipes_box, Loc.t("phone.additives"), 17, UIKit.ACCENT2)
	for id in Game.db.items:
		var it: Dictionary = Game.db.items[id]
		if String(it.get("category", "")) == "additive" and not bool(it.get("flavor", false)):
			UIKit.label(recipes_box, "%s → %s" % [Game.db.item_name(id), Effects.display(Game.db, String(it["effect"]))], 15, UIKit.TEXT)
	UIKit.label(recipes_box, Loc.t("phone.recipes_hint"), 14, UIKit.DIM, 880)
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
