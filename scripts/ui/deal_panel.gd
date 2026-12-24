class_name DealPanel
extends ModalPanel
## Face-to-face deal window, drawn over the world so the person stays in
## view. Two modes:
##  - offer: put up to 4 stacks into the slots, set an asking price with
##    -100/-10/-1 and +1/+10/+100, see the fair price and the success chance.
##  - complete: a phone deal handover; place the expected products in the
##    slots, the line says what the customer pays and for what.
## Your inventory sits at the bottom; click moves a whole stack, right
## click one unit. Hovering a slot shows name, grade and coloured effects.

signal finished(sold: bool, item_id: String, variant: String)

const SLOT := Vector2(118, 118)

var mode := "offer"
var npc: Node3D
var gid := ""
var deal: Deal
var party := ""
var offer: Inventory
var price := 0
var _price_touched := false
var price_label: Label
var fair_label: Label
var chance_label: Label
var pays_label: Label
var wants_label: Label
var done_btn: Button
var tip: PanelContainer
var tip_box: VBoxContainer
var _result_sold := false
var _result_item := ""
var _result_variant := ""
var cid := ""
var likes_label: Label

func setup_offer(p_npc: GroupNPC, p_party: String) -> void:
	mode = "offer"
	npc = p_npc
	gid = p_npc.gid
	party = p_party
	_build(Loc.t("deal.offer_title"), Loc.t("deal.offer_sub"))

func setup_complete(p_npc: Node3D, p_deal: Deal) -> void:
	mode = "complete"
	npc = p_npc
	deal = p_deal
	_build(Loc.t("deal.complete_title"), Loc.t("deal.complete_sub"))

## A stranger (customer marked "sample") tries one unit for free.
func setup_sample(p_npc: Node3D, p_cid: String) -> void:
	mode = "sample"
	npc = p_npc
	cid = p_cid
	var nm := Game.session.contact_name(cid)
	_build(Loc.t("sample.title"), Loc.t("sample.sub", {"name": nm}))

func _build(title_text: String, sub: String) -> void:
	offer = Inventory.new(4, Game.db)
	var dim := ColorRect.new()
	dim.color = Color(0, 0, 0, 0.28)
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	dim.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(dim)
	var col := VBoxContainer.new()
	col.set_anchors_preset(Control.PRESET_FULL_RECT)
	col.alignment = BoxContainer.ALIGNMENT_CENTER
	col.add_theme_constant_override("separation", 10)
	add_child(col)
	_center_label(col, title_text, 34, UIKit.TEXT)
	_center_label(col, sub, 18, UIKit.DIM)
	var slots_c := CenterContainer.new()
	col.add_child(slots_c)
	var slots := InvGrid.new()
	slots_c.add_child(slots)
	slots.setup(offer, 4)
	_style_slots(slots, SLOT)
	slots.slot_clicked.connect(func(i: int, single: bool) -> void:
		Game.session.transfer(offer, i, Game.session.player_inv, 1 if single else -1)
		_changed())
	_hook_tips(slots, offer)
	var gap := Control.new()
	gap.custom_minimum_size = Vector2(0, 10)
	col.add_child(gap)
	if mode == "offer":
		_center_label(col, Loc.t("deal.asking"), 18, UIKit.DIM)
		var pr_c := CenterContainer.new()
		col.add_child(pr_c)
		var pr := UIKit.hbox(pr_c, 6)
		for step in [-100, -10, -1]:
			var st: int = step
			_step_btn(pr, "%d" % st, func() -> void: _nudge(st))
		var pp := UIKit.panel(pr, Vector2(130, 0))
		price_label = UIKit.label(pp, "", 28, Color(0.4, 1.0, 0.5))
		price_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		for step in [1, 10, 100]:
			var st: int = step
			_step_btn(pr, "+%d" % st, func() -> void: _nudge(st))
		fair_label = _center_label(col, "", 17, UIKit.DIM)
		chance_label = _center_label(col, "", 24, UIKit.TEXT)
	elif mode == "sample":
		var d: Dictionary = Game.session.customer_def(cid)
		_center_label(col, Loc.t("sample.likes", {"name": Game.session.contact_name(cid)}), 18, UIKit.TEXT)
		for e in d.get("likes_effects", []):
			var fx: Dictionary = Game.db.effects.get(String(e), {})
			_center_label(col, "• " + Loc.t(String(fx.get("name_key", e))), 17, Color.html(String(fx.get("color", "#ffffff"))))
		var fams: Array = d.get("families", [])
		var famtxt := ", ".join(fams.map(func(f): return Loc.t("family." + String(f))))
		likes_label = _center_label(col, Loc.t("sample.expects", {"grade": Game.db.grade_text(String(fams[0]) if fams.size() > 0 else "", int(d.get("min_quality", 0))), "family": famtxt}), 15, UIKit.DIM)
		chance_label = _center_label(col, "", 24, UIKit.TEXT)
	else:
		pays_label = _center_label(col, "", 22, UIKit.TEXT)
		wants_label = _center_label(col, "", 20, UIKit.ACCENT)
	var bc := CenterContainer.new()
	col.add_child(bc)
	done_btn = UIKit.button(bc, Loc.t("deal.done"), _confirm, 300)
	done_btn.custom_minimum_size.y = 56
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.2, 0.55, 0.9)
	sb.set_corner_radius_all(8)
	done_btn.add_theme_stylebox_override("normal", sb)
	var sbh := sb.duplicate() as StyleBoxFlat
	sbh.bg_color = Color(0.3, 0.65, 1.0)
	done_btn.add_theme_stylebox_override("hover", sbh)
	done_btn.add_theme_stylebox_override("focus", sbh)
	var sbd := sb.duplicate() as StyleBoxFlat
	sbd.bg_color = Color(0.2, 0.25, 0.32)
	done_btn.add_theme_stylebox_override("disabled", sbd)
	done_btn.add_theme_font_size_override("font_size", 22)
	var gap2 := Control.new()
	gap2.custom_minimum_size = Vector2(0, 16)
	col.add_child(gap2)
	_center_label(col, Loc.t("deal.inv_help"), 14, UIKit.DIM)
	var inv_c := CenterContainer.new()
	col.add_child(inv_c)
	var inv := InvGrid.new()
	inv_c.add_child(inv)
	inv.setup(Game.session.player_inv, 9)
	_style_slots(inv, Vector2(78, 78))
	inv.slot_clicked.connect(func(i: int, single: bool) -> void:
		Game.session.transfer(Game.session.player_inv, i, offer, 1 if single else -1)
		_changed())
	_hook_tips(inv, Game.session.player_inv)
	# coloured hover card
	tip = PanelContainer.new()
	tip.mouse_filter = Control.MOUSE_FILTER_IGNORE
	tip.visible = false
	tip.top_level = true
	var tsb := StyleBoxFlat.new()
	tsb.bg_color = Color(0.12, 0.13, 0.16, 0.95)
	tsb.set_corner_radius_all(8)
	tsb.content_margin_left = 12
	tsb.content_margin_right = 12
	tsb.content_margin_top = 8
	tsb.content_margin_bottom = 8
	tip.add_theme_stylebox_override("panel", tsb)
	add_child(tip)
	tip_box = UIKit.vbox(tip, 2)
	_changed()
	done_btn.grab_focus()

func _center_label(parent: Node, text: String, fs: int, c: Color) -> Label:
	var l := UIKit.label(parent, text, fs, c)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.85))
	l.add_theme_constant_override("outline_size", 6)
	return l

func _step_btn(parent: Node, text: String, cb: Callable) -> void:
	var b := UIKit.button(parent, text, cb, 62)
	b.add_theme_font_size_override("font_size", 17)

## Translucent rounded slots like a glass tray.
func _style_slots(grid: InvGrid, cell: Vector2) -> void:
	grid.add_theme_constant_override("h_separation", 14 if cell.x > 100 else 6)
	for b in grid.get_children():
		var btn := b as Button
		btn.custom_minimum_size = cell
		var sb := StyleBoxFlat.new()
		sb.bg_color = Color(0.55, 0.6, 0.65, 0.22)
		sb.border_color = Color(0.8, 0.85, 0.9, 0.35)
		sb.set_border_width_all(2)
		sb.set_corner_radius_all(10)
		btn.add_theme_stylebox_override("normal", sb)
		var sh := sb.duplicate() as StyleBoxFlat
		sh.bg_color = Color(0.6, 0.65, 0.7, 0.35)
		sh.border_color = UIKit.ACCENT
		btn.add_theme_stylebox_override("hover", sh)
		btn.add_theme_stylebox_override("focus", sh)
		btn.add_theme_stylebox_override("pressed", sh)
		btn.tooltip_text = ""

func _hook_tips(grid: InvGrid, inv: Inventory) -> void:
	for i in grid.get_child_count():
		var b := grid.get_child(i) as Button
		var idx := i
		b.mouse_entered.connect(func() -> void: _show_tip(b, inv, idx))
		b.focus_entered.connect(func() -> void: _show_tip(b, inv, idx))
		b.mouse_exited.connect(func() -> void: tip.visible = false)
		b.focus_exited.connect(func() -> void: tip.visible = false)

func _show_tip(b: Control, inv: Inventory, i: int) -> void:
	var st := inv.get_slot(i)
	if st == null:
		tip.visible = false
		return
	UIKit.clear(tip_box)
	UIKit.label(tip_box, "%s ×%d" % [Game.db.item_name(st.id), st.qty], 18, UIKit.TEXT)
	if bool(Game.db.item(st.id).get("has_quality", false)):
		UIKit.label(tip_box, "%s  %d" % [Game.db.grade_text(st.id, st.quality), st.quality], 16, Color(1.0, 0.85, 0.3))
	var grid := GridContainer.new()
	grid.columns = 2
	grid.add_theme_constant_override("h_separation", 14)
	tip_box.add_child(grid)
	for tag in Effects.tags(st.variant):
		var fx: Dictionary = Game.db.effects.get(tag, {})
		UIKit.label(grid, "• " + Loc.t(String(fx.get("name_key", tag))), 15, Color(String(fx.get("color", "#ffffff"))))
	tip.visible = true
	tip.reset_size()
	tip.global_position = b.global_position + Vector2(-20, b.size.y + 6)

func _nudge(step: int) -> void:
	_price_touched = true
	price = maxi(0, price + step)
	_changed()

func _changed() -> void:
	tip.visible = false
	var s := Game.session
	if mode == "offer":
		var fair := s.street.fair_price(gid, offer, party)
		if not _price_touched:
			price = fair
		price_label.text = "$%d" % price
		fair_label.text = Loc.t("deal.fair", {"fair": fair})
		if offer.is_empty():
			chance_label.text = Loc.t("deal.place_hint")
			chance_label.add_theme_color_override("font_color", UIKit.DIM)
			done_btn.disabled = true
		elif s.street.unwanted_units(gid, offer) > 0:
			chance_label.text = Loc.t("deal.not_interested")
			chance_label.add_theme_color_override("font_color", Color(1.0, 0.45, 0.4))
			done_btn.disabled = true
		else:
			var ch := s.street.offer_chance(gid, offer, price, party)
			chance_label.text = Loc.t("deal.chance", {"p": int(round(ch * 100.0))})
			chance_label.add_theme_color_override("font_color", _chance_color(ch))
			done_btn.disabled = false
	elif mode == "sample":
		var ch := s.sample_chance(cid, offer)
		if offer.is_empty():
			chance_label.text = Loc.t("deal.place_hint")
			chance_label.add_theme_color_override("font_color", UIKit.DIM)
			done_btn.disabled = true
		elif ch <= 0.0:
			chance_label.text = Loc.t("deal.not_interested")
			chance_label.add_theme_color_override("font_color", Color(1.0, 0.45, 0.4))
			done_btn.disabled = true
		else:
			chance_label.text = Loc.t("deal.chance", {"p": int(round(ch * 100.0))})
			chance_label.add_theme_color_override("font_color", _chance_color(ch))
			done_btn.disabled = false
	else:
		pays_label.text = Loc.t("deal.pays", {"name": s.contact_name(deal.customer), "money": deal.total()})
		var grade := Game.db.grade_text(deal.product if deal.product != "" else deal.family, deal.min_quality)
		var fx := ""
		if deal.req_effect != "":
			fx = " · " + Effects.display(Game.db, deal.req_effect)
		wants_label.text = "%d× %s  (%s+)%s" % [deal.qty, s.deal_product_name(deal), grade, fx]
		var have := offer.count_family(s.deal_ids(deal), deal.min_quality, deal.req_effect)
		done_btn.disabled = have < deal.qty

static func _chance_color(ch: float) -> Color:
	if ch >= 0.7:
		return Color(0.4, 1.0, 0.45)
	if ch >= 0.4:
		return Color(1.0, 0.85, 0.3)
	return Color(1.0, 0.4, 0.35)

func _first_variant() -> String:
	for i in offer.size():
		var st := offer.get_slot(i)
		if st != null:
			return st.variant
	return ""

func _first_item() -> String:
	for i in offer.size():
		var st := offer.get_slot(i)
		if st != null:
			return st.id
	return ""

func _confirm() -> void:
	var s := Game.session
	var sl := root_ui.world.street_life as StreetLife if root_ui != null else null
	var witness := sl.witness_at(npc.global_position) if sl != null else ""
	var item := _first_item()
	_result_variant = _first_variant()
	if mode == "sample":
		var r := s.give_sample(cid, offer)
		if r["ok"]:
			_result_sold = bool(r["success"])
			_result_item = String(r["item"])
			_result_variant = String(r["variant"])
		else:
			Sfx.play(self, "error")
			s.toast.emit(Loc.t(String(r["err"])))
		close()
		return
	if mode == "offer":
		var ctx := {"party": party, "witness": witness, "in_turf": sl != null and sl.in_gang_turf(npc.global_position)}
		var r := s.street.walkup_offer(gid, offer, price, ctx)
		if r["ok"]:
			Sfx.play(self, "cash")
			s.toast.emit(Loc.t("toast.sold", {"money": r["price"]}))
			_result_sold = true
			_result_item = item
		else:
			Sfx.play(self, "error")
			s.toast.emit(Loc.t(String(r["err"])))
			_result_sold = false
		close()
	else:
		var r := s.deliver(deal.id, witness, offer)
		if r["ok"]:
			Sfx.play(self, "cash")
			s.toast.emit(Loc.t("toast.sold", {"money": r["paid"]}))
			_result_sold = true
			_result_item = item
			close()
		else:
			Sfx.play(self, "error")
			s.toast.emit(Loc.t(String(r["err"]), {"qty": deal.qty, "grade": Game.db.grade_text(deal.family, deal.min_quality)}))

func close() -> void:
	# whatever is still in the slots goes back to your pockets
	var s := Game.session
	for i in offer.size():
		if offer.get_slot(i) != null:
			s.transfer(offer, i, s.player_inv)
	for i in offer.size():
		var st := offer.get_slot(i)
		if st != null:
			# pockets full: put it in the room shelf instead of losing it
			var shelf: Inventory = s.storages["room_shelf"]["inv"]
			s.transfer(offer, i, shelf)
	finished.emit(_result_sold, _result_item, _result_variant)
	super()
