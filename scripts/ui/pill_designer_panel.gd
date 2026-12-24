class_name PillDesignerPanel
extends ModalPanel
## Tablet designer: shape, two colours, pattern, a 12x12 imprint you can
## draw yourself, contents, additive and name, with a turning 3D preview.

var station: Station
var design: Dictionary = {}
var bits: Array = []
var name_edit: LineEdit
var stage: Node3D
var model: Node3D
var grid: MotifGrid
var list_box: HBoxContainer
var info: Label
var err: Label
var opts: Dictionary = {}      # field -> OptionButton
var opt_ids: Dictionary = {}   # field -> Array of values
var groups: Dictionary = {}    # field -> Array of [value, Button]
var _dirty := false

func setup(p_station: Station, pill_id: String = "") -> void:
	station = p_station
	build_frame(Loc.t("pill.title"), Vector2(1240, 660))
	var top := UIKit.hbox(body, 8)
	list_box = top
	var row := UIKit.hbox(body, 22)
	_build_preview(UIKit.vbox(row, 8))
	_build_look(UIKit.vbox(row, 6))
	_build_motif(UIKit.vbox(row, 6))
	var known := PillDesign.decode(pill_id)
	if known.is_empty():
		_load(PillDesign.default_design(), "")
	else:
		_load(known, Game.db.item_name(pill_id))

func _build_preview(c: VBoxContainer) -> void:
	var holder := SubViewportContainer.new()
	holder.custom_minimum_size = Vector2(330, 290)
	holder.stretch = true
	c.add_child(holder)
	var vp := SubViewport.new()
	vp.own_world_3d = true
	vp.transparent_bg = true
	vp.msaa_3d = Viewport.MSAA_4X
	holder.add_child(vp)
	var env := Environment.new()
	env.background_mode = Environment.BG_CLEAR_COLOR
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.8, 0.8, 0.86)
	env.ambient_light_energy = 0.55
	var we := WorldEnvironment.new()
	we.environment = env
	vp.add_child(we)
	var sun := DirectionalLight3D.new()
	sun.rotation = Vector3(-0.8, 0.5, 0)
	sun.light_energy = 1.1
	vp.add_child(sun)
	var cam := Camera3D.new()
	cam.position = Vector3(0, 2.5, 2.1)
	cam.fov = 42
	vp.add_child(cam)
	cam.look_at_from_position(cam.position, Vector3.ZERO, Vector3.UP)
	stage = Node3D.new()
	vp.add_child(stage)
	var nr := UIKit.hbox(c, 6)
	name_edit = LineEdit.new()
	name_edit.custom_minimum_size = Vector2(275, 42)
	name_edit.max_length = 24
	name_edit.placeholder_text = Loc.t("pill.name")
	name_edit.add_theme_font_size_override("font_size", 20)
	nr.add_child(name_edit)
	UIKit.button(nr, "🎲", func() -> void: name_edit.text = Game.session.random_mix_name(RandomNumberGenerator.new()), 48)
	info = UIKit.label(c, "", 15, UIKit.TEXT, 330)
	err = UIKit.label(c, "", 15, Color(1.0, 0.5, 0.4), 330)
	UIKit.button(c, Loc.t("pill.save"), _save, 330).custom_minimum_size.y = 50

func _build_look(c: VBoxContainer) -> void:
	UIKit.label(c, Loc.t("pill.shape"), 16, UIKit.ACCENT)
	_choice(c, "shape", PillDesign.SHAPES, "pill.sh.", 3)
	UIKit.label(c, Loc.t("pill.pattern"), 16, UIKit.ACCENT)
	_choice(c, "pattern", PillDesign.PATTERNS, "pill.pt.", 3)
	for f in ["c1", "c2"]:
		UIKit.label(c, Loc.t("pill.color1" if f == "c1" else "pill.color2"), 16, UIKit.ACCENT)
		var g := GridContainer.new()
		g.columns = 8
		c.add_child(g)
		groups[f] = []
		for i in PillDesign.COLORS.size():
			var idx := i
			var b := UIKit.button(g, "", func() -> void: _set_field(f, idx), 40)
			b.custom_minimum_size = Vector2(40, 30)
			(groups[f] as Array).append([i, b])

func _choice(c: VBoxContainer, field: String, values: Array, key: String, cols: int) -> void:
	var g := GridContainer.new()
	g.columns = cols
	c.add_child(g)
	groups[field] = []
	for v in values:
		var val: String = v
		var b := UIKit.button(g, Loc.t(key + val), func() -> void: _set_field(field, val), 122)
		b.add_theme_font_size_override("font_size", 14)
		(groups[field] as Array).append([val, b])

func _build_motif(c: VBoxContainer) -> void:
	UIKit.label(c, Loc.t("pill.motif"), 16, UIKit.ACCENT, 390)
	var row := UIKit.hbox(c, 12)
	grid = MotifGrid.new()
	grid.panel = self
	grid.custom_minimum_size = Vector2(228, 228)
	row.add_child(grid)
	var g := GridContainer.new()
	g.columns = 3
	row.add_child(g)
	for m in PillDesign.MOTIFS:
		var hex := PillDesign.motif_hex(PillDesign.MOTIFS[m])
		var b := UIKit.button(g, "", func() -> void: _set_motif(hex), 48)
		b.custom_minimum_size = Vector2(48, 48)
		var ic := MotifIcon.new()
		ic.bits = PillDesign.motif_bits(hex)
		ic.set_anchors_preset(Control.PRESET_FULL_RECT)
		ic.mouse_filter = Control.MOUSE_FILTER_IGNORE
		b.add_child(ic)
		if m == "none":
			b.tooltip_text = Loc.t("pill.motif_clear")
	UIKit.label(c, Loc.t("pill.draw_hint"), 13, UIKit.DIM)
	_option(c, "main", PillDesign.CONTENTS.keys(), false)
	_option(c, "second", PillDesign.CONTENTS.keys(), true)
	var adds: Array = []
	for id in Game.db.items:
		if Game.db.is_additive(id) and not bool(Game.db.item(id).get("flavor", false)):
			adds.append(id)
	_option(c, "additive", adds, true)

func _option(c: VBoxContainer, field: String, ids: Array, optional: bool) -> void:
	var r := UIKit.hbox(c, 8)
	UIKit.label(r, Loc.t("pill." + field), 15, UIKit.ACCENT, 130)
	var o := OptionButton.new()
	o.custom_minimum_size.x = 250
	r.add_child(o)
	var vals: Array = [""] if optional else []
	vals.append_array(ids)
	for id in vals:
		var txt := Loc.t("pill.nothing")
		if String(id) != "":
			txt = Game.db.item_name(id)
			if field == "additive":
				txt += " → " + Effects.display(Game.db, Game.db.additive_effect(id))
		o.add_item(txt)
	o.item_selected.connect(func(i: int) -> void: _set_field(field, vals[i]))
	opts[field] = o
	opt_ids[field] = vals

func _load(d: Dictionary, pill_name: String) -> void:
	design = d.duplicate()
	bits = PillDesign.motif_bits(String(design["motif"]))
	name_edit.text = pill_name if pill_name != "" else Game.session.random_mix_name(RandomNumberGenerator.new())
	refresh()

func _set_field(field: String, v: Variant) -> void:
	design[field] = v
	if String(design["second"]) == String(design["main"]):
		design["second"] = ""
	refresh()

func _set_motif(hex: String) -> void:
	design["motif"] = hex
	bits = PillDesign.motif_bits(hex)
	refresh()

func paint(cell: Vector2i, on: bool) -> void:
	if cell.x < 0 or cell.y < 0 or cell.x >= PillDesign.N or cell.y >= PillDesign.N:
		return
	var i := cell.y * PillDesign.N + cell.x
	if bool(bits[i]) == on:
		return
	bits[i] = on
	design["motif"] = PillDesign.bits_hex(bits)
	grid.queue_redraw()
	_dirty = true

func refresh() -> void:
	err.text = ""
	_dirty = false
	for field in groups:
		for e in groups[field]:
			var b := e[1] as Button
			var on := str(e[0]) == str(design[field])
			if field in ["c1", "c2"]:
				var sb := StyleBoxFlat.new()
				sb.bg_color = PillDesign.color(int(e[0]))
				sb.set_corner_radius_all(6)
				sb.set_border_width_all(4 if on else 1)
				sb.border_color = UIKit.ACCENT2 if on else Color(0, 0, 0, 0.6)
				for st in ["normal", "hover", "pressed"]:
					b.add_theme_stylebox_override(st, sb)
			else:
				b.add_theme_color_override("font_color", UIKit.ACCENT2 if on else UIKit.TEXT)
	for f in opts:
		(opts[f] as OptionButton).select((opt_ids[f] as Array).find(design[f]))
	grid.queue_redraw()
	_refresh_model()
	_refresh_list()
	_refresh_info()

func _refresh_model() -> void:
	UIKit.clear(stage)
	model = Node3D.new()
	stage.add_child(model)
	var mi := MeshInstance3D.new()
	mi.mesh = PillModels.mesh(String(design["shape"]))
	var m := StandardMaterial3D.new()
	m.albedo_texture = ImageTexture.create_from_image(PillModels.image(design))
	m.roughness = 0.5
	mi.material_override = m
	model.add_child(mi)

func _refresh_list() -> void:
	var s := Game.session
	UIKit.clear(list_box)
	UIKit.label(list_box, Loc.t("pill.my", {"n": s.active_pills().size(), "max": PillDesign.MAX_DESIGNS}), 15, UIKit.DIM)
	var flow := HFlowContainer.new()
	flow.custom_minimum_size.x = 860
	list_box.add_child(flow)
	for p in s.active_pills():
		var id := String(p["id"])
		var nm := String(p["name"])
		var b := UIKit.button(flow, "", func() -> void: _load(PillDesign.decode(id), nm), 46)
		b.custom_minimum_size = Vector2(46, 46)
		b.tooltip_text = nm
		ItemIcon.make(b, id, 44.0)
	UIKit.button(flow, Loc.t("pill.new"), func() -> void: _load(PillDesign.default_design(), ""))
	var cur := PillDesign.encode(design)
	if s.active_pills().any(func(p): return String(p["id"]) == cur):
		UIKit.button(flow, Loc.t("pill.retire"), func() -> void:
			s.retire_pill(cur)
			refresh())

func _refresh_info() -> void:
	var id := PillDesign.encode(design)
	var r := PillDesign.recipe_def(id, design, "")
	var parts: Array = []
	for k in r["inputs"]:
		parts.append("%d× %s" % [int(r["inputs"][k]), Game.db.item_name(k)])
	var lines := [Loc.t("pill.needs", {"n": PillDesign.PER_BATCH, "list": ", ".join(parts)}),
		Loc.t("pill.value", {"v": int(PillDesign.item_def(design, "", Game.db)["base_value"])})]
	if String(design["additive"]) != "":
		lines.append(Loc.t("pill.effect", {"fx": Effects.display(Game.db, Game.db.additive_effect(design["additive"]))}))
	var sold := int(Game.session.pill_sold.get(id, 0))
	if sold > 0:
		lines.append(Loc.t("pill.fame", {"n": sold, "p": int(round((Game.session.pill_fame(id) - 1.0) * 100.0))}))
	info.text = "\n".join(lines)

func _save() -> void:
	var r := Game.session.create_pill(design, name_edit.text)
	if not r["ok"]:
		Sfx.play(self, "error")
		err.text = Loc.t(String(r["err"]))
		return
	(root_ui as UIRoot).open_station(station, PillDesign.recipe_id(String(r["id"])))

func _process(delta: float) -> void:
	if model != null:
		model.rotation.y = sin(Time.get_ticks_msec() / 1400.0) * 0.5
		model.rotation.x = sin(Time.get_ticks_msec() / 2300.0) * 0.18
	# redraw the texture once per stroke, not for every pixel
	if _dirty and not Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT) and not Input.is_mouse_button_pressed(MOUSE_BUTTON_RIGHT):
		refresh()

## The 12x12 drawing area.
class MotifGrid extends Control:
	var panel: PillDesignerPanel

	func _cell(p: Vector2) -> Vector2i:
		return Vector2i((p / size * PillDesign.N).floor())

	func _gui_input(e: InputEvent) -> void:
		if e is InputEventMouseButton and e.pressed and e.button_index in [MOUSE_BUTTON_LEFT, MOUSE_BUTTON_RIGHT]:
			panel.paint(_cell(e.position), e.button_index == MOUSE_BUTTON_LEFT)
			accept_event()
		elif e is InputEventMouseMotion and e.button_mask & (MOUSE_BUTTON_MASK_LEFT | MOUSE_BUTTON_MASK_RIGHT):
			panel.paint(_cell(e.position), (e.button_mask & MOUSE_BUTTON_MASK_LEFT) != 0)
			accept_event()

	func _draw() -> void:
		var c := size / PillDesign.N
		var base := PillDesign.color(int(panel.design.get("c1", 0)))
		draw_rect(Rect2(Vector2.ZERO, size), base)
		for i in panel.bits.size():
			var r := Rect2(Vector2(i % PillDesign.N, i / PillDesign.N) * c, c)
			if bool(panel.bits[i]):
				draw_rect(r, base.darkened(0.6))
			draw_rect(r, Color(0, 0, 0, 0.18), false, 1.0)

class MotifIcon extends Control:
	var bits: Array = []

	func _draw() -> void:
		var c := (size - Vector2(10, 10)) / PillDesign.N
		for i in bits.size():
			if bool(bits[i]):
				draw_rect(Rect2(Vector2(5, 5) + Vector2(i % PillDesign.N, i / PillDesign.N) * c, c + Vector2(0.5, 0.5)), UIKit.TEXT)
