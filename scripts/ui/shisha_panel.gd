class_name ShishaPanel
extends ModalPanel
## In the lounge: choose a flavour, then sit on the sofa and smoke. Hold to
## draw, let go inside the bright zone for a ring of smoke.

const FILL := 1.9              # seconds for a full draw

var s: GameSession
var lounge: LoungeShops
var col := Color.WHITE
var amount := 0.0
var _holding := false
var _btn := false              # draw button on the panel is held
var _cool := 0.0
var _smoking := false
var _bubble := 0.0
var meter: Control
var status: Label
var result: Label
var draw_btn: Button

func setup() -> void:
	s = Game.session
	lounge = (root_ui.world as World).lounges
	build_frame(Loc.t("map.shisha"), Vector2(940, 480))
	UIKit.label(body, Loc.t("shisha.pick", {"n": Shisha.PUFFS}), 17, UIKit.TEXT, 890)
	var g := GridContainer.new()
	g.columns = 3
	g.add_theme_constant_override("h_separation", 12)
	g.add_theme_constant_override("v_separation", 12)
	body.add_child(g)
	for id: String in s.db.shisha:
		var f: Dictionary = s.db.shisha[id]
		var p := UIKit.panel(g, Vector2(290, 150))
		var h := UIKit.hbox(p, 12)
		var sw := FlavorIcon.new()
		sw.col = Color(String(f["color"]))
		sw.custom_minimum_size = Vector2(66, 110)
		h.add_child(sw)
		var v := UIKit.vbox(h, 4)
		UIKit.label(v, Loc.t(String(f["name_key"])), 18, sw.col.lightened(0.25), 180)
		UIKit.label(v, HandUse.describe_use(f["use"]), 14, UIKit.DIM, 180)
		UIKit.button(v, "%d $" % int(f["price"]), func() -> void: _start(id), 150)
	result = UIKit.label(body, Loc.t("bank.balances", {"cash": s.wallet.cash, "bank": s.wallet.bank}), 16, UIKit.ACCENT2, 890)
	UIKit.focus_first(g)

func _start(id: String) -> void:
	var r := s.shisha.start(id)
	Sfx.play(self, "cash" if r["ok"] else "error")
	if not r["ok"]:
		result.text = Loc.t(String(r["err"]))
		return
	col = Color(String(s.db.shisha[id]["color"]))
	_smoking = true
	for c in get_children():
		remove_child(c)
		c.queue_free()
	lounge.sit_down(col)
	if root_ui.hud != null:
		root_ui.hud.visible = false
	# slim bar at the bottom, the view stays free
	var m := MarginContainer.new()
	m.set_anchors_preset(Control.PRESET_BOTTOM_WIDE)
	m.grow_vertical = Control.GROW_DIRECTION_BEGIN
	m.add_theme_constant_override("margin_bottom", 26)
	m.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(m)
	var cc := CenterContainer.new()
	cc.mouse_filter = Control.MOUSE_FILTER_IGNORE
	m.add_child(cc)
	frame = UIKit.panel(cc, Vector2(860, 150))
	body = UIKit.vbox(frame, 8)
	status = UIKit.label(body, "", 17, UIKit.TEXT, 820)
	meter = DrawMeter.new()
	(meter as DrawMeter).panel = self
	meter.custom_minimum_size = Vector2(820, 34)
	body.add_child(meter)
	var row := UIKit.hbox(body, 10)
	draw_btn = UIKit.button(row, Loc.t("shisha.draw"), func() -> void: pass, 220)
	draw_btn.button_down.connect(func() -> void: _btn = true)
	draw_btn.button_up.connect(func() -> void: _btn = false)
	UIKit.button(row, Loc.t("shisha.coal"), _coal, 180)
	UIKit.button(row, Loc.t("shisha.leave"), close, 160)
	result = UIKit.label(row, "", 18, UIKit.ACCENT)
	draw_btn.grab_focus()
	refresh()

func refresh() -> void:
	if _smoking and status != null:
		status.text = Loc.t("shisha.status", {"left": Shisha.PUFFS - s.shisha.puffs, "rings": s.shisha.rings})

func _coal() -> void:
	s.shisha.turn_coal()
	Sfx.play(self, "lighter")
	result.text = Loc.t("shisha.coal_ok")

func _gui_input(ev: InputEvent) -> void:
	# clicking anywhere in the free view draws as well
	if _smoking and ev is InputEventMouseButton and (ev as InputEventMouseButton).button_index == MOUSE_BUTTON_LEFT:
		_btn = (ev as InputEventMouseButton).pressed

func _process(delta: float) -> void:
	if not _smoking:
		return
	_cool = maxf(0.0, _cool - delta)
	var want := _btn and _cool <= 0.0 and not s.shisha.done()
	if want:
		if not _holding:
			_holding = true
			amount = 0.0
		amount = minf(1.0, amount + delta / FILL)
		_bubble -= delta
		if _bubble <= 0.0:
			_bubble = 0.38
			Sfx.play(self, "bubble", 0.9 + amount * 0.4)
		if amount >= 1.0:
			_let_go()
	elif _holding:
		_let_go()
	lounge.hold_hose(clampf(amount * 5.0, 0.0, 1.0) if _holding else clampf((_cool - 1.2) * 3.0, 0.0, 1.0))
	meter.queue_redraw()

func _let_go() -> void:
	_holding = false
	_btn = false
	if amount < 0.08:
		amount = 0.0
		return
	var out := s.shisha.puff(amount)
	_cool = 1.6
	result.text = Loc.t("shisha.out_" + out)
	result.add_theme_color_override("font_color", {"ring": Color(0.5, 1.0, 0.6), "cloud": UIKit.ACCENT, "thin": UIKit.DIM, "cough": Color(1.0, 0.5, 0.4)}[out])
	if out != "cough":
		Sfx.play(self, "puff")
	lounge.exhale(out, col)
	refresh()
	if s.shisha.done():
		draw_btn.disabled = true
		var tw := create_tween()
		tw.tween_interval(2.6)
		tw.tween_callback(close)

func close() -> void:
	if _smoking:
		_smoking = false
		lounge.stand_up()
		if root_ui.hud != null:
			root_ui.hud.visible = true
		var r := s.shisha.finish()
		if r["ok"] and int(r["puffs"]) > 0:
			s.toast.emit(Loc.t("toast.shisha", {"puffs": int(r["puffs"]), "rings": int(r["rings"])}))
			if r["fame"]:
				s.toast.emit(Loc.t("toast.shisha_fame"))
	super()

class DrawMeter:
	extends Control
	var panel: ShishaPanel

	func _draw() -> void:
		var h := size.y
		var w := size.x - 170.0
		var sb := StyleBoxFlat.new()
		sb.bg_color = Color(0.07, 0.08, 0.13)
		sb.set_corner_radius_all(8)
		draw_style_box(sb, Rect2(0, 0, w, h))
		var z := panel.s.shisha.zone()
		draw_rect(Rect2(w * 0.95, 0, w * 0.05, h), Color(0.75, 0.2, 0.2, 0.6))
		draw_rect(Rect2(w * z.x, 0, w * (z.y - z.x), h), Color(0.4, 1.0, 0.55, 0.5))
		if panel.amount > 0.0:
			var f := StyleBoxFlat.new()
			f.bg_color = Color(panel.col, 0.85 if panel._holding else 0.35)
			f.set_corner_radius_all(6)
			draw_style_box(f, Rect2(3, h * 0.25, maxf(8.0, (w - 6) * panel.amount), h * 0.5))
		var font := get_theme_default_font()
		draw_string(font, Vector2(w + 14, h * 0.68), Loc.t("shisha.coal_short"), HORIZONTAL_ALIGNMENT_LEFT, -1, 15, UIKit.DIM)
		var k := panel.s.shisha.coal
		draw_rect(Rect2(w + 72, h * 0.28, 92, h * 0.44), Color(0.12, 0.1, 0.1))
		draw_rect(Rect2(w + 72, h * 0.28, 92 * k, h * 0.44), Color(0.45, 0.4, 0.4).lerp(Color(1.0, 0.45, 0.12), k))

class FlavorIcon:
	extends Control
	var col := Color.WHITE

	func _draw() -> void:
		var c := Vector2(size.x / 2, size.y)
		var brass := Color(0.85, 0.65, 0.28)
		draw_circle(c - Vector2(0, 26), 24, Color(col, 0.85))
		draw_rect(Rect2(c - Vector2(9, 58), Vector2(18, 18)), Color(col, 0.85))
		draw_circle(c - Vector2(8, 32), 6, Color(1, 1, 1, 0.45))
		draw_rect(Rect2(c - Vector2(3, 92), Vector2(6, 38)), brass)
		draw_rect(Rect2(c - Vector2(16, 92), Vector2(32, 4)), brass)
		draw_rect(Rect2(c - Vector2(9, 104), Vector2(18, 11)), Color(0.7, 0.35, 0.22))
		draw_circle(c - Vector2(0, 105), 4, Color(1.0, 0.45, 0.12))
		draw_arc(c - Vector2(-8, 44), 22, -0.5, 1.5, 14, col.darkened(0.4), 4.0, true)
