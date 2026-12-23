class_name GeoMesh
extends RefCounted
## Box and cylinder meshes with softly rounded edges, so props catch the
## light like real objects, and UVs in metres. On boxes, U runs along the
## longest side (wood grain follows the board).

static var _cache: Dictionary = {}

## Edge radius that suits a box of this size; big structural walls stay
## sharp so neighbouring pieces close without a groove.
static func edge(size: Vector3) -> float:
	var lo := minf(size.x, minf(size.y, size.z))
	if maxf(size.x, maxf(size.y, size.z)) > 3.2:
		return 0.0
	return clampf(lo * 0.16, 0.0, 0.022)

static func box(size: Vector3, r: float = -1.0) -> ArrayMesh:
	if r < 0.0:
		r = edge(size)
	var key := "%v_%.4f" % [size, r]
	if _cache.has(key):
		return _cache[key]
	var h := size / 2.0
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	# rounding steps: cushions get more, crisp edges just one bevel
	var steps := 0 if r <= 0.0005 else (1 if r < 0.03 else 4)
	for axis in 3:
		var u := (axis + 1) % 3
		var v := (axis + 2) % 3
		for sgn in [-1.0, 1.0]:
			_face(st, h, r, steps, axis, u, v, sgn, size)
	st.generate_tangents()
	var m := st.commit()
	_cache[key] = m
	return m

## One of six faces as a grid whose outer cells bend round the edges.
static func _face(st: SurfaceTool, h: Vector3, r: float, steps: int, axis: int, u: int, v: int, sgn: float, size: Vector3) -> void:
	var lines := func(half: float) -> Array:
		if steps == 0:
			return [[-half, 0.0], [half, 0.0]]
		var out: Array = []
		for i in steps + 1:
			out.append([-(half - r), -(1.0 - float(i) / steps) * PI / 4.0])
		for i in steps + 1:
			out.append([half - r, float(i) / steps * PI / 4.0])
		return out
	var us: Array = lines.call(h[u])
	var vs: Array = lines.call(h[v])
	# U along the longer side of this face
	var swap := size[v] > size[u]
	var pts: Array = []
	for j in vs.size():
		for i in us.size():
			var n := Vector3.ZERO
			n[axis] = sgn
			n[u] = tan(float(us[i][1]))
			n[v] = tan(float(vs[j][1]))
			n = n.normalized()
			var p := Vector3.ZERO
			if steps == 0:
				p[axis] = h[axis] * sgn
				p[u] = us[i][0]
				p[v] = vs[j][0]
				n = Vector3.ZERO
				n[axis] = sgn
			else:
				p[axis] = (h[axis] - r) * sgn
				p[u] = us[i][0]
				p[v] = vs[j][0]
				p += n * r
			var uv := Vector2(p[v], p[u]) if swap else Vector2(p[u], p[v])
			# textures with a top (brick, siding) stay upright on walls
			if axis != 1 and size.y > 1.4:
				uv = Vector2(p.z if axis == 0 else p.x, -p.y)
			pts.append([p, n, uv + Vector2(size.x * 0.37 + sgn * 0.21, size.z * 0.73 + axis * 0.4)])
	var w := us.size()
	for j in vs.size() - 1:
		for i in w - 1:
			var q := [pts[j * w + i], pts[j * w + i + 1], pts[(j + 1) * w + i + 1], pts[(j + 1) * w + i]]
			for k in ([0, 2, 1, 0, 3, 2] if sgn > 0.0 else [0, 1, 2, 0, 2, 3]):
				st.set_normal(q[k][1])
				st.set_uv(q[k][2])
				st.add_vertex(q[k][0])

## Solid turned on a lathe. rows: [y, radius]; UVs in metres.
static func lathe(rows: Array, seg: int, smooth_deg: float = 40.0) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var run := 0.0
	for r in rows.size() - 1:
		var a := Vector2(rows[r][1], rows[r][0])
		var b := Vector2(rows[r + 1][1], rows[r + 1][0])
		var len := a.distance_to(b)
		if len < 0.00001:
			continue
		var n0 := _nrm(rows, r, r, smooth_deg)
		var n1 := _nrm(rows, r, r + 1, smooth_deg)
		var flat := absf(b.y - a.y) < len * 0.2
		var rad := maxf(a.x, b.x)
		for i in seg:
			var t0 := TAU * i / seg
			var t1 := TAU * (i + 1) / seg
			var c := [[a, t0, n0], [b, t0, n1], [b, t1, n1], [a, t1, n0]]
			for k in [0, 2, 1, 0, 3, 2]:   # Godot: clockwise = front
				var p: Vector2 = c[k][0]
				var t: float = c[k][1]
				var n: Vector2 = c[k][2]
				if (k == 2 and c[1][0].x < 0.0001) or (k == 3 and c[0][0].x < 0.0001):
					t = c[1][1]
				st.set_normal(Vector3(cos(t) * n.x, n.y, sin(t) * n.x))
				st.set_uv(Vector2(cos(t), sin(t)) * p.x if flat else Vector2(t * rad, -(run + (0.0 if p == a else len))))
				st.add_vertex(Vector3(cos(t) * p.x, p.y, sin(t) * p.x))
		run += len
	st.generate_tangents()
	return st.commit()

static func _nrm(rows: Array, s: int, at: int, smooth_deg: float) -> Vector2:
	var f := func(i: int) -> Vector2:
		var d := Vector2(rows[i + 1][1], rows[i + 1][0]) - Vector2(rows[i][1], rows[i][0])
		return Vector2(d.y, -d.x).normalized()
	var n: Vector2 = f.call(s)
	var o := at - 1 if at == s else at
	if o == s or o < 0 or o >= rows.size() - 1:
		return n
	var m: Vector2 = f.call(o)
	return (n + m).normalized() if m != Vector2.ZERO and absf(n.angle_to(m)) < deg_to_rad(smooth_deg) else n

## Cylinder with a small bevel at both rims. top < 0 = same radius.
static func cylinder(radius: float, height: float, top: float = -1.0, min_seg: int = 12) -> ArrayMesh:
	var key := "c%.4f_%.4f_%.4f_%d" % [radius, height, top, min_seg]
	if _cache.has(key):
		return _cache[key]
	var rt := radius if top < 0.0 else top
	var b := clampf(minf(height * 0.25, minf(radius, maxf(rt, 0.001)) * 0.14), 0.0, 0.018)
	var y := height / 2.0
	var seg := clampi(int(12 + maxf(radius, rt) * 40.0), min_seg, 32)
	var m := lathe([[-y, 0.0], [-y, radius - b], [-y + b, radius], [y - b, rt], [y, rt - b], [y, 0.0]], seg, 50.0)
	_cache[key] = m
	return m

## Car body: side outline [z, y] with rounded corners, arched across the
## width and softened towards both flanks. Half width goes from w0 at the
## lowest to w1 at the highest point; crown lifts the middle of the panels.
static func shell(outline: Array, w0: float, w1: float, r: float, fillet: float, crown: float = 0.0) -> ArrayMesh:
	var ylo := INF
	var yhi := -INF
	for q in outline:
		ylo = minf(ylo, q[1])
		yhi = maxf(yhi, q[1])
	var poly := PackedVector2Array()
	var cnt := outline.size()
	for i in cnt:
		var p := Vector2(outline[i][0], outline[i][1])
		var a := Vector2(outline[(i + cnt - 1) % cnt][0], outline[(i + cnt - 1) % cnt][1]) - p
		var b := Vector2(outline[(i + 1) % cnt][0], outline[(i + 1) % cnt][1]) - p
		if p.y < ylo + 0.03:      # hidden underside stays put
			poly.append(p)
			continue
		var pa := p + a.normalized() * minf(fillet, a.length() * 0.45)
		var pb := p + b.normalized() * minf(fillet, b.length() * 0.45)
		for k in 6:
			var t := k / 5.0
			poly.append(pa.lerp(p, t).lerp(p.lerp(pb, t), t))
	var n := poly.size()
	var spin := 0.0
	for i in n:
		spin += poly[i].cross(poly[(i + 1) % n])
	var nrm: Array[Vector2] = []
	for i in n:
		var d0 := (poly[i] - poly[(i + n - 1) % n]).normalized()
		var d1 := (poly[(i + 1) % n] - poly[i]).normalized()
		var d := d0 + d1
		nrm.append(Vector2(d.y, -d.x).normalized() * (1.0 if spin > 0.0 else -1.0))
	# cross rows: [flank angle, share of the flat middle, side]
	var rows: Array = []
	for k in 4:
		rows.append([(3 - k) * PI / 6.0, 1.0, -1.0])
	for x in [-0.6, -0.2, 0.2, 0.6]:
		rows.append([0.0, absf(x), signf(x)])
	for k in 4:
		rows.append([k * PI / 6.0, 1.0, 1.0])
	var at := func(i: int, row: Array) -> Array:
		var phi: float = row[0]
		var e: Vector2 = nrm[i]
		var p := poly[i] - e * r * (1.0 - cos(phi))
		var half := lerpf(w0, w1, clampf((p.y - ylo) / (yhi - ylo), 0.0, 1.0))
		var x: float = float(row[1]) * (half - r) + r * sin(phi)
		var u := x / half
		p += e * crown * (1.0 - u * u) * clampf(e.y * 2.0, 0.0, 1.0)
		var tilt: float = sin(phi) + 2.0 * crown * u / half * cos(phi)
		return [Vector3(float(row[2]) * x, p.y, p.x), Vector3(float(row[2]) * tilt, e.y * cos(phi), e.x * cos(phi)).normalized()]
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in n:
		var j := (i + 1) % n
		for k in rows.size() - 1:
			var q := [at.call(i, rows[k]), at.call(j, rows[k]), at.call(j, rows[k + 1]), at.call(i, rows[k + 1])]
			_tri(st, q[0], q[1], q[2])
			_tri(st, q[0], q[2], q[3])
	for side in [rows[0], rows[rows.size() - 1]]:
		var rim: Array = []
		var flat := PackedVector2Array()
		for i in n:
			var v: Array = at.call(i, side)
			v[1] = Vector3(side[2], 0, 0)
			rim.append(v)
			flat.append(Vector2((v[0] as Vector3).z, (v[0] as Vector3).y))
		var idx := Geometry2D.triangulate_polygon(flat)
		for k in range(0, idx.size(), 3):
			_tri(st, rim[idx[k]], rim[idx[k + 1]], rim[idx[k + 2]])
	return st.commit()

## Triangle of [position, normal] corners, turned so it faces its normals.
static func _tri(st: SurfaceTool, a: Array, b: Array, c: Array) -> void:
	var f := ((b[0] - a[0]) as Vector3).cross(c[0] - a[0])
	if f.length_squared() < 1e-14:
		return
	for v in ([a, c, b] if f.dot(a[1] + b[1] + c[1]) > 0.0 else [a, b, c]):
		st.set_normal(v[1])
		st.add_vertex(v[0])

## Bent leaf growing from the origin along +Y and drooping toward +Z;
## fold = how deep the middle rib sits. Visible from both sides.
static func leaf(length: float, width: float, droop: float = 0.9, fold: float = 0.25) -> ArrayMesh:
	var key := "l%.3f_%.3f_%.2f_%.2f" % [length, width, droop, fold]
	if _cache.has(key):
		return _cache[key]
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var steps := 7
	var ribs: Array = []
	var p := Vector3.ZERO
	for i in steps + 1:
		var t := float(i) / steps
		var ang := droop * t * t * 1.6
		var up := Vector3(0, cos(ang), sin(ang))
		var out := Vector3(0, -sin(ang), cos(ang))
		var w := width * 0.5 * pow(sin(PI * clampf(t * 0.93 + 0.07, 0.0, 1.0)), 0.75) if i < steps else 0.0
		ribs.append([p - Vector3(w, 0, 0) + out * w * fold, p, p + Vector3(w, 0, 0) + out * w * fold, out])
		p += up * length / steps
	for s in [1.0, -1.0]:
		for i in steps:
			for c in 2:
				var a: Array = ribs[i]
				var b: Array = ribs[i + 1]
				var tilt := Vector3((0.5 if c == 0 else -0.5) * fold * 2.0, 0, 0)
				var q := [[a[c], ((a[3] + tilt) * s).normalized()], [b[c], ((b[3] + tilt) * s).normalized()], [b[c + 1], ((b[3] + tilt) * s).normalized()], [a[c + 1], ((a[3] + tilt) * s).normalized()]]
				_tri(st, q[0], q[1], q[2])
				_tri(st, q[0], q[2], q[3])
	var m := st.commit()
	_cache[key] = m
	return m

## Arched trim round a wheel opening in the y/z plane, tube radius t.
static func arch(r: float, t: float) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var at := func(i: int, k: int) -> Array:
		var a := lerpf(-0.12, PI + 0.12, i / 16.0)
		var b := TAU * k / 6.0
		var d := Vector3(0, sin(a), cos(a))
		var n := d * cos(b) + Vector3(sin(b), 0, 0)
		return [d * r + n * t, n]
	for i in 16:
		for k in 6:
			_tri(st, at.call(i, k), at.call(i + 1, k), at.call(i + 1, k + 1))
			_tri(st, at.call(i, k), at.call(i + 1, k + 1), at.call(i, k + 1))
	return st.commit()

## Tyre and rim turned on the lathe; the axle runs along Y, outer face up.
static func tyre(r: float, w: float) -> ArrayMesh:
	var h := w / 2.0
	return lathe([[-h * 0.8, r * 0.6], [-h, r * 0.72], [-h, r * 0.86], [-h * 0.72, r * 0.975], [-h * 0.4, r], [-h * 0.34, r * 0.985], [-h * 0.26, r * 0.985], [-h * 0.2, r], [h * 0.2, r], [h * 0.26, r * 0.985], [h * 0.34, r * 0.985], [h * 0.4, r], [h * 0.72, r * 0.975], [h, r * 0.86], [h, r * 0.72], [h * 0.8, r * 0.6]], 28, 60.0)

static func rim(r: float, w: float) -> ArrayMesh:
	var h := w / 2.0
	return lathe([[h * 0.86, r * 0.67], [h * 1.04, r * 0.64], [h * 0.95, r * 0.59], [h * 0.35, r * 0.52], [h * 0.35, 0.0]], 28, 50.0)
