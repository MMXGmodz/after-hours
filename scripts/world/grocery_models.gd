class_name GroceryModels
extends RefCounted
## Models for the kiosk goods, drinks, car supplies, ready-rolled joints and
## finds. Same scale as ItemModels: they stand on y = 0 inside 0.4 m.

const IDS := ["donut", "mouthwash", "chili", "tabasco", "red_bolt", "cola_can", "fanto_can", "spryte_can", "beans", "hairspray",
	"coffee_beans", "flour", "milk", "banana", "tomato", "corn", "paracetamol", "petrol", "motor_oil", "car_battery", "carbon_filter",
	"lighter", "lean", "preroll_og", "preroll_lemon", "preroll_frost", "v_nugget", "v_crystal"]
const ALU := Color(0.78, 0.8, 0.84)

static func has(id: String) -> bool:
	return id in IDS

static func _m(n: Node3D, mesh: Mesh, pos: Vector3, color: Color, emission: float = 0.0, rot: Vector3 = Vector3.ZERO, scl: Vector3 = Vector3.ONE, alpha: float = 1.0) -> MeshInstance3D:
	return ItemModels._m(n, mesh, pos, color, emission, rot, scl, alpha)

static func _cyl(r: float, h: float, top: float = -1.0) -> ArrayMesh:
	return ItemModels._cyl(r, h, top)

static func _box(s: Vector3) -> ArrayMesh:
	return ItemModels._box(s)

static func _sph(r: float) -> SphereMesh:
	return ItemModels._sph(r)

static func _torus(inner: float, outer: float) -> TorusMesh:
	var t := TorusMesh.new()
	t.inner_radius = inner
	t.outer_radius = outer
	t.rings = 32
	t.ring_segments = 14
	return t

static func _text(n: Node3D, t: String, pos: Vector3, h: float, col: Color, rot: Vector3 = Vector3.ZERO) -> void:
	var l := Label3D.new()
	l.text = t
	l.font_size = 64
	l.pixel_size = h / 64.0
	l.outline_size = 0
	l.modulate = col
	l.double_sided = false
	l.position = pos
	l.rotation = rot
	n.add_child(l)

## Drinks can: r 0.075, h 0.27, printed sleeve, bevelled ends, pull tab.
static func _can(n: Node3D, base: Color, band: Color, name_text: String, text_col: Color, r: float = 0.075, h: float = 0.27) -> void:
	_m(n, _cyl(r * 0.86, 0.018, r), Vector3(0, 0.009, 0), ALU)
	_m(n, _cyl(r, h - 0.05), Vector3(0, h / 2, 0), base)
	_m(n, _cyl(r * 1.004, 0.075), Vector3(0, h * 0.5, 0), band)
	_m(n, _cyl(r, 0.022, r * 0.82), Vector3(0, h - 0.014, 0), ALU)
	_m(n, _cyl(r * 0.8, 0.006), Vector3(0, h - 0.002, 0), ALU.darkened(0.15))
	_m(n, _box(Vector3(0.022, 0.004, 0.045)), Vector3(0, h + 0.004, 0.012), ALU.lightened(0.2))
	_text(n, name_text, Vector3(0, h * 0.5, r * 1.02), 0.045, text_col, Vector3.ZERO)

static func _preroll(n: Node3D, col: Color, t: String, tip: Color) -> void:
	# clear tube with a coloured cap and the cone inside
	_m(n, _cyl(0.034, 0.03), Vector3(0, 0.015, 0), col)
	SmokeModels.stick(n, "joint", Vector3(0, 0.17, 0), 0.26, 0.0, PI / 2)
	_m(n, _cyl(0.034, 0.27), Vector3(0, 0.165, 0), Color(0.86, 0.96, 1.0), 0.0, Vector3.ZERO, Vector3.ONE, 0.28)
	_m(n, _cyl(0.038, 0.06), Vector3(0, 0.325, 0), col)
	_m(n, _cyl(0.0385, 0.012), Vector3(0, 0.31, 0), tip, 0.4)
	# seal card behind the tube
	_m(n, _box(Vector3(0.2, 0.3, 0.008)), Vector3(0, 0.16, -0.045), col.darkened(0.45))
	_m(n, _box(Vector3(0.18, 0.05, 0.01)), Vector3(0, 0.275, -0.044), col)
	_text(n, t, Vector3(-0.065, 0.13, -0.038), 0.045, tip, Vector3(0, 0, PI / 2))
	ItemModels._leaf(n, Vector3(0.068, 0.13, -0.036), 0.0, 1.5, 0.07, 0.02, Color(0.4, 0.8, 0.35))

static func build(n: Node3D, id: String) -> void:
	match id:
		"donut":
			var tilt := Vector3(0.62, 0.0, 0.12)
			var h := Node3D.new()
			h.position = Vector3(0, 0.13, 0)
			h.rotation = tilt
			n.add_child(h)
			_m(h, _torus(0.045, 0.165), Vector3.ZERO, Color(0.8, 0.52, 0.26), 0.0, Vector3.ZERO, Vector3(1, 0.95, 1))
			_m(h, _torus(0.05, 0.16), Vector3(0, 0.014, 0), Color(1.0, 0.5, 0.72), 0.0, Vector3.ZERO, Vector3(1, 0.95, 1))
			var cols := [Color(1, 1, 1), Color(0.4, 0.85, 1.0), Color(1.0, 0.9, 0.3), Color(0.5, 0.95, 0.5), Color(0.75, 0.4, 1.0)]
			for i in 26:
				var a := i * 2.4
				var r := 0.105 + 0.034 * sin(i * 1.7)
				var y := 0.014 + sqrt(maxf(0.0, 0.055 * 0.055 - pow(r - 0.105, 2.0))) * 0.98
				_m(h, _box(Vector3(0.022, 0.007, 0.007)), Vector3(cos(a) * r, y, sin(a) * r), cols[i % 5], 0.1, Vector3(0, i * 1.3, 0))
		"mouthwash":
			var c := Color(0.1, 0.62, 0.72)
			_m(n, _box(Vector3(0.17, 0.2, 0.1)), Vector3(0, 0.1, 0), c, 0.15, Vector3.ZERO, Vector3.ONE, 0.85)
			_m(n, _box(Vector3(0.13, 0.05, 0.08)), Vector3(0, 0.215, 0), c, 0.15, Vector3.ZERO, Vector3.ONE, 0.85)
			_m(n, _cyl(0.034, 0.03), Vector3(0, 0.25, 0), c)
			_m(n, _cyl(0.044, 0.07), Vector3(0, 0.29, 0), Color(0.09, 0.1, 0.13))
			_m(n, _box(Vector3(0.15, 0.12, 0.006)), Vector3(0, 0.1, 0.051), Color(0.96, 0.97, 0.98))
			_m(n, _box(Vector3(0.15, 0.03, 0.007)), Vector3(0, 0.145, 0.052), Color(0.9, 0.3, 0.15))
			_text(n, "LUSTERINE", Vector3(0, 0.108, 0.056), 0.03, Color(0.08, 0.25, 0.45))
			_text(n, "FRESH MINT", Vector3(0, 0.074, 0.056), 0.02, Color(0.1, 0.55, 0.5))
		"chili":
			for e in [[Vector3(-0.05, 0.035, 0.03), 0.3, Color(0.88, 0.1, 0.08)], [Vector3(0.04, 0.035, -0.04), -0.5, Color(0.95, 0.2, 0.08)], [Vector3(0.0, 0.085, 0.0), 1.3, Color(0.82, 0.08, 0.08)]]:
				var h := Node3D.new()
				h.position = e[0]
				h.rotation.y = e[1]
				n.add_child(h)
				for k in 7:
					var t := k / 6.0
					_m(h, _sph(0.034 * (1.0 - t * 0.78)), Vector3(-0.09 + t * 0.24, 0.03 * t * t * 2.0, 0), e[2], 0.08, Vector3.ZERO, Vector3(1.35, 1, 1))
				_m(h, _cyl(0.02, 0.016, 0.012), Vector3(-0.124, 0.0, 0), Color(0.25, 0.5, 0.18), 0.0, Vector3(0, 0, PI / 2))
				_m(h, _cyl(0.007, 0.06), Vector3(-0.152, 0.012, 0), Color(0.3, 0.55, 0.2), 0.0, Vector3(0, 0, 1.15))
		"tabasco":
			_m(n, _cyl(0.05, 0.2), Vector3(0, 0.1, 0), Color(0.85, 0.16, 0.06), 0.12, Vector3.ZERO, Vector3.ONE, 0.93)
			_m(n, _cyl(0.05, 0.05, 0.018), Vector3(0, 0.225, 0), Color(0.85, 0.16, 0.06), 0.12)
			_m(n, _cyl(0.018, 0.06), Vector3(0, 0.275, 0), Color(0.85, 0.16, 0.06), 0.12)
			_m(n, _cyl(0.019, 0.02), Vector3(0, 0.3, 0), Color(0.15, 0.5, 0.25))
			_m(n, _cyl(0.024, 0.045), Vector3(0, 0.33, 0), Color(0.75, 0.1, 0.08))
			_m(n, _cyl(0.0508, 0.1), Vector3(0, 0.095, 0), Color(0.98, 0.96, 0.9))
			_m(n, _box(Vector3(0.055, 0.055, 0.01)), Vector3(0, 0.095, 0.047), Color(0.15, 0.5, 0.25), 0.0, Vector3(0, 0, PI / 4))
			_text(n, "TOBASKO", Vector3(0, 0.097, 0.055), 0.02, Color(1, 1, 1))
		"red_bolt":
			_can(n, Color(0.16, 0.25, 0.6), ALU.lightened(0.1), "", Color.WHITE, 0.055, 0.32)
			_text(n, "RED", Vector3(0, 0.255, 0.057), 0.036, Color(0.95, 0.12, 0.15))
			_text(n, "BOLT", Vector3(0, 0.085, 0.057), 0.036, Color(0.95, 0.12, 0.15))
			for b in [[Vector3(-0.006, 0.18, 0.056), -0.5], [Vector3(0.006, 0.145, 0.056), -0.5]]:
				_m(n, _box(Vector3(0.02, 0.055, 0.006)), b[0], Color(1.0, 0.8, 0.1), 0.6, Vector3(0, 0, b[1]))
		"cola_can":
			_can(n, Color(0.82, 0.06, 0.08), Color(0.9, 0.09, 0.1), "Koka", Color.WHITE)
			_m(n, _cyl(0.0757, 0.01), Vector3(0, 0.095, 0), Color.WHITE)
		"fanto_can":
			_can(n, Color(1.0, 0.5, 0.05), Color(0.1, 0.25, 0.65), "FANTO", Color.WHITE)
			for i in 6:
				var a := i * TAU / 6 + 0.2
				_m(n, _sph(0.016), Vector3(cos(a) * 0.066, 0.21, sin(a) * 0.066), Color(1.0, 0.72, 0.2))
		"spryte_can":
			_can(n, Color(0.05, 0.6, 0.28), Color(0.06, 0.45, 0.24), "SPRYTE", Color(1.0, 0.95, 0.3))
			for i in 6:
				var a := i * TAU / 6 + 0.2
				_m(n, _sph(0.014), Vector3(cos(a) * 0.067, 0.07 + 0.14 * (i % 2), sin(a) * 0.067), Color(0.85, 1.0, 0.3))
		"beans":
			_m(n, _cyl(0.1, 0.21), Vector3(0, 0.105, 0), ALU)
			_m(n, _cyl(0.1015, 0.17), Vector3(0, 0.105, 0), Color(0.12, 0.45, 0.5))
			for y in [0.008, 0.205]:
				_m(n, _cyl(0.105, 0.014), Vector3(0, y, 0), ALU.lightened(0.1))
			_m(n, _cyl(0.09, 0.006), Vector3(0, 0.212, 0), Color(0.72, 0.3, 0.12))
			for i in 11:
				var a := i * 2.4
				_m(n, _sph(0.02), Vector3(cos(a) * 0.02 * sqrt(i) * 1.15, 0.22, sin(a) * 0.02 * sqrt(i) * 1.15), Color(0.78, 0.36, 0.15), 0.0, Vector3(0, i, 0), Vector3(1.4, 0.8, 0.9))
			_m(n, _cyl(0.09, 0.005), Vector3(0.09, 0.275, -0.03), ALU, 0.0, Vector3(0, 0, -1.1))
			_text(n, "BEANS", Vector3(0, 0.12, 0.107), 0.045, Color(1.0, 0.95, 0.8))
			_text(n, "BIG TOOT", Vector3(0, 0.078, 0.107), 0.022, Color(1.0, 0.75, 0.3))
		"hairspray":
			_m(n, _cyl(0.05, 0.27), Vector3(0, 0.135, 0), Color(0.75, 0.25, 0.6))
			_m(n, _cyl(0.0505, 0.05), Vector3(0, 0.07, 0), Color(0.95, 0.8, 0.35), 0.1)
			_m(n, _cyl(0.05, 0.03, 0.03), Vector3(0, 0.285, 0), ALU)
			_m(n, _cyl(0.026, 0.045), Vector3(0, 0.32, 0), Color(0.12, 0.1, 0.12))
			_m(n, _box(Vector3(0.012, 0.01, 0.01)), Vector3(0, 0.325, 0.028), Color(1, 1, 1))
			_text(n, "TIDE", Vector3(0, 0.2, 0.053), 0.036, Color.WHITE)
			_text(n, "HOLD", Vector3(0, 0.155, 0.053), 0.036, Color.WHITE)
		"coffee_beans":
			ItemModels._bag(n, Color(0.3, 0.18, 0.1), Color(0.9, 0.75, 0.5))
			_text(n, "KAFFEE", Vector3(0, 0.17, 0.073), 0.036, Color(0.25, 0.14, 0.08))
			for i in 9:
				_m(n, _sph(0.016), Vector3(-0.13 + (i * 37 % 26) * 0.01, 0.012, 0.09 + (i % 3) * 0.025), Color(0.25, 0.13, 0.07), 0.0, Vector3(0, i, 0), Vector3(1.4, 0.8, 1))
		"flour":
			_m(n, _box(Vector3(0.2, 0.27, 0.12)), Vector3(0, 0.135, 0), Color(0.95, 0.92, 0.85))
			_m(n, _box(Vector3(0.18, 0.05, 0.08)), Vector3(0, 0.285, 0), Color(0.9, 0.87, 0.8))
			_m(n, _box(Vector3(0.202, 0.09, 0.122)), Vector3(0, 0.14, 0), Color(0.2, 0.4, 0.7))
			_text(n, "MEHL 405", Vector3(0, 0.14, 0.063), 0.036, Color.WHITE)
			_m(n, _cyl(0.07, 0.02, 0.01), Vector3(0.09, 0.01, 0.1), Color(0.97, 0.96, 0.93))
		"milk":
			_m(n, _box(Vector3(0.14, 0.23, 0.14)), Vector3(0, 0.115, 0), Color(0.96, 0.97, 1.0))
			_m(n, _box(Vector3(0.142, 0.08, 0.142)), Vector3(0, 0.05, 0), Color(0.25, 0.5, 0.85))
			for s in [-1.0, 1.0]:
				_m(n, _box(Vector3(0.14, 0.012, 0.1)), Vector3(0, 0.262, s * 0.035), Color(0.96, 0.97, 1.0), 0.0, Vector3(s * 0.75, 0, 0))
			_m(n, _box(Vector3(0.14, 0.05, 0.012)), Vector3(0, 0.31, 0), Color(0.92, 0.94, 1.0))
			_m(n, _cyl(0.024, 0.02), Vector3(0, 0.27, 0.052), Color(0.25, 0.5, 0.85), 0.0, Vector3(0.75, 0, 0))
			_text(n, "MILCH", Vector3(0, 0.15, 0.073), 0.042, Color(0.15, 0.35, 0.7))
		"banana":
			for b in 3:
				var yaw := -0.45 + b * 0.45
				var h := Node3D.new()
				h.rotation.y = yaw
				h.position = Vector3(0, 0.03, 0)
				n.add_child(h)
				for k in 9:
					var a := -0.2 + k * 0.17
					var r := 0.034 * (1.0 - pow(absf(k - 4) / 4.4, 3.0) * 0.55)
					_m(h, _sph(r), Vector3(0.0, 0.21 - cos(a) * 0.2 + 0.0, -0.14 + sin(a) * 0.24), Color(1.0, 0.83, 0.16), 0.05, Vector3(-a, 0, 0), Vector3(1, 1, 1.35))
				_m(h, _sph(0.013), Vector3(0, 0.02, -0.196), Color(0.3, 0.22, 0.1))
			_m(n, _cyl(0.02, 0.06, 0.014), Vector3(0, 0.215, 0.1), Color(0.55, 0.45, 0.15), 0.0, Vector3(0.4, 0, 0))
		"tomato":
			for p in [Vector3(-0.075, 0.075, 0.03), Vector3(0.08, 0.075, 0.0), Vector3(0.0, 0.075, -0.1), Vector3(0.0, 0.18, -0.01)]:
				_m(n, _sph(0.08), p, Color(0.88, 0.14, 0.1), 0.04, Vector3.ZERO, Vector3(1.05, 0.88, 1.05))
				for k in 5:
					var d := Vector3.RIGHT.rotated(Vector3.UP, k * TAU / 5)
					_m(n, _box(Vector3(0.045, 0.005, 0.014)), p + Vector3(0, 0.072, 0) + d * 0.022, Color(0.25, 0.55, 0.2), 0.0, Vector3(0, -k * TAU / 5, -0.25))
				_m(n, _cyl(0.005, 0.025), p + Vector3(0, 0.083, 0), Color(0.3, 0.5, 0.2))
		"corn":
			var h := Node3D.new()
			h.rotation = Vector3(0, 0, -0.35)
			h.position = Vector3(-0.04, 0.0, 0)
			n.add_child(h)
			_m(h, _cyl(0.05, 0.2), Vector3(0, 0.19, 0), Color(0.95, 0.75, 0.2))
			for ring in 13:
				var rr := 0.054 * (1.0 if ring < 9 else 1.0 - (ring - 8) * 0.17)
				for k in 10:
					var a := k * TAU / 10 + (ring % 2) * 0.31
					_m(h, _box(Vector3(0.026, 0.021, 0.026)), Vector3(cos(a) * rr, 0.09 + ring * 0.0215, sin(a) * rr), Color(1.0, 0.83, 0.25) if (ring + k) % 3 else Color(1.0, 0.76, 0.18), 0.05, Vector3(0, -a, 0))
			for k in 5:
				ItemModels._leaf(h, Vector3(0, 0.02, 0), k * TAU / 5, 0.32 + 0.12 * (k % 2), 0.27, 0.06, Color(0.42, 0.66, 0.28), 0.6)
			_m(h, _cyl(0.024, 0.05), Vector3(0, 0.03, 0), Color(0.5, 0.65, 0.35))
		"paracetamol":
			_m(n, _box(Vector3(0.3, 0.14, 0.07)), Vector3(0, 0.07, -0.05), Color(0.96, 0.97, 0.98))
			_m(n, _box(Vector3(0.302, 0.035, 0.072)), Vector3(0, 0.115, -0.05), Color(0.1, 0.55, 0.75))
			_m(n, _box(Vector3(0.05, 0.016, 0.004)), Vector3(0.11, 0.045, -0.013), Color(0.9, 0.2, 0.2))
			_m(n, _box(Vector3(0.016, 0.05, 0.004)), Vector3(0.11, 0.045, -0.013), Color(0.9, 0.2, 0.2))
			_text(n, "PARACETAMOL", Vector3(-0.02, 0.068, -0.011), 0.028, Color(0.1, 0.3, 0.45))
			_text(n, "500", Vector3(-0.1, 0.035, -0.011), 0.028, Color(0.1, 0.55, 0.75))
			_m(n, _box(Vector3(0.24, 0.008, 0.1)), Vector3(0.02, 0.012, 0.06), ALU, 0.0, Vector3(0, 0.15, 0))
			for i in 8:
				_m(n, _cyl(0.017, 0.016), Vector3(-0.065 + (i % 4) * 0.056, 0.022, 0.045 + (i / 4) * 0.04 - (i % 4) * 0.008), Color(1, 1, 1))
		"petrol":
			var red := Color(0.8, 0.13, 0.1)
			_m(n, _box(Vector3(0.25, 0.25, 0.13)), Vector3(0, 0.125, 0), red)
			for s in [-1.0, 1.0]:
				for r in [-0.75, 0.75]:
					_m(n, _box(Vector3(0.24, 0.016, 0.008)), Vector3(0, 0.12, s * 0.066), red.lightened(0.12), 0.0, Vector3(0, 0, r))
			_m(n, _box(Vector3(0.15, 0.018, 0.03)), Vector3(-0.02, 0.31, 0), red.darkened(0.15))
			for x in [-0.085, 0.045]:
				_m(n, _box(Vector3(0.02, 0.06, 0.03)), Vector3(x, 0.275, 0), red.darkened(0.15))
			_m(n, _cyl(0.025, 0.05), Vector3(0.095, 0.27, 0), Color(0.12, 0.12, 0.13), 0.0, Vector3(0, 0, -0.4))
			_m(n, _cyl(0.013, 0.1, 0.01), Vector3(0.13, 0.33, 0), Color(1.0, 0.8, 0.15), 0.0, Vector3(0, 0, -0.5))
			_text(n, "BENZIN", Vector3(0, 0.12, 0.074), 0.05, Color.WHITE)
		"motor_oil":
			var c := Color(0.12, 0.13, 0.16)
			_m(n, _box(Vector3(0.18, 0.24, 0.1)), Vector3(0, 0.12, 0), c)
			_m(n, _box(Vector3(0.11, 0.06, 0.09)), Vector3(-0.03, 0.26, 0), c)
			_m(n, _box(Vector3(0.018, 0.13, 0.05)), Vector3(0.105, 0.17, 0), c)
			_m(n, _cyl(0.03, 0.04), Vector3(-0.04, 0.31, 0), Color(0.95, 0.65, 0.1))
			_m(n, _box(Vector3(0.15, 0.14, 0.006)), Vector3(0, 0.11, 0.051), Color(0.95, 0.65, 0.1))
			_text(n, "5W-40", Vector3(0, 0.135, 0.056), 0.045, Color(0.1, 0.1, 0.12))
			_text(n, "MOTOR OIL", Vector3(0, 0.085, 0.056), 0.026, Color(0.1, 0.1, 0.12))
		"car_battery":
			_m(n, _box(Vector3(0.32, 0.18, 0.18)), Vector3(0, 0.09, 0), Color(0.13, 0.14, 0.16))
			_m(n, _box(Vector3(0.33, 0.04, 0.19)), Vector3(0, 0.195, 0), Color(0.2, 0.21, 0.24))
			for e in [[-0.11, Color(0.9, 0.15, 0.12)], [0.11, Color(0.15, 0.35, 0.85)]]:
				_m(n, _cyl(0.024, 0.02), Vector3(e[0], 0.222, 0.04), e[1])
				_m(n, _cyl(0.014, 0.04), Vector3(e[0], 0.24, 0.04), Color(0.75, 0.75, 0.72))
			_m(n, _box(Vector3(0.24, 0.1, 0.006)), Vector3(0, 0.09, 0.091), Color(0.98, 0.82, 0.1))
			_text(n, "12 V", Vector3(0.03, 0.09, 0.096), 0.055, Color(0.1, 0.1, 0.12))
			_text(n, "ϟ", Vector3(-0.08, 0.09, 0.096), 0.07, Color(0.85, 0.1, 0.1))
		"carbon_filter":
			for p in [Vector3(-0.08, 0, 0.02), Vector3(0, 0, -0.05), Vector3(0.08, 0, 0.03), Vector3(0.0, 0, 0.08)]:
				_m(n, _cyl(0.034, 0.05), p + Vector3(0, 0.025, 0), Color(0.93, 0.93, 0.95))
				_m(n, _cyl(0.0335, 0.1), p + Vector3(0, 0.095, 0), Color(0.12, 0.13, 0.15))
				_m(n, _cyl(0.034, 0.022), p + Vector3(0, 0.155, 0), Color(0.2, 0.75, 0.8), 0.3)
				for k in 6:
					var a := k * 1.05
					_m(n, _sph(0.006), p + Vector3(cos(a) * 0.031, 0.06 + (k % 3) * 0.03, sin(a) * 0.031), Color(0.35, 0.36, 0.4))
		"lighter":
			var c := Color(0.95, 0.35, 0.1)
			_m(n, _box(Vector3(0.08, 0.2, 0.045)), Vector3(0, 0.1, 0), c, 0.1, Vector3.ZERO, Vector3.ONE, 0.9)
			_m(n, _box(Vector3(0.082, 0.05, 0.047)), Vector3(0, 0.215, 0), ALU)
			_m(n, _cyl(0.018, 0.02), Vector3(0.022, 0.243, 0), Color(0.3, 0.3, 0.33), 0.0, Vector3(PI / 2, 0, 0))
			_m(n, _box(Vector3(0.03, 0.012, 0.035)), Vector3(-0.025, 0.243, 0), Color(0.15, 0.15, 0.17))
			_m(n, _sph(0.02), Vector3(-0.005, 0.28, 0), Color(1.0, 0.6, 0.15), 3.5, Vector3.ZERO, Vector3(0.8, 1.9, 0.8))
			_m(n, _sph(0.011), Vector3(-0.005, 0.268, 0), Color(0.4, 0.6, 1.0), 3.0, Vector3.ZERO, Vector3(0.8, 1.4, 0.8))
		"lean":
			for k in 2:
				_m(n, _cyl(0.066 + k * 0.004, 0.2, 0.092 + k * 0.004), Vector3(0, 0.11 - k * 0.012, 0), Color(0.97, 0.97, 0.98))
			_m(n, _cyl(0.086, 0.01), Vector3(0, 0.206, 0), Color(0.6, 0.2, 0.9), 0.5)
			for p in [Vector3(-0.03, 0.21, 0.02), Vector3(0.035, 0.212, -0.015), Vector3(0.0, 0.209, 0.045)]:
				_m(n, _box(Vector3(0.035, 0.03, 0.035)), p, Color(0.85, 0.75, 1.0), 0.2, Vector3(0.3, p.x * 30.0, 0.2), Vector3.ONE, 0.7)
			_m(n, _cyl(0.008, 0.2), Vector3(0.035, 0.28, -0.03), Color(1.0, 0.35, 0.7), 0.0, Vector3(0.12, 0, -0.18))
			_m(n, _box(Vector3(0.09, 0.05, 0.006)), Vector3(0, 0.12, 0.083), Color(0.6, 0.2, 0.9), 0.3, Vector3(0.12, 0, 0))
		"preroll_og":
			_preroll(n, Color(0.3, 0.6, 0.3), "HARBOUR OG", Color(0.95, 0.9, 0.5))
		"preroll_lemon":
			_preroll(n, Color(0.92, 0.78, 0.15), "LEMON TIDE", Color(1.0, 1.0, 0.8))
		"preroll_frost":
			_preroll(n, Color(0.3, 0.6, 0.9), "FROST KUSH", Color(0.85, 0.97, 1.0))
		"v_nugget":
			for e in [[Vector3(0, 0.07, 0), 0.085], [Vector3(0.07, 0.055, 0.03), 0.055], [Vector3(-0.065, 0.05, -0.02), 0.05], [Vector3(0.015, 0.125, -0.02), 0.05], [Vector3(-0.02, 0.05, 0.065), 0.045]]:
				var mm := _m(n, _sph(e[1]), e[0], Color(1.0, 0.76, 0.2), 0.12, Vector3(e[1] * 20, 1, 0), Vector3(1.15, 0.85, 1))
				(mm.material_override as StandardMaterial3D).metallic = 0.7
		"v_crystal":
			_m(n, _cyl(0.13, 0.05, 0.1), Vector3(0, 0.025, 0), Color(0.35, 0.34, 0.38))
			for i in 7:
				var a := i * 2.4
				var hh := 0.24 - 0.022 * i
				var d := Vector3(cos(a), 0, sin(a)) * (0.0 if i == 0 else 0.065)
				var h := Node3D.new()
				h.position = Vector3(0, 0.04, 0) + d
				h.rotation = Vector3(d.z * 6.0, 0, -d.x * 6.0)
				n.add_child(h)
				_m(h, _cyl(0.028, hh * 0.7), Vector3(0, hh * 0.35, 0), Color(0.66, 0.4, 1.0), 0.5, Vector3.ZERO, Vector3.ONE, 0.85)
				_m(h, _cyl(0.028, hh * 0.3, 0.001), Vector3(0, hh * 0.85, 0), Color(0.8, 0.6, 1.0), 0.7, Vector3.ZERO, Vector3.ONE, 0.85)
