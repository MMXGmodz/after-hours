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
		m.roughness = 0.15
		m.metallic_specular = 0.9
		mi.material_override = m
	else:
		mi.material_override = Geo.mat(color, emission, 0.6)
	parent.add_child(mi)
	return mi

static func _cyl(r: float, h: float, top: float = -1.0) -> CylinderMesh:
	var c := CylinderMesh.new()
	c.top_radius = r if top < 0 else top
	c.bottom_radius = r
	c.height = h
	c.radial_segments = 16
	return c

static func _box(s: Vector3) -> BoxMesh:
	var b := BoxMesh.new()
	b.size = s
	return b

static func _sph(r: float) -> SphereMesh:
	var s := SphereMesh.new()
	s.radius = r
	s.height = r * 2
	s.radial_segments = 12
	s.rings = 6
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
		_:
			_m(n, _box(Vector3(0.26, 0.2, 0.2)), Vector3(0, 0.1, 0), Color(0.7, 0.52, 0.28))
	return n
