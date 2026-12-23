class_name EffectShapes
extends RefCounted
## Small shapes for product effects (see EffectRig): flat cut-outs with a bit
## of depth (star, heart, note ...) and little models (planet, bee, fish ...).

static var _meshes: Dictionary = {}

static func outline(kind: String) -> PackedVector2Array:
	var p := PackedVector2Array()
	match kind:
		"star":
			for i in 10:
				var r := 1.0 if i % 2 == 0 else 0.45
				p.append(Vector2.from_angle(PI / 2 + TAU * i / 10.0) * r)
		"heart":
			for i in 28:
				var t := TAU * i / 28.0
				p.append(Vector2(16.0 * pow(sin(t), 3), 13.0 * cos(t) - 5.0 * cos(2 * t) - 2.0 * cos(3 * t) - cos(4 * t)) / 17.0)
		"note":
			for i in 14:
				var v := Vector2.from_angle(-0.35 + (TAU - 0.5) * i / 13.0 * -1.0)
				p.append(Vector2(-0.3 + v.x * 0.42, -0.65 + v.y * 0.3))
			p.append_array([Vector2(0.12, 0.45), Vector2(0.62, 0.2), Vector2(0.62, 0.6), Vector2(0.12, 0.95), Vector2(-0.02, 0.95), Vector2(-0.02, -0.55)])
		"zed":
			p = PackedVector2Array([Vector2(-0.7, 0.8), Vector2(0.7, 0.8), Vector2(0.7, 0.5), Vector2(-0.22, -0.48), Vector2(0.7, -0.48), Vector2(0.7, -0.8), Vector2(-0.7, -0.8), Vector2(-0.7, -0.5), Vector2(0.22, 0.48), Vector2(-0.7, 0.48)])
		"question":
			# the hook; the dot is a ball (see model)
			for i in 13:
				p.append(Vector2(0, 0.42) + Vector2.from_angle(lerpf(PI, -PI * 0.42, i / 12.0)) * 0.56)
			p.append_array([Vector2(0.14, -0.2), Vector2(0.14, -0.42), Vector2(-0.14, -0.42), Vector2(-0.14, -0.06)])
			for i in 11:
				p.append(Vector2(0, 0.42) + Vector2.from_angle(lerpf(-PI * 0.36, PI, i / 10.0)) * 0.28)
		"leaf":
			for i in 9:
				var k := i / 8.0
				p.append(Vector2(sin(k * PI) * 0.45, lerpf(-0.7, 1.0, k)))
			for i in range(7, 0, -1):
				var k := i / 8.0
				p.append(Vector2(-sin(k * PI) * 0.45, lerpf(-0.7, 1.0, k)))
			p.append_array([Vector2(-0.05, -0.75), Vector2(-0.05, -1.0), Vector2(0.05, -1.0)])
		"bill":
			p = PackedVector2Array([Vector2(-1, 0.5), Vector2(1, 0.5), Vector2(1, -0.5), Vector2(-1, -0.5)])
		"wing":
			p = PackedVector2Array([Vector2(0, 0.12), Vector2(0.45, 0.62), Vector2(0.95, 0.85), Vector2(1.35, 0.8), Vector2(1.3, 0.5), Vector2(1.12, 0.42), Vector2(1.16, 0.2), Vector2(0.93, 0.15), Vector2(0.94, -0.08), Vector2(0.68, -0.1), Vector2(0.64, -0.32), Vector2(0.38, -0.3), Vector2(0.0, -0.18)])
		"batwing":
			p = PackedVector2Array([Vector2(0, 0.1), Vector2(0.5, 0.75), Vector2(0.6, 0.62), Vector2(1.45, 0.55), Vector2(1.2, 0.2), Vector2(1.18, -0.2), Vector2(0.92, 0.02), Vector2(0.74, -0.4), Vector2(0.5, -0.08), Vector2(0.24, -0.4), Vector2(0, -0.15)])
		"butterfly":
			p = PackedVector2Array([Vector2(0, 0.1), Vector2(0.3, 0.75), Vector2(0.8, 0.9), Vector2(0.95, 0.45), Vector2(0.55, 0.05), Vector2(0.75, -0.3), Vector2(0.5, -0.75), Vector2(0.15, -0.5), Vector2(0, -0.15)])
	return p

## A cut-out of `outline(kind)`, `size` = half height, with real thickness.
static func cut(kind: String, size: float, depth: float = 0.22) -> Mesh:
	var key := "%s_%.3f_%.2f" % [kind, size, depth]
	if _meshes.has(key):
		return _meshes[key]
	var p := outline(kind)
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var d := depth * 0.5
	var tris := Geometry2D.triangulate_polygon(p)
	for z: float in [-d, d]:
		st.set_normal(Vector3(0, 0, signf(z)))
		for i in tris:
			st.add_vertex(Vector3(p[i].x, p[i].y, z) * size)
	for i in p.size():
		var a := p[i]
		var b := p[(i + 1) % p.size()]
		var side := (b - a).orthogonal().normalized()
		st.set_normal(Vector3(side.x, side.y, 0))
		for v: Vector3 in [Vector3(a.x, a.y, -d), Vector3(b.x, b.y, -d), Vector3(b.x, b.y, d), Vector3(a.x, a.y, -d), Vector3(b.x, b.y, d), Vector3(a.x, a.y, d)]:
			st.add_vertex(v * size)
	var m := st.commit()
	_meshes[key] = m
	return m

static func mat(color: Color, glow: float = 0.25) -> StandardMaterial3D:
	var key := "m_%s_%.2f" % [color.to_html(), glow]
	if _meshes.has(key):
		return _meshes[key]
	var m := StandardMaterial3D.new()
	m.albedo_color = color
	m.roughness = 0.45
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	if color.a < 1.0:
		m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	if glow > 0.0:
		m.emission_enabled = true
		m.emission = Color(color, 1.0)
		m.emission_energy_multiplier = glow
	_meshes[key] = m
	return m

static func add(parent: Node3D, mesh: Mesh, pos: Vector3, color: Color, glow: float = 0.25, scl: Vector3 = Vector3.ONE, rot: Vector3 = Vector3.ZERO) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	mi.position = pos
	mi.scale = scl
	mi.rotation = rot
	mi.material_override = mat(color, glow)
	mi.layers = 1 | Character.LIGHT_LAYER
	parent.add_child(mi)
	return mi

static func ball(r: float) -> SphereMesh:
	return Character._ball(r)

static func cone(r: float, h: float, top: float = 0.0) -> CylinderMesh:
	var m := CylinderMesh.new()
	m.bottom_radius = r
	m.top_radius = top
	m.height = h
	m.radial_segments = 20
	return m

static func ring(inner: float, outer: float) -> TorusMesh:
	var m := TorusMesh.new()
	m.inner_radius = inner
	m.outer_radius = outer
	m.rings = 32
	m.ring_segments = 12
	return m

## One little thing that circles a head. i picks a variation.
static func model(parent: Node3D, kind: String, color: Color, i: int) -> Node3D:
	var n := Node3D.new()
	parent.add_child(n)
	match kind:
		"planet":
			var cols := [color, Color(0.35, 0.6, 1.0), Color(0.9, 0.75, 0.5), Color(0.85, 0.35, 0.25), Color(0.5, 0.9, 0.8), Color(0.8, 0.6, 1.0)]
			var r: float = [0.05, 0.036, 0.062, 0.03, 0.044, 0.028][i % 6]
			add(n, ball(r), Vector3.ZERO, cols[i % 6], 0.2)
			if i % 6 == 2:
				add(n, ring(r * 1.35, r * 1.9), Vector3.ZERO, Color(0.95, 0.85, 0.65), 0.2, Vector3(1, 0.15, 1), Vector3(0.4, 0, 0.3))
		"bee":
			add(n, ball(0.026), Vector3.ZERO, color, 0.2, Vector3(0.8, 0.8, 1.3))
			for z: float in [-0.012, 0.012]:
				add(n, ring(0.014, 0.0225), Vector3(0, 0, z), Color(0.08, 0.06, 0.05), 0.0, Vector3.ONE, Vector3(PI / 2, 0, 0))
			for sx: float in [-1.0, 1.0]:
				add(n, ball(0.02), Vector3(sx * 0.02, 0.024, 0), Color(1, 1, 1, 0.6), 0.2, Vector3(1.0, 0.15, 0.6), Vector3(0, 0, sx * 0.5))
		"fly":
			add(n, ball(0.018), Vector3.ZERO, color, 0.0)
			add(n, ball(0.02), Vector3(0, 0.014, 0), Color(1, 1, 1, 0.5), 0.1, Vector3(1.4, 0.1, 0.6))
		"butterfly":
			add(n, ball(0.03), Vector3.ZERO, Color(0.12, 0.08, 0.06), 0.0, Vector3(0.22, 0.22, 1.1))
			for sx: float in [-1.0, 1.0]:
				var w := Node3D.new()
				w.set_meta("flap", sx)
				n.add_child(w)
				add(w, cut("butterfly", 0.075, 0.05), Vector3.ZERO, color if i % 2 == 0 else Color(0.35, 0.65, 1.0), 0.35, Vector3(sx, 1, 1), Vector3(-PI / 2, 0, 0))
		"flower":
			flower(n, 0.045, color if i % 2 == 0 else Color(1.0, 0.95, 0.7))
		"bulb":
			add(n, ball(0.048), Vector3(0, 0.02, 0), color, 1.6)
			add(n, cone(0.022, 0.045, 0.024), Vector3(0, -0.04, 0), Color(0.65, 0.67, 0.7), 0.0)
		"question":
			add(n, cut("question", 0.095), Vector3.ZERO, color, 0.5)
			add(n, ball(0.017), Vector3(0, -0.068, 0), color, 0.5)
		_:
			add(n, cut(kind, 0.065), Vector3.ZERO, color, 0.6)
	return n

static func flower(parent: Node3D, r: float, color: Color) -> void:
	for k in 6:
		var a := TAU * k / 6.0
		add(parent, ball(r * 0.52), Vector3(cos(a), sin(a), 0) * r * 0.72, color, 0.2, Vector3(1, 1, 0.45))
	add(parent, ball(r * 0.42), Vector3(0, 0, -r * 0.12), Color(1.0, 0.8, 0.2), 0.3, Vector3(1, 1, 0.7))
