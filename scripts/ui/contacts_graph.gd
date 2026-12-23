class_name ContactsGraph
extends Control
## Phone contacts as a network: you in the middle, your contacts around you,
## people they introduced you to further out. Each portrait has a ring that
## fills with trust; locked contacts are dark "?" nodes with a hint on how
## to reach them. Clicking a node selects it (see `selected`).

signal selected(id: String)

const R_NODE := 30.0
var nodes: Dictionary = {}  # id -> {"pos", "parent", "locked", "kind"}
var current := ""
## "" = everyone, else a district id: only the people who hang out there.
var district := ""

func _ready() -> void:
	if custom_minimum_size == Vector2.ZERO:
		custom_minimum_size = Vector2(560, 470)
	mouse_filter = Control.MOUSE_FILTER_STOP
	focus_mode = Control.FOCUS_ALL
	resized.connect(_layout)
	PortraitFactory.follow(self)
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
	if district != "":
		var here := func(id: String) -> bool:
			return district == "lantern" if PortraitFactory.SPECIAL.has(id) else Game.session.district_of(id) == district
		# someone introduced by a person from elsewhere starts at the centre here
		for p in children.keys():
			var kept: Array = (children[p] as Array).filter(func(k: Variant) -> bool: return here.call(String(k)))
			if not here.call(String(p)):
				roots.append_array(kept)
				kept = []
			children[p] = kept
		roots = roots.filter(func(r: Variant) -> bool: return here.call(String(r)))
	var c := size / 2.0 if size.x > 0 else custom_minimum_size / 2.0
	# elliptical rings that use the whole panel, leaving room for names
	var r2 := Vector2(c.x - R_NODE - 26.0, c.y - R_NODE - 22.0)
	var crowded := roots.size() > 9
	if crowded:
		# people who brought friends sit between people who did not
		var with := roots.filter(func(r: Variant) -> bool: return not (children.get(String(r), []) as Array).is_empty())
		var rest := roots.filter(func(r: Variant) -> bool: return not r in with)
		var total := roots.size()
		var step := float(total) / maxf(1.0, with.size())
		roots = []
		var next := 1.0
		while roots.size() < total:
			if not with.is_empty() and (rest.is_empty() or float(roots.size()) >= next):
				roots.append(with.pop_front())
				next += step
			else:
				roots.append(rest.pop_front())
	nodes["you"] = {"pos": c, "parent": "", "locked": false, "kind": "you"}
	var outer := false
	for i in roots.size():
		var id := String(roots[i])
		# many contacts: every other one moves outwards, unless they brought friends
		outer = crowded and not outer and (children.get(id, []) as Array).is_empty()
		var r1 := r2 * ((0.86 if outer else 0.5) if crowded else 0.55)
		var a := -PI / 2.0 + TAU * float(i) / float(roots.size())
		nodes[id] = {"pos": c + Vector2(cos(a), sin(a)) * r1, "parent": "you", "locked": _locked(id), "kind": "special" if PortraitFactory.SPECIAL.has(id) else "customer"}
		var kids: Array = children.get(id, [])
		for k in kids.size():
			var spread := 0.32 * (float(k) - float(kids.size() - 1) / 2.0)
			nodes[String(kids[k])] = {"pos": c + Vector2(cos(a + spread), sin(a + spread)) * r2, "parent": id, "locked": _locked(String(kids[k])), "kind": "customer"}
	if current == "" or not nodes.has(current):
		var ids: Array = nodes.keys().filter(func(k: Variant) -> bool: return String(k) != "you")
		current = "mara" if nodes.has("mara") else (String(ids[0]) if not ids.is_empty() else "")
	queue_redraw()

func _locked(id: String) -> bool:
	var cs: CustomerState = Game.session.customers.get(id)
	return cs != null and not cs.unlocked

func trust_of(id: String) -> float:
	var cs: CustomerState = Game.session.customers.get(id)
	return -1.0 if cs == null else cs.trust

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
	draw_rect(Rect2(Vector2.ZERO, size), Color("10131b"))
	var gx := 0.0
	while gx < size.x:
		draw_line(Vector2(gx, 0), Vector2(gx, size.y), Color(1, 1, 1, 0.045))
		gx += 31.0
	var gy := 0.0
	while gy < size.y:
		draw_line(Vector2(0, gy), Vector2(size.x, gy), Color(1, 1, 1, 0.045))
		gy += 31.0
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
		PortraitFactory.draw_face(self, p, R_NODE, PortraitFactory.look_of(String(id)))
		var t := trust_of(String(id))
		if t >= 0.0:
			_relation_ring(p, t)
		else:
			draw_arc(p, R_NODE + 4.0, 0, TAU, 40, Color("f4f4f4") if String(id) != "vex" else Color("e0a030"), 4.0, true)
			if String(id) == "vex":
				_text(font, p + Vector2(0, -R_NODE - 10.0), Loc.t("rel.supplier"), 13, Color("e0a030"))
		_text(font, p + Vector2(0, R_NODE + 16.0), Game.session.contact_name(String(id)).split(" ")[0], 15, UIKit.TEXT)

## Five colours from hostile to loyal; the marker shows where you stand.
func _relation_ring(p: Vector2, t: float) -> void:
	var r := R_NODE + 5.0
	var a0 := PI * 0.75
	var sweep := PI * 1.5
	for i in 5:
		var on := int(clampf(t, 0.0, 0.999) * 5.0) == i
		var col: Color = MeterBar.REL[i]
		draw_arc(p, r, a0 + sweep * i / 5.0 + 0.04, a0 + sweep * (i + 1) / 5.0 - 0.04, 10, col if on else col.darkened(0.3), 7.0 if on else 4.5, true)
	var a := a0 + sweep * clampf(t, 0.0, 1.0)
	var d := Vector2(cos(a), sin(a))
	var n := Vector2(-d.y, d.x)
	draw_colored_polygon([p + d * (r - 4.0), p + d * (r + 9.0) + n * 6.0, p + d * (r + 9.0) - n * 6.0], Color.WHITE)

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
