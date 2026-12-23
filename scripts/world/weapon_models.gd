class_name WeaponModels
extends RefCounted
## The eight melee weapons in real size: grip at the origin, pointing up +Y,
## the striking side toward -Z.

const WOOD := Color(0.72, 0.5, 0.28)
const STEEL := Color(0.75, 0.78, 0.82)
const BLACK := Color(0.09, 0.09, 0.1)

static func has(id: String) -> bool:
	return id.begins_with("w_") or id in ["pickaxe", "scissors"]

static func _m(n: Node3D, mesh: Mesh, pos: Vector3, col: Color, rot: Vector3 = Vector3.ZERO, alpha: float = 1.0) -> MeshInstance3D:
	var mi := ItemModels._m(n, mesh, pos, col, 0.0, rot, Vector3.ONE, alpha)
	return mi

static func _cyl(r: float, h: float, top: float = -1.0) -> ArrayMesh:
	return ItemModels._cyl(r, h, top)

static func _blade(pts: Array, thick: float) -> ArrayMesh:
	# outline in y/z, pressed flat along x
	var poly := PackedVector2Array()
	for p in pts:
		poly.append(Vector2(p[0], p[1]))
	var idx := Geometry2D.triangulate_polygon(poly)
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for s in [-1.0, 1.0]:
		for k in range(0, idx.size(), 3):
			var t := [idx[k], idx[k + 1], idx[k + 2]]
			var a := Vector3(s * thick, poly[t[0]].y, poly[t[0]].x)
			var b := Vector3(s * thick, poly[t[1]].y, poly[t[1]].x)
			var c := Vector3(s * thick, poly[t[2]].y, poly[t[2]].x)
			var out: bool = (b - a).cross(c - a).x * float(s) > 0.0
			for v in ([a, c, b] if out else [a, b, c]):
				st.set_normal(Vector3(s, 0, 0))
				st.add_vertex(v)
	for i in poly.size():
		var p := poly[i]
		var q := poly[(i + 1) % poly.size()]
		var n := Vector3(0, -(q.x - p.x), q.y - p.y).normalized()
		var v := [Vector3(-thick, p.y, p.x), Vector3(-thick, q.y, q.x), Vector3(thick, q.y, q.x), Vector3(thick, p.y, p.x)]
		for o in [[0, 1, 2, 0, 2, 3], [0, 2, 1, 0, 3, 2]]:
			for e in o:
				st.set_normal(n)
				st.add_vertex(v[e])
	return st.commit()

static func build(parent: Node3D, id: String) -> Node3D:
	var n := Node3D.new()
	parent.add_child(n)
	match id:
		"w_bat":
			_m(n, _cyl(0.026, 0.02), Vector3(0, -0.09, 0), WOOD.darkened(0.3))
			_m(n, _cyl(0.017, 0.26), Vector3(0, 0.05, 0), Color(0.2, 0.15, 0.13))
			_m(n, _cyl(0.017, 0.2, 0.03), Vector3(0, 0.27, 0), WOOD)
			_m(n, _cyl(0.03, 0.38, 0.036), Vector3(0, 0.56, 0), WOOD)
			_m(n, _cyl(0.036, 0.03, 0.022), Vector3(0, 0.765, 0), WOOD)
			_m(n, _cyl(0.0345, 0.07), Vector3(0, 0.55, 0), Color(0.75, 0.15, 0.12))
		"w_machete":
			_m(n, _blade([[-0.02, 0.06], [-0.028, 0.35], [-0.05, 0.5], [-0.03, 0.57], [0.02, 0.6], [0.022, 0.06]], 0.003), Vector3.ZERO, STEEL)
			_m(n, ItemModels._box(Vector3(0.026, 0.15, 0.04)), Vector3(0, -0.01, 0), Color(0.25, 0.16, 0.1))
			for y in [-0.05, 0.0, 0.05]:
				_m(n, _cyl(0.006, 0.03), Vector3(0, y, 0), STEEL, Vector3(0, 0, PI / 2))
		"w_knife":
			_m(n, _blade([[-0.016, 0.06], [-0.018, 0.17], [0.012, 0.25], [0.014, 0.06]], 0.0025), Vector3.ZERO, STEEL)
			_m(n, ItemModels._box(Vector3(0.024, 0.012, 0.06)), Vector3(0, 0.056, 0), STEEL.darkened(0.4))
			_m(n, ItemModels._box(Vector3(0.022, 0.12, 0.03)), Vector3(0, -0.01, 0), BLACK)
		"w_baton":
			_m(n, _cyl(0.017, 0.62), Vector3(0, 0.24, 0), BLACK)
			_m(n, _cyl(0.019, 0.03), Vector3(0, 0.54, 0), BLACK.lightened(0.1))
			_m(n, _cyl(0.014, 0.12), Vector3(0, 0.12, 0.06), BLACK, Vector3(PI / 2, 0, 0))
			_m(n, _cyl(0.02, 0.02), Vector3(0, 0.12, 0.12), BLACK, Vector3(PI / 2, 0, 0))
		"w_knuckles":
			for i in 4:
				var t := TorusMesh.new()
				t.inner_radius = 0.011
				t.outer_radius = 0.02
				t.rings = 12
				t.ring_segments = 6
				_m(n, t, Vector3(0, -0.048 + i * 0.032, -0.04), Color(0.88, 0.7, 0.3), Vector3(0, 0, PI / 2))
				_m(n, _cyl(0.004, 0.014, 0.008), Vector3(0, -0.048 + i * 0.032, -0.064), Color(0.95, 0.78, 0.35), Vector3(PI / 2, 0, 0))
			_m(n, ItemModels._box(Vector3(0.014, 0.12, 0.018)), Vector3(0, 0, -0.012), Color(0.8, 0.62, 0.25))
		"w_golf":
			_m(n, _cyl(0.014, 0.26), Vector3(0, 0.0, 0), BLACK)
			_m(n, _cyl(0.007, 0.78), Vector3(0, 0.5, 0), STEEL)
			_m(n, ItemModels._box(Vector3(0.03, 0.05, 0.11)), Vector3(0, 0.9, -0.045), STEEL.darkened(0.15), Vector3(0.15, 0, 0))
			_m(n, ItemModels._box(Vector3(0.032, 0.012, 0.08)), Vector3(0, 0.905, -0.05), Color(0.7, 0.15, 0.12), Vector3(0.15, 0, 0))
		"w_tennis":
			_m(n, _cyl(0.017, 0.2), Vector3(0, 0.0, 0), Color(0.15, 0.2, 0.35))
			for s in [-1.0, 1.0]:
				_m(n, _cyl(0.008, 0.19), Vector3(0, 0.18, s * 0.03), Color(0.9, 0.35, 0.15), Vector3(s * 0.35, 0, 0))
			var ring := TorusMesh.new()
			ring.inner_radius = 0.118
			ring.outer_radius = 0.138
			ring.rings = 24
			ring.ring_segments = 6
			var r := _m(n, ring, Vector3(0, 0.42, 0), Color(0.9, 0.35, 0.15), Vector3(0, 0, PI / 2))
			r.scale = Vector3(1.25, 1, 1)
			for k in range(-4, 5):
				var o := k * 0.027
				var hgt := sqrt(maxf(0.0, 1.0 - pow(o / 0.128, 2.0)))
				_m(n, ItemModels._box(Vector3(0.002, 0.31 * hgt, 0.002)), Vector3(0, 0.42, o), Color(0.95, 0.95, 0.85))
				_m(n, ItemModels._box(Vector3(0.002, 0.002, 0.25 * hgt)), Vector3(0, 0.42 + o * 1.25, 0), Color(0.95, 0.95, 0.85))
		"pickaxe":
			_m(n, _cyl(0.017, 0.82, 0.021), Vector3(0, 0.3, 0), WOOD)
			_m(n, _cyl(0.0205, 0.16), Vector3(0, 0.0, 0), Color(0.2, 0.15, 0.13))
			_m(n, ItemModels._box(Vector3(0.05, 0.07, 0.08)), Vector3(0, 0.7, 0), STEEL.darkened(0.35))
			for s in [-1.0, 1.0]:
				for k in 6:
					var t0 := (k + 0.5) / 6.0
					var w := lerpf(0.034, 0.008, t0)
					_m(n, ItemModels._box(Vector3(w, w * 1.15, 0.05)), Vector3(0, 0.7 - t0 * t0 * 0.09, s * (0.03 + t0 * 0.24)), STEEL if k > 3 else STEEL.darkened(0.25), Vector3(s * t0 * 0.7, 0, 0))
		"scissors":
			for s in [-1.0, 1.0]:
				_m(n, _blade([[s * 0.014, 0.03], [s * -0.002, 0.16], [s * -0.012, 0.03]], 0.002), Vector3(s * 0.002, 0.0, 0), STEEL, Vector3(s * -0.14, 0, 0))
				var loop := TorusMesh.new()
				loop.inner_radius = 0.017
				loop.outer_radius = 0.026
				loop.rings = 18
				loop.ring_segments = 8
				_m(n, loop, Vector3(0, -0.035, s * 0.027), Color(0.85, 0.2, 0.15), Vector3(0, 0, PI / 2))
				_m(n, ItemModels._box(Vector3(0.007, 0.05, 0.01)), Vector3(0, 0.005, s * 0.012), Color(0.85, 0.2, 0.15), Vector3(s * 0.35, 0, 0))
			_m(n, _cyl(0.006, 0.012), Vector3(0, 0.035, 0), STEEL.darkened(0.3), Vector3(0, 0, PI / 2))
		"w_bottle":
			var g := Color(0.2, 0.55, 0.3)
			_m(n, _cyl(0.016, 0.02), Vector3(0, -0.075, 0), g.lightened(0.2))
			_m(n, _cyl(0.013, 0.1), Vector3(0, -0.02, 0), g, Vector3.ZERO, 0.7)
			_m(n, _cyl(0.013, 0.05, 0.036), Vector3(0, 0.055, 0), g, Vector3.ZERO, 0.7)
			_m(n, _cyl(0.036, 0.06), Vector3(0, 0.11, 0), g, Vector3.ZERO, 0.7)
			for k in 7:
				var a := TAU * k / 7.0
				var h := 0.05 + 0.035 * ((k * 3) % 4)
				_m(n, _cyl(0.013, h, 0.001), Vector3(cos(a) * 0.03, 0.135 + h / 2.0, sin(a) * 0.03), g.lightened(0.25), Vector3.ZERO, 0.75)
	return n
