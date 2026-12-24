class_name ValuableModels
extends RefCounted
## Small models of the things you find or pawn.

const GOLD := Color(0.92, 0.72, 0.28)

static func has(id: String) -> bool:
	return id.begins_with("v_")

static func build(n: Node3D, id: String) -> void:
	var b := func(s: Vector3, p: Vector3, c: Color, e: float = 0.0, r: Vector3 = Vector3.ZERO) -> void:
		ItemModels._m(n, ItemModels._box(s), p, c, e, r)
	var y := func(rad: float, h: float, p: Vector3, c: Color, r: Vector3 = Vector3.ZERO, e: float = 0.0) -> void:
		ItemModels._m(n, ItemModels._cyl(rad, h), p, c, e, r)
	var ring := func(i: float, o: float, p: Vector3, c: Color, r: Vector3 = Vector3.ZERO) -> void:
		var t := TorusMesh.new()
		t.inner_radius = i
		t.outer_radius = o
		t.rings = 24
		t.ring_segments = 8
		ItemModels._m(n, t, p, c, 0.1, r)
	match id:
		"v_watch":
			ring.call(0.1, 0.125, Vector3(0, 0.13, 0), GOLD, Vector3(0, 0, PI / 2))
			y.call(0.07, 0.03, Vector3(0.12, 0.13, 0), GOLD, Vector3(0, 0, PI / 2), 0.1)
			y.call(0.058, 0.034, Vector3(0.121, 0.13, 0), Color(0.95, 0.95, 0.9), Vector3(0, 0, PI / 2))
			b.call(Vector3(0.005, 0.045, 0.008), Vector3(0.14, 0.15, 0), Color(0.1, 0.1, 0.1))
			b.call(Vector3(0.005, 0.008, 0.035), Vector3(0.14, 0.13, -0.015), Color(0.1, 0.1, 0.1))
		"v_ring":
			ring.call(0.075, 0.095, Vector3(0, 0.1, 0), GOLD, Vector3(0, 0.6, PI / 2))
			y.call(0.04, 0.05, Vector3(0, 0.215, 0), Color(0.45, 0.9, 1.0), Vector3.ZERO, 0.8)
		"v_oldphone":
			b.call(Vector3(0.12, 0.22, 0.03), Vector3(0, 0.12, 0), Color(0.2, 0.24, 0.32), 0.0, Vector3(-0.25, 0.7, 0))
			b.call(Vector3(0.095, 0.1, 0.034), Vector3(0, 0.155, 0.0), Color(0.55, 0.85, 0.6), 0.7, Vector3(-0.25, 0.7, 0))
			b.call(Vector3(0.08, 0.055, 0.036), Vector3(0.008, 0.065, 0.01), Color(0.75, 0.77, 0.8), 0.0, Vector3(-0.25, 0.7, 0))
		"v_camera":
			b.call(Vector3(0.24, 0.15, 0.09), Vector3(0, 0.09, 0), Color(0.12, 0.12, 0.13), 0.0, Vector3(0, 0.7, 0))
			b.call(Vector3(0.24, 0.05, 0.092), Vector3(0, 0.15, 0), Color(0.75, 0.76, 0.78), 0.0, Vector3(0, 0.7, 0))
			y.call(0.055, 0.1, Vector3(0.05, 0.09, 0.06), Color(0.2, 0.2, 0.22), Vector3(PI / 2, 0.7, 0))
			y.call(0.042, 0.105, Vector3(0.052, 0.09, 0.063), Color(0.25, 0.4, 0.7), Vector3(PI / 2, 0.7, 0), 0.2)
			b.call(Vector3(0.06, 0.04, 0.05), Vector3(0, 0.19, 0), Color(0.12, 0.12, 0.13), 0.0, Vector3(0, 0.7, 0))
		"v_handheld":
			b.call(Vector3(0.32, 0.16, 0.03), Vector3(0, 0.12, 0), Color(0.55, 0.3, 0.75), 0.0, Vector3(-0.35, 0.7, 0))
			b.call(Vector3(0.15, 0.11, 0.034), Vector3(0, 0.12, 0.0), Color(0.3, 0.9, 0.7), 0.9, Vector3(-0.35, 0.7, 0))
		"v_lighter":
			b.call(Vector3(0.09, 0.12, 0.035), Vector3(0, 0.06, 0), Color(0.78, 0.8, 0.83), 0.0, Vector3(0, 0.6, 0))
			b.call(Vector3(0.05, 0.035, 0.025), Vector3(0, 0.135, 0), Color(0.5, 0.5, 0.52), 0.0, Vector3(0, 0.6, 0))
			y.call(0.014, 0.07, Vector3(0, 0.185, 0), Color(1.0, 0.65, 0.2), Vector3.ZERO, 2.0)
		"v_guitar":
			for p in [[0.09, 0.09], [0.07, 0.19]]:
				y.call(p[0], 0.05, Vector3(0, p[1], 0), Color(0.75, 0.42, 0.18), Vector3(PI / 2, 0.7, 0))
			y.call(0.03, 0.054, Vector3(0, 0.15, 0), Color(0.12, 0.08, 0.05), Vector3(PI / 2, 0.7, 0))
			b.call(Vector3(0.026, 0.2, 0.02), Vector3(0, 0.33, 0), Color(0.3, 0.18, 0.1), 0.0, Vector3(0, 0.7, 0))
		"v_record":
			y.call(0.15, 0.008, Vector3(0, 0.16, 0), Color(0.07, 0.07, 0.08), Vector3(PI / 2 - 0.3, 0.7, 0))
			y.call(0.05, 0.012, Vector3(0, 0.16, 0), Color(0.9, 0.3, 0.25), Vector3(PI / 2 - 0.3, 0.7, 0))
		"v_necklace":
			for k in 18:
				var a := TAU * k / 18.0
				ItemModels._m(n, ItemModels._sph(0.018), Vector3(cos(a) * 0.12, 0.02, sin(a) * 0.14), Color(0.95, 0.93, 0.88), 0.1)
