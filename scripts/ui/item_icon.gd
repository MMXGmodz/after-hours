class_name ItemIcon
extends Control
## Square icon for an item or station id. Shows the rendered IconFactory
## picture once it exists; until then (and in headless runs) a tinted tile
## with the item's initials, so the layout never depends on the renderer.

const CAT_COLORS := {
	"ingredient": Color(0.35, 0.6, 0.35),
	"additive": Color(0.55, 0.4, 0.75),
	"packaging": Color(0.45, 0.5, 0.6),
	"intermediate": Color(0.25, 0.55, 0.65),
	"product": Color(0.2, 0.7, 0.65),
	"equipment": Color(0.6, 0.45, 0.3),
	"weapon": Color(0.75, 0.3, 0.25),
	"valuable": Color(0.85, 0.68, 0.25),
	"gun": Color(0.55, 0.35, 0.3),
	"tool": Color(0.7, 0.55, 0.3),
	"smokable": Color(0.4, 0.7, 0.35),
	"grow": Color(0.35, 0.65, 0.3),
	"drink": Color(0.7, 0.45, 0.2),
	"explosive": Color(0.85, 0.35, 0.15),
	"ammo": Color(0.6, 0.5, 0.25),
}

var item_id := ""
var dots: Array = []  # effect colours shown as small dots (variants)
var _tex: TextureRect
var _fallback: Label

static func make(parent: Node, id: String, px: float = 64.0, variant: String = "") -> ItemIcon:
	var ic := ItemIcon.new()
	ic.item_id = id
	ic.custom_minimum_size = Vector2(px, px)
	ic.mouse_filter = Control.MOUSE_FILTER_IGNORE
	if variant != "":
		for tag in variant.split("+"):
			var fx: Dictionary = Game.db.effects.get(tag, {})
			if fx.has("color"):
				ic.dots.append(Color(String(fx["color"])))
	parent.add_child(ic)
	return ic

static func category_of(id: String) -> String:
	if Game.db.stations.has(id) or Game.db.vehicles.has(id) or Game.db.furniture.has(id):
		return "equipment"
	return String(Game.db.item(id).get("category", "ingredient"))

func _ready() -> void:
	_tex = TextureRect.new()
	_tex.set_anchors_preset(Control.PRESET_FULL_RECT)
	_tex.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_tex.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_tex.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_tex)
	_fallback = Label.new()
	_fallback.set_anchors_preset(Control.PRESET_FULL_RECT)
	_fallback.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_fallback.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_fallback.add_theme_font_size_override("font_size", int(custom_minimum_size.x * 0.3))
	_fallback.text = _initials()
	add_child(_fallback)
	var f := IconFactory.instance()
	if f != null:
		f.icon_ready.connect(_on_ready)
	_apply(IconFactory.get_icon(item_id))

func _initials() -> String:
	var n := Game.db.item_name(item_id)
	if Game.db.stations.has(item_id):
		n = Loc.t(String(Game.db.stations[item_id]["name_key"]))
	elif Game.db.furniture.has(item_id):
		n = Loc.t(String(Game.db.furniture[item_id]["name_key"]))
	elif Game.db.vehicles.has(item_id):
		n = Loc.t(String(Game.db.vehicles[item_id]["name_key"]))
	var parts := n.split(" ", false)
	var s := ""
	for p in parts:
		if s.length() < 2 and p.length() > 0:
			s += p.substr(0, 1).to_upper()
	return s

func _on_ready(id: String) -> void:
	if id == item_id:
		_apply(IconFactory.get_icon(item_id))

func _apply(tex: Texture2D) -> void:
	_tex.texture = tex
	_fallback.visible = tex == null
	queue_redraw()

func _draw() -> void:
	var r := Rect2(Vector2.ZERO, size)
	var c: Color = CAT_COLORS.get(category_of(item_id), Color(0.4, 0.4, 0.5))
	if _tex == null or _tex.texture == null:
		draw_rect(r.grow(-2), c.darkened(0.45))
		draw_rect(r.grow(-2), c, false, 2.0)
	else:
		# soft floor glow behind the rendered model
		draw_circle(size * Vector2(0.5, 0.72), size.x * 0.32, Color(c.r, c.g, c.b, 0.18))
	# rows of four from the top right, so eight effects still fit a small slot
	for i in dots.size():
		var at := Vector2(size.x - 9.0 - 12.0 * (i % 4), 9.0 + 12.0 * (i / 4))
		draw_circle(at, 5.0, dots[i])
		draw_arc(at, 5.0, 0, TAU, 12, Color(0, 0, 0, 0.6), 1.0)
