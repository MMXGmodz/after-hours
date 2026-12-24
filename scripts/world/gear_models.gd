class_name GearModels
extends RefCounted
## Models of grow gear, set-up stations, tables, closets, wall pieces and
## other furniture from data/furniture.json. Metres, on y = 0, front -Z.
## Child nodes that change while you play are called "Show" (contents),
## "HandH"/"HandM" (clock hands), "Screen" and "Text".

const STEEL := Color(0.62, 0.65, 0.68)
const DARK := Color(0.12, 0.125, 0.14)
const WOOD := Color(0.42, 0.27, 0.16)
const OAK := Color(0.62, 0.44, 0.26)
const BRASS := Color(0.78, 0.6, 0.28)
const GOLD := Color(0.95, 0.72, 0.22)
const WHITE := Color(0.9, 0.9, 0.88)

static func height(id: String) -> float:
	return float({"suspension_rack": 1.75, "lamp_halogen": 0.42, "lamp_led": 0.34, "lamp_full": 0.36, "ac_unit": 0.95, "sprinkler_pot": 0.75, "sprinkler_big": 1.5,
		"soil_pourer": 1.55, "st_pack": 1.35, "st_pack2": 1.7, "st_mix": 1.35, "st_chem": 1.65, "st_oven": 1.55, "st_cauldron": 1.35, "st_dry": 2.0, "st_press": 1.9,
		"st_spawn": 1.6, "st_bed": 0.95, "bed": 0.7, "coffee_table": 0.42, "table_wood": 0.76, "table_metal": 0.76, "table_plastic": 0.72, "tv": 0.78,
		"toilet_used": 0.85, "toilet_gold": 0.85, "safe": 0.85, "rack_s": 1.2, "rack_m": 1.8, "rack_l": 2.1, "closet_s": 1.4, "closet_m": 1.85, "closet_l": 2.0,
		"closet_xl": 2.2, "display_cabinet": 1.85, "wall_shelf": 0.45, "mat_1": 0.02, "mat_2": 0.02, "mat_4": 0.02, "rug_persian": 0.02, "sign_wood": 0.4,
		"sign_metal": 0.4, "wall_lamp_old": 0.5, "wall_lamp_new": 0.4, "clock_grand": 2.05, "clock_wall": 0.4,
		"art_1": 0.8, "art_2": 1.0, "art_3": 1.0, "art_4": 1.0, "art_5": 1.1, "art_6": 1.1}.get(id, 0.9))

static func _b(n: Node3D, size: Vector3, pos: Vector3, col: Color, glow: float = 0.0, surf: String = "", r: float = -1.0) -> Node3D:
	return Geo.box(n, size, pos, col, false, glow, surf, r)

static func _c(n: Node3D, r: float, h: float, pos: Vector3, col: Color, glow: float = 0.0, top: float = -1.0) -> MeshInstance3D:
	return Geo.cylinder(n, r, h, pos, col, glow, "", top)

static func _legs(n: Node3D, w: float, d: float, h: float, t: float, col: Color) -> void:
	for sx in [-1.0, 1.0]:
		for sz in [-1.0, 1.0]:
			_b(n, Vector3(t, h, t), Vector3(sx * (w - t) / 2, h / 2, sz * (d - t) / 2), col)

static func _show(n: Node3D, spots: Array = [], scl: float = 1.0) -> Node3D:
	var s := Node3D.new()
	s.name = "Show"
	s.set_meta("spots", spots)
	s.set_meta("scale", scl)
	n.add_child(s)
	return s

static func _light(n: Node3D, pos: Vector3, col: Color, energy: float, reach: float) -> OmniLight3D:
	var l := OmniLight3D.new()
	l.position = pos
	l.light_color = col
	l.light_energy = energy
	l.omni_range = reach
	l.distance_fade_enabled = true
	l.distance_fade_begin = 28.0
	n.add_child(l)
	return l

static func _item(n: Node3D, id: String, pos: Vector3, scl: float = 1.0, yaw: float = PI) -> Node3D:
	var m := ItemModels.build(n, id)
	m.position = pos
	m.rotation.y = yaw
	m.scale = Vector3.ONE * scl
	return m

static func _bar(n: Node3D, a: Vector3, b: Vector3, r: float, col: Color) -> void:
	var m := _c(n, r, a.distance_to(b), (a + b) / 2, col)
	var d := (b - a).normalized()
	if absf(d.y) < 0.999:
		m.quaternion = Quaternion(Vector3.UP, d)

static var _green: Dictionary = {}

## All leaves of a plant at one of ten stages in a single mesh.
static func _leaf_mesh(stage: int, h: float, coca: bool) -> ArrayMesh:
	var key := "%d|%.2f|%s" % [stage, h, coca]
	if _green.has(key):
		return _green[key]
	var g := clampf(stage / 10.0, 0.04, 1.0)
	var tall := h * (0.12 + 0.88 * sqrt(g))
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var rings := 2 + int(g * 6.0)
	for i in rings:
		var k := float(i + 1) / rings
		var l := (0.1 + 0.2 * g) * (1.15 - 0.6 * k)
		var fans := 4 if i % 2 == 0 else 5
		for f in fans:
			var yaw := TAU * f / fans + i * 0.7
			var fingers := 5 if g > 0.25 and not coca else 1
			for p in fingers:
				var off := p - (fingers - 1) / 2.0
				var ll := l * (1.0 - 0.2 * absf(off))
				var b := Basis(Vector3.UP, yaw + off * 0.34) * Basis(Vector3.RIGHT, 1.15 - 0.5 * k)
				st.append_from(GeoMesh.leaf(ll, ll * (0.45 if coca else (0.3 if fingers == 1 else 0.16)), 0.7), 0, Transform3D(b, Vector3(0, tall * (0.18 + 0.8 * k), 0)))
	_green[key] = st.commit()
	return _green[key]

static var _bud_shape: ArrayMesh

## One flower: a cone of small calyxes, one unit thick and about three high.
static func _bud_mesh() -> ArrayMesh:
	if _bud_shape != null:
		return _bud_shape
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var sm := SphereMesh.new()
	sm.radius = 1.0
	sm.height = 2.0
	sm.radial_segments = 8
	sm.rings = 4
	var n := 58
	for i in n:
		var t := float(i) / (n - 1)
		var a := i * 2.39996
		var w := (0.78 * sin(PI * clampf(t * 0.8 + 0.18, 0.0, 1.0)) + 0.06) * (1.0 + 0.12 * sin(i * 1.7))
		var s := lerpf(0.3, 0.17, t) * (1.0 + 0.2 * sin(i * 2.3))
		var b := Basis(Vector3.UP, -a) * Basis(Vector3.FORWARD, 0.9 - t * 0.6)
		st.append_from(sm, 0, Transform3D(b.scaled(Vector3.ONE * s) * Basis.from_scale(Vector3(0.75, 1.5, 0.75)), Vector3(cos(a) * w, -1.35 + t * 3.0, sin(a) * w)))
	_bud_shape = st.commit()
	return _bud_shape

## A big potted plant: stem, fans of leaves and, towards the end, buds in
## the colour of the strain. grown 0..1; h = full height above the pot.
static func plant(n: Node3D, at: Vector3, grown: float, col: Color, h: float = 0.85, coca: bool = false) -> void:
	var stage := clampi(roundi(grown * 10.0), 0, 10)
	var g := clampf(stage / 10.0, 0.04, 1.0)
	var tall := h * (0.12 + 0.88 * sqrt(g))
	_c(n, 0.008 + 0.008 * g, tall, at + Vector3(0, tall / 2, 0), Color(0.36, 0.42, 0.2))
	var green := Color(0.2, 0.46, 0.17) if not coca else Color(0.3, 0.55, 0.2)
	var lv := MeshInstance3D.new()
	lv.mesh = _leaf_mesh(stage, h, coca)
	lv.material_override = Geo.mat(green.lerp(col, 0.08), 0.0, 0.6)
	lv.position = at
	n.add_child(lv)
	if g < 0.55:
		return
	var b := (g - 0.5) / 0.5
	if coca:
		for i in 9:
			ItemModels._m(n, ItemModels._sph(0.014 * b), at + Vector3(cos(i * 2.4) * 0.09, tall * (0.45 + 0.06 * i), sin(i * 2.4) * 0.09), Color(0.85, 0.15, 0.12))
		return
	for i in 7:
		var a := i * 1.05 + 0.4
		var top := i == 6
		bud(n, at + (Vector3(0, tall * 1.02, 0) if top else Vector3(cos(a) * 0.11, tall * (0.55 + 0.065 * i), sin(a) * 0.11)), (0.052 if top else 0.036) * (0.4 + 0.6 * b), col)

## One dried or fresh flower.
static func bud(n: Node3D, c: Vector3, r: float, col: Color) -> void:
	var m := MeshInstance3D.new()
	m.mesh = _bud_mesh()
	m.material_override = Geo.mat(col, 0.0, 1.0)
	m.position = c
	m.scale = Vector3.ONE * r
	n.add_child(m)
	for k in 9:
		var a := k * 2.4
		_bar(n, c + Vector3(cos(a) * r * 0.7, (k - 4) * r * 0.28, sin(a) * r * 0.7), c + Vector3(cos(a) * r * 1.15, (k - 3) * r * 0.28, sin(a) * r * 1.15), r * 0.025, Color(0.9, 0.45, 0.12))

static func pot(n: Node3D, at: Vector3, r: float, h: float, soil: Color, filled: bool) -> void:
	_c(n, r * 0.82, h, at + Vector3(0, h / 2, 0), Color(0.12, 0.12, 0.13), 0.0, r)
	_c(n, r * 1.05, h * 0.12, at + Vector3(0, h * 0.95, 0), Color(0.16, 0.16, 0.17))
	if filled:
		_c(n, r * 0.94, 0.012, at + Vector3(0, h * 1.015, 0), soil)

static func _closet(n: Node3D, w: float, d: float, h: float, doors: int, col: Color) -> void:
	_b(n, Vector3(w, h - 0.08, d - 0.03), Vector3(0, h / 2 + 0.04, 0.015), col)
	_b(n, Vector3(w - 0.06, 0.08, d - 0.08), Vector3(0, 0.04, 0.02), DARK)
	_b(n, Vector3(w + 0.03, 0.035, d + 0.02), Vector3(0, h, 0), col.darkened(0.2))
	var dw := (w - 0.04) / doors
	for i in doors:
		var x := -w / 2 + 0.02 + dw * (i + 0.5)
		_b(n, Vector3(dw - 0.015, h - 0.16, 0.022), Vector3(x, h / 2 + 0.04, -d / 2 + 0.012), col.lightened(0.07))
		for k in 5:
			_b(n, Vector3(dw * 0.5, 0.01, 0.006), Vector3(x, h * 0.84 + k * 0.022, -d / 2 - 0.001), col.darkened(0.35))
		var side := 1.0 if i % 2 == 0 else -1.0
		_b(n, Vector3(0.018, 0.16, 0.03), Vector3(x + side * (dw / 2 - 0.05), h * 0.52, -d / 2 - 0.012), Color(0.8, 0.8, 0.8))
		_b(n, Vector3(0.09, 0.045, 0.008), Vector3(x, h * 0.72, -d / 2 - 0.002), Color(0.92, 0.9, 0.82))

static func _rack(n: Node3D, w: float, d: float, h: float, shelves: int, per: int) -> void:
	for sx in [-1.0, 1.0]:
		for sz in [-1.0, 1.0]:
			_b(n, Vector3(0.045, h, 0.045), Vector3(sx * (w / 2 - 0.025), h / 2, sz * (d / 2 - 0.025)), Color(0.17, 0.3, 0.5))
		_bar(n, Vector3(sx * (w / 2 - 0.025), 0.15, -d / 2 + 0.03), Vector3(sx * (w / 2 - 0.025), h * 0.55, d / 2 - 0.03), 0.01, STEEL)
	var spots: Array = []
	for i in shelves:
		var y := 0.12 + i * (h - 0.22) / maxf(1.0, shelves - 1)
		_b(n, Vector3(w - 0.03, 0.03, d - 0.02), Vector3(0, y, 0), OAK, 0.0, "wood")
		for sz in [-1.0, 1.0]:
			_b(n, Vector3(w - 0.05, 0.055, 0.02), Vector3(0, y - 0.02, sz * (d / 2 - 0.01)), Color(0.85, 0.42, 0.12))
		if i < shelves - 1:
			for k in per:
				spots.append(Vector3(-w / 2 + w * (k + 0.5) / per, y + 0.016, 0))
	_show(n, spots, minf(0.95, (h - 0.22) / maxf(1.0, shelves - 1) / 0.42))

static func _grow_lamp(n: Node3D, w: float, d: float, cols: Array, light: Color, energy: float) -> void:
	_b(n, Vector3(w, 0.07, d), Vector3(0, 0.07, 0), DARK)
	for k in 6:
		_b(n, Vector3(0.012, 0.05, d * 0.9), Vector3(-w * 0.4 + k * w * 0.16, 0.125, 0), Color(0.3, 0.31, 0.33))
	var i := 0
	for x in 7:
		for z in 4:
			_b(n, Vector3(w * 0.09, 0.012, d * 0.14), Vector3(-w * 0.42 + x * w * 0.14, 0.03, -d * 0.33 + z * d * 0.22), cols[i % cols.size()], 3.0)
			i += 1
	_wires(n, w, 0.1)
	_light(n, Vector3(0, -0.2, 0), light, energy, 3.6)

static func _wires(n: Node3D, w: float, y: float) -> void:
	for sx in [-1.0, 1.0]:
		var c := _c(n, 0.006, 0.24, Vector3(sx * w * 0.36, y + 0.12, 0), Color(0.7, 0.7, 0.72))
		c.name = "WireL" if sx < 0.0 else "WireR"

static func _frame(n: Node3D, w: float, h: float, col: Color) -> void:
	_b(n, Vector3(w, h, 0.02), Vector3(0, h / 2, 0.015), col.darkened(0.4))
	for e in [[Vector3(w, 0.05, 0.045), Vector3(0, 0.025, 0)], [Vector3(w, 0.05, 0.045), Vector3(0, h - 0.025, 0)], [Vector3(0.05, h, 0.045), Vector3(-w / 2 + 0.025, h / 2, 0)], [Vector3(0.05, h, 0.045), Vector3(w / 2 - 0.025, h / 2, 0)]]:
		_b(n, e[0], e[1], col)

static func _disc(n: Node3D, r: float, pos: Vector3, col: Color, glow: float = 0.0) -> MeshInstance3D:
	var m := _c(n, r, 0.004, pos, col, glow)
	m.rotation.x = PI / 2
	return m

static func _clock_face(n: Node3D, at: Vector3, r: float, face: Color, ink: Color) -> void:
	_disc(n, r, at, face, 0.15)
	for k in 12:
		var a := TAU * k / 12.0
		var t := _b(n, Vector3(0.012 if k % 3 == 0 else 0.006, r * 0.16, 0.004), at + Vector3(sin(a) * r * 0.84, cos(a) * r * 0.84, -0.004), ink)
		t.rotation.z = -a
	for e in [["HandH", r * 0.5, 0.014, -0.007], ["HandM", r * 0.76, 0.009, -0.01]]:
		var p := Node3D.new()
		p.name = e[0]
		p.position = at + Vector3(0, 0, e[3])
		n.add_child(p)
		_b(p, Vector3(e[2], e[1], 0.003), Vector3(0, float(e[1]) * 0.42, 0), ink)
	_disc(n, 0.012, at + Vector3(0, 0, -0.013), ink)

static func _toilet(n: Node3D, c: Color, gold: bool) -> void:
	var glow := 0.12 if gold else 0.0
	_c(n, 0.12, 0.34, Vector3(0, 0.17, -0.02), c, glow, 0.15)
	var bowl := _c(n, 0.13, 0.16, Vector3(0, 0.36, -0.1), c, glow, 0.21)
	bowl.scale.z = 1.25
	var seat := MeshInstance3D.new()
	var t := TorusMesh.new()
	t.inner_radius = 0.12
	t.outer_radius = 0.205
	seat.mesh = t
	seat.material_override = Geo.mat(c.lightened(0.05) if gold else Color(0.82, 0.8, 0.74), glow, 0.25 if gold else 0.4)
	seat.position = Vector3(0, 0.45, -0.1)
	seat.scale = Vector3(1, 0.5, 1.25)
	n.add_child(seat)
	var w := _c(n, 0.12, 0.01, Vector3(0, 0.425, -0.1), Color(0.45, 0.68, 0.75), 0.1)
	w.scale.z = 1.25
	_b(n, Vector3(0.4, 0.03, 0.42), Vector3(0, 0.66, 0.14), c if gold else Color(0.82, 0.8, 0.74), glow, "none").rotation.x = PI / 2 - 0.12
	_b(n, Vector3(0.44, 0.34, 0.17), Vector3(0, 0.66, 0.28), c, glow, "none", 0.03)
	_b(n, Vector3(0.47, 0.035, 0.2), Vector3(0, 0.84, 0.28), c, glow, "none")
	_c(n, 0.03, 0.02, Vector3(0, 0.865, 0.28), Color(0.8, 0.82, 0.84) if not gold else Color(0.9, 0.2, 0.3), 0.2)
	if gold:
		for k in 5:
			ItemModels._m(n, ItemModels._sph(0.016), Vector3(-0.16 + k * 0.08, 0.74, 0.19), [Color(0.9, 0.12, 0.25), Color(0.2, 0.6, 1.0)][k % 2], 0.4)
	else:
		# used, but honest about it
		_b(n, Vector3(0.12, 0.05, 0.005), Vector3(0.1, 0.72, 0.193), Color(0.85, 0.75, 0.3)).rotation.z = 0.2
		_b(n, Vector3(0.004, 0.14, 0.004), Vector3(-0.13, 0.64, 0.194), Color(0.45, 0.4, 0.34)).rotation.z = 0.5
		_b(n, Vector3(0.03, 0.12, 0.004), Vector3(-0.09, 0.3, -0.255), Color(0.6, 0.48, 0.3))

static func build(n: Node3D, id: String) -> bool:
	match id:
		# ------------------------------------------------------------ growing
		"suspension_rack":
			for sx in [-0.7, 0.7]:
				_b(n, Vector3(0.05, 1.72, 0.05), Vector3(sx, 0.86, 0), STEEL)
				_b(n, Vector3(0.06, 0.05, 0.72), Vector3(sx, 0.03, 0), STEEL.darkened(0.2))
				_bar(n, Vector3(sx, 0.4, 0), Vector3(sx, 0.05, 0.3), 0.012, STEEL)
				_bar(n, Vector3(sx, 0.4, 0), Vector3(sx, 0.05, -0.3), 0.012, STEEL)
			_b(n, Vector3(1.46, 0.05, 0.05), Vector3(0, 1.7, 0), STEEL)
			for x in [-0.42, 0.0, 0.42]:
				_c(n, 0.012, 0.03, Vector3(x, 1.665, 0), Color(0.85, 0.42, 0.12))
				for a in 3:
					var ang := a * TAU / 3.0
					_bar(n, Vector3(x, 1.66, 0), Vector3(x + cos(ang) * 0.13, 0.62, sin(ang) * 0.13), 0.003, Color(0.75, 0.72, 0.6))
				pot(n, Vector3(x, 0.45, 0), 0.14, 0.18, WOOD, false)
			_show(n, [Vector3(-0.42, 0.63, 0), Vector3(0, 0.63, 0), Vector3(0.42, 0.63, 0)])
		"lamp_halogen":
			var hood := Color(0.78, 0.8, 0.83)
			for sx in [-1.0, 1.0]:
				_b(n, Vector3(0.76, 0.02, 0.27), Vector3(0, 0.13, sx * 0.12), hood).rotation.x = sx * 0.5
			_b(n, Vector3(0.78, 0.06, 0.12), Vector3(0, 0.2, 0), DARK)
			var tube := _c(n, 0.035, 0.6, Vector3(0, 0.09, 0), Color(1.0, 0.78, 0.38), 4.0)
			tube.rotation.z = PI / 2
			_wires(n, 0.78, 0.2)
			_light(n, Vector3(0, -0.15, 0), Color(1.0, 0.76, 0.42), 2.0, 3.6)
		"lamp_led":
			_grow_lamp(n, 0.98, 0.42, [Color(1.0, 0.15, 0.35), Color(1.0, 0.15, 0.35), Color(0.25, 0.35, 1.0)], Color(0.9, 0.35, 0.95), 2.0)
		"lamp_full":
			_grow_lamp(n, 0.98, 0.64, [Color(1.0, 0.96, 0.85), Color(1.0, 0.9, 0.7), Color(1.0, 0.3, 0.3), Color(0.85, 0.95, 1.0)], Color(1.0, 0.96, 0.86), 2.6)
			_b(n, Vector3(0.3, 0.06, 0.12), Vector3(0, 0.15, 0), GOLD.darkened(0.2))
		"ac_unit":
			_b(n, Vector3(0.86, 0.84, 0.42), Vector3(0, 0.5, 0), WHITE)
			_legs(n, 0.8, 0.38, 0.09, 0.06, DARK)
			_disc(n, 0.29, Vector3(-0.12, 0.52, -0.215), DARK)
			for k in 5:
				var bl := _b(n, Vector3(0.09, 0.25, 0.012), Vector3(-0.12, 0.52, -0.222) + Vector3(sin(k * TAU / 5), cos(k * TAU / 5), 0) * 0.13, Color(0.45, 0.48, 0.52))
				bl.rotation = Vector3(0, 0.35, -k * TAU / 5)
			for k in 4:
				var g := TorusMesh.new()
				g.inner_radius = 0.07 * (k + 1)
				g.outer_radius = 0.07 * (k + 1) + 0.008
				ItemModels._m(n, g, Vector3(-0.12, 0.52, -0.235), Color(0.7, 0.72, 0.74), 0.0, Vector3(PI / 2, 0, 0))
			_b(n, Vector3(0.16, 0.1, 0.012), Vector3(0.31, 0.78, -0.215), Color(0.05, 0.1, 0.12))
			var t := Geo.label(n, "18°", Vector3(0.31, 0.78, -0.226), 24, Color(0.4, 0.95, 1.0))
			t.rotation.y = PI
			t.outline_size = 0
			for k in 6:
				_b(n, Vector3(0.18, 0.012, 0.012), Vector3(0.31, 0.3 + k * 0.05, -0.215), Color(0.55, 0.57, 0.6))
		"sprinkler_pot":
			_c(n, 0.1, 0.03, Vector3(0, 0.015, 0), DARK)
			_c(n, 0.014, 0.7, Vector3(0, 0.36, 0), Color(0.2, 0.45, 0.75))
			_bar(n, Vector3(0, 0.7, 0), Vector3(0, 0.72, -0.12), 0.012, Color(0.2, 0.45, 0.75))
			_c(n, 0.05, 0.03, Vector3(0, 0.71, -0.12), Color(0.85, 0.88, 0.9), 0.0, 0.025)
			_b(n, Vector3(0.09, 0.12, 0.06), Vector3(0, 0.3, -0.02), Color(0.92, 0.93, 0.95))
			_b(n, Vector3(0.05, 0.025, 0.01), Vector3(0, 0.33, -0.053), Color(0.3, 0.9, 0.6), 1.4)
		"sprinkler_big":
			_c(n, 0.24, 0.05, Vector3(0, 0.025, 0), DARK)
			_c(n, 0.17, 0.55, Vector3(0, 0.33, 0), Color(0.16, 0.42, 0.78))
			_c(n, 0.18, 0.04, Vector3(0, 0.6, 0), Color(0.12, 0.3, 0.55))
			_c(n, 0.022, 0.8, Vector3(0, 1.0, 0), STEEL)
			for k in 4:
				var a := k * TAU / 4 + 0.4
				var e := Vector3(cos(a) * 0.23, 1.42, sin(a) * 0.23)
				_bar(n, Vector3(0, 1.38, 0), e, 0.013, STEEL)
				_c(n, 0.03, 0.05, e, Color(0.85, 0.42, 0.12), 0.0, 0.015)
			_disc(n, 0.05, Vector3(0, 0.42, -0.172), WHITE)
			_b(n, Vector3(0.006, 0.035, 0.004), Vector3(0.008, 0.43, -0.177), Color(0.8, 0.1, 0.1)).rotation.z = -0.5
		"soil_pourer":
			_legs(n, 0.62, 0.62, 0.95, 0.05, STEEL)
			_c(n, 0.09, 0.42, Vector3(0, 0.95, 0), Color(0.85, 0.42, 0.12), 0.0, 0.33)
			_c(n, 0.34, 0.28, Vector3(0, 1.3, 0), Color(0.85, 0.42, 0.12))
			_c(n, 0.31, 0.02, Vector3(0, 1.43, 0), Color(0.2, 0.13, 0.08))
			for k in 6:
				ItemModels._m(n, ItemModels._sph(0.07), Vector3(cos(k * 1.05) * 0.16, 1.45, sin(k * 1.05) * 0.16), Color(0.24, 0.16, 0.1), 0.0, Vector3.ZERO, Vector3(1, 0.5, 1))
			_c(n, 0.07, 0.22, Vector3(0, 0.66, 0), DARK)
			_bar(n, Vector3(0, 0.58, 0), Vector3(0, 0.4, -0.3), 0.045, DARK)
			_b(n, Vector3(0.2, 0.16, 0.08), Vector3(0.24, 0.72, -0.31), Color(0.2, 0.21, 0.23))
			_b(n, Vector3(0.09, 0.05, 0.01), Vector3(0.24, 0.74, -0.352), Color(0.4, 0.95, 0.5), 1.3)
		# ----------------------------------------------------------- stations
		"st_pack":
			_table_top(n, 1.6, 0.8, 0.86, Color(0.78, 0.8, 0.82))
			_b(n, Vector3(1.55, 0.4, 0.03), Vector3(0, 1.1, 0.37), Color(0.24, 0.3, 0.36))
			for k in 6:
				_item(n, "baggie", Vector3(-0.62 + k * 0.17, 1.02, 0.33), 1.25)
			_b(n, Vector3(0.36, 0.05, 0.3), Vector3(0.52, 0.9, -0.06), DARK)
			_b(n, Vector3(0.3, 0.012, 0.22), Vector3(0.52, 0.935, -0.02), STEEL)
			_b(n, Vector3(0.1, 0.03, 0.01), Vector3(0.52, 0.905, -0.215), Color(0.3, 1.0, 0.5), 1.4)
			_b(n, Vector3(0.6, 0.025, 0.42), Vector3(-0.3, 0.9, -0.1), Color(0.2, 0.42, 0.3))
			_roll(n, Vector3(0.0, 0.96, 0.18))
			_show(n)
		"st_pack2":
			_table_top(n, 2.0, 0.9, 0.86, Color(0.86, 0.88, 0.9))
			_b(n, Vector3(1.9, 0.07, 0.36), Vector3(0, 0.92, -0.18), Color(0.08, 0.08, 0.09))
			for k in 11:
				_c(n, 0.02, 0.36, Vector3(-0.92 + k * 0.184, 0.94, -0.18), STEEL).rotation.x = PI / 2
			_b(n, Vector3(0.62, 0.62, 0.72), Vector3(-0.1, 1.24, 0.02), Color(0.16, 0.42, 0.62))
			_b(n, Vector3(0.44, 0.22, 0.02), Vector3(-0.1, 1.38, -0.35), Color(0.5, 0.8, 0.95), 0.4)
			_b(n, Vector3(0.5, 0.2, 0.05), Vector3(-0.1, 1.06, -0.34), DARK)
			_c(n, 0.06, 0.16, Vector3(-0.1, 1.6, 0.05), Color(0.85, 0.42, 0.12), 0.0, 0.18)
			_b(n, Vector3(0.3, 0.24, 0.05), Vector3(0.72, 1.3, 0.24), DARK).rotation.x = -0.25
			_b(n, Vector3(0.26, 0.19, 0.01), Vector3(0.72, 1.3, 0.212), Color(0.25, 0.9, 0.65), 1.2).rotation.x = -0.25
			_b(n, Vector3(0.05, 0.3, 0.05), Vector3(0.72, 1.04, 0.3), STEEL)
			for k in 3:
				_item(n, "jar", Vector3(0.42 + k * 0.22, 0.95, -0.18), 0.62)
				_item(n, "baggie", Vector3(-0.86 + k * 0.16, 0.95, -0.18), 0.95)
			_show(n)
		"st_mix":
			_table_top(n, 1.5, 0.9, 0.86, Color(0.3, 0.32, 0.37))
			_b(n, Vector3(0.42, 0.08, 0.5), Vector3(-0.35, 0.92, 0.0), Color(0.85, 0.86, 0.88))
			_b(n, Vector3(0.14, 0.42, 0.16), Vector3(-0.35, 1.12, 0.17), Color(0.85, 0.86, 0.88))
			_b(n, Vector3(0.18, 0.13, 0.42), Vector3(-0.35, 1.3, 0.0), Color(0.85, 0.86, 0.88))
			_c(n, 0.11, 0.17, Vector3(-0.35, 1.03, -0.1), STEEL, 0.0, 0.16)
			_c(n, 0.014, 0.18, Vector3(-0.35, 1.17, -0.1), STEEL)
			_c(n, 0.13, 0.01, Vector3(-0.35, 1.1, -0.1), Color(0.65, 0.4, 0.95), 0.6)
			for e in [["viagra", 0.12], ["iodine", 0.32], ["glow_gel", 0.52]]:
				_item(n, e[0], Vector3(e[1], 0.89, 0.22), 0.75)
			for k in 3:
				_c(n, 0.07, 0.07, Vector3(0.12 + k * 0.2, 0.925, -0.14), WHITE, 0.0, 0.09)
				_c(n, 0.075, 0.008, Vector3(0.12 + k * 0.2, 0.955, -0.14), [Color(0.95, 0.35, 0.55), Color(0.35, 0.8, 1.0), Color(0.6, 0.9, 0.3)][k], 0.3)
			_show(n)
		"st_chem":
			_table_top(n, 1.8, 0.8, 0.86, Color(0.9, 0.92, 0.93))
			_b(n, Vector3(1.74, 0.03, 0.2), Vector3(0, 1.42, 0.27), STEEL)
			for sx in [-0.84, 0.84]:
				_b(n, Vector3(0.03, 0.6, 0.03), Vector3(sx, 1.15, 0.34), STEEL)
			for k in 7:
				var c := Color.from_hsv(0.13 * k, 0.65, 0.9)
				_c(n, 0.045, 0.13, Vector3(-0.72 + k * 0.24, 1.5, 0.27), c, 0.25, 0.03)
				_c(n, 0.02, 0.03, Vector3(-0.72 + k * 0.24, 1.58, 0.27), DARK)
			_flask(n, Vector3(-0.5, 0.96, -0.05), 0.15, Color(0.45, 0.85, 1.0))
			_flask(n, Vector3(0.45, 0.89, -0.05), 0.12, Color(1.0, 0.75, 0.3))
			_c(n, 0.12, 0.06, Vector3(-0.5, 0.92, -0.05), DARK)
			for k in 9:
				var a := k * 0.35 - 0.2
				_bar(n, Vector3(-0.5 + k * 0.105, 1.24 + sin(a * 1.1) * 0.1, -0.05), Vector3(-0.5 + (k + 1) * 0.105, 1.24 + sin((a + 0.35) * 1.1) * 0.1, -0.05), 0.012, Color(0.8, 0.92, 0.98))
			_c(n, 0.05, 0.22, Vector3(0.0, 1.0, -0.12), Color(0.85, 0.93, 0.97), 0.1)
			_c(n, 0.046, 0.12, Vector3(0.0, 0.96, -0.12), Color(0.55, 1.0, 0.6), 0.6)
			_show(n)
		"st_oven":
			_b(n, Vector3(0.9, 1.5, 0.76), Vector3(0, 0.79, 0.01), Color(0.84, 0.86, 0.88))
			_b(n, Vector3(0.78, 0.06, 0.7), Vector3(0, 0.03, 0.01), DARK)
			_b(n, Vector3(0.76, 0.78, 0.05), Vector3(0, 0.66, -0.38), Color(0.7, 0.72, 0.75))
			_b(n, Vector3(0.54, 0.5, 0.02), Vector3(0, 0.68, -0.402), Color(0.12, 0.09, 0.08))
			for k in 3:
				_b(n, Vector3(0.48, 0.015, 0.012), Vector3(0, 0.52 + k * 0.15, -0.415), Color(1.0, 0.5, 0.18), 1.8)
			var hd := _c(n, 0.018, 0.6, Vector3(0, 1.0, -0.44), STEEL.lightened(0.2))
			hd.rotation.z = PI / 2
			_b(n, Vector3(0.76, 0.28, 0.03), Vector3(0, 1.3, -0.375), DARK)
			_b(n, Vector3(0.24, 0.1, 0.01), Vector3(-0.18, 1.31, -0.393), Color(1.0, 0.45, 0.15), 1.6)
			for k in 3:
				var kn := _c(n, 0.035, 0.03, Vector3(0.1 + k * 0.11, 1.31, -0.4), WHITE)
				kn.rotation.x = PI / 2
			_c(n, 0.07, 0.03, Vector3(0.25, 1.55, 0.18), STEEL)
			_show(n)
		"st_cauldron":
			for a in 3:
				var ang := a * TAU / 3 + 0.5
				_bar(n, Vector3(cos(ang) * 0.38, 0.4, sin(ang) * 0.38), Vector3(cos(ang) * 0.5, 0.0, sin(ang) * 0.5), 0.035, Color(0.14, 0.14, 0.15))
			var kettle := MeshInstance3D.new()
			kettle.mesh = GeoMesh.lathe([[0.2, 0.0], [0.24, 0.26], [0.42, 0.45], [0.7, 0.54], [0.95, 0.5], [1.04, 0.46], [1.08, 0.55], [1.12, 0.55], [1.12, 0.46], [0.96, 0.44], [0.94, 0.0]], 36)
			kettle.material_override = Geo.mat(Color(0.17, 0.175, 0.19), 0.0, 0.42)
			n.add_child(kettle)
			_c(n, 0.45, 0.02, Vector3(0, 0.99, 0), Color(0.62, 0.78, 0.4), 0.5)
			for k in 7:
				ItemModels._m(n, ItemModels._sph(0.03 + 0.015 * (k % 3)), Vector3(cos(k * 2.2) * 0.26, 1.0, sin(k * 2.2) * 0.26), Color(0.75, 0.9, 0.5), 0.5, Vector3.ZERO, Vector3(1, 0.7, 1))
			_bar(n, Vector3(0.1, 0.95, 0.05), Vector3(0.42, 1.35, 0.2), 0.02, WOOD)
			_c(n, 0.24, 0.06, Vector3(0, 0.05, 0), DARK)
			for k in 8:
				var a := k * TAU / 8
				ItemModels._m(n, ItemModels._cyl(0.02, 0.12, 0.002), Vector3(cos(a) * 0.16, 0.13, sin(a) * 0.16), Color(0.3, 0.6, 1.0), 2.0)
			_show(n)
		"st_dry":
			Barn._rack_mesh(n)
			_show(n)
		"st_press":
			var red := Color(0.8, 0.14, 0.1)
			_b(n, Vector3(1.2, 0.12, 0.9), Vector3(0, 0.62, 0), Color(0.22, 0.23, 0.25))
			_legs(n, 1.16, 0.86, 0.58, 0.09, Color(0.16, 0.16, 0.18))
			for sx in [-1.0, 1.0]:
				_b(n, Vector3(0.12, 1.15, 0.16), Vector3(sx * 0.42, 1.24, 0.05), red)
			_b(n, Vector3(1.0, 0.18, 0.24), Vector3(0, 1.78, 0.05), red)
			_c(n, 0.075, 0.42, Vector3(0, 1.5, 0.05), STEEL)
			_b(n, Vector3(0.46, 0.08, 0.34), Vector3(0, 1.26, 0.05), STEEL)
			_b(n, Vector3(0.52, 0.1, 0.4), Vector3(0, 0.73, 0.05), DARK)
			_item(n, "coke_brick", Vector3(0, 0.78, 0.05), 1.0)
			_bar(n, Vector3(0.48, 1.05, -0.02), Vector3(0.6, 1.5, -0.35), 0.02, STEEL)
			_disc(n, 0.07, Vector3(-0.42, 1.5, -0.035), WHITE)
			_show(n)
		"st_spawn":
			_table_top(n, 1.4, 0.8, 0.86, Color(0.9, 0.92, 0.93))
			# clean box with glove holes
			_b(n, Vector3(0.95, 0.05, 0.6), Vector3(-0.15, 0.91, 0.05), WHITE)
			_b(n, Vector3(0.95, 0.04, 0.6), Vector3(-0.15, 1.53, 0.05), WHITE)
			for sx in [-0.61, 0.31]:
				_b(n, Vector3(0.04, 0.6, 0.6), Vector3(sx, 1.22, 0.05), WHITE)
			_b(n, Vector3(0.95, 0.6, 0.03), Vector3(-0.15, 1.22, 0.34), Color(0.75, 0.8, 0.83))
			ItemModels._m(n, ItemModels._box(Vector3(0.9, 0.58, 0.02)), Vector3(-0.15, 1.22, -0.24), Color(0.75, 0.92, 1.0), 0.0, Vector3.ZERO, Vector3.ONE, 0.22)
			for sx in [-0.38, 0.08]:
				var g := TorusMesh.new()
				g.inner_radius = 0.075
				g.outer_radius = 0.105
				ItemModels._m(n, g, Vector3(sx, 1.12, -0.255), DARK, 0.0, Vector3(PI / 2, 0, 0))
			_b(n, Vector3(0.7, 0.02, 0.08), Vector3(-0.15, 1.5, 0.05), Color(0.8, 0.9, 1.0), 2.2)
			_item(n, "grain_bag", Vector3(-0.35, 0.94, 0.12), 0.85)
			_item(n, "shroom_spawn", Vector3(0.05, 0.94, 0.12), 0.85)
			_item(n, "spore_syringe", Vector3(0.52, 0.89, -0.12), 0.8)
			_show(n)
		"st_bed":
			var m := Color(0.62, 0.64, 0.68)
			_legs(n, 1.56, 1.06, 0.6, 0.06, m.darkened(0.25))
			_b(n, Vector3(1.6, 0.06, 1.1), Vector3(0, 0.6, 0), m)
			for s in [-1.0, 1.0]:
				_b(n, Vector3(1.6, 0.2, 0.04), Vector3(0, 0.72, s * 0.53), m)
				_b(n, Vector3(0.04, 0.2, 1.1), Vector3(s * 0.78, 0.72, 0), m)
			_b(n, Vector3(1.5, 0.12, 1.0), Vector3(0, 0.7, 0), Color(0.3, 0.2, 0.12))
			_show(n)
		# --------------------------------------------------------- furniture
		"bed":
			FurnitureModels.bed(n, Vector2(2.0, 1.5), Color(0.25, 0.42, 0.4))
		"coffee_table":
			_b(n, Vector3(1.1, 0.05, 0.6), Vector3(0, 0.39, 0), OAK, 0.0, "wood")
			_b(n, Vector3(0.96, 0.03, 0.48), Vector3(0, 0.14, 0), OAK.darkened(0.25), 0.0, "wood")
			_legs(n, 1.04, 0.54, 0.37, 0.05, WOOD)
			for k in 3:
				_b(n, Vector3(0.24, 0.018, 0.17), Vector3(-0.28, 0.165 + k * 0.018, 0.02), [Color(0.7, 0.25, 0.2), Color(0.2, 0.4, 0.55), Color(0.85, 0.8, 0.65)][k]).rotation.y = 0.2 * k
		"table_wood":
			_b(n, Vector3(1.0, 0.05, 1.0), Vector3(0, 0.735, 0), OAK, 0.0, "wood")
			_b(n, Vector3(0.88, 0.09, 0.88), Vector3(0, 0.67, 0), WOOD, 0.0, "wood")
			_legs(n, 0.92, 0.92, 0.71, 0.075, WOOD)
		"table_metal":
			_b(n, Vector3(1.0, 0.035, 1.0), Vector3(0, 0.745, 0), STEEL.lightened(0.12), 0.0, "metal")
			_legs(n, 0.96, 0.96, 0.73, 0.045, STEEL.darkened(0.25))
			_b(n, Vector3(0.92, 0.025, 0.92), Vector3(0, 0.22, 0), STEEL, 0.0, "metal")
		"table_plastic":
			var p := Color(0.93, 0.93, 0.9)
			_b(n, Vector3(0.9, 0.04, 0.9), Vector3(0, 0.7, 0), p, 0.0, "plain", 0.02)
			_b(n, Vector3(0.84, 0.05, 0.84), Vector3(0, 0.665, 0), p.darkened(0.08), 0.0, "plain")
			for sx in [-1.0, 1.0]:
				for sz in [-1.0, 1.0]:
					_bar(n, Vector3(sx * 0.36, 0.66, sz * 0.36), Vector3(sx * 0.41, 0.0, sz * 0.41), 0.03, p)
			_c(n, 0.03, 0.045, Vector3(0, 0.71, 0), p.darkened(0.3))
		"tv":
			_b(n, Vector3(1.3, 0.75, 0.05), Vector3(0, 0.39, 0.0), Color(0.05, 0.05, 0.06), 0.0, "none")
			_b(n, Vector3(0.4, 0.3, 0.05), Vector3(0, 0.39, 0.035), DARK)
			_screen(n, Vector3(0, 0.395, -0.028), Vector2(1.24, 0.68))
		"toilet_used":
			_toilet(n, Color(0.86, 0.85, 0.79), false)
		"toilet_gold":
			_toilet(n, GOLD, true)
		"safe":
			_b(n, Vector3(0.7, 0.8, 0.6), Vector3(0, 0.42, 0.02), Color(0.2, 0.23, 0.26), 0.0, "metal", 0.03)
			_b(n, Vector3(0.58, 0.66, 0.05), Vector3(0, 0.43, -0.29), Color(0.27, 0.31, 0.35), 0.0, "metal")
			var dial := _c(n, 0.075, 0.035, Vector3(-0.06, 0.48, -0.33), Color(0.82, 0.84, 0.86))
			dial.rotation.x = PI / 2
			for k in 12:
				_b(n, Vector3(0.004, 0.018, 0.006), Vector3(-0.06 + sin(k * TAU / 12) * 0.088, 0.48 + cos(k * TAU / 12) * 0.088, -0.318), WHITE).rotation.z = -k * TAU / 12
			for k in 3:
				var h := _b(n, Vector3(0.2, 0.022, 0.022), Vector3(0.16, 0.48, -0.35), BRASS, 0.0, "metal")
				h.rotation.z = k * PI / 3
			for y in [0.2, 0.66]:
				_c(n, 0.022, 0.1, Vector3(-0.3, y, -0.31), STEEL)
			_legs(n, 0.66, 0.56, 0.04, 0.08, DARK)
		# ----------------------------------------------------------- storage
		"rack_s": _rack(n, 0.9, 0.45, 1.2, 4, 3)
		"rack_m": _rack(n, 1.5, 0.5, 1.8, 5, 4)
		"rack_l": _rack(n, 2.2, 0.6, 2.1, 5, 6)
		"closet_s": _closet(n, 0.7, 0.5, 1.4, 1, Color(0.36, 0.45, 0.5))
		"closet_m": _closet(n, 1.1, 0.55, 1.85, 2, Color(0.34, 0.42, 0.36))
		"closet_l": _closet(n, 1.5, 0.6, 2.0, 3, Color(0.46, 0.38, 0.3))
		"closet_xl": _closet(n, 2.2, 0.65, 2.2, 4, Color(0.24, 0.26, 0.31))
		"display_cabinet":
			_b(n, Vector3(1.2, 0.36, 0.45), Vector3(0, 0.18, 0), WOOD, 0.0, "wood")
			_b(n, Vector3(1.2, 0.06, 0.45), Vector3(0, 1.82, 0), WOOD, 0.0, "wood")
			_b(n, Vector3(1.16, 1.42, 0.02), Vector3(0, 1.08, 0.21), WOOD.darkened(0.35), 0.0, "wood")
			for sx in [-1.0, 1.0]:
				for sz in [-0.2, 0.2]:
					_b(n, Vector3(0.04, 1.44, 0.04), Vector3(sx * 0.58, 1.08, sz), WOOD, 0.0, "wood")
			var spots: Array = []
			for i in 3:
				if i > 0:
					ItemModels._m(n, ItemModels._box(Vector3(1.12, 0.014, 0.38)), Vector3(0, 0.37 + i * 0.48, 0), Color(0.8, 0.95, 1.0), 0.0, Vector3.ZERO, Vector3.ONE, 0.35)
				for k in 4:
					spots.append(Vector3(-0.42 + k * 0.28, 0.38 + i * 0.48, 0.0))
			ItemModels._m(n, ItemModels._box(Vector3(1.12, 1.4, 0.008)), Vector3(0, 1.08, -0.2), Color(0.8, 0.95, 1.0), 0.0, Vector3.ZERO, Vector3.ONE, 0.12)
			_b(n, Vector3(1.0, 0.015, 0.03), Vector3(0, 1.78, -0.12), Color(1.0, 0.88, 0.65), 2.6)
			_light(n, Vector3(0, 1.5, -0.1), Color(1.0, 0.86, 0.62), 0.6, 1.6)
			for sx in [-0.06, 0.06]:
				_b(n, Vector3(0.015, 0.12, 0.02), Vector3(sx, 0.2, -0.235), BRASS)
			_show(n, spots, 0.85)
		"wall_shelf":
			_b(n, Vector3(1.0, 0.035, 0.27), Vector3(0, 0.1, 0), OAK, 0.0, "wood")
			for sx in [-0.38, 0.38]:
				_b(n, Vector3(0.025, 0.2, 0.02), Vector3(sx, 0.09, 0.125), DARK)
				_bar(n, Vector3(sx, 0.01, 0.12), Vector3(sx, 0.085, -0.09), 0.01, DARK)
			_show(n, [Vector3(-0.41, 0.12, 0), Vector3(-0.25, 0.12, 0), Vector3(-0.08, 0.12, 0), Vector3(0.09, 0.12, 0), Vector3(0.26, 0.12, 0), Vector3(0.42, 0.12, 0)], 0.6)
		# ------------------------------------------------------------- floor
		"mat_1", "mat_2", "mat_4":
			var s := float(id.trim_prefix("mat_"))
			for x in int(s):
				for z in int(s):
					var c := Vector3(x + 0.5 - s / 2, 0.006, z + 0.5 - s / 2)
					_b(n, Vector3(0.995, 0.012, 0.995), c, Color(0.055, 0.055, 0.06), 0.0, "none", 0.004)
					for k in 6:
						_b(n, Vector3(0.9, 0.006, 0.035), c + Vector3(0, 0.007, -0.4 + k * 0.16), Color(0.1, 0.1, 0.108), 0.0, "none", 0.002)
		"rug_persian":
			var g := MeshInstance3D.new()
			g.mesh = GeoMesh.box(Vector3(2.9, 0.014, 2.0), 0.004)
			var mt := StandardMaterial3D.new()
			mt.albedo_texture = _rug_tex()
			mt.uv1_triplanar = false
			mt.roughness = 1.0
			g.material_override = Geo.mat(Color(0.42, 0.07, 0.08), 0.0, 1.0)
			g.position.y = 0.007
			n.add_child(g)
			var top := MeshInstance3D.new()
			var pm := PlaneMesh.new()
			pm.size = Vector2(2.9, 2.0)
			top.mesh = pm
			top.material_override = mt
			top.position.y = 0.0155
			n.add_child(top)
			for sx in [-1.0, 1.0]:
				for k in 38:
					_b(n, Vector3(0.06, 0.006, 0.014), Vector3(sx * 1.47, 0.005, -0.96 + k * 0.052), Color(0.88, 0.82, 0.68), 0.0, "none", 0.0)
		# -------------------------------------------------------------- wall
		"sign_wood":
			for k in 3:
				_b(n, Vector3(0.88 - 0.03 * (k % 2), 0.125, 0.035), Vector3(0.01 * (k - 1), 0.07 + k * 0.13, 0.01), OAK.darkened(0.08 * k), 0.0, "wood")
			for sx in [-0.34, 0.34]:
				_b(n, Vector3(0.05, 0.38, 0.02), Vector3(sx, 0.2, 0.03), WOOD, 0.0, "wood")
			_sign_text(n, Color(0.98, 0.94, 0.82), -0.012)
		"sign_metal":
			_b(n, Vector3(0.9, 0.38, 0.02), Vector3(0, 0.2, 0.02), Color(0.16, 0.36, 0.32), 0.0, "metal", 0.01)
			for e in [[Vector3(0.84, 0.012, 0.006), Vector3(0, 0.36, 0.007)], [Vector3(0.84, 0.012, 0.006), Vector3(0, 0.04, 0.007)], [Vector3(0.012, 0.33, 0.006), Vector3(-0.42, 0.2, 0.007)], [Vector3(0.012, 0.33, 0.006), Vector3(0.42, 0.2, 0.007)]]:
				_b(n, e[0], e[1], WHITE)
			_sign_text(n, WHITE, 0.004)
		"wall_lamp_old":
			_b(n, Vector3(0.13, 0.26, 0.025), Vector3(0, 0.2, 0.13), BRASS, 0.0, "metal", 0.012)
			_bar(n, Vector3(0, 0.14, 0.12), Vector3(0, 0.12, -0.03), 0.013, BRASS)
			_bar(n, Vector3(0, 0.12, -0.03), Vector3(0, 0.2, -0.03), 0.013, BRASS)
			_c(n, 0.05, 0.03, Vector3(0, 0.21, -0.03), BRASS, 0.0, 0.06)
			_c(n, 0.055, 0.17, Vector3(0, 0.31, -0.03), Color(1.0, 0.8, 0.48), 1.8, 0.115)
			ItemModels._m(n, ItemModels._sph(0.02), Vector3(0, 0.09, -0.03), BRASS)
			_light(n, Vector3(0, 0.4, -0.15), Color(1.0, 0.74, 0.42), 1.5, 4.5)
		"wall_lamp_new":
			_b(n, Vector3(0.1, 0.12, 0.03), Vector3(0, 0.2, 0.055), DARK)
			_b(n, Vector3(0.1, 0.34, 0.06), Vector3(0, 0.2, -0.0), Color(0.16, 0.17, 0.19))
			for y in [0.025, 0.375]:
				_b(n, Vector3(0.085, 0.012, 0.05), Vector3(0, y, 0.0), Color(1.0, 0.93, 0.8), 3.5)
			_light(n, Vector3(0, 0.55, -0.08), Color(1.0, 0.9, 0.74), 1.1, 3.8)
			_light(n, Vector3(0, -0.15, -0.08), Color(1.0, 0.9, 0.74), 0.9, 3.4)
		"clock_wall":
			var rim := _c(n, 0.2, 0.035, Vector3(0, 0.2, 0.01), Color(0.75, 0.2, 0.16))
			rim.rotation.x = PI / 2
			_clock_face(n, Vector3(0, 0.2, -0.012), 0.175, WHITE, Color(0.08, 0.08, 0.09))
		"clock_grand":
			var w := Color(0.33, 0.17, 0.09)
			_b(n, Vector3(0.55, 0.36, 0.4), Vector3(0, 0.18, 0), w, 0.0, "wood")
			_b(n, Vector3(0.4, 1.05, 0.3), Vector3(0, 0.88, 0.03), w.darkened(0.1), 0.0, "wood")
			_b(n, Vector3(0.52, 0.5, 0.36), Vector3(0, 1.64, 0.01), w, 0.0, "wood")
			_b(n, Vector3(0.58, 0.05, 0.4), Vector3(0, 1.9, 0), w.lightened(0.1), 0.0, "wood")
			_b(n, Vector3(0.36, 0.09, 0.26), Vector3(0, 1.97, 0.02), w, 0.0, "wood")
			ItemModels._m(n, ItemModels._sph(0.035), Vector3(0, 2.03, 0.02), BRASS)
			_b(n, Vector3(0.28, 0.86, 0.02), Vector3(0, 0.88, -0.13), Color(0.07, 0.05, 0.04))
			var pend := Node3D.new()
			pend.name = "Pendulum"
			pend.position = Vector3(0, 1.26, -0.145)
			n.add_child(pend)
			_b(pend, Vector3(0.012, 0.6, 0.006), Vector3(0, -0.3, 0), BRASS)
			_disc(pend, 0.065, Vector3(0, -0.6, 0), BRASS, 0.1)
			for sx in [-0.09, 0.09]:
				_c(n, 0.022, 0.2, Vector3(sx, 0.95 + sx, -0.135), BRASS)
			_disc(n, 0.205, Vector3(0, 1.64, -0.172), BRASS)
			_clock_face(n, Vector3(0, 1.64, -0.178), 0.18, Color(0.95, 0.91, 0.78), Color(0.12, 0.08, 0.05))
		"art_1", "art_2", "art_3", "art_4", "art_5", "art_6":
			_art(n, int(id.trim_prefix("art_")))
		_:
			return false
	return true

static func _table_top(n: Node3D, w: float, d: float, h: float, col: Color) -> void:
	_b(n, Vector3(w, 0.05, d), Vector3(0, h, 0), col)
	_legs(n, w - 0.04, d - 0.04, h - 0.02, 0.055, STEEL.darkened(0.2))
	_b(n, Vector3(w - 0.12, 0.025, d - 0.14), Vector3(0, 0.28, 0), STEEL)

static func _roll(n: Node3D, at: Vector3) -> void:
	var r := _c(n, 0.05, 0.24, at, Color(0.8, 0.9, 0.97), 0.1)
	r.rotation.z = PI / 2

static func _flask(n: Node3D, at: Vector3, r: float, liquid: Color) -> void:
	ItemModels._m(n, ItemModels._sph(r * 0.88), at + Vector3(0, r * 0.95, 0), liquid, 0.5, Vector3.ZERO, Vector3(1, 0.8, 1))
	ItemModels._m(n, ItemModels._sph(r), at + Vector3(0, r, 0), Color(0.85, 0.95, 1.0), 0.0, Vector3.ZERO, Vector3.ONE, 0.25)
	ItemModels._m(n, ItemModels._cyl(r * 0.25, r * 0.9), at + Vector3(0, r * 2.2, 0), Color(0.85, 0.95, 1.0), 0.0, Vector3.ZERO, Vector3.ONE, 0.35)

static func _screen(n: Node3D, at: Vector3, size: Vector2) -> void:
	var s := Node3D.new()
	s.name = "Screen"
	s.position = at
	s.set_meta("size", size)
	n.add_child(s)
	screen(s, 1)

## What a TV shows: 0 off, 1 news, 2 test card, 3 fireplace. Front -Z.
static func screen(s: Node3D, mode: int) -> void:
	for c in s.get_children():
		s.remove_child(c)
		c.queue_free()
	var z: Vector2 = s.get_meta("size", Vector2(1, 0.6))
	var bx := func(sz: Vector2, p: Vector2, c: Color, e: float, d: float) -> void:
		_b(s, Vector3(sz.x * z.x, sz.y * z.y, 0.004), Vector3(p.x * z.x, p.y * z.y, -d), c, e, "none", 0.0)
	match mode:
		1:
			bx.call(Vector2(1, 1), Vector2.ZERO, Color(0.1, 0.25, 0.55), 0.8, 0.0)
			bx.call(Vector2(0.4, 0.52), Vector2(-0.22, 0.12), Color(0.5, 0.75, 0.95), 0.9, 0.003)
			bx.call(Vector2(0.12, 0.34), Vector2(0.24, -0.06), Color(0.75, 0.2, 0.2), 0.6, 0.003)
			var hd := _disc(s, z.y * 0.11, Vector3(0.24 * z.x, 0.2 * z.y, -0.005), Color(0.95, 0.75, 0.6), 0.7)
			hd.scale.x = 0.85
			bx.call(Vector2(1, 0.16), Vector2(0, -0.36), Color(0.85, 0.12, 0.12), 1.0, 0.006)
			var l := Geo.label(s, "VESPER NEWS", Vector3(0, -0.36 * z.y, -0.012), int(z.y * 50), Color.WHITE)
			l.rotation.y = PI
			l.outline_size = 0
		2:
			for k in 7:
				bx.call(Vector2(1.0 / 7.0, 0.72), Vector2(0.4286 - k / 7.0, 0.14), [Color(0.85, 0.85, 0.85), Color(0.85, 0.85, 0.1), Color(0.1, 0.85, 0.85), Color(0.1, 0.8, 0.1), Color(0.85, 0.1, 0.85), Color(0.85, 0.1, 0.1), Color(0.1, 0.1, 0.85)][k], 0.9, 0.0)
			bx.call(Vector2(1, 0.28), Vector2(0, -0.36), Color(0.08, 0.08, 0.1), 0.2, 0.0)
		3:
			bx.call(Vector2(1, 1), Vector2.ZERO, Color(0.14, 0.05, 0.03), 0.4, 0.0)
			bx.call(Vector2(0.5, 0.09), Vector2(0, -0.33), Color(0.3, 0.15, 0.08), 0.4, 0.003)
			for k in 9:
				var f := _b(s, Vector3(0.09 * z.x, z.y * (0.3 + 0.22 * absf(sin(k * 2.1))), 0.004), Vector3((k - 4) * 0.06 * z.x, z.y * (-0.16 + 0.05 * (k % 2)), -0.005 - 0.002 * (k % 3)), [Color(1.0, 0.45, 0.1), Color(1.0, 0.75, 0.2), Color(0.95, 0.25, 0.08)][k % 3], 1.8, "none", 0.0)
				f.rotation.z = (k - 4) * -0.06
		_:
			bx.call(Vector2(1, 1), Vector2.ZERO, Color(0.02, 0.022, 0.028), 0.0, 0.0)
	if mode > 0:
		_light(s, Vector3(0, 0, -0.4), [Color.WHITE, Color(0.4, 0.55, 1.0), Color(0.9, 0.9, 0.9), Color(1.0, 0.55, 0.2)][mode], 0.9, 3.2)

## Two words go on two lines, long words get smaller letters.
static func sign_words(l: Label3D, mode: int) -> void:
	var t := Loc.t("sign.%d" % mode)
	if t.length() > 10:
		t = t.replace(" ", "\n")
	var most := 1
	for w in t.split("\n"):
		most = maxi(most, w.length())
	l.text = t
	l.font_size = mini(26, 200 / most)

static func _sign_text(n: Node3D, col: Color, z: float) -> void:
	var l := Geo.label(n, Loc.t("sign.0"), Vector3(0, 0.2, z), 26, col)
	l.name = "Text"
	l.rotation.y = PI
	l.outline_size = 0
	sign_words(l, 0)

static var _rug: ImageTexture

## Woven pattern painted once: borders, corner pieces and a medallion.
static func _rug_tex() -> ImageTexture:
	if _rug != null:
		return _rug
	var w := 290
	var h := 200
	var im := Image.create(w, h, false, Image.FORMAT_RGB8)
	var red := Color(0.47, 0.06, 0.07)
	var navy := Color(0.07, 0.1, 0.25)
	var cream := Color(0.88, 0.79, 0.6)
	var teal := Color(0.12, 0.36, 0.36)
	var ochre := Color(0.78, 0.5, 0.17)
	for y in h:
		for x in w:
			var e := mini(mini(x, w - 1 - x), mini(y, h - 1 - y))
			var c := red
			var u := absf(x - w / 2.0) / (w / 2.0)
			var v := absf(y - h / 2.0) / (h / 2.0)
			if e < 4 or (e >= 29 and e < 32):
				c = cream
			elif e < 29:
				c = navy
				var along := (x if (e == y or e == h - 1 - y) else y)
				var d := absf(fposmod(along, 24.0) - 12.0) + absf(e - 16.0)
				if d < 4.0:
					c = cream
				elif d < 8.0:
					c = ochre
				elif d < 10.0:
					c = teal
				elif e < 7 or e > 26:
					c = teal if int(along / 4.0) % 2 == 0 else ochre
			else:
				var med := pow(u / 0.42, 1.3) + pow(v / 0.62, 1.3) + 0.07 * cos(atan2(v, u) * 12.0)
				var corner := Vector2(0.78 - u, 0.68 - v).length()
				if med < 0.16:
					c = cream
				elif med < 0.32:
					c = teal
				elif med < 0.62:
					c = navy if fposmod(med * 30.0, 2.0) < 1.4 else ochre
				elif med < 0.92:
					c = ochre if med > 0.84 else red.darkened(0.25)
				elif med < 1.0:
					c = cream
				elif corner < 0.3:
					c = cream if corner > 0.27 else (navy if fposmod(corner * 40.0, 2.0) < 1.3 else ochre)
				else:
					var gx := fposmod(x + 7.0, 20.0) - 10.0
					var gy := fposmod(y + 0.0, 20.0) - 10.0
					var fl := absf(gx) + absf(gy)
					if fl < 2.0:
						c = cream
					elif fl < 4.0:
						c = ochre
					elif absf(absf(gx) - absf(gy)) < 0.8 and fl < 10.0:
						c = teal
			im.set_pixel(x, y, c.darkened(0.09 * ((x * 7 + y * 13) % 3) * 0.5))
	im.generate_mipmaps()
	_rug = ImageTexture.create_from_image(im)
	return _rug

static func _art(n: Node3D, k: int) -> void:
	var sz: Vector2 = [Vector2(1.4, 0.8), Vector2(0.8, 1.0), Vector2(1.0, 1.0), Vector2(1.5, 1.0), Vector2(0.8, 1.1), Vector2(1.1, 1.1)][k - 1]
	_frame(n, sz.x, sz.y, [DARK, OAK, WHITE, WOOD, BRASS, GOLD][k - 1])
	var cv := Node3D.new()
	cv.position = Vector3(0, sz.y / 2, 0.0)
	cv.rotation.y = PI       # paint in plain x/y, seen from the front
	n.add_child(cv)
	var w := sz.x - 0.1
	var h := sz.y - 0.1
	var bx := func(s: Vector2, p: Vector2, c: Color, d: float = 0.002, r: float = 0.0, e: float = 0.05) -> void:
		_b(cv, Vector3(s.x, s.y, 0.003), Vector3(p.x, p.y, d), c, e, "none", 0.0).rotation.z = r
	var ci := func(r: float, p: Vector2, c: Color, d: float = 0.002, e: float = 0.05) -> MeshInstance3D:
		return _disc(cv, r, Vector3(p.x, p.y, d), c, e)
	match k:
		1:
			bx.call(Vector2(w, h), Vector2.ZERO, Color(0.05, 0.08, 0.2), 0.0)
			bx.call(Vector2(w, h * 0.3), Vector2(0, -h * 0.35), Color(0.04, 0.16, 0.28), 0.002)
			ci.call(0.075, Vector2(0.42, 0.2), Color(1.0, 0.92, 0.7), 0.003, 0.6)
			for i in 14:
				var bh := 0.12 + 0.05 * ((i * 7) % 5)
				var x := -w / 2 + 0.05 + i * w / 14.0
				bx.call(Vector2(w / 15.0, bh), Vector2(x, -h * 0.2 + bh / 2), Color(0.1, 0.12, 0.24).lightened(0.03 * (i % 3)), 0.004)
				bx.call(Vector2(0.015, 0.018), Vector2(x - 0.015, -h * 0.2 + bh * 0.6), Color(1.0, 0.8, 0.35), 0.007, 0.0, 1.2)
				bx.call(Vector2(0.02, 0.006 + 0.03 * (i % 3)), Vector2(x, -h * 0.3), Color(1.0, 0.75, 0.35), 0.005, 0.0, 0.5)
		2:
			bx.call(Vector2(w, h), Vector2.ZERO, Color(0.95, 0.72, 0.52), 0.0)
			ci.call(0.17, Vector2(0.08, 0.05), Color(0.95, 0.42, 0.28), 0.003)
			bx.call(Vector2(w, h * 0.25), Vector2(0, -h * 0.375), Color(0.15, 0.4, 0.5), 0.004)
			for g in [Vector3(-0.15, 0.25, 1.0), Vector3(0.16, 0.32, 0.7), Vector3(0.02, 0.08, 1.35)]:
				for s in [-1.0, 1.0]:
					bx.call(Vector2(0.13 * g.z, 0.02 * g.z), Vector2(g.x + s * 0.055 * g.z, g.y + 0.012), Color(0.97, 0.97, 0.95), 0.007, s * 0.45)
		3:
			bx.call(Vector2(w, h), Vector2.ZERO, Color(0.93, 0.9, 0.84), 0.0)
			for i in 7:
				var s := 0.62 - i * 0.085
				bx.call(Vector2(s, s), Vector2(0.03 * sin(i * 1.7), 0.03 * cos(i * 1.3)), [Color(0.75, 0.1, 0.1), Color(0.93, 0.9, 0.84), Color(0.5, 0.05, 0.08)][i % 3], 0.002 + i * 0.002, i * 0.12)
		4:
			bx.call(Vector2(w, h), Vector2.ZERO, Color(0.9, 0.84, 0.68), 0.0)
			bx.call(Vector2(w, h * 0.28), Vector2(0, -h * 0.36), Color(0.12, 0.27, 0.46), 0.002)
			for i in 22:
				var a := i * 0.16
				var r := 0.36 - i * 0.008
				var p := Vector2(-0.28 + cos(a + 0.2) * r, -0.12 + sin(a + 0.2) * r)
				ci.call(0.13 - i * 0.003, p, Color(0.1, 0.25, 0.48).lightened(0.12 * (i % 3)), 0.003 + i * 0.0002)
				if i > 6:
					ci.call(0.03 + 0.012 * (i % 3), p + Vector2(cos(a), sin(a)) * 0.13, Color(0.96, 0.95, 0.9), 0.0085)
			bx.call(Vector2(0.26, 0.035), Vector2(0.42, -0.2), Color(0.5, 0.25, 0.12), 0.01, 0.12)
			bx.call(Vector2(0.008, 0.2), Vector2(0.4, -0.09), Color(0.35, 0.18, 0.1), 0.01, 0.12)
			bx.call(Vector2(0.11, 0.14), Vector2(0.45, -0.08), Color(0.8, 0.25, 0.15), 0.01, 0.12)
		5:
			bx.call(Vector2(w, h), Vector2.ZERO, Color(0.16, 0.22, 0.17), 0.0)
			bx.call(Vector2(0.52, 0.24), Vector2(0, -0.4), Color(0.12, 0.12, 0.16), 0.003)
			for sx in [-0.17, 0.17]:
				ci.call(0.09, Vector2(sx, -0.28), Color(0.12, 0.12, 0.16), 0.003)
			bx.call(Vector2(0.34, 0.09), Vector2(0, -0.235), Color(0.12, 0.12, 0.16), 0.003)
			bx.call(Vector2(0.1, 0.16), Vector2(0, -0.12), Color(0.82, 0.62, 0.48), 0.004)
			ci.call(0.135, Vector2(0, 0.08), Color(0.88, 0.68, 0.53), 0.006).scale.z = 1.25
			ci.call(0.15, Vector2(0, 0.17), Color(0.25, 0.14, 0.09), 0.005)
			bx.call(Vector2(0.3, 0.09), Vector2(0, 0.09), Color(0.05, 0.05, 0.06), 0.009)
			bx.call(Vector2(0.09, 0.016), Vector2(0.01, -0.03), Color(0.65, 0.25, 0.25), 0.009, 0.1)
			bx.call(Vector2(0.09, 0.2), Vector2(0, -0.32), Color(0.75, 0.15, 0.2), 0.008)
		6:
			bx.call(Vector2(w, h), Vector2.ZERO, Color(0.06, 0.06, 0.07), 0.0)
			for i in 5:
				ci.call(0.4 - i * 0.075, Vector2.ZERO, GOLD if i % 2 == 0 else Color(0.06, 0.06, 0.07), 0.002 + i * 0.002, 0.25 if i % 2 == 0 else 0.0)
			for i in 26:
				var a := i * TAU / 26
				bx.call(Vector2(0.012, 0.05), Vector2(-sin(a), cos(a)) * 0.445, GOLD, 0.004, a, 0.25)
