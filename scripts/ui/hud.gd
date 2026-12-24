class_name HUD
extends Control
## Always-visible overlay: clock, cash, quest, hotbar, prompt, toasts, deal target.

var clock_label: Label
var cash_label: Label
var quest_label: Label
var prompt_label: Label
var target_label: Label
var toast_box: VBoxContainer
var hotbar: HBoxContainer
var hand_label: Label
var phone_hint: Label
var crosshair: Label
var player: Player
var wanted: WantedBadge
var party_label: Label
var banner: DealBanner
var compass: Compass
var curfew_label: Label
var district_label: Label
var hp_bar: ProgressBar
var unread: int = 0

func _init() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE

func build(p_player: Player) -> void:
	player = p_player
	var tl := UIKit.panel(self)
	tl.position = Vector2(16, 16)
	var tv := UIKit.vbox(tl, 2)
	clock_label = UIKit.label(tv, "", 22, UIKit.ACCENT)
	cash_label = UIKit.label(tv, "", 20, UIKit.TEXT)
	phone_hint = UIKit.label(tv, "", 15, UIKit.ACCENT2)
	district_label = UIKit.label(tv, "", 15, UIKit.DIM)
	var tr := UIKit.panel(self)
	tr.name = "QuestPanel"
	tr.custom_minimum_size = Vector2(420, 0)
	var qv := UIKit.vbox(tr, 2)
	UIKit.label(qv, Loc.t("hud.task"), 14, UIKit.DIM)
	quest_label = UIKit.label(qv, "", 17, UIKit.TEXT, 390)
	target_label = UIKit.label(qv, "", 15, UIKit.ACCENT2, 390)
	crosshair = Label.new()
	crosshair.text = "·"
	crosshair.add_theme_font_size_override("font_size", 40)

	add_child(crosshair)
	prompt_label = Label.new()
	prompt_label.add_theme_font_size_override("font_size", 20)
	prompt_label.add_theme_color_override("font_outline_color", Color.BLACK)
	prompt_label.add_theme_constant_override("outline_size", 6)
	prompt_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	prompt_label.custom_minimum_size = Vector2(600, 0)
	add_child(prompt_label)
	toast_box = VBoxContainer.new()

	toast_box.custom_minimum_size = Vector2(460, 0)
	add_child(toast_box)
	hand_label = Label.new()
	hand_label.add_theme_font_size_override("font_size", 16)
	hand_label.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.9))
	hand_label.add_theme_constant_override("outline_size", 5)
	hand_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	hand_label.custom_minimum_size = Vector2(600, 0)
	add_child(hand_label)
	hotbar = HBoxContainer.new()
	hotbar.add_theme_constant_override("separation", 6)
	add_child(hotbar)
	for i in 9:
		var p := PanelContainer.new()
		p.theme = UIKit.theme()
		p.custom_minimum_size = Vector2(80, 80)
		var sb := (UIKit.theme().get_stylebox("panel", "PanelContainer") as StyleBoxFlat).duplicate() as StyleBoxFlat
		sb.set_content_margin_all(3)
		p.add_theme_stylebox_override("panel", sb)
		var holder := Control.new()
		holder.mouse_filter = Control.MOUSE_FILTER_IGNORE
		p.add_child(holder)
		SlotView.make(holder, 54.0, i + 1)
		hotbar.add_child(p)
	wanted = WantedBadge.new()
	add_child(wanted)
	party_label = Label.new()
	party_label.add_theme_font_size_override("font_size", 16)
	party_label.add_theme_color_override("font_color", Color(1.0, 0.55, 0.85))
	party_label.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.9))
	party_label.add_theme_constant_override("outline_size", 5)
	party_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	party_label.custom_minimum_size = Vector2(600, 0)
	add_child(party_label)
	compass = Compass.new()
	compass.player = player
	add_child(compass)
	banner = DealBanner.new()
	add_child(banner)
	curfew_label = Label.new()
	curfew_label.add_theme_font_size_override("font_size", 15)
	curfew_label.add_theme_color_override("font_color", Color(1.0, 0.75, 0.3))
	curfew_label.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.9))
	curfew_label.add_theme_constant_override("outline_size", 5)
	curfew_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	curfew_label.custom_minimum_size = Vector2(600, 0)
	add_child(curfew_label)
	hp_bar = ProgressBar.new()
	hp_bar.custom_minimum_size = Vector2(300, 14)
	hp_bar.size = Vector2(300, 14)
	hp_bar.show_percentage = false
	hp_bar.max_value = Combat.MAX_HP
	for e in [["fill", Color(0.95, 0.3, 0.32)], ["background", Color(0.08, 0.05, 0.08, 0.8)]]:
		var bx := StyleBoxFlat.new()
		bx.bg_color = e[1]
		bx.set_corner_radius_all(6)
		hp_bar.add_theme_stylebox_override(e[0], bx)
	add_child(hp_bar)
	var s := Game.session
	s.deal_completed.connect(banner.show_deal)
	s.toast.connect(show_toast)
	s.message_received.connect(func(m: Dictionary) -> void:
		unread += 1
		Sfx.play(self, "msg")
		show_toast("✉ %s: %s" % [s.contact_name(String(m["from"])), GameSession.message_text(m)]))
	player.focus_changed.connect(func(t: Interactable) -> void:
		prompt_label.text = "" if t == null else "[%s] %s" % [InputSetup.key_name("interact"), t.prompt()])

func set_deal_line(text: String) -> void:
	banner.set_line(text)

func show_customer_won(cid: String) -> void:
	banner.show_won(cid)

func mark_read() -> void:
	unread = 0

func show_toast(text: String) -> void:
	var p := UIKit.panel(toast_box)
	UIKit.label(p, text, 16, UIKit.TEXT, 440)
	var tw := create_tween()
	tw.tween_interval(5.0)
	tw.tween_property(p, "modulate:a", 0.0, 0.6)
	tw.tween_callback(p.queue_free)
	while toast_box.get_child_count() > 5:
		toast_box.get_child(0).queue_free()
		toast_box.remove_child(toast_box.get_child(0))

func _process(_d: float) -> void:
	var s := Game.session
	if s == null or clock_label == null:
		return
	var vp := get_viewport_rect().size
	var qp := get_node("QuestPanel") as Control
	qp.position = Vector2(vp.x - qp.size.x - 16, 16)
	crosshair.position = vp / 2.0 - Vector2(6, 30)
	compass.position = Vector2(vp.x / 2.0 - Compass.W / 2.0, 6)
	wanted.position = Vector2(vp.x / 2.0 - wanted.custom_minimum_size.x / 2.0, 40)
	party_label.position = Vector2(vp.x / 2.0 - 300, 130 if wanted.visible else 40)
	curfew_label.position = Vector2(vp.x / 2.0 - 300, party_label.position.y + 22)
	banner.position = Vector2(vp.x / 2.0 - 260, curfew_label.position.y + 30)
	if s.police.curfew_active() and not s.police.hidden and s.police.level() == 0:
		curfew_label.text = Loc.t("hud.curfew") if s.police.seen else Loc.t("hud.curfew_on")
	else:
		curfew_label.text = ""
	var names: Array = []
	for pid in s.street.active_parties():
		names.append(Loc.t(String(Game.db.parties[pid]["name_key"])))
	party_label.text = Loc.t("hud.party", {"names": ", ".join(names)}) if not names.is_empty() else ""
	prompt_label.position = Vector2(vp.x / 2.0 - 300, vp.y / 2.0 + 30)
	toast_box.position = Vector2(16, vp.y * 0.38)
	# menus cover the middle of the screen; toasts wait until they close
	var root := get_parent() as UIRoot
	toast_box.visible = root == null or not root.is_open()
	hotbar.position = Vector2(vp.x / 2.0 - hotbar.size.x / 2.0, vp.y - hotbar.size.y - 16)
	hand_label.position = Vector2(vp.x / 2.0 - 300, hotbar.position.y - 28)
	var held := s.player_inv.get_slot(player.hotbar_index)
	hp_bar.visible = s.combat.hp < Combat.MAX_HP or held != null and not s.combat.weapon(held.id).is_empty()
	hp_bar.value = s.combat.hp
	hp_bar.position = Vector2(vp.x / 2.0 - 150, hotbar.position.y - 60)
	hand_label.text = "" if held == null else UIKit.stack_line(held)
	if held != null and not Vitals.use_of(Game.db, held.id).is_empty() and s.combat.weapon(held.id).is_empty():
		hand_label.text += "   " + Loc.t("hud.use", {"key": InputSetup.key_name("attack"), "verb": Loc.t("use.verb_" + String(Vitals.use_of(Game.db, held.id)["kind"]))})
	elif held != null and Gadgets.verb(held.id) != "":
		hand_label.text += "   " + Loc.t("hud.use", {"key": InputSetup.key_name("attack"), "verb": Loc.t(Gadgets.verb(held.id))})
	clock_label.text = "%s  %s" % [Loc.t("weekday.%d" % s.clock.weekday()), s.clock.time_string()] + "   " + Loc.t("day.short", {"d": s.clock.day() + 1}) + "   " + Loc.t("weather." + s.weather.kind_at(s.clock.total_minutes))
	cash_label.text = Loc.t("ui.cash", {"cash": s.wallet.cash}) + (Loc.t("hud.bank", {"bank": s.wallet.bank}) if s.wallet.bank > 0 else "") + ("   " + Loc.t("hud.debt", {"debt": s.debt}) if s.debt > 0 else "") + "   " + Loc.t(String(Game.db.ranks[s.rank]["name_key"]))
	phone_hint.text = Loc.t("hud.unread", {"n": unread, "key": InputSetup.key_name("phone")}) if unread > 0 else Loc.t("hud.phone", {"key": InputSetup.key_name("phone")})
	district_label.text = Loc.t("hud.district", {"district": Loc.t(String(Game.db.districts.get(s.player_district, {}).get("name_key", ""))), "tier": Loc.t("rep.tier%d" % s.rep_tier(s.player_district))})
	var q := s.current_quest()
	quest_label.text = Loc.t(String(q["text_key"])) if not q.is_empty() else Loc.t("hud.free_play")
	target_label.text = _target_text()
	for i in 9:
		var p := hotbar.get_child(i) as PanelContainer
		var st := s.player_inv.get_slot(i)
		(p.get_child(0).get_child(0) as SlotView).set_stack(st)
		p.modulate = Color(1.3, 1.3, 1.3) if i == player.hotbar_index else Color(0.85, 0.85, 0.85)

func _target_text() -> String:
	var s := Game.session
	var best := ""
	for x in s.deals:
		if x.status != Deal.Status.ACCEPTED:
			continue
		var w := get_tree().get_first_node_in_group("world")
		var dist := -1
		if w != null and w.spots.has(x.spot):
			dist = int(player.global_position.distance_to(w.spots[x.spot]))
		best += Loc.t("hud.target", {"name": s.contact_name(x.customer), "qty": x.qty, "spot": Loc.t("spot." + x.spot), "m": dist, "until": s._fmt_time(x.window_end)}) + "\n"
	return best.strip_edges()
