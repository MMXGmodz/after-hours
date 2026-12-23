class_name CarModels
extends RefCounted
## Cars and trucks from the outlines in data/cars.json. Every model
## and colour is merged into one mesh with four surfaces (paint, trim,
## glass, lights), so traffic and the showroom stay cheap to draw.

const RUBBER := Color(0.07, 0.07, 0.08)
const CHROME := Color(0.72, 0.74, 0.78)
const DARK := Color(0.1, 0.1, 0.12)
const CROWN := 0.025        # how far bonnet and boot arch in the middle
const GLASS := Color(0.07, 0.1, 0.14)

static var _cache: Dictionary = {}
static var _mats: Dictionary = {}

var _st: Dictionary = {}     # surface name -> SurfaceTool
var m: Dictionary
var hw := 0.9
var paint := Color.WHITE

static func color_of(id: String, i: int) -> Color:
	var cols: Array = Game.db.cars[id]["colors"]
	return Color.html(String(cols[i % cols.size()]))

## Bounding size (width, height, length) for collision.
static func size_of(id: String) -> Vector3:
	var d: Dictionary = Game.db.cars[id]
	var z0 := INF
	var z1 := -INF
	var y1 := 0.0
	for q in d["lower"] + d["cabin"]:
		z0 = minf(z0, q[0])
		z1 = maxf(z1, q[0])
		y1 = maxf(y1, q[1])
	if d.has("box"):
		y1 = maxf(y1, float(d["box"][3]))
		z1 = maxf(z1, float(d["box"][1]))
	return Vector3(float(d["hw"]) * 2.0, y1, maxf(-z0, z1) * 2.0)

## Driver's eye point inside the cabin.
static func eye_of(id: String) -> Vector3:
	var c: Array = Game.db.cars[id]["cabin"]
	return Vector3(-0.38, float(c[1][1]) - 0.22, (float(c[1][0]) + float(c[2][0])) / 2.0 - 0.12)

static func build(parent: Node3D, id: String, color_i: int) -> MeshInstance3D:
	var key := "%s_%d" % [id, color_i]
	if not _cache.has(key):
		var b := CarModels.new()
		_cache[key] = b._make(id, color_of(id, color_i))
	var mi := MeshInstance3D.new()
	mi.mesh = _cache[key]
	parent.add_child(mi)
	return mi

static func _mat(kind: String) -> StandardMaterial3D:
	if _mats.has(kind):
		return _mats[kind]
	var x := StandardMaterial3D.new()
	x.vertex_color_use_as_albedo = true
	x.vertex_color_is_srgb = true
	match kind:
		"paint":
			x.roughness = 0.28
			x.metallic = 0.35
			x.clearcoat_enabled = true
			x.clearcoat = 1.0
			x.clearcoat_roughness = 0.06
		"trim":
			x.roughness = 0.65
		"chrome":
			x.roughness = 0.22
			x.metallic = 0.85
		"glass":
			x.roughness = 0.08
			x.metallic = 0.5
		"light":
			x.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_mats[kind] = x
	return x

func _put(mesh: Mesh, x: Transform3D, surf: String, col: Color) -> void:
	if not _st.has(surf):
		_st[surf] = SurfaceTool.new()
		(_st[surf] as SurfaceTool).begin(Mesh.PRIMITIVE_TRIANGLES)
	var st: SurfaceTool = _st[surf]
	var a := mesh.surface_get_arrays(0)
	var v: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
	var n: PackedVector3Array = a[Mesh.ARRAY_NORMAL]
	var idx: Variant = a[Mesh.ARRAY_INDEX]
	var count: int = idx.size() if idx != null else v.size()
	for k in count:
		var i: int = idx[k] if idx != null else k
		st.set_color(col)
		st.set_normal((x.basis * n[i]).normalized())
		st.add_vertex(x * v[i])

func _b(size: Vector3, pos: Vector3, col: Color, surf: String = "trim", rot: Vector3 = Vector3.ZERO) -> void:
	# slim strips need no rounding
	_put(GeoMesh.box(size, 0.0 if minf(size.x, minf(size.y, size.z)) < 0.035 else -1.0), Transform3D(Basis.from_euler(rot), pos), surf, col)

func _cyl(r: float, h: float, pos: Vector3, col: Color, rot: Vector3 = Vector3(0, 0, PI / 2), surf: String = "trim", top: float = -1.0) -> void:
	_put(GeoMesh.cylinder(r, h, top), Transform3D(Basis.from_euler(rot), pos), surf, col)

func _quad(p: Array, col: Color, surf: String, centre: Vector3) -> void:
	if not _st.has(surf):
		_st[surf] = SurfaceTool.new()
		(_st[surf] as SurfaceTool).begin(Mesh.PRIMITIVE_TRIANGLES)
	var st: SurfaceTool = _st[surf]
	var n := ((p[1] - p[0]) as Vector3).cross(p[2] - p[0]).normalized()
	var out := n.dot((p[0] + p[2]) / 2.0 - centre) > 0.0
	var nn := n if out else -n
	for i in ([0, 2, 1, 0, 3, 2] if out else [0, 1, 2, 0, 2, 3]):
		st.set_color(col)
		st.set_normal(nn)
		st.add_vertex(p[i] + nn * 0.012)

func _make(id: String, col: Color) -> ArrayMesh:
	m = Game.db.cars[id]
	hw = float(m["hw"])
	paint = col
	var lower: Array = m["lower"]
	var cabin: Array = m["cabin"]
	var truck: bool = m.has("box")
	_put(GeoMesh.shell(lower, hw, hw - 0.03, 0.07, 0.16, 0.0 if m.has("bed") else CROWN), Transform3D(), "paint", paint)
	_put(GeoMesh.shell(cabin, hw - 0.05, float(m["roof_hw"]), 0.06, 0.13), Transform3D(), "paint", paint if String(m["cls"]) != "muscle" else paint.darkened(0.1))
	_glass(cabin)
	_wheels(truck)
	_front_rear(lower)
	_details(id, lower, cabin)
	# cheaper versions for traffic far down the road
	var im := ImporterMesh.new()
	for surf in _st:
		var st: SurfaceTool = _st[surf]
		st.index()
		im.add_surface(Mesh.PRIMITIVE_TRIANGLES, st.commit_to_arrays(), [], {}, _mat(surf), surf)
	im.generate_lods(25.0, 60.0, [])
	return im.get_mesh()

func _glass(c: Array) -> void:
	var y0 := float(c[0][1])
	var y1 := float(c[1][1])
	var rw := float(m["roof_hw"])
	var w_at := func(y: float) -> float: return lerpf(hw - 0.05, rw, clampf((y - y0) / (y1 - y0), 0.0, 1.0))
	var mid := Vector3(0, (y0 + y1) / 2.0, (float(c[1][0]) + float(c[2][0])) / 2.0)
	var lo := y0 + (y1 - y0) * 0.14
	var hi := y1 - (y1 - y0) * 0.14
	var front := func(y: float) -> float: return lerpf(c[0][0], c[1][0], (y - y0) / (y1 - y0))
	var back := func(y: float) -> float: return lerpf(c[3][0], c[2][0], (y - float(c[3][1])) / (y1 - float(c[3][1])))
	for sx in [-1.0, 1.0]:
		var za := float(front.call(lo)) + 0.2
		var zb := float(front.call(hi)) + 0.14
		var zc := float(back.call(hi)) - 0.12
		var zd := float(back.call(lo)) - 0.16
		var length := zd - za
		var cuts := 1 if length < 1.3 else 2 if length < 2.7 else 3
		for k in cuts:
			var t0 := float(k) / cuts
			var t1 := float(k + 1) / cuts
			var gap := 0.04
			var q: Array = []
			for e in [[lo, lerpf(za, zd, t0)], [hi, lerpf(zb, zc, t0)], [hi, lerpf(zb, zc, t1)], [lo, lerpf(za, zd, t1)]]:
				q.append(Vector3(sx * float(w_at.call(e[0])), e[0], e[1]))
			q[0].z += gap
			q[1].z += gap
			q[2].z -= gap
			q[3].z -= gap
			_quad(q, GLASS, "glass", mid)
	for f in [front, back]:
		var a: Array = []
		for e in [[lo, 1.0], [hi, 1.0], [hi, -1.0], [lo, -1.0]]:
			a.append(Vector3(e[1] * (float(w_at.call(e[0])) - 0.07), e[0], f.call(e[0])))
		_quad(a, GLASS, "glass", mid)
	# cockpit, seen from the driver's seat
	var ey := y0 + 0.02
	var dz := float(front.call(lo)) + 0.24
	_b(Vector3(hw * 1.7, 0.1, 0.3), Vector3(0, ey, dz), DARK)
	_b(Vector3(0.3, 0.06, 0.02), Vector3(-0.38, ey + 0.05, dz + 0.16), Color(0.4, 0.9, 1.0), "light")
	var tm := TorusMesh.new()
	tm.inner_radius = 0.13
	tm.outer_radius = 0.16
	tm.rings = 14
	tm.ring_segments = 6
	_put(tm, Transform3D(Basis(Vector3.RIGHT, 1.15), Vector3(-0.38, ey + 0.02, dz + 0.3)), "trim", Color(0.16, 0.14, 0.13))

func _wheels(truck: bool) -> void:
	var r := float(m["wheel_r"])
	var twin := false
	for z in m["wheels"]:
		for sx in [-1.0, 1.0]:
			var x: float = sx * (hw - 0.1)
			var w := 0.42 if truck and twin else 0.25
			var turn := Vector3(0, 0, -sx * PI / 2)
			_cyl(r + 0.07, 0.18, Vector3(sx * (hw - 0.085), r + 0.02, z), Color(0.03, 0.03, 0.035))
			var at := Vector3(x - sx * (w - 0.25) * 0.5 + sx * 0.01, r, z)
			var here := Transform3D(Basis.from_euler(turn), at)
			_put(GeoMesh.tyre(r, w), here, "trim", RUBBER)
			_put(GeoMesh.rim(r, w), here, "chrome", CHROME)
			var face: float = at.x + sx * w * 0.44
			for k in 5:
				var a := TAU * k / 5.0
				for off in [-0.13, 0.13]:
					_b(Vector3(0.03, r * 0.52, r * 0.1), Vector3(face, r + cos(a + off) * r * 0.32, float(z) + sin(a + off) * r * 0.32), CHROME, "chrome", Vector3(a, 0, 0))
			_cyl(r * 0.14, 0.05, Vector3(face, r, z), CHROME.darkened(0.25), Vector3(0, 0, PI / 2), "chrome")
			_put(GeoMesh.arch(r + 0.085, 0.026), Transform3D(Basis(), Vector3(sx * (hw - 0.012), r + 0.02, z)), "paint" if String(m["cls"]) != "suv" else "trim", paint if String(m["cls"]) != "suv" else DARK)
		twin = true

func _front_rear(lower: Array) -> void:
	var zf := INF
	var zb := -INF
	for q in lower:
		zf = minf(zf, q[0])
		zb = maxf(zb, q[0])
	var yf := float(lower[1][1])
	var cls := String(m["cls"])
	var y_lamp := yf + (0.02 if cls in ["sport", "muscle"] else 0.06)
	for sx in [-1.0, 1.0]:
		var lx: float = sx * (hw - 0.24)
		match cls:
			"small", "muscle":
				_cyl(0.13, 0.05, Vector3(lx, y_lamp - 0.02, zf + 0.0), CHROME, Vector3(PI / 2, 0, 0))
				_cyl(0.105, 0.07, Vector3(lx, y_lamp - 0.02, zf - 0.0), Color(1.0, 0.97, 0.86), Vector3(PI / 2, 0, 0), "light")
			"sport":
				_b(Vector3(0.4, 0.05, 0.1), Vector3(sx * (hw - 0.26), y_lamp + 0.03, zf + 0.1), Color(0.85, 0.97, 1.0), "light", Vector3(0, sx * -0.25, sx * -0.12))
			_:
				_b(Vector3(0.34, 0.15, 0.06), Vector3(lx, y_lamp, zf + 0.02), CHROME, "chrome")
				_b(Vector3(0.29, 0.1, 0.08), Vector3(lx, y_lamp, zf + 0.0), Color(1.0, 0.97, 0.86), "light")
		_b(Vector3(0.1, 0.06, 0.05), Vector3(sx * (hw - 0.07), y_lamp - 0.13, zf + 0.04), Color(1.0, 0.6, 0.15), "light")
		var y_t := float(lower[lower.size() - 1][1]) + 0.36
		_b(Vector3(0.26, 0.12, 0.05), Vector3(sx * (hw - 0.2), y_t, zb + 0.0), Color(0.95, 0.1, 0.08), "light")
		_b(Vector3(0.08, 0.12, 0.05), Vector3(sx * (hw - 0.4), y_t, zb + 0.0), Color(0.95, 0.92, 0.85), "light")
	var gw := hw * (0.9 if cls != "small" else 0.6)
	var gh := 0.26 if cls in ["suv", "truck"] else 0.14
	_b(Vector3(gw, gh, 0.05), Vector3(0, yf, zf + 0.02), DARK)
	for k in 4:
		_b(Vector3(gw - 0.04, 0.018, 0.07), Vector3(0, yf - gh / 2.0 + gh * (k + 0.5) / 4.0, zf + 0.01), CHROME.darkened(0.2), "chrome")
	var y_b := float(lower[0][1]) + 0.08
	var bump := CHROME if cls in ["muscle", "sedan"] else DARK.lightened(0.08)
	var bk := "chrome" if bump == CHROME else "trim"
	_b(Vector3(hw * 2.0 + 0.04, 0.15, 0.16), Vector3(0, y_b, zf - 0.02), bump, bk)
	_b(Vector3(hw * 2.0 + 0.04, 0.15, 0.16), Vector3(0, y_b, zb + 0.02), bump, bk)
	for z in [zf - 0.11, zb + 0.11]:
		_b(Vector3(0.44, 0.11, 0.015), Vector3(0, y_b + 0.02, z), Color(0.93, 0.92, 0.85))
		_b(Vector3(0.34, 0.05, 0.02), Vector3(0, y_b + 0.02, z), Color(0.15, 0.2, 0.4))
	_cyl(0.04, 0.2, Vector3(-hw + 0.35, y_b - 0.1, zb + 0.02), CHROME.darkened(0.3), Vector3(PI / 2, 0, 0))

func _details(id: String, lower: Array, cabin: Array) -> void:
	var y_belt := float(cabin[0][1])
	var y_roof := float(cabin[1][1])
	var z_a := float(cabin[0][0])
	var z_b := float(cabin[3][0])
	# doors, handles, mirrors, sill
	var doors := [z_a + 0.28]
	doors.append(lerpf(z_a, z_b, 0.52) + (0.12 if z_b - z_a > 2.0 else 0.3))
	if z_b - z_a > 2.4:
		doors.append(minf(z_b - 0.25, float(m["wheels"][1]) - 0.1))
	var y_lo := float(lower[0][1])
	for sx in [-1.0, 1.0]:
		for z in doors:
			_b(Vector3(0.012, y_belt - y_lo - 0.18, 0.014), Vector3(sx * (hw - 0.004), (y_belt + y_lo) / 2.0, z), Color(0.05, 0.05, 0.06))
		for i in doors.size() - 1:
			_b(Vector3(0.03, 0.03, 0.15), Vector3(sx * hw, y_belt - 0.14, float(doors[i + 1]) - 0.16), CHROME, "chrome")
		_put(GeoMesh.box(Vector3(0.2, 0.13, 0.09), 0.035), Transform3D(Basis(), Vector3(sx * (hw + 0.07), y_belt + 0.08, z_a + 0.34)), "paint", paint)
		_b(Vector3(0.15, 0.09, 0.02), Vector3(sx * (hw + 0.07), y_belt + 0.08, z_a + 0.39), Color(0.6, 0.7, 0.8), "glass")
		_b(Vector3(0.03, 0.07, float(m["wheels"][1]) - float(m["wheels"][0]) - 0.9), Vector3(sx * hw, y_lo + 0.05, (float(m["wheels"][0]) + float(m["wheels"][1])) / 2.0), DARK)
	var white := Color(0.95, 0.94, 0.9)
	if bool(m.get("stripes", false)):
		var st: Color = white if paint.get_luminance() < 0.5 else DARK
		for x in [-0.2, 0.2]:
			_stripe(lower, 2, 3, x, 0.2, st)
			_stripe(lower, 4, 5, x, 0.2, st)
			_b(Vector3(0.2, 0.012, float(cabin[2][0]) - float(cabin[1][0])), Vector3(x, y_roof + 0.004, (float(cabin[1][0]) + float(cabin[2][0])) / 2.0), st)
	if bool(m.get("scoop", false)):
		_b(Vector3(0.44, 0.11, 0.5), Vector3(0, 0.99, -1.35), DARK, "trim", Vector3(-0.06, 0, 0))
	if bool(m.get("wing", false)):
		_b(Vector3(hw * 1.8, 0.04, 0.3), Vector3(0, 1.16, 2.0), DARK, "trim", Vector3(0.1, 0, 0))
		for x in [-0.6, 0.6]:
			_b(Vector3(0.05, 0.26, 0.16), Vector3(x, 1.02, 2.0), DARK)
	if bool(m.get("glow", false)):
		for sx in [-1.0, 1.0]:
			_b(Vector3(0.02, 0.025, 2.0), Vector3(sx * (hw - 0.06), 0.17, 0.0), Color(0.3, 1.0, 0.95), "light")
		_b(Vector3(hw * 1.5, 0.03, 0.03), Vector3(0, 0.78, 2.2), Color(1.0, 0.1, 0.1), "light")
	if bool(m.get("rack", false)):
		var rz0 := float(cabin[1][0]) + 0.25
		var rz1 := float(cabin[2][0]) - 0.2
		for sx in [-1.0, 1.0]:
			_b(Vector3(0.04, 0.04, rz1 - rz0), Vector3(sx * (float(m["roof_hw"]) - 0.08), y_roof + 0.07, (rz0 + rz1) / 2.0), CHROME.darkened(0.3), "chrome")
		for k in 3:
			_b(Vector3(float(m["roof_hw"]) * 1.8, 0.03, 0.05), Vector3(0, y_roof + 0.08, lerpf(rz0, rz1, k / 2.0)), CHROME.darkened(0.3), "chrome")
	if bool(m.get("spare", false)):
		var zb := float(lower[5][0])
		_cyl(0.38, 0.2, Vector3(0.1, 1.05, zb + 0.12), RUBBER, Vector3(PI / 2, 0, 0))
		_cyl(0.22, 0.22, Vector3(0.1, 1.05, zb + 0.13), paint, Vector3(PI / 2, 0, 0), "paint")
	if m.has("bed"):
		var bd: Array = m["bed"]
		var mid := (float(bd[0]) + float(bd[1])) / 2.0
		var length := float(bd[1]) - float(bd[0])
		var hh := float(bd[3]) - float(bd[2])
		_b(Vector3(hw * 2.0 - 0.1, 0.05, length), Vector3(0, float(bd[2]) + 0.02, mid), DARK.lightened(0.1))
		for sx in [-1.0, 1.0]:
			_b(Vector3(0.09, hh + 0.04, length), Vector3(sx * (hw - 0.05), (float(bd[2]) + float(bd[3])) / 2.0, mid), paint, "paint")
		_b(Vector3(hw * 2.0, hh, 0.08), Vector3(0, (float(bd[2]) + float(bd[3])) / 2.0, float(bd[1]) - 0.02), paint, "paint")
		_b(Vector3(hw * 2.0 - 0.1, 0.06, 0.08), Vector3(0, y_roof + 0.04, float(cabin[2][0]) + 0.12), CHROME, "chrome")
		for x in [-0.45, -0.15, 0.15, 0.45]:
			_cyl(0.075, 0.06, Vector3(x, y_roof + 0.13, float(cabin[2][0]) + 0.1), Color(1.0, 0.95, 0.75), Vector3(PI / 2, 0, 0), "light")
	if m.has("box"):
		var bx: Array = m["box"]
		var mid := (float(bx[0]) + float(bx[1])) / 2.0
		var length := float(bx[1]) - float(bx[0])
		var h := float(bx[3]) - float(bx[2])
		_b(Vector3(hw * 2.0 + 0.1, h, length), Vector3(0, float(bx[2]) + h / 2.0, mid), white, "paint")
		for sx in [-1.0, 1.0]:
			_b(Vector3(0.02, 0.34, length - 0.3), Vector3(sx * (hw + 0.056), float(bx[2]) + h * 0.4, mid), paint, "paint")
			for y in [float(bx[2]) + 0.03, float(bx[3]) - 0.03]:
				_b(Vector3(0.05, 0.07, length + 0.02), Vector3(sx * (hw + 0.05), y, mid), CHROME.darkened(0.35), "chrome")
			for k in 5:
				_b(Vector3(0.02, 0.06, 0.1), Vector3(sx * (hw + 0.07), float(bx[2]) + 0.14, lerpf(float(bx[0]) + 0.3, float(bx[1]) - 0.3, k / 4.0)), Color(1.0, 0.55, 0.12), "light")
			_b(Vector3(0.05, h - 0.2, 0.03), Vector3(sx * 0.3, float(bx[2]) + h / 2.0, float(bx[1]) + 0.03), CHROME.darkened(0.3), "chrome")
		_b(Vector3(0.02, h - 0.1, 0.02), Vector3(0, float(bx[2]) + h / 2.0, float(bx[1]) + 0.02), DARK)
		for x in [-0.6, 0.0, 0.6]:
			_b(Vector3(0.14, 0.06, 0.06), Vector3(x, y_roof + 0.05, float(cabin[1][0]) + 0.1), Color(1.0, 0.6, 0.15), "light")
		_b(Vector3(0.5, 0.35, 0.9), Vector3(-hw + 0.3, float(bx[2]) - 0.16, float(m["wheels"][0]) + 1.4), CHROME.darkened(0.2), "chrome")
	if bool(m.get("stacks", false)):
		for sx in [-1.0, 1.0]:
			_cyl(0.09, 2.6, Vector3(sx * (hw - 0.15), 2.3, -1.12), CHROME, Vector3.ZERO)
			_cyl(0.1, 0.9, Vector3(sx * (hw - 0.15), 1.9, -1.12), CHROME.darkened(0.4), Vector3.ZERO)
	if id == "tern":
		for sx in [-1.0, 1.0]:
			_b(Vector3(0.015, 0.2, 3.2), Vector3(sx * (hw + 0.002), 0.62, 0.1), Color(0.5, 0.33, 0.18))

func _stripe(o: Array, i: int, j: int, x: float, w: float, col: Color) -> void:
	var up := Vector3(0, CROWN, 0)
	var a := Vector3(x, o[i][1], o[i][0])
	var b := Vector3(x, o[j][1], o[j][0])
	_quad([a - Vector3(w / 2, 0, 0) + up, b - Vector3(w / 2, 0, 0) + up, b + Vector3(w / 2, 0, 0) + up, a + Vector3(w / 2, 0, 0) + up], col, "trim", Vector3(0, 0, 0))
