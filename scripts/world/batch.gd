class_name Batch
extends RefCounted
## Collects thousands of simple shapes and draws them as a few MultiMeshes
## per 48 m tile, so a whole town stays cheap. Also collects box and
## cylinder colliders, one static body per tile.

const TILE := 48.0
static var _meshes: Dictionary = {}

var _items: Dictionary = {}    # "tile|mesh|mat" -> [Transform3D[], Color[]]
var _shapes: Dictionary = {}   # tile -> [[Shape3D, Transform3D]]
## How far each mesh kind is drawn (metres past the tile centre).
var reach := {"tuft": 62.0, "flower": 62.0, "crown": 100.0, "fir": 100.0, "near_box": 85.0}

static func mesh(kind: String) -> Mesh:
	if _meshes.has(kind):
		return _meshes[kind]
	var m: Mesh
	match kind:
		"box":
			m = _box_mesh()
		"cube":
			m = _box_mesh(false)
		"cyl":
			m = _turned([[-0.5, 0.0], [-0.5, 0.5], [0.5, 0.5], [0.5, 0.0]], 16)
		"cone":
			m = _turned([[-0.5, 0.0], [-0.5, 0.5], [0.5, 0.01]], 14)
		"ball":
			m = _blob()
		"crown":
			m = _crown()
		"fir":
			m = _fir()
		"prism":
			m = _flat(PrismMesh.new())
		"tuft":
			m = _tuft()
		"flower":
			m = _tuft()
		"half":
			m = _half()
	_meshes[kind] = m
	return m

## Unit cube for the shader in CityMats.PLACE: corner signs in VERTEX, the
## face a vertex belongs to in NORMAL, UV = (texture axis, sign). The shader
## pulls the faces in by a fixed width, which leaves a soft bevel between
## them. A sign of 2 switches the bevel off (cheap cube for far away).
static func _box_mesh(bevel: bool = true) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var put := func(pts: Array, axis: int, sgn: float) -> void:
		# pts: [corner, normal]; wind them so they face away from the centre
		var pos: Array = []
		for q in pts:
			pos.append((q[0] as Vector3) * 0.8 + (q[1] as Vector3) * 0.2)
		var mid := ((pos[0] + pos[1] + pos[2]) as Vector3) / 3.0
		if ((pos[1] - pos[0]) as Vector3).cross(pos[2] - pos[0]).dot(mid) > 0.0:
			pts.reverse()
		for q in pts:
			st.set_normal(q[1])
			st.set_color(Color.WHITE)
			st.set_uv(Vector2(axis, sgn * (1.0 if bevel else 2.0)))
			st.add_vertex(q[0])
	for axis in 3:
		var u := (axis + 1) % 3
		var v := (axis + 2) % 3
		for sgn in [-1.0, 1.0]:
			var n := Vector3.ZERO
			n[axis] = sgn
			var c: Array = []
			for q in [[-1, -1], [1, -1], [1, 1], [-1, 1]]:
				var p := Vector3.ZERO
				p[axis] = 0.5 * sgn
				p[u] = 0.5 * q[0]
				p[v] = 0.5 * q[1]
				c.append([p, n])
			put.call([c[0], c[1], c[2]], axis, sgn)
			put.call([c[0], c[2], c[3]], axis, sgn)
			if not bevel:
				continue
			# strip to the neighbour face on the u side
			for su in [-1.0, 1.0]:
				var nu := Vector3.ZERO
				nu[u] = su
				var a := Vector3.ZERO
				a[axis] = 0.5 * sgn
				a[u] = 0.5 * su
				a[v] = -0.5
				var b := a
				b[v] = 0.5
				put.call([[a, n], [b, n], [b, nu]], axis, sgn)
				put.call([[a, n], [b, nu], [a, nu]], axis, sgn)
	if bevel:
		for sx in [-1.0, 1.0]:
			for sy in [-1.0, 1.0]:
				for sz in [-1.0, 1.0]:
					var p := Vector3(sx, sy, sz) * 0.5
					put.call([[p, Vector3(sx, 0, 0)], [p, Vector3(0, sy, 0)], [p, Vector3(0, 0, sz)]], 0, sx)
	st.index()
	return st.commit()

## Lathe shape with UV = (-2, turn 0..1).
static func _turned(rows: Array, seg: int) -> ArrayMesh:
	var a := GeoMesh.lathe(rows, seg).surface_get_arrays(0)
	var v: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
	var n: PackedVector3Array = a[Mesh.ARRAY_NORMAL]
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in range(0, v.size(), 3):
		var mid := (v[i] + v[i + 1] + v[i + 2]) / 3.0
		var am := atan2(mid.z, mid.x)
		for k in 3:
			var p := v[i + k]
			var t := am + wrapf(atan2(p.z, p.x) - am, -PI, PI) if Vector2(p.x, p.z).length() > 0.02 else am
			st.set_normal(n[i + k])
			st.set_color(Color.WHITE)
			st.set_uv(Vector2(-2, t / TAU))
			st.add_vertex(p)
	st.index()
	return st.commit()

## Flat-shaded copy of a primitive with UV = (-1, 0).
static func _flat(src: Mesh) -> ArrayMesh:
	var a := src.surface_get_arrays(0)
	var v: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
	var n: PackedVector3Array = a[Mesh.ARRAY_NORMAL]
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in a[Mesh.ARRAY_INDEX]:
		st.set_normal(n[i])
		st.set_color(Color.WHITE)
		st.set_uv(Vector2(-1, 0))
		st.add_vertex(v[i])
	return st.commit()

static func _card(st: SurfaceTool, c: Vector3, right: Vector3, up: Vector3, tone: float, bulge: Vector3) -> void:
	for q in [[-1, -1], [1, -1], [1, 1], [-1, -1], [1, 1], [-1, 1]]:
		var p: Vector3 = c + right * q[0] + up * q[1]
		st.set_normal((p - bulge).normalized())
		st.set_color(Color(tone, tone, tone))
		st.set_uv(Vector2(q[0] * 0.5 + 0.5, 0.5 - q[1] * 0.5))
		st.add_vertex(p)

## Tree crown: sprays of leaves all over a ball, dark inside, light on top.
static func _crown() -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var rng := RandomNumberGenerator.new()
	rng.seed = 5
	var core := _blob().surface_get_arrays(0)
	for i in core[Mesh.ARRAY_VERTEX].size():
		st.set_normal(core[Mesh.ARRAY_NORMAL][i])
		st.set_color(Color(0.42, 0.42, 0.42))
		st.set_uv(Vector2(-1, 0))
		st.add_vertex(core[Mesh.ARRAY_VERTEX][i] * 0.66)
	var count := 42
	for i in count:
		var y := 1.0 - 2.0 * (i + 0.5) / count
		var a := i * 2.39996
		var d := Vector3(cos(a) * sqrt(1.0 - y * y), y, sin(a) * sqrt(1.0 - y * y))
		var f := (d + Vector3(rng.randf_range(-0.7, 0.7), rng.randf_range(-0.5, 0.7), rng.randf_range(-0.7, 0.7))).normalized()
		var r := f.cross(Vector3.UP if absf(f.y) < 0.9 else Vector3.RIGHT).normalized()
		var u := r.cross(f).rotated(f, rng.randf() * TAU)
		r = u.cross(f)
		var s := rng.randf_range(0.2, 0.27)
		_card(st, d * rng.randf_range(0.36, 0.42), r * s, u * s, lerpf(0.62, 1.12, y * 0.5 + 0.5) * rng.randf_range(0.88, 1.1), Vector3(0, -0.12, 0))
	return st.commit()

## One tier of a fir: drooping twigs around the trunk.
static func _fir() -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in 11:
		var a := i * TAU / 11.0
		var out := Vector3(cos(a), 0, sin(a))
		var side := Vector3(-sin(a), 0, cos(a))
		var lift := 0.06 * (i % 3)
		var tip := out * 0.56 + Vector3(0, -0.5 - lift, 0)
		var root := Vector3(0, 0.42 - lift, 0)
		_card(st, (tip + root) / 2.0, side * 0.25, (root - tip) / 2.0, 0.85 + 0.12 * (i % 3), Vector3(0, -0.5, 0))
	return st.commit()

## Lumpy low-poly ball with flat facets, reads as foliage or rock.
static func _blob() -> ArrayMesh:
	var sp := SphereMesh.new()
	sp.radius = 0.5
	sp.height = 1.0
	sp.radial_segments = 9
	sp.rings = 5
	var st := SurfaceTool.new()
	st.create_from(sp, 0)
	var a := st.commit_to_arrays()
	var v: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
	var idx: PackedInt32Array = a[Mesh.ARRAY_INDEX]
	var out := SurfaceTool.new()
	out.begin(Mesh.PRIMITIVE_TRIANGLES)
	var bump := func(p: Vector3) -> Vector3:
		return p * (1.0 + sin(p.x * 9.0 + 1.0) * cos(p.z * 8.0) * 0.12 + sin(p.y * 11.0) * 0.05)
	for i in range(0, idx.size(), 3):
		var t: Array = [bump.call(v[idx[i]]), bump.call(v[idx[i + 1]]), bump.call(v[idx[i + 2]])]
		var n := ((t[2] - t[0]) as Vector3).cross(t[1] - t[0])
		if n.length() < 0.00001:
			continue
		n = n.normalized()
		for k in 3:
			out.set_normal(n.lerp((t[k] as Vector3).normalized(), 0.55).normalized())
			out.set_color(Color.WHITE)
			out.set_uv(Vector2(-1, 0))
			out.add_vertex(t[k])
	return out.commit()

## A clump of seven grass blades, 1 m high at scale 1.
static func _tuft() -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in 7:
		var a := i * TAU / 7.0
		var o := Vector3(cos(a), 0, sin(a)) * (0.08 + 0.2 * (i % 3) / 2.0)
		var w := Vector3(-sin(a), 0, cos(a)) * 0.05
		var tip := o * 2.0 + Vector3(0, 0.6 + 0.4 * ((i * 5) % 7) / 7.0, 0)
		for q in [[o - w, 0.62], [tip, 1.25], [o + w, 0.62]]:
			st.set_normal(Vector3(0, 1, 0))
			st.set_color(Color(q[1], q[1], q[1]))
			st.set_uv(Vector2(-1, 0))
			st.add_vertex(q[0] + Vector3(0, -0.5, 0))
	return st.commit()

## Wedge: full height at -Z, zero at +Z (ramps, awnings, lean-to roofs).
static func _half() -> ArrayMesh:
	var p := [Vector3(-0.5, -0.5, -0.5), Vector3(0.5, -0.5, -0.5), Vector3(0.5, 0.5, -0.5), Vector3(-0.5, 0.5, -0.5), Vector3(-0.5, -0.5, 0.5), Vector3(0.5, -0.5, 0.5)]
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for t in [[0, 1, 2], [0, 2, 3], [3, 2, 5], [3, 5, 4], [0, 3, 4], [1, 5, 2], [0, 4, 5], [0, 5, 1]]:
		var a: Vector3 = p[t[0]]
		var b: Vector3 = p[t[1]]
		var c: Vector3 = p[t[2]]
		var n := (c - a).cross(b - a).normalized()
		var out := n.dot((a + b + c) / 3.0 + Vector3(0, 0.15, 0.15)) > 0.0
		for q in ([a, b, c] if out else [a, c, b]):
			st.set_normal(n if out else -n)
			st.set_color(Color.WHITE)
			st.set_uv(Vector2(-1, 0))
			st.add_vertex(q)
	return st.commit()

static func tile_of(p: Vector3) -> Vector2i:
	return Vector2i(floori(p.x / TILE), floori(p.z / TILE))

## mat: a Surf kind (brick, wood, ...), "solid" = guess the surface, "gloss",
## "neon", "leaf", or a window: "lit" / "dark" (homes), "shop", "pane".
func add(kind: String, mat: String, x: Transform3D, col: Color) -> void:
	var cust := Color(0, 0, 0, 0)
	match mat:
		"lit", "dark", "shop", "pane":
			cust = Color(0.0 if mat == "dark" else 1.0, {"shop": 1.0, "pane": 2.0}.get(mat, 0.0), 0, 0)
			mat = "window"
		"leaf":
			# big foliage gets leaves up close and stays a plain ball far away
			if kind == "ball" and x.basis.get_scale().x > 0.4:
				_push("crown", "leaf", x, col, cust)
				kind = "far_ball"
			elif kind == "cone":
				_push("fir", "fir", x, col, cust)
				kind = "far_cone"
		"gloss", "neon", "water":
			pass
		_:
			var s := x.basis.get_scale()
			var surf := mat
			if mat == "solid":
				surf = Surf.guess(s, col, 0.0)
				if surf == "":
					surf = "plain"
			cust.r = Surf.layer(surf)
			mat = "solid"
			if kind == "box":
				# bevels up close, plain cubes far off, and there no small stuff
				if maxf(s.x, maxf(s.y, s.z)) > 0.4:
					_push("far_cube", mat, x, col, cust)
				kind = "near_box"
	_push(kind, mat, x, col, cust)

func _push(kind: String, mat: String, x: Transform3D, col: Color, cust: Color) -> void:
	var t := tile_of(x.origin)
	var key := "%d,%d|%s|%s" % [t.x, t.y, kind, mat]
	if not _items.has(key):
		_items[key] = [[], [], []]
	_items[key][0].append(x)
	_items[key][1].append(col)
	_items[key][2].append(cust)

## Box in the frame `f` (a Transform3D), like Geo.box.
func box(f: Transform3D, size: Vector3, pos: Vector3, col: Color, mat: String = "solid", collide: bool = false) -> void:
	add("box", mat, f * Transform3D(Basis.from_scale(size), pos), col)
	if collide:
		collide_box(f, size, pos)

func shape(kind: String, f: Transform3D, size: Vector3, pos: Vector3, col: Color, mat: String = "solid", rot: Vector3 = Vector3.ZERO) -> void:
	add(kind, mat, f * Transform3D(Basis.from_euler(rot) * Basis.from_scale(size), pos), col)

func collide_box(f: Transform3D, size: Vector3, pos: Vector3) -> void:
	var sh := BoxShape3D.new()
	sh.size = size
	_shape(sh, f * Transform3D(Basis.IDENTITY, pos))

func collide_cyl(p: Vector3, r: float, h: float) -> void:
	var sh := CylinderShape3D.new()
	sh.radius = r
	sh.height = h
	_shape(sh, Transform3D(Basis.IDENTITY, p + Vector3(0, h / 2.0, 0)))

func _shape(sh: Shape3D, x: Transform3D) -> void:
	var t := tile_of(x.origin)
	if not _shapes.has(t):
		_shapes[t] = []
	_shapes[t].append([sh, x])

func count() -> int:
	var n := 0
	for k in _items:
		if not String(k).contains("|far_"):
			n += _items[k][0].size()
	return n

func commit(parent: Node3D) -> void:
	for key in _items:
		var part: PackedStringArray = String(key).split("|")
		var t := part[0].split(",")
		var c := Vector3((int(t[0]) + 0.5) * TILE, 0, (int(t[1]) + 0.5) * TILE)
		var xs: Array = _items[key][0]
		var cs: Array = _items[key][1]
		var mm := MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		mm.use_colors = true
		mm.use_custom_data = part[2] in ["solid", "window"]
		mm.mesh = mesh(part[1].trim_prefix("far_").trim_prefix("near_"))
		mm.instance_count = xs.size()
		for i in xs.size():
			var x: Transform3D = xs[i]
			x.origin -= c
			mm.set_instance_transform(i, x)
			mm.set_instance_color(i, (cs[i] as Color).srgb_to_linear())
			if mm.use_custom_data:
				mm.set_instance_custom_data(i, _items[key][2][i])
		var mi := MultiMeshInstance3D.new()
		mi.multimesh = mm
		mi.material_override = CityMats.get_mat(part[2])
		mi.position = c
		if reach.has(part[1]):
			mi.visibility_range_end = float(reach[part[1]])
			if part[1] in ["tuft", "flower"]:
				mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		elif part[1].begins_with("far_"):
			mi.visibility_range_begin = float(reach["near_box" if part[1] == "far_cube" else "crown"])
		elif part[2] in ["window", "neon"]:
			mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		parent.add_child(mi)
	for t in _shapes:
		var body := StaticBody3D.new()
		parent.add_child(body)
		for e in _shapes[t]:
			var o := body.create_shape_owner(body)
			body.shape_owner_set_transform(o, e[1])
			body.shape_owner_add_shape(o, e[0])
	_items.clear()
	_shapes.clear()
