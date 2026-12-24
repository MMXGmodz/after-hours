class_name GearItems
extends RefCounted
## Small models of seeds, buds, soil, bottles, tools, valuables, the bomb
## and the BMX. Same rules as ItemModels: about 0.4 m, standing on y = 0.

const SILVER := Color(0.78, 0.8, 0.84)

static func _b(n: Node3D, s: Vector3, p: Vector3, c: Color, e: float = 0.0, r: Vector3 = Vector3.ZERO) -> MeshInstance3D:
	return ItemModels._m(n, ItemModels._box(s), p, c, e, r)

static func _y(n: Node3D, r: float, h: float, p: Vector3, c: Color, e: float = 0.0, rot: Vector3 = Vector3.ZERO, top: float = -1.0) -> MeshInstance3D:
	return ItemModels._m(n, ItemModels._cyl(r, h, top), p, c, e, rot)

static func _s(n: Node3D, r: float, p: Vector3, c: Color, e: float = 0.0, scl: Vector3 = Vector3.ONE) -> MeshInstance3D:
	return ItemModels._m(n, ItemModels._sph(r), p, c, e, Vector3.ZERO, scl)

static func _ring(n: Node3D, i: float, o: float, p: Vector3, c: Color, rot: Vector3 = Vector3.ZERO) -> void:
	var t := TorusMesh.new()
	t.inner_radius = i
	t.outer_radius = o
	t.rings = 28
	t.ring_segments = 10
	ItemModels._m(n, t, p, c, 0.0, rot)

static func _text(n: Node3D, t: String, p: Vector3, size: int, c: Color, yaw: float = 0.0) -> void:
	var l := Geo.label(n, t, p, size, c)
	l.rotation.y = yaw
	l.outline_size = 0
	l.pixel_size = 0.0014

static func _bar(n: Node3D, a: Vector3, b: Vector3, r: float, c: Color) -> void:
	var m := _y(n, r, a.distance_to(b), (a + b) / 2, c)
	var d := (b - a).normalized()
	if absf(d.y) < 0.999:
		m.quaternion = Quaternion(Vector3.UP, d)

static func _sack(n: Node3D, col: Color, band: Color, title: String, stars: int) -> void:
	_b(n, Vector3(0.24, 0.3, 0.12), Vector3(0, 0.155, 0), col)
	_b(n, Vector3(0.225, 0.035, 0.05), Vector3(0, 0.32, 0), col.darkened(0.2))
	_b(n, Vector3(0.242, 0.09, 0.122), Vector3(0, 0.19, 0), band)
	_text(n, title, Vector3(0, 0.19, 0.0625), 34 if title.length() < 6 else 27, Color.WHITE)
	for i in stars:
		_s(n, 0.013, Vector3((i - (stars - 1) / 2.0) * 0.035, 0.1, 0.06), Color(1.0, 0.8, 0.25), 0.3, Vector3(1, 1, 0.4))
	for i in 7:
		_s(n, 0.02, Vector3(0.1 + 0.02 * cos(i * 2.0), 0.012, 0.09 + 0.03 * sin(i * 2.0)), Color(0.2, 0.13, 0.08), 0.0, Vector3(1, 0.6, 1))

static func _bottle(n: Node3D, body: Color, cap: Color, label: Color, title: String, tall: float = 0.22, r: float = 0.075) -> void:
	_y(n, r, tall, Vector3(0, tall / 2, 0), body)
	_y(n, r, 0.04, Vector3(0, tall + 0.02, 0), body, 0.0, Vector3.ZERO, r * 0.42)
	_y(n, r * 0.45, 0.045, Vector3(0, tall + 0.06, 0), cap)
	_y(n, r * 1.02, tall * 0.5, Vector3(0, tall * 0.48, 0), label)
	_text(n, title, Vector3(0, tall * 0.48, r * 1.04), 26, Color.WHITE if label.get_luminance() < 0.55 else Color(0.1, 0.1, 0.12))

static func _pills(n: Node3D, tub: Color, pill: Color, k: int) -> void:
	_y(n, 0.075, 0.17, Vector3(-0.04, 0.085, -0.02), tub)
	_y(n, 0.079, 0.045, Vector3(-0.04, 0.19, -0.02), Color(0.93, 0.93, 0.93))
	_y(n, 0.0765, 0.08, Vector3(-0.04, 0.08, -0.02), Color(0.95, 0.94, 0.9))
	for i in k:
		var a := i * 2.4
		_y(n, 0.018, 0.012, Vector3(0.09 + cos(a) * 0.045, 0.008 + 0.01 * (i % 2), 0.07 + sin(a) * 0.05), pill.darkened(0.06 * (i % 3)), 0.0, Vector3(0.1 * i, 0, 0.12))

static func _link_chain(n: Node3D, col: Color) -> void:
	for k in 26:
		var a := TAU * k / 26.0
		var t := TorusMesh.new()
		t.inner_radius = 0.009
		t.outer_radius = 0.018
		t.rings = 10
		t.ring_segments = 6
		ItemModels._m(n, t, Vector3(cos(a) * 0.12, 0.2 + sin(a) * 0.15, 0.0), col, 0.1, Vector3(PI / 2 if k % 2 == 0 else 0.0, 0, a + PI / 2), Vector3(1, 1, 1.5))
	_y(n, 0.035, 0.01, Vector3(0, 0.035, 0.005), col, 0.1, Vector3(PI / 2, 0, 0))

static func _watch(n: Node3D, col: Color, dial: Color) -> void:
	_ring(n, 0.1, 0.125, Vector3(0, 0.13, 0), col, Vector3(0, 0, PI / 2))
	_y(n, 0.07, 0.03, Vector3(0.12, 0.13, 0), col, 0.0, Vector3(0, 0, PI / 2))
	_y(n, 0.058, 0.034, Vector3(0.121, 0.13, 0), dial, 0.0, Vector3(0, 0, PI / 2))
	_b(n, Vector3(0.005, 0.045, 0.008), Vector3(0.14, 0.15, 0), Color(0.95, 0.95, 0.95))
	_b(n, Vector3(0.005, 0.008, 0.035), Vector3(0.14, 0.13, -0.015), Color(0.95, 0.95, 0.95))

static func _bars(n: Node3D, col: Color) -> void:
	for e in [[Vector3(-0.06, 0.03, 0.03), 0.1], [Vector3(0.07, 0.03, -0.02), 0.0], [Vector3(0.0, 0.09, 0.0), 0.35]]:
		var m := MeshInstance3D.new()
		var p := CylinderMesh.new()
		p.radial_segments = 4
		p.rings = 1
		p.bottom_radius = 0.075
		p.top_radius = 0.055
		p.height = 0.058
		m.mesh = p
		m.material_override = Geo.mat(col, 0.12, 0.22)
		var h := Node3D.new()
		h.position = e[0]
		h.rotation.y = e[1]
		h.scale = Vector3(1.0, 1.0, 2.1)
		m.rotation.y = PI / 4
		h.add_child(m)
		n.add_child(h)

static func build(n: Node3D, id: String) -> bool:
	if id.begins_with("seed_"):
		var c := Color(String(Game.db.item(id)["seed"]["color"]))
		_b(n, Vector3(0.18, 0.25, 0.014), Vector3(-0.02, 0.127, -0.02), Color(0.93, 0.89, 0.78), 0.0, Vector3(-0.12, 0, 0))
		_b(n, Vector3(0.182, 0.055, 0.016), Vector3(-0.02, 0.22, -0.032), c.darkened(0.3), 0.0, Vector3(-0.12, 0, 0))
		_b(n, Vector3(0.14, 0.11, 0.016), Vector3(-0.02, 0.11, -0.0165), c.lerp(Color.WHITE, 0.35), 0.0, Vector3(-0.12, 0, 0))
		for i in 7:
			var a := (i - 3) * 0.42
			var l := _b(n, Vector3(0.014, 0.05 - 0.005 * absf(i - 3), 0.004), Vector3(-0.02 + sin(a) * 0.03, 0.1 + cos(a) * 0.03, -0.004), Color(0.16, 0.42, 0.16), 0.0, Vector3(-0.12, 0, -a))
			l.name = "Leaf%d" % i
		for i in 8:
			_s(n, 0.013, Vector3(0.06 + 0.035 * cos(i * 2.1), 0.009, 0.075 + 0.035 * sin(i * 2.1)), Color(0.5, 0.38, 0.22) if id != "seed_coca" else Color(0.65, 0.16, 0.12), 0.0, Vector3(1, 0.75, 1.35))
		return true
	if id.begins_with("bud_"):
		var c := Color(String(Game.db.item(id)["strain"]))
		GearModels.bud(n, Vector3(-0.055, 0.12, 0.0), 0.068, c)
		GearModels.bud(n, Vector3(0.075, 0.085, 0.05), 0.048, c.lightened(0.06))
		GearModels.bud(n, Vector3(0.06, 0.07, -0.07), 0.04, c.darkened(0.08))
		for i in 4:
			ItemModels._leaf(n, Vector3(-0.055, 0.03, 0), i * 1.6 + 0.4, 1.3, 0.13, 0.03, Color(0.2, 0.42, 0.17), 0.4)
		return true
	match id:
		"soil": _sack(n, Color(0.45, 0.33, 0.2), Color(0.25, 0.45, 0.22), "SOIL", 1)
		"soil_long": _sack(n, Color(0.3, 0.36, 0.3), Color(0.2, 0.42, 0.6), "LONG LIFE", 2)
		"soil_xl": _sack(n, Color(0.16, 0.16, 0.18), Color(0.55, 0.3, 0.7), "EXTRA LONG", 3)
		"fertilizer":
			_bottle(n, Color(0.2, 0.5, 0.22), Color(0.95, 0.8, 0.2), Color(0.95, 0.93, 0.85), "GROW+", 0.24, 0.085)
			for i in 9:
				_s(n, 0.012, Vector3(0.12 + 0.03 * cos(i * 2.3), 0.01, 0.06 + 0.04 * sin(i * 2.3)), Color(0.3, 0.75, 0.85))
		"pgr": _bottle(n, Color(0.55, 0.16, 0.16), Color(0.1, 0.1, 0.11), Color(0.12, 0.12, 0.14), "PGR", 0.2, 0.08)
		"speed_grow":
			_bottle(n, Color(0.15, 0.55, 0.85), Color(1.0, 0.45, 0.1), Color(1.0, 0.8, 0.15), "SPEED", 0.26, 0.065)
			for i in 3:
				_b(n, Vector3(0.07 - i * 0.012, 0.012, 0.004), Vector3(0, 0.19 - i * 0.018, 0.068), Color(1.0, 0.45, 0.1), 0.6, Vector3(0, 0, 0.3))
		"watering_can":
			var g := Color(0.25, 0.55, 0.45)
			_y(n, 0.1, 0.18, Vector3(0.03, 0.1, 0), g, 0.0, Vector3.ZERO, 0.09)
			_y(n, 0.093, 0.012, Vector3(0.03, 0.19, 0), g.darkened(0.25))
			_y(n, 0.075, 0.006, Vector3(0.03, 0.198, 0), Color(0.35, 0.6, 0.75), 0.2)
			_bar(n, Vector3(-0.05, 0.07, 0), Vector3(-0.2, 0.24, 0), 0.016, g)
			_y(n, 0.02, 0.05, Vector3(-0.215, 0.258, 0), g.lightened(0.15), 0.0, Vector3(0, 0, 0.72), 0.045)
			_ring(n, 0.07, 0.092, Vector3(0.1, 0.17, 0), g.darkened(0.15), Vector3(PI / 2, 0, 0))
		"spray_bottle":
			_y(n, 0.065, 0.17, Vector3(0, 0.09, 0), Color(0.4, 0.75, 0.95), 0.05)
			_y(n, 0.065, 0.05, Vector3(0, 0.2, 0), Color(0.4, 0.75, 0.95), 0.05, Vector3.ZERO, 0.025)
			_y(n, 0.028, 0.035, Vector3(0, 0.235, 0), Color(0.93, 0.93, 0.95))
			_b(n, Vector3(0.12, 0.04, 0.04), Vector3(-0.025, 0.275, 0), Color(0.93, 0.93, 0.95))
			_b(n, Vector3(0.025, 0.028, 0.028), Vector3(-0.095, 0.277, 0), Color(0.95, 0.35, 0.2))
			_b(n, Vector3(0.015, 0.075, 0.02), Vector3(-0.055, 0.225, 0), Color(0.95, 0.35, 0.2), 0.0, Vector3(0, 0, -0.35))
		"jar":
			ItemModels._m(n, ItemModels._cyl(0.095, 0.22), Vector3(0, 0.115, 0), Color(0.85, 0.95, 1.0), 0.0, Vector3.ZERO, Vector3.ONE, 0.32)
			_y(n, 0.09, 0.008, Vector3(0, 0.008, 0), Color(0.7, 0.8, 0.85))
			_y(n, 0.098, 0.045, Vector3(0, 0.245, 0), Color(0.75, 0.62, 0.3))
			_b(n, Vector3(0.09, 0.07, 0.004), Vector3(0, 0.12, 0.096), Color(0.95, 0.92, 0.82))
		"pseudo_low": _pills(n, Color(0.75, 0.68, 0.45), Color(0.78, 0.72, 0.55), 6)
		"pseudo": _pills(n, Color(0.9, 0.5, 0.2), Color(0.95, 0.93, 0.9), 8)
		"pseudo_high": _pills(n, Color(0.25, 0.45, 0.85), Color(0.7, 0.88, 1.0), 10)
		"acid":
			_b(n, Vector3(0.2, 0.25, 0.13), Vector3(0, 0.127, 0), Color(0.93, 0.94, 0.95))
			_y(n, 0.032, 0.05, Vector3(-0.05, 0.275, 0), Color(0.85, 0.15, 0.12))
			_ring(n, 0.025, 0.045, Vector3(0.05, 0.255, 0), Color(0.93, 0.94, 0.95), Vector3(PI / 2, 0, 0))
			_b(n, Vector3(0.1, 0.1, 0.004), Vector3(0, 0.13, 0.066), Color(1.0, 0.5, 0.1), 0.1, Vector3(0, 0, PI / 4))
			_text(n, "!", Vector3(0, 0.13, 0.07), 70, Color(0.08, 0.08, 0.08))
		"phosphorus":
			_y(n, 0.1, 0.14, Vector3(0, 0.07, 0), Color(0.2, 0.2, 0.22))
			_y(n, 0.092, 0.02, Vector3(0, 0.14, 0), Color(0.75, 0.13, 0.08), 0.35)
			for i in 6:
				_s(n, 0.026, Vector3(cos(i * 1.05) * 0.045, 0.15, sin(i * 1.05) * 0.045), Color(0.85, 0.18, 0.1), 0.4, Vector3(1, 0.6, 1))
			_y(n, 0.102, 0.06, Vector3(0, 0.07, 0), Color(0.95, 0.82, 0.2))
			_text(n, "P", Vector3(0, 0.07, 0.105), 44, Color(0.1, 0.1, 0.1))
			_y(n, 0.104, 0.025, Vector3(0.14, 0.06, 0.03), Color(0.2, 0.2, 0.22), 0.0, Vector3(0, 0, 1.1))
		"liquid_meth":
			_y(n, 0.12, 0.13, Vector3(0, 0.068, 0), Color(0.6, 0.9, 1.0), 0.45, Vector3.ZERO, 0.075)
			ItemModels._m(n, ItemModels._cyl(0.13, 0.2, 0.035), Vector3(0, 0.103, 0), Color(0.88, 0.96, 1.0), 0.0, Vector3.ZERO, Vector3.ONE, 0.3)
			ItemModels._m(n, ItemModels._cyl(0.034, 0.08), Vector3(0, 0.24, 0), Color(0.88, 0.96, 1.0), 0.0, Vector3.ZERO, Vector3.ONE, 0.4)
			_y(n, 0.036, 0.04, Vector3(0, 0.29, 0), Color(0.25, 0.25, 0.28))
			for i in 5:
				_s(n, 0.011, Vector3(cos(i * 1.9) * 0.05, 0.05 + i * 0.018, sin(i * 1.9) * 0.05), Color.WHITE, 0.8)
		"grain_bag", "shroom_spawn":
			var white := id == "shroom_spawn"
			ItemModels._m(n, ItemModels._box(Vector3(0.2, 0.27, 0.11)), Vector3(0, 0.137, 0), Color(0.85, 0.92, 0.95), 0.0, Vector3.ZERO, Vector3.ONE, 0.32)
			_b(n, Vector3(0.18, 0.17, 0.095), Vector3(0, 0.092, 0), Color(0.86, 0.7, 0.4) if not white else Color(0.92, 0.9, 0.84))
			for i in 16:
				_s(n, 0.016 if not white else 0.026, Vector3(-0.075 + (i % 4) * 0.05, 0.03 + (i / 4) * 0.045, 0.045), Color(0.78, 0.58, 0.28).lightened(0.1 * (i % 3)) if not white else Color(0.98, 0.97, 0.94), 0.0, Vector3(1, 1.2, 0.6))
			_b(n, Vector3(0.21, 0.03, 0.045), Vector3(0, 0.285, 0), Color(0.3, 0.55, 0.85) if not white else Color(0.75, 0.35, 0.6))
			_b(n, Vector3(0.055, 0.045, 0.004), Vector3(0, 0.225, 0.057), Color(0.95, 0.95, 0.95))
		"shroom_caps":
			for e in [[Vector3(-0.07, 0.03, 0.03), 0.075], [Vector3(0.075, 0.03, 0.05), 0.06], [Vector3(0.02, 0.03, -0.07), 0.07], [Vector3(0.0, 0.085, 0.01), 0.065]]:
				var r: float = e[1]
				var p: Vector3 = e[0]
				ItemModels._m(n, ItemModels._cyl(r, r * 0.75, r * 0.12), p + Vector3(0, r * 0.35, 0), Color(0.72, 0.45, 0.22))
				_y(n, r * 0.96, 0.012, p, Color(0.88, 0.76, 0.58))
				for k in 4:
					_s(n, 0.009, p + Vector3(cos(k * 1.7) * r * 0.55, r * 0.42, sin(k * 1.7) * r * 0.55), Color(0.95, 0.88, 0.7))
		"viagra":
			_b(n, Vector3(0.24, 0.13, 0.05), Vector3(0, 0.067, -0.05), Color(0.94, 0.96, 0.98))
			_b(n, Vector3(0.242, 0.045, 0.052), Vector3(0, 0.035, -0.05), Color(0.16, 0.42, 0.85))
			_text(n, "VIAGRA", Vector3(0, 0.09, -0.023), 36, Color(0.12, 0.3, 0.7))
			for i in 4:
				_b(n, Vector3(0.045, 0.02, 0.045), Vector3(-0.09 + i * 0.06, 0.012, 0.05 + 0.012 * (i % 2)), Color(0.25, 0.55, 0.98), 0.05, Vector3(0, PI / 4 + i * 0.2, 0))
		"iodine":
			_y(n, 0.065, 0.16, Vector3(0, 0.08, 0), Color(0.36, 0.15, 0.07))
			_y(n, 0.065, 0.035, Vector3(0, 0.178, 0), Color(0.36, 0.15, 0.07), 0.0, Vector3.ZERO, 0.028)
			_y(n, 0.03, 0.05, Vector3(0, 0.215, 0), Color(0.93, 0.93, 0.93))
			_y(n, 0.0665, 0.08, Vector3(0, 0.08, 0), Color(0.95, 0.9, 0.75))
			_text(n, "JOD", Vector3(0, 0.08, 0.068), 34, Color(0.45, 0.15, 0.4))
			_y(n, 0.045, 0.004, Vector3(0.1, 0.003, 0.05), Color(0.4, 0.15, 0.4))
		"horse_canister":
			_b(n, Vector3(0.24, 0.28, 0.14), Vector3(0, 0.142, 0), Color(0.88, 0.9, 0.9))
			_y(n, 0.032, 0.05, Vector3(-0.07, 0.305, 0), Color(0.3, 0.2, 0.12))
			_bar(n, Vector3(-0.02, 0.32, 0), Vector3(0.1, 0.32, 0), 0.014, Color(0.88, 0.9, 0.9))
			for x in [-0.02, 0.1]:
				_bar(n, Vector3(x, 0.28, 0), Vector3(x, 0.32, 0), 0.012, Color(0.88, 0.9, 0.9))
			_b(n, Vector3(0.17, 0.17, 0.004), Vector3(0, 0.14, 0.071), Color(0.55, 0.33, 0.16))
			# horse head badge
			var w := Color(0.97, 0.93, 0.85)
			_b(n, Vector3(0.045, 0.085, 0.004), Vector3(0.02, 0.125, 0.074), w, 0.0, Vector3(0, 0, 0.25))
			_b(n, Vector3(0.09, 0.04, 0.004), Vector3(-0.02, 0.16, 0.0745), w, 0.0, Vector3(0, 0, 0.5))
			_b(n, Vector3(0.014, 0.034, 0.004), Vector3(0.018, 0.195, 0.075), w)
			_b(n, Vector3(0.012, 0.09, 0.004), Vector3(0.046, 0.145, 0.0735), Color(0.2, 0.1, 0.05), 0.0, Vector3(0, 0, 0.25))
			_s(n, 0.005, Vector3(-0.005, 0.172, 0.078), Color(0.1, 0.05, 0.03))
		"trash_bag":
			var k := Color(0.09, 0.09, 0.1)
			_s(n, 0.13, Vector3(0, 0.115, 0), k, 0.0, Vector3(1.05, 0.95, 0.95))
			for i in 6:
				_s(n, 0.05, Vector3(cos(i * 1.05) * 0.09, 0.07 + 0.03 * (i % 3), sin(i * 1.05) * 0.09), k.lightened(0.04))
			_y(n, 0.03, 0.05, Vector3(0, 0.24, 0), Color(0.85, 0.2, 0.15))
			_y(n, 0.028, 0.06, Vector3(0, 0.285, 0), k, 0.0, Vector3.ZERO, 0.07)
		"trash_grabber":
			_bar(n, Vector3(-0.15, 0.03, 0), Vector3(0.12, 0.3, 0), 0.01, Color(0.75, 0.77, 0.8))
			_b(n, Vector3(0.035, 0.11, 0.03), Vector3(0.155, 0.31, 0), Color(0.9, 0.35, 0.1), 0.0, Vector3(0, 0, 0.35))
			_b(n, Vector3(0.09, 0.03, 0.035), Vector3(0.13, 0.325, 0), Color(0.12, 0.12, 0.13), 0.0, Vector3(0, 0, 0.78))
			_b(n, Vector3(0.015, 0.075, 0.02), Vector3(0.11, 0.27, 0), Color(0.12, 0.12, 0.13), 0.0, Vector3(0, 0, 0.1))
			for s in [-1.0, 1.0]:
				_b(n, Vector3(0.012, 0.075, 0.025), Vector3(-0.165 + s * 0.022, 0.005 + 0.022 * (1 - s), 0) + Vector3(-0.01, 0.02, 0), Color(0.9, 0.35, 0.1), 0.0, Vector3(0, 0, -0.78 + s * 0.45))
		"flashlight":
			var h := Node3D.new()
			h.rotation = Vector3(0.0, 0.5, 0.35)
			h.position = Vector3(0, 0.1, 0)
			n.add_child(h)
			_y(h, 0.032, 0.22, Vector3(-0.04, 0, 0), Color(0.12, 0.12, 0.13), 0.0, Vector3(0, 0, PI / 2))
			_y(h, 0.034, 0.07, Vector3(0.1, 0, 0), Color(0.95, 0.75, 0.1), 0.0, Vector3(0, 0, -PI / 2), 0.058)
			_y(h, 0.05, 0.01, Vector3(0.137, 0, 0), Color(1.0, 0.96, 0.8), 2.5, Vector3(0, 0, PI / 2))
			_b(h, Vector3(0.04, 0.012, 0.02), Vector3(0.0, 0.033, 0), Color(0.9, 0.2, 0.15))
			for i in 5:
				_y(h, 0.0335, 0.006, Vector3(-0.13 + i * 0.018, 0, 0), Color(0.3, 0.3, 0.32), 0.0, Vector3(0, 0, PI / 2))
		"haribo_whisky":
			_b(n, Vector3(0.15, 0.2, 0.1), Vector3(0, 0.102, 0), Color(0.72, 0.36, 0.08), 0.12)
			_y(n, 0.045, 0.05, Vector3(0, 0.22, 0), Color(0.72, 0.36, 0.08), 0.1, Vector3.ZERO, 0.022)
			_y(n, 0.022, 0.05, Vector3(0, 0.265, 0), Color(0.72, 0.36, 0.08), 0.1)
			_y(n, 0.028, 0.04, Vector3(0, 0.3, 0), Color(0.12, 0.1, 0.1))
			_b(n, Vector3(0.13, 0.11, 0.104), Vector3(0, 0.1, 0), Color(0.95, 0.9, 0.75))
			_text(n, "HARIBO'S", Vector3(0, 0.133, 0.054), 26, Color(0.7, 0.1, 0.1))
			_text(n, "WHISKY", Vector3(0, 0.066, 0.054), 20, Color(0.15, 0.1, 0.05))
			for i in 3:
				_s(n, 0.014, Vector3(-0.035 + i * 0.035, 0.1, 0.053), [Color(0.95, 0.2, 0.2), Color(1.0, 0.8, 0.1), Color(0.2, 0.7, 0.25)][i], 0.1, Vector3(1, 1.15, 0.5))
				_s(n, 0.02, Vector3(0.11 + 0.02 * i, 0.02, 0.05 - 0.05 * i), [Color(0.95, 0.2, 0.2), Color(1.0, 0.8, 0.1), Color(0.2, 0.7, 0.25)][i], 0.1)
		"rdx":
			_b(n, Vector3(0.26, 0.09, 0.15), Vector3(0, 0.046, 0), Color(0.86, 0.82, 0.68))
			_b(n, Vector3(0.05, 0.094, 0.154), Vector3(-0.07, 0.046, 0), Color(0.2, 0.2, 0.22))
			_b(n, Vector3(0.05, 0.094, 0.154), Vector3(0.09, 0.046, 0), Color(0.2, 0.2, 0.22))
			_text(n, "RDX", Vector3(0.01, 0.046, 0.078), 44, Color(0.75, 0.1, 0.08))
			_b(n, Vector3(0.09, 0.03, 0.07), Vector3(0.01, 0.107, 0), Color(0.12, 0.13, 0.14))
			_b(n, Vector3(0.05, 0.004, 0.03), Vector3(0.0, 0.124, 0), Color(1.0, 0.25, 0.15), 1.6)
			for i in 3:
				_bar(n, Vector3(0.05, 0.11, -0.02 + i * 0.02), Vector3(0.1, 0.092, -0.05 + i * 0.05), 0.004, [Color(0.9, 0.15, 0.1), Color(1.0, 0.8, 0.1), Color(0.2, 0.4, 0.9)][i])
		"bomb":
			# the round one from the cartoons
			_s(n, 0.14, Vector3(0, 0.14, 0), Color(0.1, 0.1, 0.12))
			_y(n, 0.042, 0.045, Vector3(0.05, 0.275, 0), Color(0.25, 0.25, 0.28), 0.0, Vector3(0, 0, -0.35))
			var prev := Vector3(0.06, 0.295, 0)
			for i in 5:
				var nx := prev + Vector3(0.018 + 0.004 * i, 0.026 - 0.011 * i, 0.004)
				_bar(n, prev, nx, 0.007, Color(0.85, 0.75, 0.55))
				prev = nx
			_s(n, 0.018, prev, Color(1.0, 0.7, 0.2), 4.0)
			for i in 5:
				_b(n, Vector3(0.004, 0.035, 0.004), prev + Vector3(cos(i * 1.26), sin(i * 1.26), 0) * 0.03, Color(1.0, 0.85, 0.3), 3.0, Vector3(0, 0, i * 1.26 - PI / 2))
			_s(n, 0.02, Vector3(-0.055, 0.215, 0.09), Color(0.75, 0.78, 0.85), 0.2)
			for x in [-0.03, 0.03]:
				_s(n, 0.021, Vector3(x, 0.155, 0.129), Color(0.95, 0.95, 0.95), 0.1, Vector3(1, 1.1, 0.5))
			_b(n, Vector3(0.05, 0.022, 0.012), Vector3(0, 0.112, 0.134), Color(0.95, 0.95, 0.95), 0.1)
			_s(n, 0.047, Vector3(0, 0.15, 0.108), Color(0.95, 0.95, 0.95), 0.05, Vector3(1.1, 0.95, 0.5))
			for x in [-0.018, 0.018]:
				_s(n, 0.012, Vector3(x, 0.155, 0.129), Color(0.06, 0.06, 0.07))
		"v_watch_silver": _watch(n, SILVER, Color(0.12, 0.2, 0.36))
		"v_chain_silver": _link_chain(n, SILVER)
		"v_chain_gold": _link_chain(n, ValuableModels.GOLD)
		"v_bar_silver": _bars(n, SILVER)
		"v_bar_gold": _bars(n, Color(1.0, 0.76, 0.24))
		"bmx": _bmx(n)
		"pack_pro": _mini(n, "st_pack2")
		"chem_station": _mini(n, "st_chem")
		"lab_oven": _mini(n, "st_oven")
		"cauldron": _mini(n, "st_cauldron")
		"spawn_station": _mini(n, "st_spawn")
		_: return false
	return true

static func _mini(n: Node3D, furn: String) -> void:
	var m := Node3D.new()
	n.add_child(m)
	GearModels.build(m, furn)
	m.scale = Vector3.ONE * 0.22
	m.rotation.y = PI

## Length along Z, front -Z, 0.44 long; the world scales rides by three.
static func _bmx(n: Node3D) -> void:
	var red := Color(0.86, 0.12, 0.16)
	var chrome := Color(0.8, 0.82, 0.85)
	var black := Color(0.07, 0.07, 0.08)
	for z in [-0.155, 0.155]:
		ItemModels._m(n, GeoMesh.tyre(0.082, 0.02), Vector3(0, 0.082, z), black, 0.0, Vector3(0, 0, PI / 2))
		_ring(n, 0.06, 0.066, Vector3(0, 0.082, z), chrome, Vector3(0, 0, PI / 2))
		for k in 6:
			_y(n, 0.0011, 0.125, Vector3(0, 0.082, z), chrome, 0.0, Vector3(k * PI / 6, 0, 0))
		_y(n, 0.009, 0.03, Vector3(0, 0.082, z), chrome, 0.0, Vector3(0, 0, PI / 2))
	var crank := Vector3(0, 0.088, 0.02)
	var seat := Vector3(0, 0.19, 0.075)
	var neck := Vector3(0, 0.2, -0.1)
	_bar(n, crank, seat, 0.0075, red)
	_bar(n, crank, neck + Vector3(0, -0.03, -0.006), 0.009, red)
	_bar(n, seat + Vector3(0, -0.02, -0.01), neck, 0.008, red)
	for x in [-0.013, 0.013]:
		_bar(n, crank + Vector3(x, 0, 0), Vector3(x, 0.082, 0.155), 0.005, red)
		_bar(n, seat + Vector3(x, -0.02, -0.01), Vector3(x, 0.082, 0.155), 0.0045, red)
		_bar(n, Vector3(x, 0.17, -0.112), Vector3(x, 0.082, -0.155), 0.006, chrome)
	_bar(n, neck + Vector3(0, -0.035, -0.007), neck + Vector3(0, 0.03, 0.006), 0.011, red.darkened(0.3))
	_b(n, Vector3(0.04, 0.014, 0.095), seat + Vector3(0, 0.022, 0.0), black, 0.0, Vector3(-0.12, 0, 0))
	for x in [-1.0, 1.0]:
		_bar(n, neck + Vector3(0, 0.03, 0), neck + Vector3(x * 0.05, 0.085, 0.008), 0.006, chrome)
		_bar(n, neck + Vector3(x * 0.05, 0.085, 0.008), neck + Vector3(x * 0.12, 0.095, 0.022), 0.006, chrome)
		_bar(n, neck + Vector3(x * 0.085, 0.09, 0.015), neck + Vector3(x * 0.125, 0.096, 0.023), 0.0095, black)
		_b(n, Vector3(0.035, 0.008, 0.028), crank + Vector3(x * 0.042, x * 0.03, x * -0.02), black)
		_y(n, 0.008, 0.035, Vector3(x * 0.028, 0.082, 0.155), chrome, 0.0, Vector3(0, 0, PI / 2))
	_bar(n, neck + Vector3(-0.045, 0.075, 0.007), neck + Vector3(0.045, 0.075, 0.007), 0.0045, chrome)
	_y(n, 0.028, 0.005, crank + Vector3(0.016, 0, 0), chrome, 0.0, Vector3(0, 0, PI / 2))
	_b(n, Vector3(0.055, 0.04, 0.004), neck + Vector3(0, 0.055, -0.016), Color(1.0, 0.8, 0.1))
	_text(n, "07", neck + Vector3(0, 0.055, -0.019), 24, black, PI)
