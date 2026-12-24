class_name ContactsGraph
extends Control
## Phone contacts as a network: you in the middle, your contacts around you,
## people they introduced you to further out. Each portrait has a ring that
## fills with trust; locked contacts are dark "?" nodes with a hint on how
## to reach them. Clicking a node selects it (see `selected`).

signal selected(id: String)

const R_NODE := 30.0
## Contacts that are not customers have no look in customers.json.
const SPECIAL_LOOKS := {
	"mara": {"skin": "#e2b48c", "hair": "#7a3fd0", "shirt": "#3a3440"},
	"vex": {"skin": "#a27a5c", "hair": "#16161a", "shirt": "#4d5a35"},
}

var nodes: Dictionary = {}  # id -> {"pos", "parent", "locked", "kind"}
var current := ""

func _ready() -> void:
	if custom_minimum_size == Vector2.ZERO:
		custom_minimum_size = Vector2(560, 470)
	mouse_filter = Control.MOUSE_FILTER_STOP
	focus_mode = Control.FOCUS_ALL
	resized.connect(_layout)
	_layout()

## Builds the node list from data: roots are contacts you get directly,
## children are unlocked through a referral by their parent.
func _layout() -> void:
	nodes.clear()
	var s := Game.session
	var db := Game.db
	var roots: Array = ["mara"]
	if s.rank >= int(db.shops.get("vex", {}).get("min_rank", 0)):
		roots.append("vex")
	var children: Dictionary = {}
	for cid in db.customers:
		var u := String(db.customers[cid].get("unlock", ""))
		if u.begins_with("referral:"):
			var p := u.substr(9)
			var arr: Array = children.get(p, [])
			arr.append(cid)
			children[p] = arr
		else:
			roots.append(cid)
	var c := size / 2.0 if size.x > 0 else custom_minimum_size / 2.0
	# elliptical rings that use the whole panel, leaving room for names
	var r2 := Vector2(c.x - R_NODE - 26.0, c.y - R_NODE - 22.0)
	var r1 := r2 * 0.55
	nodes["you"] = {"pos": c, "parent": "", "locked": false, "kind": "you"}
	for i in roots.size():
		var id := String(roots[i])
		var a := -PI / 2.0 + TAU * float(i) / float(roots.size())
		nodes[id] = {"pos": c + Vector2(cos(a), sin(a)) * r1, "parent": "you", "locked": _locked(id), "kind": "special" if SPECIAL_LOOKS.has(id) else "customer"}
		var kids: Array = children.get(id, [])
		for k in kids.size():
			var spread := 0.32 * (float(k) - float(kids.size() - 1) / 2.0)
			nodes[String(kids[k])] = {"pos": c + Vector2(cos(a + spread), sin(a + spread)) * r2, "parent": id, "locked": _locked(String(kids[k])), "kind": "customer"}
	if current == "" or not nodes.has(current):
		current = "mara"
	queue_redraw()

func _locked(id: String) -> bool:
	var cs: CustomerState = Game.session.customers.get(id)
	return cs != null and not cs.unlocked

func trust_of(id: String) -> float:
	var cs: CustomerState = Game.session.customers.get(id)
	return -1.0 if cs == null else cs.trust

func _look(id: String) -> Dictionary:
	if SPECIAL_LOOKS.has(id):
		return SPECIAL_LOOKS[id]
	return Game.db.customers.get(id, {}).get("look", {})

func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		for id in nodes:
			if id != "you" and (nodes[id]["pos"] as Vector2).distance_to(event.position) <= R_NODE + 6.0:
				select(String(id))
				accept_event()
				return
	elif event.is_action_pressed("ui_right") or event.is_action_pressed("ui_down"):
		_step(1)
		accept_event()
	elif event.is_action_pressed("ui_left") or event.is_action_pressed("ui_up"):
		_step(-1)
		accept_event()

func _step(d: int) -> void:
	var ids: Array = nodes.keys()
	ids.erase("you")
	var i := maxi(0, ids.find(current))
	select(String(ids[(i + d + ids.size()) % ids.size()]))

func select(id: String) -> void:
	current = id
	queue_redraw()
	selected.emit(id)

func _draw() -> void:
	var font := get_theme_default_font()
	# links first, so portraits sit on top
	for id in nodes:
		var n: Dictionary = nodes[id]
		if String(n["parent"]) == "":
			continue
		var a: Vector2 = nodes[n["parent"]]["pos"]
		var b: Vector2 = n["pos"]
		var col := Color(0.3, 0.35, 0.45, 0.6) if bool(n["locked"]) else UIKit.ACCENT.darkened(0.35)
		var t := trust_of(String(id))
		var w := 2.0 + (maxf(0.0, t) * 4.0 if not bool(n["locked"]) else 0.0)
		if bool(n["locked"]):
			_dashed(a, b, col)
		else:
			draw_line(a, b, col, w, true)
	for id in nodes:
		var n: Dictionary = nodes[id]
		var p: Vector2 = n["pos"]
		var locked := bool(n["locked"])
		if String(id) == current:
			draw_circle(p, R_NODE + 11.0, Color(UIKit.ACCENT2.r, UIKit.ACCENT2.g, UIKit.ACCENT2.b, 0.25))
		if String(n["kind"]) == "you":
			draw_circle(p, R_NODE * 0.8, Color(0.12, 0.14, 0.22))
			draw_arc(p, R_NODE * 0.8, 0, TAU, 32, UIKit.ACCENT2, 3.0, true)
			_text(font, p, Loc.t("phone.you"), 15, UIKit.TEXT)
			continue
		if locked:
			draw_circle(p, R_NODE, Color(0.08, 0.09, 0.12))
			draw_arc(p, R_NODE, 0, TAU, 32, Color(0.3, 0.32, 0.4), 2.0, true)
			_text(font, p, "?", 26, Color(0.45, 0.48, 0.55))
			_text(font, p + Vector2(0, R_NODE + 14.0), "???", 14, UIKit.DIM)
			continue
		_portrait(p, _look(String(id)))
		var t := trust_of(String(id))
		draw_arc(p, R_NODE + 4.0, 0, TAU, 40, Color(0.15, 0.17, 0.24), 5.0, true)
		if t >= 0.0:
			var col := Color(1.0, 0.35, 0.35).lerp(UIKit.ACCENT, clampf(t, 0.0, 1.0))
			draw_arc(p, R_NODE + 4.0, -PI / 2.0, -PI / 2.0 + TAU * clampf(t, 0.0, 1.0), 40, col, 5.0, true)
		else:
			draw_arc(p, R_NODE + 4.0, 0, TAU, 40, UIKit.ACCENT2.darkened(0.2), 3.0, true)
		_text(font, p + Vector2(0, R_NODE + 16.0), Game.session.contact_name(String(id)).split(" ")[0], 15, UIKit.TEXT)

func _portrait(p: Vector2, look: Dictionary) -> void:
	ContactsGraph.portrait(self, p, R_NODE, look)

## Small flat portrait from the same look data the 3D characters use.
static func portrait(ci: CanvasItem, p: Vector2, rn: float, look: Dictionary) -> void:
	var shirt := Color(String(look.get("shirt", "#444455")))
	var skin := Color(String(look.get("skin", "#d8a878")))
	var hair := Color(String(look.get("hair", "#2a2020")))
	ci.draw_circle(p, rn, Color(0.1, 0.12, 0.18))
	# shoulders: the lower segment of the round frame
	var sh := PackedVector2Array()
	var a0 := asin(0.42)
	for i in 17:
		var a := lerpf(a0, PI - a0, float(i) / 16.0)
		sh.append(p + Vector2(cos(a), sin(a)) * (rn - 1.0))
	ci.draw_colored_polygon(sh, shirt)
	# head
	var hc := p + Vector2(0, -rn * 0.12)
	ci.draw_circle(hc, rn * 0.5, skin)
	var style := String(look.get("hair_style", "short"))
	if style != "bald":
		var pts := PackedVector2Array()
		for i in 13:
			var a := PI + PI * float(i) / 12.0
			pts.append(hc + Vector2(cos(a), sin(a) * 0.8) * rn * 0.54)
		pts.append(hc + Vector2(rn * 0.54, rn * 0.02))
		ci.draw_colored_polygon(pts, hair)
		if style == "long":
			ci.draw_rect(Rect2(hc + Vector2(-rn * 0.56, -rn * 0.05), Vector2(rn * 0.18, rn * 0.55)), hair)
			ci.draw_rect(Rect2(hc + Vector2(rn * 0.38, -rn * 0.05), Vector2(rn * 0.18, rn * 0.55)), hair)
	if look.has("cap"):
		ci.draw_rect(Rect2(hc + Vector2(-rn * 0.55, -rn * 0.5), Vector2(rn * 1.1, rn * 0.22)), Color(String(look["cap"])))
	var eye := Color(0.08, 0.08, 0.1)
	ci.draw_circle(hc + Vector2(-rn * 0.18, rn * 0.05), rn * 0.07, eye)
	ci.draw_circle(hc + Vector2(rn * 0.18, rn * 0.05), rn * 0.07, eye)
	if bool(look.get("beard", false)):
		ci.draw_circle(hc + Vector2(0, rn * 0.3), rn * 0.25, hair)
	if bool(look.get("glasses", false)):
		ci.draw_arc(hc + Vector2(-rn * 0.18, rn * 0.05), rn * 0.13, 0, TAU, 12, Color(0.9, 0.9, 0.95), 1.5)
		ci.draw_arc(hc + Vector2(rn * 0.18, rn * 0.05), rn * 0.13, 0, TAU, 12, Color(0.9, 0.9, 0.95), 1.5)

func _text(font: Font, center_pos: Vector2, text: String, fs: int, col: Color) -> void:
	var w := font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x
	var pos := center_pos + Vector2(-w / 2.0, fs * 0.35)
	draw_string_outline(font, pos, text, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, 4, Color(0, 0, 0, 0.85))
	draw_string(font, pos, text, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, col)

func _dashed(a: Vector2, b: Vector2, col: Color) -> void:
	var len := a.distance_to(b)
	var dir := (b - a) / maxf(len, 0.001)
	var d := 0.0
	while d < len:
		draw_line(a + dir * d, a + dir * minf(d + 8.0, len), col, 2.0)
		d += 14.0
