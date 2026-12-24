class_name ItemModels
extends RefCounted
## Small 3D models for items and equipment, built from primitives. Used for
## UI icons (rendered by IconFactory) and for physical props in the world.
## Each model fits roughly in a 0.4 m cube standing on y = 0.

static func _m(parent: Node3D, mesh: Mesh, pos: Vector3, color: Color, emission: float = 0.0, rot: Vector3 = Vector3.ZERO, scl: Vector3 = Vector3.ONE, alpha: float = 1.0) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	mi.position = pos
	mi.rotation = rot
	mi.scale = scl
	if alpha < 1.0:
		var m := StandardMaterial3D.new()
		m.albedo_color = Color(color, alpha)
		m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		m.roughness = 0.08
		m.metallic_specular = 0.9
		m.rim_enabled = true
		m.rim = 0.6
		m.rim_tint = 0.1
		mi.material_override = m
	else:
		mi.material_override = _stuff(color, emission)
	parent.add_child(mi)
	return mi

static var _mats: Dictionary = {}

## Grey parts read as metal, bright ones as glossy plastic, the rest is matte.
static func _stuff(color: Color, emission: float) -> StandardMaterial3D:
	if emission > 0.0:
		return Geo.mat(color, emission, 0.5)
	var key := color.to_html()
	if _mats.has(key):
		return _mats[key]
	var m := StandardMaterial3D.new()
	m.albedo_color = color
	if color.s < 0.16 and color.v < 0.86:
		m.metallic = 0.65 if color.v > 0.3 else 0.2
		m.roughness = 0.34
	elif color.s > 0.55 and not (color.h > 0.03 and color.h < 0.13):
		m.roughness = 0.38
		m.clearcoat_enabled = true
		m.clearcoat = 0.5
		m.clearcoat_roughness = 0.2
	else:
		m.roughness = 0.62
	_mats[key] = m
	return m

static func _leaf(n: Node3D, at: Vector3, yaw: float, lean: float, l: float, w: float, col: Color, droop: float = 0.9) -> void:
	var mi := _m(n, GeoMesh.leaf(l, w, droop), at, col)
	mi.basis = Basis(Vector3.UP, yaw) * Basis(Vector3.RIGHT, lean)

static func _cyl(r: float, h: float, top: float = -1.0) -> ArrayMesh:
	return GeoMesh.cylinder(r, h, top, 24)

static func _box(s: Vector3) -> ArrayMesh:
	return GeoMesh.box(s, clampf(minf(s.x, minf(s.y, s.z)) * 0.24, 0.0, 0.025))

static func _sph(r: float) -> SphereMesh:
	var s := SphereMesh.new()
	s.radius = r
	s.height = r * 2
	s.radial_segments = 24
	s.rings = 12
	return s

static func _jar(n: Node3D, content: Color, glow: float, fill: float = 0.75) -> void:
	_m(n, _cyl(0.1, 0.24 * fill), Vector3(0, 0.12 * fill + 0.01, 0), content, glow)
	_m(n, _cyl(0.11, 0.26), Vector3(0, 0.13, 0), Color(0.85, 0.95, 1.0), 0.0, Vector3.ZERO, Vector3.ONE, 0.3)
	_m(n, _cyl(0.115, 0.05), Vector3(0, 0.28, 0), Color(0.85, 0.22, 0.18))

static func _vial(n: Node3D, content: Color, glow: float, label: bool = false) -> void:
	if glow > 0.0 or content != Color.TRANSPARENT:
		_m(n, _cyl(0.045, 0.22), Vector3(0, 0.12, 0), content, glow)
	_m(n, _cyl(0.055, 0.28), Vector3(0, 0.14, 0), Color(0.85, 0.95, 1.0), 0.0, Vector3.ZERO, Vector3.ONE, 0.3)
	_m(n, _cyl(0.04, 0.06), Vector3(0, 0.31, 0), Color(0.55, 0.38, 0.22))
	if label:
		_m(n, _cyl(0.058, 0.08), Vector3(0, 0.13, 0), Color(0.95, 0.9, 0.8))
		_m(n, _cyl(0.059, 0.025), Vector3(0, 0.13, 0), Color(0.9, 0.25, 0.5))

static func _bag(n: Node3D, color: Color, print_color: Color) -> void:
	_m(n, _box(Vector3(0.26, 0.3, 0.12)), Vector3(0, 0.15, 0), color, 0.0, Vector3(0, 0, 0), Vector3(1, 1, 1))
	_m(n, _box(Vector3(0.2, 0.04, 0.1)), Vector3(0, 0.32, 0), color.darkened(0.2))
	_m(n, _box(Vector3(0.18, 0.12, 0.01)), Vector3(0, 0.17, 0.065), print_color, 0.3)

static func _vial_small(n: Node3D, p: Vector3) -> void:
	_m(n, _cyl(0.02, 0.08), p + Vector3(0, 0.04, 0), Color(0.25, 0.95, 0.85), 1.0)

## Skateboards of Pier Motors; wheels at the bottom, nose toward -Z.
static func _board(n: Node3D, id: String) -> void:
	var deck: Color = {"board_drift": Color(0.45, 0.42, 0.38), "board_feather": Color(0.55, 0.85, 0.95), "board_cruiser": Color(0.7, 0.42, 0.2), "board_trail": Color(0.25, 0.4, 0.22), "board_gold": Color(1.0, 0.78, 0.25)}[id]
	var len_z: float = {"board_cruiser": 0.5, "board_trail": 0.46}.get(id, 0.4)
	var w := 0.12 if id == "board_trail" else 0.105
	var y := 0.062 if id == "board_trail" else 0.042
	var wheel := 0.034 if id == "board_trail" else 0.018
	_m(n, _box(Vector3(w, 0.012, len_z - 0.1)), Vector3(0, y, 0), deck, 0.25 if id == "board_gold" else 0.0)
	for s in [-1.0, 1.0]:
		_m(n, _box(Vector3(w * 0.94, 0.012, 0.07)), Vector3(0, y + 0.009, s * (len_z / 2 - 0.022)), deck, 0.25 if id == "board_gold" else 0.0, Vector3(-s * 0.3, 0, 0))
	_m(n, _box(Vector3(w * 0.9, 0.004, len_z - 0.12)), Vector3(0, y + 0.008, 0), Color(0.12, 0.12, 0.13))
	var stripe: Color = {"board_drift": Color(0.75, 0.3, 0.2), "board_feather": Color.WHITE, "board_cruiser": Color(0.95, 0.85, 0.6), "board_trail": Color(0.95, 0.55, 0.15), "board_gold": Color(0.15, 0.1, 0.1)}[id]
	_m(n, _box(Vector3(0.018, 0.003, len_z - 0.12)), Vector3(0, y + 0.011, 0), stripe)
	for z in [-len_z * 0.33, len_z * 0.33]:
		_m(n, _box(Vector3(w * 0.8, 0.012, 0.02)), Vector3(0, y - 0.012, z), Color(0.7, 0.7, 0.72))
		for x in [-w * 0.45, w * 0.45]:
			_m(n, _cyl(wheel, 0.03 if id == "board_trail" else 0.02), Vector3(x, wheel, z), Color(0.1, 0.1, 0.1) if id == "board_trail" else stripe, 0.0, Vector3(0, 0, PI / 2))

static func _ammo(n: Node3D, id: String) -> void:
	var c: Color = {"ammo_pistol": Color(0.25, 0.4, 0.6), "ammo_shell": Color(0.65, 0.2, 0.18), "ammo_rifle": Color(0.3, 0.42, 0.25)}[id]
	_m(n, _box(Vector3(0.24, 0.13, 0.17)), Vector3(0, 0.065, 0), c)
	_m(n, _box(Vector3(0.244, 0.05, 0.174)), Vector3(0, 0.07, 0), Color(0.95, 0.9, 0.78))
	var r := 0.022 if id == "ammo_shell" else 0.013
	var h := 0.1 if id != "ammo_pistol" else 0.06
	for i in 4:
		var x := -0.08 + i * 0.053
		_m(n, _cyl(r, h), Vector3(x, 0.13 + h / 2, 0.03), Color(0.75, 0.2, 0.18) if id == "ammo_shell" else Color(0.85, 0.65, 0.3), 0.0)
		if id != "ammo_shell":
			_m(n, _cyl(r * 0.95, 0.03, 0.003), Vector3(x, 0.145 + h, 0.03), Color(0.75, 0.45, 0.3))

## Builds the model for an item or station id. Unknown ids get a crate.
static func build(parent: Node3D, id: String) -> Node3D:
	var n := Node3D.new()
	parent.add_child(n)
	match id:
		"glowspore":
			_m(n, _cyl(0.13, 0.08), Vector3(0, 0.04, 0), Color(0.3, 0.22, 0.16))
			for p in [Vector3(-0.05, 0.12, 0), Vector3(0.06, 0.14, 0.03), Vector3(0.0, 0.18, -0.05), Vector3(0.03, 0.11, 0.07)]:
				_m(n, _cyl(0.012, p.y), Vector3(p.x, p.y / 2, p.z), Color(0.85, 0.85, 0.75))
				_m(n, _sph(0.05), p + Vector3(0, 0.03, 0), Color(0.3, 1.0, 0.85), 1.6)
		"resin":
			_m(n, _cyl(0.09, 0.22), Vector3(0, 0.11, 0), Color(0.85, 0.5, 0.12), 0.3)
			_m(n, _cyl(0.035, 0.07, 0.03), Vector3(0, 0.255, 0), Color(0.85, 0.5, 0.12))
			_m(n, _cyl(0.04, 0.04), Vector3(0, 0.31, 0), Color(0.15, 0.15, 0.15))
			_m(n, _cyl(0.092, 0.08), Vector3(0, 0.12, 0), Color(0.95, 0.92, 0.85))
		"vial":
			_vial(n, Color.TRANSPARENT, 0.0)
		"label":
			for i in 3:
				_m(n, _box(Vector3(0.24, 0.006, 0.16)), Vector3(0.01 * i, 0.01 + i * 0.008, -0.01 * i), Color(0.95, 0.92, 0.85), 0.0, Vector3(0, 0.15 * i, 0))
			_m(n, _box(Vector3(0.24, 0.007, 0.04)), Vector3(0.02, 0.03, -0.02), Color(0.9, 0.25, 0.5), 0.0, Vector3(0, 0.3, 0))
		"raw_lumen":
			_jar(n, Color(0.25, 0.95, 0.85), 1.4)
		"lumen_vial":
			_vial(n, Color(0.25, 0.95, 0.85), 1.6)
		"lumen_vial_branded":
			_vial(n, Color(0.25, 0.95, 0.85), 1.6, true)
		"saltglass":
			for i in 5:
				var a := i * 1.3
				_m(n, _box(Vector3(0.06, 0.16, 0.06)), Vector3(cos(a) * 0.06, 0.08, sin(a) * 0.06), Color(0.9, 0.97, 1.0), 0.4, Vector3(0.3 * cos(a), a, 0.3 * sin(a)))
		"nightberry":
			_m(n, _cyl(0.13, 0.05, 0.15), Vector3(0, 0.025, 0), Color(0.5, 0.35, 0.22))
			for p in [Vector3(-0.05, 0.09, 0), Vector3(0.05, 0.09, 0.02), Vector3(0, 0.09, -0.06), Vector3(0, 0.15, 0), Vector3(0.02, 0.09, 0.07)]:
				_m(n, _sph(0.05), p, Color(0.5, 0.2, 0.8), 0.4)
		"static_dust":
			_bag(n, Color(0.95, 0.85, 0.25), Color(0.2, 0.2, 0.2))
		"ash_bloom":
			_m(n, _cyl(0.012, 0.22), Vector3(0, 0.11, 0), Color(0.3, 0.45, 0.3))
			for i in 6:
				var a := i * TAU / 6
				_m(n, _box(Vector3(0.12, 0.02, 0.05)), Vector3(cos(a) * 0.06, 0.23, sin(a) * 0.06), Color(0.6, 0.58, 0.56), 0.0, Vector3(0, -a, 0.3))
			_m(n, _sph(0.035), Vector3(0, 0.24, 0), Color(0.3, 0.28, 0.27))
		"blank_board":
			_m(n, _box(Vector3(0.3, 0.02, 0.22)), Vector3(0, 0.01, 0), Color(0.1, 0.45, 0.2))
			for i in 4:
				_m(n, _box(Vector3(0.24, 0.004, 0.01)), Vector3(0, 0.022, -0.07 + i * 0.045), Color(0.75, 0.65, 0.3))
		"copper_wire":
			_m(n, _cyl(0.1, 0.16), Vector3(0, 0.08, 0), Color(0.8, 0.45, 0.2), 0.15)
			for y in [0.005, 0.155]:
				_m(n, _cyl(0.13, 0.015), Vector3(0, y, 0), Color(0.2, 0.2, 0.22))
			_m(n, _cyl(0.03, 0.17), Vector3(0, 0.085, 0), Color(0.85, 0.85, 0.8))
		"chip_case":
			_m(n, _box(Vector3(0.22, 0.06, 0.16)), Vector3(0, 0.03, 0), Color(0.18, 0.18, 0.2))
			_m(n, _box(Vector3(0.22, 0.015, 0.16)), Vector3(0, 0.1, -0.05), Color(0.25, 0.25, 0.28), 0.0, Vector3(-0.6, 0, 0))
		"raw_pulse":
			_m(n, _box(Vector3(0.3, 0.02, 0.22)), Vector3(0, 0.01, 0), Color(0.1, 0.45, 0.2))
			_m(n, _box(Vector3(0.1, 0.03, 0.1)), Vector3(0, 0.035, 0), Color(0.12, 0.12, 0.14))
			for i in 4:
				_m(n, _box(Vector3(0.008, 0.004, 0.2)), Vector3(-0.1 + i * 0.065, 0.022, 0), Color(0.95, 0.8, 0.3), 0.5)
		"pulse_chip":
			_m(n, _box(Vector3(0.24, 0.06, 0.16)), Vector3(0, 0.03, 0), Color(0.16, 0.16, 0.19))
			_m(n, _box(Vector3(0.16, 0.012, 0.1)), Vector3(0, 0.066, 0), Color(0.08, 0.08, 0.1))
			_m(n, _box(Vector3(0.14, 0.014, 0.015)), Vector3(0, 0.068, 0), Color(0.3, 0.6, 1.0), 2.5)
		"vat_basic", "vat_pro":
			var pro := id == "vat_pro"
			_m(n, _cyl(0.16 if pro else 0.14, 0.2), Vector3(0, 0.2, 0), Color(0.18, 0.18, 0.2))
			_m(n, _cyl(0.15 if pro else 0.13, 0.01), Vector3(0, 0.3, 0), Color(0.75, 0.55, 1.0) if pro else Color(0.4, 0.9, 0.8), 1.5)
			for a in 4:
				var ang := a * PI / 2 + PI / 4
				_m(n, _box(Vector3(0.02, 0.12, 0.02)), Vector3(cos(ang) * 0.16, 0.06, sin(ang) * 0.16), Color(0.2, 0.2, 0.22))
			_m(n, _cyl(0.17, 0.02), Vector3(0, 0.11, 0), Color(1.0, 0.45, 0.1), 2.0 if pro else 0.6)
		"shelf_small", "shelf_large":
			var h := 0.36 if id == "shelf_large" else 0.26
			for sx in [-0.12, 0.12]:
				_m(n, _box(Vector3(0.015, h, 0.12)), Vector3(sx, h / 2, 0), Color(0.22, 0.23, 0.26))
			var boards := 4 if id == "shelf_large" else 3
			for b in boards:
				_m(n, _box(Vector3(0.26, 0.012, 0.12)), Vector3(0, 0.03 + b * (h - 0.04) / (boards - 1), 0), Color(0.6, 0.45, 0.3))
				_m(n, _box(Vector3(0.06, 0.05, 0.08)), Vector3(-0.06 + (b % 2) * 0.1, 0.06 + b * (h - 0.04) / (boards - 1), 0), Color(0.75, 0.55, 0.28))
		"desk_basic":
			_m(n, _box(Vector3(0.34, 0.02, 0.2)), Vector3(0, 0.2, 0), Color(0.35, 0.3, 0.28))
			for sx in [-0.15, 0.15]:
				_m(n, _box(Vector3(0.02, 0.2, 0.18)), Vector3(sx, 0.1, 0), Color(0.25, 0.25, 0.25))
			_m(n, _box(Vector3(0.12, 0.008, 0.08)), Vector3(-0.05, 0.215, 0), Color(0.1, 0.5, 0.25), 0.4)
			_m(n, _cyl(0.01, 0.1), Vector3(0.1, 0.26, -0.04), Color(0.7, 0.35, 1.0), 2.0)
		"haze_herb", "fresh_herb":
			var fresh := id == "fresh_herb"
			_m(n, _cyl(0.14, 0.05, 0.16), Vector3(0, 0.025, 0), Color(0.45, 0.35, 0.25) if not fresh else Color(0.75, 0.85, 0.95))
			for p in [Vector3(-0.05, 0.1, 0), Vector3(0.05, 0.1, 0.03), Vector3(0, 0.1, -0.06), Vector3(0.01, 0.16, 0.01), Vector3(0.04, 0.09, 0.07)]:
				_m(n, _sph(0.055), p, Color(0.35, 0.6, 0.25) if not fresh else Color(0.45, 0.8, 0.35), 0.0, Vector3.ZERO, Vector3(1, 1.25, 1))
				for k in 7:
					var q := Vector3.UP.rotated(Vector3.RIGHT, 0.5 + 0.35 * (k % 3)).rotated(Vector3.UP, k * 0.9 + p.x * 40.0)
					_m(n, _sph(0.022), p + q * 0.05, Color(0.4, 0.66, 0.3) if not fresh else Color(0.5, 0.84, 0.4))
				_m(n, _sph(0.014), p + Vector3(0.02, 0.065, 0.02), Color(0.85, 0.6, 0.3))
			for k in 7:
				_leaf(n, Vector3(0, 0.05, 0), k * TAU / 7.0, 0.75, 0.17, 0.045, Color(0.24, 0.48, 0.2) if not fresh else Color(0.35, 0.68, 0.28), 0.5)
			if fresh:
				for i in 3:
					_m(n, _box(Vector3(0.05, 0.05, 0.05)), Vector3(-0.08 + i * 0.08, 0.2, 0.05), Color(0.85, 0.95, 1.0), 0.0, Vector3(0.4, i, 0), Vector3.ONE, 0.6)
		"frost_pack":
			_m(n, _box(Vector3(0.26, 0.06, 0.16)), Vector3(0, 0.03, 0), Color(0.35, 0.65, 0.95), 0.2)
			_m(n, _box(Vector3(0.2, 0.01, 0.1)), Vector3(0, 0.065, 0), Color(0.9, 0.95, 1.0))
		"cartridge":
			_m(n, _cyl(0.035, 0.22), Vector3(0, 0.13, 0), Color(0.85, 0.95, 1.0), 0.0, Vector3.ZERO, Vector3.ONE, 0.35)
			_m(n, _cyl(0.04, 0.04), Vector3(0, 0.02, 0), Color(0.75, 0.75, 0.78))
			_m(n, _cyl(0.02, 0.05, 0.012), Vector3(0, 0.265, 0), Color(0.12, 0.12, 0.14))
		"haze_oil":
			_m(n, _cyl(0.03, 0.18), Vector3(0, 0.12, 0), Color(0.95, 0.7, 0.2), 0.4)
			_m(n, _cyl(0.035, 0.22), Vector3(0, 0.13, 0), Color(0.85, 0.95, 1.0), 0.0, Vector3.ZERO, Vector3.ONE, 0.35)
			_m(n, _cyl(0.04, 0.04), Vector3(0, 0.02, 0), Color(0.75, 0.75, 0.78))
			_m(n, _cyl(0.02, 0.05, 0.012), Vector3(0, 0.265, 0), Color(0.12, 0.12, 0.14))
		"haze_sift", "haze_premium", "frost_sift", "static_sift":
			var col: Color = {"haze_sift": Color(0.72, 0.6, 0.35), "haze_premium": Color(0.85, 0.75, 0.45), "frost_sift": Color(0.8, 0.78, 0.6), "static_sift": Color(0.95, 0.9, 0.7)}[id]
			_m(n, _cyl(0.15, 0.03), Vector3(0, 0.015, 0), Color(0.92, 0.92, 0.95))
			_m(n, _cyl(0.11, 0.07, 0.02), Vector3(0, 0.065, 0), col, 0.15 if id == "static_sift" else 0.0)
			if id == "frost_sift":
				_m(n, _cyl(0.155, 0.005), Vector3(0, 0.032, 0), Color(0.6, 0.85, 1.0), 0.5)
			if id == "static_sift":
				for i in 5:
					var a := i * 1.25
					_m(n, _sph(0.012), Vector3(cos(a) * 0.08, 0.06, sin(a) * 0.08), Color(1, 1, 0.85), 2.0)
		"haze_block":
			_m(n, _box(Vector3(0.22, 0.06, 0.14)), Vector3(0, 0.03, 0), Color(0.38, 0.27, 0.16))
			_m(n, _box(Vector3(0.2, 0.004, 0.12)), Vector3(0, 0.062, 0), Color(0.45, 0.33, 0.2))
			_m(n, _box(Vector3(0.24, 0.002, 0.16)), Vector3(0, 0.001, 0), Color(0.9, 0.9, 0.85))
		"fresh_frost":
			_m(n, _cyl(0.1, 0.12), Vector3(0, 0.06, 0), Color(0.85, 0.95, 1.0), 0.0, Vector3.ZERO, Vector3.ONE, 0.4)
			_m(n, _cyl(0.085, 0.08), Vector3(0, 0.045, 0), Color(0.92, 0.85, 0.55), 0.1)
			_m(n, _cyl(0.105, 0.03), Vector3(0, 0.13, 0), Color(0.35, 0.65, 0.95))
		"haze_mousse":
			_m(n, _cyl(0.1, 0.06), Vector3(0, 0.03, 0), Color(0.2, 0.2, 0.22))
			for p in [Vector3(-0.03, 0.08, 0), Vector3(0.04, 0.08, 0.02), Vector3(0, 0.1, -0.03)]:
				_m(n, _sph(0.05), p, Color(0.78, 0.62, 0.4), 0.0, Vector3.ZERO, Vector3(1.2, 0.8, 1.2))
		"haze_wax":
			_m(n, _cyl(0.1, 0.06), Vector3(0, 0.03, 0), Color(0.2, 0.2, 0.22))
			_m(n, _sph(0.075), Vector3(0, 0.07, 0), Color(0.95, 0.75, 0.25), 0.3, Vector3.ZERO, Vector3(1.1, 0.45, 1.0))
		"frost_mint":
			for i in 6:
				var a := i * TAU / 6
				_m(n, _sph(0.05), Vector3(cos(a) * 0.06, 0.08 + (i % 2) * 0.05, sin(a) * 0.06), Color(0.35, 0.8, 0.6), 0.0, Vector3(0, a, 0), Vector3(1.4, 0.3, 0.8))
			_m(n, _sph(0.03), Vector3(0, 0.16, 0), Color(0.8, 0.95, 1.0), 0.8)
		"amber_honey":
			_jar(n, Color(1.0, 0.65, 0.1), 0.4, 0.8)
		"ember_pepper":
			for p in [Vector3(-0.05, 0.03, 0), Vector3(0.05, 0.03, 0.03), Vector3(0, 0.03, -0.05)]:
				_m(n, _cyl(0.025, 0.14, 0.005), p, Color(0.9, 0.2, 0.1), 0.5, Vector3(PI / 2, p.x * 10, 0))
		"sieve_basic", "sieve_pro":
			var pro := id == "sieve_pro"
			_m(n, _box(Vector3(0.36, 0.02, 0.22)), Vector3(0, 0.2, 0), Color(0.55, 0.5, 0.45))
			for sx in [-0.16, 0.16]:
				for sz in [-0.09, 0.09]:
					_m(n, _box(Vector3(0.02, 0.2, 0.02)), Vector3(sx, 0.1, sz), Color(0.25, 0.25, 0.27))
			_m(n, _box(Vector3(0.28, 0.03, 0.16)), Vector3(0, 0.23, 0), Color(0.35, 0.35, 0.38))
			_m(n, _box(Vector3(0.26, 0.005, 0.14)), Vector3(0, 0.25, 0), Color(0.75, 0.75, 0.7) if not pro else Color(0.6, 0.85, 1.0), 0.3 if pro else 0.0)
			_m(n, _box(Vector3(0.1, 0.015, 0.08)), Vector3(0.05, 0.215, 0), Color(0.85, 0.72, 0.4))
		"freezer_basic":
			_m(n, _box(Vector3(0.34, 0.22, 0.2)), Vector3(0, 0.11, 0), Color(0.9, 0.92, 0.95))
			_m(n, _box(Vector3(0.35, 0.02, 0.21)), Vector3(0, 0.225, 0), Color(0.75, 0.8, 0.85))
			_m(n, _box(Vector3(0.08, 0.02, 0.005)), Vector3(0.1, 0.16, 0.101), Color(0.3, 0.7, 1.0), 2.0)
		"press_basic", "press_pro":
			_m(n, _box(Vector3(0.24, 0.04, 0.18)), Vector3(0, 0.02, 0), Color(0.25, 0.25, 0.28))
			for sx in [-0.1, 0.1]:
				_m(n, _box(Vector3(0.025, 0.36, 0.025)), Vector3(sx, 0.2, 0), Color(0.3, 0.3, 0.33))
			_m(n, _box(Vector3(0.24, 0.03, 0.08)), Vector3(0, 0.38, 0), Color(0.3, 0.3, 0.33))
			_m(n, _box(Vector3(0.16, 0.03, 0.12)), Vector3(0, 0.08, 0), Color(0.75, 0.75, 0.78))
			_m(n, _box(Vector3(0.16, 0.03, 0.12)), Vector3(0, 0.2, 0), Color(0.75, 0.75, 0.78))
			_m(n, _box(Vector3(0.22, 0.018, 0.018)), Vector3(0.08, 0.42, 0), Color(0.85, 0.2, 0.15), 0.0, Vector3(0, 0, 0.5))
			if id == "press_pro":
				_m(n, _cyl(0.04, 0.14), Vector3(0, 0.3, 0), Color(0.9, 0.75, 0.2), 0.3)
		"bag_small", "bag_large":
			var big := id == "bag_large"
			var c := Color(0.25, 0.4, 0.55) if big else Color(0.55, 0.4, 0.25)
			_m(n, _box(Vector3(0.24, 0.3 if big else 0.2, 0.12)), Vector3(0, 0.15 if big else 0.1, 0), c)
			_m(n, _box(Vector3(0.18, 0.1, 0.04)), Vector3(0, 0.08, 0.07), c.darkened(0.2))
			_m(n, _box(Vector3(0.24, 0.04, 0.13)), Vector3(0, 0.3 if big else 0.2, 0), c.lightened(0.15))
			for sx in [-0.08, 0.08]:
				_m(n, _box(Vector3(0.03, 0.26 if big else 0.18, 0.02)), Vector3(sx, 0.14 if big else 0.1, -0.07), Color(0.15, 0.15, 0.15))
		"bench_basic", "bench_pro":
			_m(n, _box(Vector3(0.38, 0.02, 0.16)), Vector3(0, 0.18, 0), Color(0.45, 0.33, 0.22) if id == "bench_basic" else Color(0.3, 0.32, 0.36))
			for sx in [-0.17, 0.17]:
				_m(n, _box(Vector3(0.02, 0.18, 0.14)), Vector3(sx, 0.09, 0), Color(0.25, 0.25, 0.27))
			if id == "bench_pro":
				for i in 5:
					_m(n, _cyl(0.012, 0.15), Vector3(-0.14 + i * 0.07, 0.2, 0), Color(0.6, 0.6, 0.65), 0.0, Vector3(PI / 2, 0, 0))
			for i in 3:
				_vial_small(n, Vector3(-0.1 + i * 0.1, 0.2, 0))
		# vapes and liquids
		"liquid_base":
			_m(n, _cyl(0.08, 0.2), Vector3(0, 0.1, 0), Color(0.92, 0.94, 0.96), 0.0, Vector3.ZERO, Vector3.ONE, 0.85)
			_m(n, _cyl(0.07, 0.14), Vector3(0, 0.08, 0), Color(0.85, 0.9, 0.95), 0.0, Vector3.ZERO, Vector3.ONE, 0.6)
			_m(n, _cyl(0.04, 0.05), Vector3(0, 0.225, 0), Color(0.2, 0.2, 0.22))
			_m(n, _box(Vector3(0.161, 0.07, 0.01)), Vector3(0, 0.1, 0.075), Color(0.3, 0.55, 0.8))
		"aroma_mango", "aroma_berry", "aroma_menthol", "aroma_vanilla", "aroma_citrus", "aroma_cola":
			var fx_col := Color(String(Game.db.effects[Game.db.additive_effect(id)]["color"])) if Game.db != null else Color.ORANGE
			_m(n, _cyl(0.045, 0.14), Vector3(0, 0.07, 0), fx_col, 0.3, Vector3.ZERO, Vector3.ONE, 0.85)
			_m(n, _cyl(0.02, 0.04), Vector3(0, 0.16, 0), Color(0.95, 0.95, 0.95))
			_m(n, _cyl(0.008, 0.06, 0.003), Vector3(0, 0.2, 0), Color(0.95, 0.95, 0.95))
			_m(n, _box(Vector3(0.091, 0.05, 0.01)), Vector3(0, 0.07, 0.042), Color(0.1, 0.1, 0.12))
		"vape_liquid":
			_m(n, _cyl(0.05, 0.16), Vector3(0, 0.08, 0), Color(0.85, 0.75, 1.0), 0.6, Vector3.ZERO, Vector3.ONE, 0.75)
			_m(n, _cyl(0.025, 0.04), Vector3(0, 0.18, 0), Color(0.15, 0.15, 0.17))
			_m(n, _cyl(0.008, 0.05, 0.003), Vector3(0, 0.22, 0), Color(0.15, 0.15, 0.17))
			_m(n, _box(Vector3(0.101, 0.06, 0.01)), Vector3(0, 0.08, 0.047), Color(0.95, 0.4, 0.75))
		"vape_pen_empty", "vape_pen", "thc_vape":
			var body := Color(0.6, 0.62, 0.66)
			var tank := Color(0.8, 0.85, 0.9)
			var glow := 0.0
			if id == "vape_pen":
				body = Color(0.95, 0.35, 0.65)
				tank = Color(0.75, 0.55, 1.0)
				glow = 0.8
			elif id == "thc_vape":
				body = Color(0.12, 0.12, 0.14)
				tank = Color(1.0, 0.7, 0.2)
				glow = 0.8
			_m(n, _box(Vector3(0.07, 0.26, 0.035)), Vector3(0, 0.13, 0), body, 0.0, Vector3(0, 0, 0.25))
			_m(n, _box(Vector3(0.05, 0.08, 0.03)), Vector3(-0.042, 0.29, 0), tank, glow, Vector3(0, 0, 0.25), Vector3.ONE, 0.8)
			_m(n, _box(Vector3(0.03, 0.04, 0.02)), Vector3(-0.055, 0.345, 0), Color(0.1, 0.1, 0.1), 0.0, Vector3(0, 0, 0.25))
			_m(n, _box(Vector3(0.02, 0.01, 0.036)), Vector3(0.005, 0.06, 0), Color(0.3, 0.9, 1.0), 2.0, Vector3(0, 0, 0.25))
		"mixer_basic", "mixer_pro":
			var pro := id == "mixer_pro"
			_m(n, _box(Vector3(0.3, 0.06, 0.2)), Vector3(0, 0.03, 0), Color(0.2, 0.2, 0.23) if not pro else Color(0.85, 0.85, 0.88))
			_m(n, _cyl(0.07, 0.012), Vector3(-0.06, 0.066, 0), Color(0.1, 0.1, 0.12))
			_m(n, _cyl(0.055, 0.14), Vector3(-0.06, 0.14, 0), Color(0.8, 0.7, 1.0), 0.8, Vector3.ZERO, Vector3.ONE, 0.6)
			_m(n, _box(Vector3(0.06, 0.03, 0.006)), Vector3(0.09, 0.04, 0.101), Color(0.3, 1.0, 0.6), 1.5)
			for i in (5 if pro else 3):
				var a := float(i) * 0.04
				_m(n, _cyl(0.012, 0.06), Vector3(0.05 + a * 0.6, 0.09, -0.05 + (i % 2) * 0.03), [Color(1.0, 0.7, 0.3), Color(0.8, 0.2, 0.4), Color(0.7, 0.95, 1.0), Color(0.95, 0.9, 0.6), Color(1.0, 0.9, 0.3)][i], 0.4)
		# vehicles: length along Z (front = -Z), 0.4 units long; the world
		# scales them up (skateboard x2, e-scooter x3, car x10)
		"board_drift", "board_feather", "board_cruiser", "board_trail", "board_gold":
			_board(n, id)
		"skateboard":
			_m(n, _box(Vector3(0.11, 0.012, 0.4)), Vector3(0, 0.04, 0), Color(0.85, 0.35, 0.2))
			_m(n, _box(Vector3(0.1, 0.004, 0.36)), Vector3(0, 0.048, 0), Color(0.12, 0.12, 0.12))
			for z in [-0.14, 0.14]:
				_m(n, _box(Vector3(0.08, 0.012, 0.02)), Vector3(0, 0.028, z), Color(0.7, 0.7, 0.72))
				for x in [-0.045, 0.045]:
					_m(n, _cyl(0.018, 0.02), Vector3(x, 0.018, z), Color(0.95, 0.9, 0.6), 0.0, Vector3(0, 0, PI / 2))
		"escooter":
			_m(n, _box(Vector3(0.07, 0.016, 0.3)), Vector3(0, 0.03, 0.02), Color(0.2, 0.22, 0.25))
			_m(n, _box(Vector3(0.06, 0.004, 0.26)), Vector3(0, 0.04, 0.02), Color(0.1, 0.1, 0.1))
			for z in [-0.15, 0.17]:
				_m(n, _cyl(0.03, 0.02), Vector3(0, 0.03, z), Color(0.12, 0.12, 0.12), 0.0, Vector3(0, 0, PI / 2))
			_m(n, _cyl(0.008, 0.34), Vector3(0, 0.2, -0.15), Color(0.6, 0.62, 0.66), 0.0, Vector3(-0.15, 0, 0))
			_m(n, _box(Vector3(0.16, 0.012, 0.012)), Vector3(0, 0.37, -0.175), Color(0.15, 0.15, 0.15))
			_m(n, _box(Vector3(0.03, 0.02, 0.01)), Vector3(0, 0.33, -0.18), Color(0.3, 0.8, 1.0), 2.0)
		"van":
			# boxy cargo van, rear doors open onto two cargo shelves
			var vb := Color(0.45, 0.2, 0.55)
			_m(n, _box(Vector3(0.19, 0.03, 0.46)), Vector3(0, 0.035, 0), Color(0.1, 0.1, 0.12))
			# hollow cargo box (floor, roof, side walls, bulkhead) so the shelves show
			_m(n, _box(Vector3(0.19, 0.012, 0.31)), Vector3(0, 0.056, 0.075), vb.darkened(0.2))
			_m(n, _box(Vector3(0.19, 0.012, 0.31)), Vector3(0, 0.194, 0.075), vb)
			for wx in [-0.091, 0.091]:
				_m(n, _box(Vector3(0.008, 0.15, 0.31)), Vector3(wx, 0.125, 0.075), vb)
			_m(n, _box(Vector3(0.19, 0.15, 0.008)), Vector3(0, 0.125, -0.076), Color(0.22, 0.2, 0.24))
			_m(n, _box(Vector3(0.19, 0.1, 0.15)), Vector3(0, 0.1, -0.155), vb)
			_m(n, _box(Vector3(0.18, 0.06, 0.01)), Vector3(0, 0.15, -0.205), Color(0.1, 0.13, 0.16), 0.0, Vector3(-0.6, 0, 0))
			_m(n, _box(Vector3(0.19, 0.05, 0.1)), Vector3(0, 0.17, -0.16), vb.lightened(0.05))
			for sx in [-1.0, 1.0]:
				var door := _m(n, _box(Vector3(0.095, 0.14, 0.006)), Vector3(sx * 0.109, 0.125, 0.277), vb.darkened(0.1), 0.0, Vector3(0, -sx * 1.27, 0))
				door.name = "Door"
				_m(n, _box(Vector3(0.012, 0.03, 0.004)), Vector3(sx * 0.098, 0.12, 0.231), Color(1.0, 0.15, 0.1), 2.0)
			for sh in [0.085, 0.135]:
				_m(n, _box(Vector3(0.17, 0.004, 0.05)), Vector3(0, sh, 0.12), Color(0.35, 0.26, 0.18))
			for x in [-0.09, 0.09]:
				for z in [-0.15, 0.15]:
					_m(n, _cyl(0.033, 0.03), Vector3(x, 0.033, z), Color(0.08, 0.08, 0.08), 0.0, Vector3(0, 0, PI / 2))
			for x in [-0.06, 0.06]:
				_m(n, _box(Vector3(0.035, 0.014, 0.004)), Vector3(x, 0.08, -0.231), Color(1.0, 0.95, 0.8), 2.5)
		"baggie":
			_m(n, _box(Vector3(0.12, 0.16, 0.012)), Vector3(0, 0.08, 0), Color(0.85, 0.9, 0.95, 1.0), 0.1)
			_m(n, _box(Vector3(0.12, 0.012, 0.016)), Vector3(0, 0.15, 0), Color(0.3, 0.5, 0.9))
		"car", "police_car":
			var body := Color(0.18, 0.32, 0.42) if id == "car" else Color(0.92, 0.93, 0.95)
			if id == "police_car":
				_m(n, _box(Vector3(0.182, 0.02, 0.4)), Vector3(0, 0.055, 0), Color(0.12, 0.2, 0.45))
				var lr := _m(n, _box(Vector3(0.05, 0.015, 0.03)), Vector3(-0.03, 0.137, 0.03), Color(1.0, 0.1, 0.1), 3.0)
				lr.name = "LightR"
				var lb := _m(n, _box(Vector3(0.05, 0.015, 0.03)), Vector3(0.03, 0.137, 0.03), Color(0.15, 0.35, 1.0), 3.0)
				lb.name = "LightB"
			_m(n, _box(Vector3(0.18, 0.06, 0.4)), Vector3(0, 0.05, 0), body)
			_m(n, _box(Vector3(0.16, 0.05, 0.2)), Vector3(0, 0.105, 0.03), body.lightened(0.05))
			_m(n, _box(Vector3(0.162, 0.035, 0.12)), Vector3(0, 0.11, 0.03), Color(0.1, 0.13, 0.16), 0.0, Vector3.ZERO, Vector3.ONE)
			_m(n, _box(Vector3(0.15, 0.035, 0.01)), Vector3(0, 0.105, -0.072), Color(0.12, 0.16, 0.2), 0.0, Vector3(-0.5, 0, 0))
			for x in [-0.09, 0.09]:
				for z in [-0.13, 0.13]:
					_m(n, _cyl(0.032, 0.03), Vector3(x, 0.032, z), Color(0.08, 0.08, 0.08), 0.0, Vector3(0, 0, PI / 2))
			for x in [-0.06, 0.06]:
				_m(n, _box(Vector3(0.035, 0.014, 0.004)), Vector3(x, 0.06, -0.201), Color(1.0, 0.95, 0.8), 2.5)
				_m(n, _box(Vector3(0.035, 0.014, 0.004)), Vector3(x, 0.065, 0.201), Color(1.0, 0.15, 0.1), 2.0)
		_:
			if PillDesign.is_pill(id):
				PillModels.build(n, id)
			elif WeaponModels.has(id):
				var w := WeaponModels.build(n, id)
				var big: float = {"w_golf": 0.42, "w_bat": 0.5, "w_baton": 0.62, "w_machete": 0.68, "w_tennis": 0.72, "w_knife": 1.35, "w_knuckles": 2.4, "w_bottle": 1.6, "pickaxe": 0.5, "scissors": 1.9}.get(id, 1.0)
				w.scale = Vector3.ONE * big
				w.rotation = Vector3(0, PI * 0.75, 0.0) if id == "w_knuckles" else Vector3(0.0, PI * 0.75, 0.0)
				w.position = Vector3(0, 0.12 if id == "w_knuckles" else 0.06, 0)
				if id != "w_knuckles":
					w.rotate_object_local(Vector3.RIGHT, -0.5)
			elif GunModels.has(id):
				var g := GunModels.build(n, id)
				var long: bool = id in ["g_marsh", "g_kite"]
				g.scale = Vector3.ONE * (0.42 if long else (0.75 if id in ["g_sawney", "g_wasp"] else 1.25))
				g.rotation.y = PI * 0.75
				g.position = Vector3(0.05, 0.13, 0.05)
			elif id.begins_with("ammo_"):
				_ammo(n, id)
			elif Game.db.furniture.has(id):
				var fm := FurnitureModels.build(n, id)
				for l in fm.find_children("*", "Light3D", true, false):
					l.free()
				var fs: Array = Game.db.furniture[id].get("size", [1, 1])
				fm.scale = Vector3.ONE * (0.4 / maxf(FurnitureModels.height(id), maxf(float(fs[0]), float(fs[1]))))
				fm.rotation.y = PI
			elif GearItems.build(n, id):
				pass
			elif ValuableModels.has(id):
				ValuableModels.build(n, id)
			elif GroceryModels.has(id):
				GroceryModels.build(n, id)
			elif SmokeModels.has(id):
				SmokeModels.build(n, id)
			elif BarnModels.has(id):
				BarnModels.build(n, id)
			else:
				_m(n, _box(Vector3(0.26, 0.2, 0.2)), Vector3(0, 0.1, 0), Color(0.7, 0.52, 0.28))
	return n
