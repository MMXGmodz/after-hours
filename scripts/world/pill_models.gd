class_name PillModels
extends RefCounted
## Builds tablets from a PillDesign: a domed solid with the chosen outline
## and one small texture that holds the colours and the pressed-in motif.

const T := 128
const HEIGHT := 0.3
static var _cache: Dictionary = {}

## Outline as a closed ring of points within the unit circle.
static func outline(shape: String) -> PackedVector2Array:
	var pts := PackedVector2Array()
	match shape:
		"round":
			return _ngon(48, 1.0)
		"oval":
			for p in _ngon(48, 1.0):
				pts.append(Vector2(p.x, p.y * 0.68))
			return pts
		"capsule":
			for i in 48:
				var a := TAU * i / 48.0
				pts.append(Vector2(cos(a) * 0.42 + (0.58 if cos(a) >= 0.0 else -0.58), sin(a) * 0.42))
			return pts
		"flower":
			for i in 72:
				var a := TAU * i / 72.0
				pts.append(Vector2(cos(a), sin(a)) * (0.84 + 0.16 * cos(a * 6.0)))
			return pts
		"heart":
			for i in 56:
				var a := TAU * i / 56.0
				pts.append(Vector2(16.0 * pow(sin(a), 3), -(13.0 * cos(a) - 5.0 * cos(2 * a) - 2.0 * cos(3 * a) - cos(4 * a))) / 17.0 + Vector2(0, -0.02))
			return pts
		"drop":
			for i in 56:
				var a := TAU * i / 56.0
				pts.append(Vector2(sin(a) * pow(sin(a / 2.0), 1.3) * 0.86, -cos(a) * 0.95))
			return pts
		"square":
			pts = PackedVector2Array([Vector2(-0.86, -0.86), Vector2(0.86, -0.86), Vector2(0.86, 0.86), Vector2(-0.86, 0.86)])
		"triangle":
			pts = _ngon(3, 1.15, -PI / 2)
		"diamond":
			pts = PackedVector2Array([Vector2(0, -1.08), Vector2(0.86, 0), Vector2(0, 1.08), Vector2(-0.86, 0)])
		"hexagon":
			pts = _ngon(6, 1.04)
		"star":
			for i in 10:
				pts.append(Vector2(0, -1.1 if i % 2 == 0 else -0.62).rotated(TAU * i / 10.0))
		_:  # shield
			pts = PackedVector2Array([Vector2(-0.85, -0.85), Vector2(0, -0.98), Vector2(0.85, -0.85), Vector2(0.82, 0.2), Vector2(0, 1.05), Vector2(-0.82, 0.2)])
	return _round_corners(pts)

static func _ngon(n: int, r: float, start: float = 0.0) -> PackedVector2Array:
	var out := PackedVector2Array()
	for i in n:
		out.append(Vector2(cos(start + TAU * i / n), sin(start + TAU * i / n)) * r)
	return out

## Rounds the corners only, long edges stay straight.
static func _round_corners(p: PackedVector2Array) -> PackedVector2Array:
	var out := PackedVector2Array()
	var n := p.size()
	for i in n:
		var c := p[i]
		var a := c.lerp(p[(i + n - 1) % n], 0.25)
		var b := c.lerp(p[(i + 1) % n], 0.25)
		for k in 7:
			var t := k / 6.0
			out.append(a.lerp(c, t).lerp(c.lerp(b, t), t))
	return out

static func mesh(shape: String) -> ArrayMesh:
	var key := "mesh." + shape
	if _cache.has(key):
		return _cache[key]
	var ring := outline(shape)
	var levels := [[0.72, 1.0], [0.86, 0.93], [0.95, 0.76], [1.0, 0.5], [1.0, -0.5], [0.95, -0.76], [0.86, -0.93], [0.72, -1.0]]
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var n := ring.size()
	for i in n:
		var a := ring[i]
		var b := ring[(i + 1) % n]
		_tri(st, Vector2.ZERO, 1.04, a * 0.72, 1.0, b * 0.72, 1.0)
		_tri(st, Vector2.ZERO, -1.04, b * 0.72, -1.0, a * 0.72, -1.0)
		for l in levels.size() - 1:
			var s0: float = levels[l][0]
			var y0: float = levels[l][1]
			var s1: float = levels[l + 1][0]
			var y1: float = levels[l + 1][1]
			_tri(st, a * s0, y0, a * s1, y1, b * s0, y0)
			_tri(st, b * s0, y0, a * s1, y1, b * s1, y1)
	st.generate_normals()
	var m := st.commit()
	_cache[key] = m
	return m

static func _tri(st: SurfaceTool, a: Vector2, ya: float, b: Vector2, yb: float, c: Vector2, yc: float) -> void:
	for v in [[a, ya], [b, yb], [c, yc]]:
		var p: Vector2 = v[0]
		st.set_uv((p / 1.16 + Vector2.ONE) / 2.0)
		st.add_vertex(Vector3(p.x, float(v[1]) * HEIGHT, p.y))

static func _bit(bits: Array, p: Vector2) -> float:
	# smooth sampling, so the 12x12 grid gets round edges
	var f := p.floor()
	var fr := p - f
	var s := 0.0
	for k in 4:
		var x := int(f.x) + k % 2
		var y := int(f.y) + k / 2
		if x >= 0 and y >= 0 and x < PillDesign.N and y < PillDesign.N and bool(bits[y * PillDesign.N + x]):
			s += (fr.x if k % 2 == 1 else 1.0 - fr.x) * (fr.y if k / 2 == 1 else 1.0 - fr.y)
	return s

static func image(d: Dictionary) -> Image:
	var img := Image.create(T, T, false, Image.FORMAT_RGB8)
	var c1 := PillDesign.color(int(d["c1"]))
	var c2 := PillDesign.color(int(d["c2"]))
	var bits := PillDesign.motif_bits(String(d["motif"]))
	var plain := not (true in bits)
	var pattern := String(d["pattern"])
	var rng := RandomNumberGenerator.new()
	rng.seed = 5
	var dots: Array = []
	if pattern == "speckle":
		for i in 90:
			dots.append(Vector3(rng.randf_range(-1.1, 1.1), rng.randf_range(-1.1, 1.1), rng.randf_range(0.025, 0.065)))
	img.fill(c1)
	for dot in dots:
		var r := int(ceil(dot.z * T / 2.32))
		var mid := Vector2((dot.x / 1.16 + 1.0) / 2.0 * T, (dot.y / 1.16 + 1.0) / 2.0 * T)
		for y in range(maxi(0, int(mid.y) - r), mini(T, int(mid.y) + r + 1)):
			for x in range(maxi(0, int(mid.x) - r), mini(T, int(mid.x) + r + 1)):
				if Vector2(x, y).distance_to(mid) <= r:
					img.set_pixel(x, y, c2)
	for y in T:
		for x in T:
			var p := (Vector2(x + 0.5, y + 0.5) / T * 2.0 - Vector2.ONE) * 1.16
			var col := img.get_pixel(x, y)
			match pattern:
				"split":
					col = c1 if p.x < 0.0 else c2
				"ring":
					col = c2 if p.length() > 0.74 else c1
				"stripes":
					col = c1 if posmod(int(floor((p.x + p.y) * 3.2)), 2) == 0 else c2
			if not plain:
				var g := (p / 1.16 + Vector2.ONE * 0.5) * PillDesign.N - Vector2.ONE * 0.5
				if g.x > -1.0 and g.y > -1.0 and g.x < PillDesign.N and g.y < PillDesign.N:
					var here := _bit(bits, g)
					if here > 0.5:
						# pressed in: darker, with a shadow at the upper edge
						col = col.darkened(0.5 if _bit(bits, g - Vector2(0.35, 0.45)) <= 0.5 else 0.33)
					elif _bit(bits, g - Vector2(0.3, 0.4)) > 0.5:
						col = col.lightened(0.45)
			img.set_pixel(x, y, col)
	return img

static func material(id: String) -> StandardMaterial3D:
	if _cache.has(id):
		return _cache[id]
	var m := StandardMaterial3D.new()
	var img := image(PillDesign.decode(id))
	img.generate_mipmaps()
	m.albedo_texture = ImageTexture.create_from_image(img)
	m.roughness = 0.55
	_cache[id] = m
	return m

static func pill(parent: Node3D, id: String, radius: float) -> MeshInstance3D:
	var d := PillDesign.decode(id)
	var mi := MeshInstance3D.new()
	parent.add_child(mi)
	if d.is_empty():
		return mi
	mi.mesh = mesh(String(d["shape"]))
	mi.material_override = material(id)
	mi.scale = Vector3.ONE * radius
	return mi

## Icon and hand model: one tablet facing the viewer, two behind it.
static func build(n: Node3D, id: String) -> void:
	var front := pill(n, id, 0.15)
	front.position = Vector3(0.05, 0.13, 0.07)
	front.rotation = Vector3(0.75, 0.55, 0)
	for p in [[Vector3(-0.13, 0.05, 0.02), 0.4], [Vector3(0.08, 0.05, -0.15), 1.4]]:
		var m := pill(n, id, 0.09)
		m.position = p[0]
		m.rotation.y = p[1]
