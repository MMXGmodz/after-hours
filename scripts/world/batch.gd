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
var reach := {"tuft": 62.0, "flower": 62.0}

static func mesh(kind: String) -> Mesh:
	if _meshes.has(kind):
		return _meshes[kind]
	var m: Mesh
	match kind:
		"box":
			m = BoxMesh.new()
		"cyl":
			var c := CylinderMesh.new()
			c.top_radius = 0.5
			c.bottom_radius = 0.5
			c.height = 1.0
			c.radial_segments = 12
			c.rings = 1
			m = c
		"cone":
			var c := CylinderMesh.new()
			c.top_radius = 0.02
			c.bottom_radius = 0.5
			c.height = 1.0
			c.radial_segments = 9
			c.rings = 1
			m = c
		"ball":
			m = _blob()
		"prism":
			m = PrismMesh.new()
		"tuft":
			m = _tuft()
		"flower":
			m = _tuft()
		"half":
			m = _half()
	_meshes[kind] = m
	return m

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
			st.add_vertex(q)
	return st.commit()

static func tile_of(p: Vector3) -> Vector2i:
	return Vector2i(floori(p.x / TILE), floori(p.z / TILE))

func add(kind: String, mat: String, x: Transform3D, col: Color) -> void:
	var t := tile_of(x.origin)
	var key := "%d,%d|%s|%s" % [t.x, t.y, kind, mat]
	if not _items.has(key):
		_items[key] = [[], []]
	_items[key][0].append(x)
	_items[key][1].append(col)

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
		mm.mesh = mesh(part[1])
		mm.instance_count = xs.size()
		for i in xs.size():
			var x: Transform3D = xs[i]
			x.origin -= c
			mm.set_instance_transform(i, x)
			mm.set_instance_color(i, (cs[i] as Color).srgb_to_linear())
		var mi := MultiMeshInstance3D.new()
		mi.multimesh = mm
		mi.material_override = CityMats.get_mat(part[2])
		mi.position = c
		if reach.has(part[1]):
			mi.visibility_range_end = float(reach[part[1]])
			mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		elif part[2] in ["lit", "neon"]:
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
