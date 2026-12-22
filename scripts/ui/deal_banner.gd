class_name DealBanner
extends Control
## Top-centre banner after a sale: "Deal completed for …", satisfaction in
## percent, the money, a portrait with the relationship ring and the
## customer's line. Also used for "New customer unlocked!".

var title: Label
var sat_caption: Label
var sat: Label
var money: Label
var line: Label
var portrait: Control
var _trust := 0.0
var _face := Color.WHITE
var _hair := Color.BLACK
var _initial := ""
var _tw: Tween

func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	custom_minimum_size = Vector2(520, 150)
	modulate.a = 0.0
	size = Vector2(520, 150)
	draw.connect(func() -> void:
		var sb := StyleBoxFlat.new()
		sb.bg_color = Color(0.03, 0.03, 0.06, 0.55)
		sb.set_corner_radius_all(14)
		draw_style_box(sb, Rect2(Vector2(-10, -8), Vector2(540, 150))))
	title = _lbl(22, Color.WHITE, Vector2(0, 0), 520)
	sat_caption = _lbl(14, Color(0.85, 0.88, 0.95), Vector2(120, 36), 120)
	sat = _lbl(28, Color(0.45, 0.95, 0.4), Vector2(120, 52), 120)
	money = _lbl(26, Color(0.45, 0.95, 0.4), Vector2(330, 52), 120)
	line = _lbl(17, Color(0.95, 0.95, 0.8), Vector2(0, 106), 520)
	portrait = Control.new()
	portrait.position = Vector2(234, 34)
	portrait.custom_minimum_size = Vector2(64, 64)
	portrait.size = Vector2(64, 64)
	portrait.draw.connect(_draw_portrait)
	add_child(portrait)

func _lbl(fs: int, c: Color, pos: Vector2, w: float) -> Label:
	var l := Label.new()
	l.add_theme_font_size_override("font_size", fs)
	l.add_theme_color_override("font_color", c)
	l.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.9))
	l.add_theme_constant_override("outline_size", 6)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.position = pos
	l.custom_minimum_size = Vector2(w, 0)
	l.size = Vector2(w, 0)
	add_child(l)
	return l

func _draw_portrait() -> void:
	var c := Vector2(32, 32)
	portrait.draw_circle(c, 30, Color(0.1, 0.1, 0.12, 0.85))
	portrait.draw_circle(c, 24, _face)
	portrait.draw_arc(c + Vector2(0, -8), 22, PI, TAU, 16, _hair, 9)
	portrait.draw_circle(c + Vector2(-8, 2), 4, Color.WHITE)
	portrait.draw_circle(c + Vector2(8, 2), 4, Color.WHITE)
	portrait.draw_circle(c + Vector2(-8, 3), 1.8, Color.BLACK)
	portrait.draw_circle(c + Vector2(8, 3), 1.8, Color.BLACK)
	portrait.draw_line(c + Vector2(-6, 13), c + Vector2(6, 13), Color(0.3, 0.1, 0.1), 2)
	# relationship ring: red -> green with trust
	portrait.draw_arc(c, 31, -PI / 2, -PI / 2 + TAU * _trust, 40, Color(1.0, 0.35, 0.3).lerp(Color(0.4, 1.0, 0.4), _trust), 4)

func _look(cid: String) -> void:
	var look: Dictionary = Game.db.customers.get(cid, {}).get("look", {})
	_face = Character.c(look.get("skin"), Character.SKINS[0])
	_hair = Character.c(look.get("hair"), Color(0.15, 0.1, 0.06))

func show_deal(info: Dictionary) -> void:
	_look(String(info.get("customer", "")))
	_trust = float(info.get("trust", 0.0))
	title.text = Loc.t("deal.completed", {"name": String(info.get("name", ""))})
	sat_caption.text = Loc.t("deal.satisfaction")
	var p := int(info.get("satisfaction", 0))
	sat.text = "%d %%" % p
	sat.add_theme_color_override("font_color", DealPanel._chance_color(p / 100.0))
	money.text = Loc.t("deal.earned", {"money": int(info.get("paid", 0))})
	line.text = ""
	_pop()

func show_won(cid: String) -> void:
	_look(cid)
	_trust = float((Game.session.customers[cid] as CustomerState).trust)
	title.text = Loc.t("sample.won")
	sat_caption.text = ""
	sat.text = ""
	money.text = ""
	line.text = Game.session.contact_name(cid)
	_pop()

func set_line(text: String) -> void:
	line.text = "„%s“" % text if Loc.lang == "de" else "\"%s\"" % text

func _pop() -> void:
	portrait.queue_redraw()
	if _tw != null:
		_tw.kill()
	_tw = create_tween()
	_tw.tween_property(self, "modulate:a", 1.0, 0.25)
	_tw.tween_interval(5.0)
	_tw.tween_property(self, "modulate:a", 0.0, 0.6)
