class_name CharMesh
extends RefCounted
## Procedural body-part meshes for Character: smooth lofted shapes instead of
## stacked primitives. Face details (brows, mouth, beard, wrinkles, eye
## shadow) are thin patches that follow the head surface, so they read as
## painted on. Meshes hold shape only (colour comes from the material), which
## lets every person share the same cached meshes. Faces -Z.

const SEG := 36
## Head outline from chin to crown: [y, half width, half depth].
const HEAD := [
	[-0.262, 0.0, 0.0], [-0.255, 0.052, 0.056], [-0.235, 0.088, 0.094], [-0.20, 0.116, 0.122],
	[-0.15, 0.137, 0.143], [-0.09, 0.153, 0.159], [-0.02, 0.167, 0.173], [0.06, 0.178, 0.184],
	[0.13, 0.177, 0.184], [0.18, 0.164, 0.172], [0.22, 0.139, 0.147], [0.245, 0.106, 0.113],
	[0.262, 0.06, 0.065], [0.268, 0.0, 0.0]]
const EYE_X := 0.074
const EYE_Y := 0.045
const EYE_Z := -0.139
const EYE_R := 0.061
## Chest from the belt up to the neck, with sloping shoulders.
const TORSO := [
	[0.90, 0.134, 0.095], [1.00, 0.131, 0.093], [1.12, 0.139, 0.1], [1.25, 0.154, 0.109],
	[1.34, 0.166, 0.109], [1.41, 0.16, 0.1], [1.452, 0.13, 0.089], [1.48, 0.098, 0.083], [1.497, 0.082, 0.078], [1.505, 0.07, 0.069]]
const HIPS := [[0.80, 0.085, 0.07], [0.83, 0.136, 0.098], [0.89, 0.147, 0.107], [0.965, 0.14, 0.1]]

static var _cache: Dictionary = {}

static func _cached(key: String, make: Callable) -> Mesh:
	if not _cache.has(key):
		_cache[key] = make.call()
	return _cache[key]

# ------------------------------------------------------------- building blocks
## Mesh from a rows x cols point grid. Rows go up, columns go clockwise seen
## from above starting at the front, unless `flip`.
static func grid(rows: Array, flip: bool = false, smooth: bool = true, colors: Array = []) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	st.set_smooth_group(0 if smooth else -1)
	# weld the seam of closed rings exactly, so normals stay continuous
	for row in rows:
		if (row[0] as Vector3).distance_squared_to(row[-1]) < 1e-9:
			row[-1] = row[0]
	for r in rows.size() - 1:
		var n: int = rows[r].size()
		for i in n - 1:
			var ids := [[r, i], [r, i + 1], [r + 1, i + 1], [r, i], [r + 1, i + 1], [r + 1, i]]
			if flip:
				ids.reverse()
			for t in 2:
				var a: Vector3 = rows[ids[t * 3][0]][ids[t * 3][1]]
				var b: Vector3 = rows[ids[t * 3 + 1][0]][ids[t * 3 + 1][1]]
				var d: Vector3 = rows[ids[t * 3 + 2][0]][ids[t * 3 + 2][1]]
				if (b - a).cross(d - a).length_squared() < 1e-14:
					continue
				for k in 3:
					var id: Array = ids[t * 3 + k]
					if not colors.is_empty():
						st.set_color(colors[id[0]])
					st.add_vertex(rows[id[0]][id[1]])
	st.generate_normals()
	return st.commit()

static func _profile(table: Array, y: float) -> Vector2:
	if y <= table[0][0]:
		return Vector2(table[0][1], table[0][2])
	for i in table.size() - 1:
		var a: Array = table[i]
		var b: Array = table[i + 1]
		if y <= b[0]:
			var t := (y - float(a[0])) / (float(b[0]) - float(a[0]))
			var p: Array = table[maxi(i - 1, 0)]
			var q: Array = table[mini(i + 2, table.size() - 1)]
			return Vector2(maxf(cubic_interpolate(a[1], b[1], p[1], q[1], t), 0.0), maxf(cubic_interpolate(a[2], b[2], p[2], q[2], t), 0.0))
	return Vector2(table[-1][1], table[-1][2])

static func _on(table: Array, ang: float, y: float, off: float = 0.0) -> Vector3:
	var p := _profile(table, y)
	return Vector3(sin(ang) * (p.x + off), y, -cos(ang) * (p.y + off))

## Multiplies soft shadows into the vertex colours: f(pos, normal) -> 0..1.
static func _paint(mesh: ArrayMesh, f: Callable) -> ArrayMesh:
	var a := mesh.surface_get_arrays(0)
	var v: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
	var n: PackedVector3Array = a[Mesh.ARRAY_NORMAL]
	var col := PackedColorArray()
	col.resize(v.size())
	for i in v.size():
		var k: float = clampf(f.call(v[i], n[i]), 0.0, 1.0)
		# shadows lean warm, so skin and cloth do not turn grey
		col[i] = Color(pow(k, 0.88), k, pow(k, 1.06))
	a[Mesh.ARRAY_COLOR] = col
	var out := ArrayMesh.new()
	out.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a)
	return out

static func _join(parts: Array) -> ArrayMesh:
	var st := SurfaceTool.new()
	for m in parts:
		st.append_from(m, 0, Transform3D.IDENTITY)
	return st.commit()

## Smooth in-between points: entries are [Vector3, radius x, radius z].
static func _curve(pts: Array, t: float) -> Array:
	var f := clampf(t, 0.0, 1.0) * (pts.size() - 1)
	var i := mini(int(f), pts.size() - 2)
	var w := f - i
	var p: Array = pts[maxi(i - 1, 0)]
	var a: Array = pts[i]
	var b: Array = pts[i + 1]
	var q: Array = pts[mini(i + 2, pts.size() - 1)]
	return [(a[0] as Vector3).cubic_interpolate(b[0], p[0], q[0], w), lerpf(a[1], b[1], w), lerpf(a[2], b[2], w)]

## Tube along a path, rings square to it, optional round ends. The front of
## each ring points to `front`.
static func sweep(pts: Array, seg: int = 14, cap0: bool = true, cap1: bool = true, front: Vector3 = Vector3.FORWARD) -> ArrayMesh:
	var rows: Array = []
	var last := pts.size() - 1
	var ring := func(c: Vector3, t: Vector3, rx: float, rz: float) -> void:
		var right := front.cross(t).normalized()
		var fwd := t.cross(right)
		var row: Array = []
		for i in seg + 1:
			var a := TAU * i / seg
			row.append(c + right * sin(a) * rx + fwd * cos(a) * rz)
		rows.append(row)
	for i in pts.size():
		var c: Vector3 = pts[i][0]
		var t := ((pts[mini(i + 1, last)][0] as Vector3) - (pts[maxi(i - 1, 0)][0] as Vector3)).normalized()
		var rx: float = pts[i][1]
		var rz: float = pts[i][2]
		var r := minf(rx, rz)
		if i == 0 and cap0:
			for k in 4:
				var a := PI / 2 * k / 4.0
				ring.call(c - t * cos(a) * r, t, maxf(sin(a), 0.001) * rx, maxf(sin(a), 0.001) * rz)
		elif i == 0:
			ring.call(c, t, rx * 0.55, rz * 0.55)
		ring.call(c, t, rx, rz)
		if i == last and cap1:
			for k in 4:
				var a := PI / 2 * (k + 1) / 4.0
				ring.call(c + t * sin(a) * r, t, maxf(cos(a), 0.001) * rx, maxf(cos(a), 0.001) * rz)
		elif i == last:
			ring.call(c, t, rx * 0.55, rz * 0.55)
	return grid(rows)

## Closed loop of tube through points in the XY plane (glasses).
static func loop(pts: Array, r: float) -> ArrayMesh:
	var rows: Array = []
	var n := pts.size()
	for j in n + 1:
		var c: Vector3 = pts[j % n]
		var t := ((pts[(j + 1) % n] as Vector3) - (pts[(j + n - 1) % n] as Vector3)).normalized()
		var right := Vector3.FORWARD.cross(t).normalized()
		var row: Array = []
		for i in 9:
			var a := TAU * i / 8.0
			row.append(c + right * sin(a) * r + Vector3.FORWARD * cos(a) * r)
		rows.append(row)
	return grid(rows)

## Flat piece of cloth sewn on a body profile: pockets, plackets, seams.
## a0..a1 = angle from the front, off = height over `base`.
static func patch(table: Array, a0: float, a1: float, y0: float, y1: float, off: float, base: float = 0.0) -> Mesh:
	return _cached("patch%d_%.3f_%.3f_%.3f_%.3f_%.3f_%.3f" % [table.size(), a0, a1, y0, y1, off, base], func() -> Mesh:
		var rows: Array = []
		var nx := clampi(int(absf(a1 - a0) / 0.12) + 2, 3, 40)
		var ny := clampi(int((y1 - y0) / 0.03) + 2, 3, 24)
		for r in ny + 2:
			var y := lerpf(y0, y1, clampf((r - 1) / float(ny - 1), 0.0, 1.0))
			var row: Array = []
			for i in nx + 2:
				var a := lerpf(a0, a1, clampf((i - 1) / float(nx - 1), 0.0, 1.0))
				row.append(_on(table, a, y, base - 0.002 if r == 0 or r == ny + 1 or i == 0 or i == nx + 1 else base + off))
			rows.append(row)
		return grid(rows))

## Closed tube through elliptical rings: [y, rx, rz, cx, cz].
static func tube(rings: Array, seg: int = 14) -> ArrayMesh:
	var rows: Array = []
	var ends := [rings[0], rings[-1]]
	for k in rings.size() + 2:
		var cap := k == 0 or k == rings.size() + 1
		var g: Array = (ends[0] if k == 0 else ends[1]) if cap else rings[k - 1]
		var cx: float = g[3] if g.size() > 3 else 0.0
		var cz: float = g[4] if g.size() > 4 else 0.0
		var row: Array = []
		for i in seg + 1:
			var a := TAU * i / seg
			row.append(Vector3(cx, g[0], cz) + (Vector3.ZERO if cap else Vector3(sin(a) * float(g[1]), 0, -cos(a) * float(g[2]))))
		rows.append(row)
	return grid(rows)

# ----------------------------------------------------------------------- head
static func head() -> Mesh:
	return _cached("head", func() -> Mesh:
		var rows: Array = []
		for k in 31:
			var y := lerpf(-0.262, 0.268, 0.5 - 0.5 * cos(PI * k / 30.0))
			var row: Array = []
			for i in SEG + 1:
				row.append(_on(HEAD, TAU * i / SEG, y))
			rows.append(row)
		return _paint(grid(rows), func(p: Vector3, n: Vector3) -> float:
			# darker under the chin and towards the back, light on the brow
			return 1.0 - 0.38 * smoothstep(-0.17, -0.262, p.y) - 0.16 * smoothstep(0.0, 1.0, absf(n.x)) * smoothstep(0.2, -0.2, p.y) - 0.1 * smoothstep(0.0, -0.22, p.y)))

## Point on the face at horizontal offset x and height y, `off` above the skin.
static func face(x: float, y: float, off: float = 0.0) -> Vector3:
	var p := _profile(HEAD, y)
	var ang := asin(clampf(x / maxf(p.x, 0.001), -1.0, 1.0))
	return Vector3(sin(ang) * (p.x + off), y, -cos(ang) * (p.y + off))

## Raised strip along the face. cols: [x, y_low, y_high] with rising x.
static func strip(key: String, cols: Array, off: float, smooth: bool = false) -> Mesh:
	return _cached(key, func() -> Mesh:
		var rows: Array = [[], [], [], []]
		var full: Array = [[cols[0], 0.0]]
		for c in cols:
			full.append([c, off])
		full.append([cols[-1], 0.0])
		for f in full:
			var c: Array = f[0]
			rows[0].append(face(c[0], c[1], -0.002))
			rows[1].append(face(c[0], c[1], f[1]))
			rows[2].append(face(c[0], c[2], f[1]))
			rows[3].append(face(c[0], c[2], -0.002))
		return grid(rows, false, smooth))

static func brow(side: float) -> Mesh:
	var cols: Array = []
	for i in 10:
		var t := i / 9.0          # inner end -> outer end
		var mid := 0.122 + 0.011 * sin(t * PI * 0.8) - 0.006 * t
		var hh := lerpf(0.0145, 0.0095, t)
		cols.append([side * lerpf(0.024, 0.13, t), mid - hh, mid + hh])
	if side < 0.0:
		cols.reverse()
	return strip("brow%d" % int(side), cols, 0.012)

## mood: -1 grumpy .. 1 smile
static func mouth(mood: float) -> Mesh:
	var cols: Array = []
	for i in 9:
		var t := i / 4.0 - 1.0
		var y := -0.128 + mood * 0.012 * (t * t - 0.4) + 0.002 * t
		cols.append([t * 0.042, y - 0.0032, y + 0.0032])
	return strip("mouth%.1f" % mood, cols, 0.007, true)

## Beards: "goatee" (ring round the mouth), "full" (jaw), "mustache".
static func beard(style: String) -> Mesh:
	match style:
		"mustache":
			var cols: Array = []
			for i in 9:
				var t := i / 4.0 - 1.0
				cols.append([t * 0.056, -0.112 - 0.02 * t * t, -0.09 - 0.014 * t * t])
			return strip("mustache", cols, 0.007)
		"full":
			return _cached("beard_full", func() -> Mesh:
				var rows: Array = [[], [], [], [], [], [], [], []]
				for i in 25:
					var a := lerpf(-1.75, 1.75, i / 24.0)
					# upper edge: below the mouth in front, up to the sideburns
					var top := lerpf(-0.152, 0.035, smoothstep(0.32, 1.5, absf(a)))
					for r in 8:
						var y := lerpf(-0.258, top, r / 6.0) if r < 7 else top
						var edge := 0.0 if r == 7 or i == 0 or i == 24 else 0.009
						rows[r].append(_on(HEAD, a, y, edge))
				return grid(rows))
	return _cached("goatee", func() -> Mesh:
		var rows: Array = [[], [], [], []]
		for i in 25:
			var th := TAU * i / 24.0
			var sc := Vector2(signf(cos(th)) * pow(absf(cos(th)), 0.6), signf(sin(th)) * pow(absf(sin(th)), 0.6))
			var inner := Vector2(sc.x * 0.053, -0.13 + sc.y * (0.018 if sc.y > 0 else 0.025))
			var outer := Vector2(sc.x * 0.069, -0.13 + sc.y * (0.034 if sc.y > 0 else 0.062))
			rows[0].append(face(inner.x, inner.y, -0.001))
			rows[1].append(face(inner.x, inner.y, 0.006))
			rows[2].append(face(outer.x, outer.y, 0.006))
			rows[3].append(face(outer.x, outer.y, -0.001))
		return grid(rows, true))

## Soft dark ring round an eye: alpha fades out over the skin.
static func eye_shade(side: float) -> Mesh:
	return _cached("shade%d" % int(side), func() -> Mesh:
		var rows: Array = []
		var cols: Array = []
		for r in 7:
			var t := r / 6.0
			var row: Array = []
			for i in 25:
				var th := TAU * i / 24.0
				row.append(face(side * EYE_X + cos(th) * lerpf(0.035, 0.09, t), EYE_Y - 0.01 * t + sin(th) * lerpf(0.035, 0.088, t), 0.0015))
			rows.append(row)
			cols.append(Color(1, 1, 1, pow(1.0 - t, 1.1)))
		return grid(rows, true, true, cols))

## Eyelid shell over the eyeball, opening like a visor. from/to: angle in
## front (0 = straight ahead, + = up).
static func lid(from_deg: float, to_deg: float) -> Mesh:
	return _cached("lid%d_%d" % [int(from_deg), int(to_deg)], func() -> Mesh:
		var r := EYE_R + 0.0045
		var rows: Array = []
		for k in 9:
			# last/first row folds in to give the lid an edge
			var ph := deg_to_rad(lerpf(from_deg, to_deg, clampf((k - 1) / 6.0, 0.0, 1.0)))
			var rr := r - 0.0065 if k == 0 or k == 8 else r
			var row: Array = []
			for i in 17:
				var th := PI - PI * i / 16.0
				row.append(Vector3(cos(th) * rr, sin(th) * sin(ph) * rr, -sin(th) * cos(ph) * rr))
			rows.append(row)
		return _paint(grid(rows), func(p: Vector3, _n: Vector3) -> float: return 1.0 - 0.5 * smoothstep(0.05, -0.01, -p.z) - 0.12 * smoothstep(0.0, -0.05, p.y)))

static func wrinkles(side: float) -> Array:
	var out: Array = []
	var lines := [
		[0.032, -0.030, 0.062, -0.038], [0.068, -0.040, 0.096, -0.031],   # bags
		[0.138, 0.058, 0.158, 0.068], [0.140, 0.043, 0.161, 0.043], [0.138, 0.028, 0.158, 0.018],  # crow's feet
		[0.082, -0.10, 0.092, -0.135]]
	for k in lines.size():
		var l: Array = lines[k]
		var cols: Array = []
		for i in 5:
			var t := i / 4.0
			var y := lerpf(l[1], l[3], t) - 0.004 * sin(t * PI)
			var h := 0.0016 + 0.001 * sin(t * PI) if k < 5 else 0.005
			cols.append([side * lerpf(l[0], l[2], t), y - h, y + h])
		if side < 0:
			cols.reverse()
		out.append(strip("wr%d_%d" % [int(side), k], cols, 0.0016, true))
	return out

# ----------------------------------------------------------------- hair & hats
## Shell over the skull. line: Callable(angle 0..PI, signed angle) -> lower
## edge height; off: Callable(angle, t 0..1 up, signed) -> distance from the skin.
static func _shell(line: Callable, off: Callable, seg: int, rings: int, shade: float = 0.3) -> Mesh:
	var rows: Array = []
	for r in rings + 2:
		var row: Array = []
		for i in seg + 1:
			var a := TAU * i / seg
			var w := wrapf(a, -PI, PI)
			var aa := absf(w)
			var y0: float = line.call(aa, w)
			var t := clampf((r - 1) / float(rings), 0.0, 1.0)
			var y := lerpf(y0, 0.267, sin(t * PI / 2))
			var o: float = 0.0 if r == 0 else off.call(aa, t, w)
			var p := _on(HEAD, a, y, o)
			p.y += o * t * t * 1.1
			row.append(p)
		rows.append(row)
	return _paint(grid(rows), func(p: Vector3, _n: Vector3) -> float:
		return 1.0 - shade * smoothstep(0.2, -0.1, p.y) - shade * 0.5 * smoothstep(0.03, 0.0, Vector2(p.x, p.z).length() - _profile(HEAD, p.y).x))

static func _hairline(aa: float, w: float = 0.0) -> float:
	# front fringe, dip at the sideburns, low at the nape
	var y := lerpf(0.172, 0.15, smoothstep(0.0, 0.7, aa))
	y = lerpf(y, 0.0, smoothstep(0.85, 1.25, aa))
	y = lerpf(y, 0.06, smoothstep(1.35, 1.6, aa))
	return lerpf(y, -0.12, smoothstep(1.7, 2.3, aa)) + 0.004 * sin(w * 19.0) + 0.003 * sin(w * 31.0 + 1.0)

## Combed look: fine waves in the surface, on top of the strand texture.
static func _comb(w: float, t: float, amount: float) -> float:
	return amount * (sin(w * 17.0 + t * 2.5) * 0.6 + sin(w * 29.0 - t * 3.0 + 1.3) * 0.4) * (1.0 - t * 0.6)

static func hair(style: String) -> Mesh:
	return _cached("hair_" + style, func() -> Mesh:
		match style:
			"long":
				var line := func(aa: float, w: float) -> float: return lerpf(0.168 - 0.012 * sin(w * 2.0 + 0.6), -0.3 + 0.012 * sin(w * 13.0), smoothstep(0.75, 1.15, aa))
				var off := func(aa: float, t: float, w: float) -> float: return lerpf(0.05 * smoothstep(0.8, 1.6, aa) + 0.012, 0.03, t) + _comb(w, t, 0.006)
				return _shell(line, off, 64, 14)
			"under":   # what shows below a hat
				var line2 := func(aa: float, w: float) -> float: return minf(_hairline(aa, w), 0.158)
				return _shell(line2, func(_a: float, t: float, w: float) -> float: return 0.009 + _comb(w, t, 0.002), 48, 6)
			"curly", "afro":
				var big := 0.026 if style == "curly" else 0.075
				return _shell(_hairline, func(aa: float, t: float, w: float) -> float:
					var lump := absf(sin(w * 6.5 + floor(t * 6.0) * 1.7)) * absf(sin(t * PI * 6.0 + 0.4))
					return big * (0.55 + 0.45 * smoothstep(-0.2, 0.35, t)) + 0.02 * lump + 0.006 * smoothstep(0.8, 0.0, aa), 80, 26)
			"side":    # parting on one side, combed over
				var line3 := func(aa: float, w: float) -> float: return _hairline(aa, w) + 0.012 * sin(w * 1.4) * smoothstep(1.0, 0.2, aa)
				return _shell(line3, func(aa: float, t: float, w: float) -> float:
					var part := smoothstep(0.1, 0.0, absf(w - 0.55)) * smoothstep(0.95, 0.5, t)
					return lerpf(0.012, 0.03, t) + 0.024 * smoothstep(0.55, -0.4, w) * smoothstep(1.7, 0.4, aa) * sin(clampf(t * 1.4 + 0.2, 0.0, 1.0) * PI * 0.8) - 0.012 * part + _comb(w + t * 0.5, t, 0.004), 64, 12)
			"mohawk":
				var parts: Array = []
				for i in 9:
					var a := lerpf(-0.95, 1.65, i / 8.0)
					var root := Vector3(0, 0.03 + cos(a) * 0.215, sin(a) * 0.17)
					var d := Vector3(0, cos(a), sin(a) + 0.35).normalized()
					var h := lerpf(0.11, 0.14, sin(i / 8.0 * PI))
					parts.append(sweep([[root, 0.02, 0.04], [root + d * h * 0.5, 0.017, 0.032], [root + d * h + Vector3(0, 0, 0.02), 0.004, 0.006]], 10, false, true, Vector3.FORWARD))
				return _join(parts)
			"tail":    # ponytail, worn with "short"
				return sweep([[Vector3(0, 0.12, 0.19), 0.022, 0.022], [Vector3(0, 0.13, 0.235), 0.034, 0.034], [Vector3(0, 0.05, 0.285), 0.046, 0.04], [Vector3(0, -0.08, 0.275), 0.042, 0.034], [Vector3(0, -0.2, 0.25), 0.024, 0.02], [Vector3(0, -0.26, 0.235), 0.006, 0.006]], 14, true, true, Vector3.UP)
		return _shell(_hairline, func(aa: float, t: float, w: float) -> float: return lerpf(0.012, 0.027, t) + 0.012 * smoothstep(1.0, 0.0, aa) * sin(t * PI) + _comb(w, t, 0.0045), 64, 12))

static func hat(style: String) -> Mesh:
	return _cached("hat_" + style, func() -> Mesh:
		if style == "beanie":
			var line := func(aa: float, _w: float) -> float: return lerpf(0.14, 0.05, smoothstep(0.6, 2.4, aa))
			return _shell(line, func(_a: float, t: float, w: float) -> float: return (0.032 if t < 0.3 else 0.019 + 0.024 * t) + 0.0016 * sin(w * 44.0), 176, 14, 0.15)
		if style == "helmet":
			var line4 := func(aa: float, _w: float) -> float: return lerpf(0.13, -0.09, smoothstep(0.75, 1.3, aa))
			return _shell(line4, func(_a: float, t: float, _w: float) -> float: return 0.036 + 0.008 * t, 36, 10, 0.1)
		if style == "flatcap":
			# wide soft crown that hangs over the forehead
			return _paint(tube([[0.128, 0.168, 0.176], [0.112, 0.19, 0.204, 0, -0.012], [0.13, 0.214, 0.24, 0, -0.022], [0.175, 0.232, 0.264, 0, -0.022], [0.222, 0.228, 0.258, 0, -0.012],
				[0.258, 0.196, 0.22, 0, 0.0], [0.281, 0.138, 0.155, 0, 0.012], [0.292, 0.06, 0.068, 0, 0.018], [0.294, 0.01, 0.01, 0, 0.018]], 40),
				func(p: Vector3, n: Vector3) -> float: return 1.0 - 0.45 * smoothstep(0.17, 0.115, p.y) - 0.2 * smoothstep(0.0, -0.8, n.y))
		var line3 := func(aa: float, _w: float) -> float: return lerpf(0.15, 0.10, smoothstep(0.6, 2.4, aa))
		return _shell(line3, func(_a: float, t: float, w: float) -> float:
			var seam := smoothstep(0.05, 0.0, absf(wrapf(w * 3.0 / PI, -0.5, 0.5))) * 0.0022
			return 0.017 + 0.017 * t - seam, 96, 12, 0.12))

## Parts of a peaked police cap: "band", "trim", wide flat "crown".
static func peaked(part: String) -> Mesh:
	return _cached("peaked_" + part, func() -> Mesh:
		match part:
			"band":
				return tube([[0.13, 0.172, 0.18], [0.135, 0.193, 0.2], [0.205, 0.19, 0.198], [0.21, 0.17, 0.18]], 26)
			"trim":
				return tube([[0.2, 0.18, 0.19], [0.202, 0.196, 0.204], [0.214, 0.196, 0.204], [0.216, 0.18, 0.19]], 26)
		return tube([[0.212, 0.185, 0.193], [0.25, 0.225, 0.236, 0, -0.008], [0.275, 0.236, 0.248, 0, -0.012], [0.292, 0.222, 0.234, 0, -0.012], [0.302, 0.15, 0.16, 0, -0.01], [0.304, 0.05, 0.05]], 26))

## Curved cap visor.
static func visor() -> Mesh:
	return _cached("visor", func() -> Mesh:
		var rows: Array = [[], [], [], [], [], []]
		for i in 25:
			var a := lerpf(-1.05, 1.05, i / 24.0)
			var reach := 0.118 * pow(maxf(cos(a * 1.42), 0.0), 0.5) + 0.004
			var inn := _on(HEAD, a, 0.152, 0.008)
			var mid := inn + Vector3(sin(a) * reach * 0.25, -0.007 - 0.012 * a * a, -reach * 0.55)
			var out := inn + Vector3(sin(a) * reach * 0.4, -0.026 - 0.034 * a * a, -reach)
			rows[0].append(inn + Vector3(0, -0.005, 0))
			rows[1].append(mid + Vector3(0, -0.005, 0))
			rows[2].append(out + Vector3(0, -0.004, 0))
			rows[3].append(out + Vector3(0, 0.003, 0))
			rows[4].append(mid + Vector3(0, 0.005, 0))
			rows[5].append(inn + Vector3(0, 0.007, 0))
		return _paint(grid(rows), func(_p: Vector3, n: Vector3) -> float: return 1.0 - 0.45 * smoothstep(0.1, -0.7, n.y)))

## Superellipse outline for glasses; pow 2 = round, 5 = nearly square.
static func _lens_ring(rx: float, ry: float, pw: float, n: int) -> Array:
	var out: Array = []
	for i in n:
		var a := TAU * i / n
		out.append(Vector3(signf(cos(a)) * pow(absf(cos(a)), 2.0 / pw) * rx, signf(sin(a)) * pow(absf(sin(a)), 2.0 / pw) * ry, 0))
	return out

static func rim(rx: float, ry: float, pw: float, r: float) -> Mesh:
	return _cached("rim%.3f_%.3f_%.1f" % [rx, ry, pw], func() -> Mesh: return loop(_lens_ring(rx, ry, pw, 40), r))

static func lens(rx: float, ry: float, pw: float) -> Mesh:
	return _cached("lens%.3f_%.3f_%.1f" % [rx, ry, pw], func() -> Mesh:
		var o := _lens_ring(rx, ry, pw, 40)
		o.append(o[0])
		var rows: Array = []
		for k in [[1.0, 0.006], [1.0, -0.002], [0.93, -0.007], [0.6, -0.0095], [0.001, -0.0105]]:
			var row: Array = []
			for p in o:
				row.append((p as Vector3) * float(k[0]) + Vector3(0, 0, k[1]))
			rows.append(row)
		return grid(rows))

## Band around the head between two heights (headband, bandana).
static func band(y0: float, y1: float, off: float) -> Mesh:
	return _cached("band%.2f_%.2f" % [y0, y1], func() -> Mesh:
		var rows: Array = []
		for r in 8:
			var y := lerpf(y0, y1, clampf((r - 1) / 5.0, 0.0, 1.0))
			var row: Array = []
			for i in SEG + 1:
				row.append(_on(HEAD, TAU * i / SEG, y, 0.0 if r == 0 or r == 7 else off))
			rows.append(row)
		return grid(rows))

# ----------------------------------------------------------------------- body
## Small folds where cloth bunches up above the belt.
static func _fold(a: float, y: float) -> float:
	return 0.0045 * sin(a * 3.0 + y * 46.0) * sin(a * 2.0 - y * 23.0 + 0.7) * smoothstep(1.24, 0.98, y)

static func _chest_shade(p: Vector3, n: Vector3) -> float:
	# armpits, under the chest and along the belt
	return 1.0 - 0.4 * smoothstep(0.1, 0.155, absf(p.x)) * smoothstep(1.43, 1.33, p.y) * smoothstep(1.02, 1.2, p.y) - 0.28 * smoothstep(0.985, 0.92, p.y) - 0.12 * smoothstep(0.2, -0.5, n.y)

static func torso() -> Mesh:
	return _cached("torso", func() -> Mesh:
		var rows: Array = []
		for r in 27:
			var y := lerpf(0.90, 1.505, r / 26.0)
			var row: Array = []
			for i in SEG + 1:
				var a := TAU * i / SEG
				row.append(_on(TORSO, a, y, _fold(a, y)))
			rows.append(row)
		return _paint(grid(rows), _chest_shade))

## Ring around the chest between two heights (reflective stripes, hems).
static func torso_band(y0: float, y1: float, off: float) -> Mesh:
	return _cached("tband%.3f_%.3f_%.3f" % [y0, y1, off], func() -> Mesh:
		var rings: Array = []
		for r in 6:
			var y := lerpf(y0, y1, clampf((r - 1) / 3.0, 0.0, 1.0))
			var p := _profile(TORSO, y)
			var o := off if r > 0 and r < 5 else 0.0
			rings.append([y, p.x + o, p.y + o])
		return _paint(tube(rings, SEG), _chest_shade))

## Open jacket or vest: cloth shell around the torso with a gap in front.
static func coat(gap: float, y0: float, y1: float, off: float) -> Mesh:
	return _cached("coat%.2f_%.2f_%.2f_%.3f" % [gap, y0, y1, off], func() -> Mesh:
		var rows: Array = []
		for r in 20:
			var t := clampf((r - 1) / 17.0, 0.0, 1.0)
			var y := lerpf(y0, y1, t)
			var o := 0.0 if r == 0 or r == 19 else off * lerpf(1.45, 1.0, t)
			var row: Array = []
			for i in 41:
				var a := lerpf(gap, TAU - gap, clampf((i - 1) / 38.0, 0.0, 1.0))
				row.append(_on(TORSO, a, y, 0.0 if i == 0 or i == 40 else o + _fold(a, y) * 1.2))
			rows.append(row)
		return _paint(grid(rows), _chest_shade))

## Collar round the neck: stands up inside and folds outwards. gap = half
## opening angle in front, h = height, spread = how far the flap falls.
static func collar(gap: float, h: float, spread: float, off: float = 0.0) -> Mesh:
	return _cached("collar%.2f_%.3f_%.3f_%.3f" % [gap, h, spread, off], func() -> Mesh:
		var rows: Array = [[], [], [], [], [], []]
		for i in 33:
			var a := lerpf(gap, TAU - gap, i / 32.0)
			var front := 0.5 + 0.5 * cos(a)       # 1 in front, 0 behind
			var d := Vector3(sin(a), 0, -cos(a))
			var base := 1.487 - 0.035 * front
			var r := 0.076 + off + 0.01 * front
			rows[0].append(d * r + Vector3(0, base, 0))
			rows[1].append(d * (r + 0.004) + Vector3(0, base + h - 0.006 * front, 0))
			rows[2].append(d * (r + 0.011) + Vector3(0, base + h + 0.003 - 0.006 * front, 0))
			rows[3].append(d * (r + 0.02) + Vector3(0, base + h * 0.72, 0))
			rows[4].append(d * (r + 0.02 + spread) + Vector3(0, base + h * 0.35 - spread * lerpf(0.55, 1.25, front), 0))
			rows[5].append(d * (r + 0.014 + spread * 0.9) + Vector3(0, base + h * 0.35 - spread * lerpf(0.6, 1.3, front), 0))
		return _paint(grid(rows, true), func(p: Vector3, _n: Vector3) -> float: return 0.72 + 0.28 * smoothstep(0.075, 0.1, Vector2(p.x, p.z).length() - off)))

## Leg pieces along one path from hip to ankle. "thigh" and "shin" overlap
## at the knee so it can bend.
static func leg(side: float, part: String, grow: float = 0.0) -> Mesh:
	return _cached("leg%d_%s_%.3f" % [int(side), part, grow], func() -> Mesh:
		var x := side * 0.076
		var pts: Array
		if part == "thigh":
			pts = [[Vector3(x, 0.455, -0.008), 0.054, 0.06], [Vector3(x, 0.52, -0.01), 0.059, 0.067], [Vector3(x, 0.65, -0.004), 0.068, 0.078], [Vector3(x, 0.78, 0), 0.074, 0.088], [Vector3(side * 0.074, 0.88, 0), 0.07, 0.092]]
		else:
			pts = [[Vector3(x, 0.075, 0.008), 0.053, 0.06], [Vector3(x, 0.1, 0.008), 0.049, 0.056], [Vector3(x, 0.2, 0.01), 0.049, 0.057], [Vector3(x, 0.32, 0.007), 0.054, 0.063], [Vector3(x, 0.42, -0.004), 0.055, 0.061], [Vector3(x, 0.465, -0.008), 0.055, 0.061]]
		var fine: Array = []
		for i in 13:
			var p := _curve(pts, i / 12.0)
			var y: float = (p[0] as Vector3).y
			var w := 0.0025 * sin(y * 95.0) * (smoothstep(0.24, 0.1, y) + smoothstep(0.09, 0.03, absf(y - 0.46)))
			fine.append([p[0], p[1] + grow + w, p[2] + grow + w])
		return _paint(sweep(fine, 18, part == "thigh", true), func(p: Vector3, n: Vector3) -> float:
			return 1.0 - 0.36 * smoothstep(0.1, 1.0, -n.x * side) * smoothstep(0.05, 0.6, p.y) - 0.15 * smoothstep(0.16, 0.07, p.y)))

## Bare shin with sock, for people in shorts.
static func bare_shin(side: float) -> Mesh:
	return _cached("shin%d" % int(side), func() -> Mesh:
		var x := side * 0.076
		return sweep([[Vector3(x, 0.07, 0.01), 0.031, 0.034], [Vector3(x, 0.16, 0.012), 0.033, 0.037], [Vector3(x, 0.3, 0.012), 0.043, 0.049], [Vector3(x, 0.4, 0.0), 0.041, 0.045], [Vector3(x, 0.47, -0.006), 0.043, 0.047]], 14))

static func hips() -> Mesh:
	return _cached("hips", func() -> Mesh:
		var rings: Array = []
		for i in 9:
			var y := lerpf(0.80, 0.965, i / 8.0)
			var p := _profile(HIPS, y)
			rings.append([y, p.x, p.y])
		return _paint(tube(rings, SEG), func(p: Vector3, _n: Vector3) -> float: return 1.0 - 0.4 * smoothstep(0.86, 0.8, p.y)))

static func belt() -> Mesh:
	return _cached("belt", func() -> Mesh:
		return tube([[0.938, 0.143, 0.102], [0.942, 0.148, 0.108], [0.976, 0.146, 0.106], [0.98, 0.141, 0.101]], SEG))

## Shoe outline seen from above; a = 0 is the toe.
static func _sole(a: float, grow: float) -> Vector3:
	return Vector3(sin(a) * (0.05 + grow) * (1.0 + 0.16 * cos(a)), 0, -0.032 - cos(a) * (0.122 + grow))

static func _shoe_top(a: float, t: float) -> Vector3:
	var base := _sole(a, 0.0)
	var ankle := Vector3(sin(a) * 0.043, 0, 0.022 - cos(a) * 0.05)
	var k := pow(t, 1.7)
	var side := 1.0 + 0.07 * sin(t * PI)
	return Vector3(lerpf(base.x, ankle.x, k) * side, lerpf(-0.02, 0.066, t), lerpf(base.z, ankle.z, k))

## "sole", "upper", "laces", or "" for all of it in one piece. The origin
## sits 4 cm above the ground.
static func shoe(part: String = "") -> Mesh:
	return _cached("shoe_" + part, func() -> Mesh:
		match part:
			"sole":
				var rows: Array = []
				for k in [[-0.8, -0.04], [0.002, -0.04], [0.005, -0.032], [0.005, -0.018], [0.0, -0.014], [-0.012, -0.013]]:
					var row: Array = []
					for i in 29:
						var g: float = k[0]
						var v := _sole(TAU * i / 28.0, maxf(g, -0.049))
						row.append(Vector3(v.x, float(k[1]) + 0.005 * smoothstep(-0.1, -0.155, v.z), v.z))
					rows.append(row)
				return grid(rows)
			"upper":
				var rows: Array = []
				for r in 12:
					var row: Array = []
					for i in 29:
						var p := _shoe_top(TAU * i / 28.0, minf(r / 10.0, 1.0))
						row.append(p if r < 11 else p * Vector3(0.7, 1, 0.8))
					rows.append(row)
				return _paint(grid(rows), func(p: Vector3, _n: Vector3) -> float: return 0.75 + 0.25 * smoothstep(-0.02, 0.01, p.y))
			"laces":
				var parts: Array = []
				for t in [0.4, 0.53, 0.66, 0.79]:
					var l := _shoe_top(-0.42, t)
					var m := _shoe_top(0.0, t)
					var r := _shoe_top(0.42, t)
					var up := Vector3(0, 0.003, -0.002)
					parts.append(sweep([[l + up, 0.0035, 0.0035], [m + up, 0.0035, 0.0035], [r + up, 0.0035, 0.0035]], 6, true, true, Vector3.UP))
				return _join(parts)
		return _join([shoe("sole"), shoe("upper")]))

const ARM := [[Vector3(0.262, 0.87, -0.035), 0.029, 0.031], [Vector3(0.249, 1.01, -0.02), 0.036, 0.038], [Vector3(0.229, 1.15, -0.002), 0.038, 0.041],
	[Vector3(0.209, 1.28, 0.0), 0.043, 0.048], [Vector3(0.182, 1.38, 0.0), 0.05, 0.056], [Vector3(0.137, 1.436, 0.0), 0.05, 0.058], [Vector3(0.09, 1.452, 0.0), 0.038, 0.052]]
## Elbow position along ARM (0 = wrist, 1 = shoulder).
const ELBOW := 0.333

## Arm from wrist (0) to shoulder (1), hanging slightly out. grow widens it
## for sleeves.
static func arm(side: float, t0: float, t1: float, grow: float, round_ends: bool = true) -> Mesh:
	return _cached("arm%d_%.3f_%.3f_%.3f_%s" % [int(side), t0, t1, grow, round_ends], func() -> Mesh:
		var pts: Array = []
		var n := clampi(int((t1 - t0) * 20.0), 3, 16)
		for i in n + 1:
			var t := lerpf(t0, t1, i / float(n))
			var p := _curve(ARM, t)
			var c: Vector3 = p[0]
			var w := 0.0022 * sin(t * 70.0) * smoothstep(0.12, 0.0, absf(t - ELBOW)) if grow > 0.0 else 0.0
			pts.append([Vector3(c.x * side, c.y, c.z), p[1] + grow + w, p[2] + grow + w])
		return _paint(sweep(pts, 16, round_ends, true), func(p: Vector3, nn: Vector3) -> float:
			return 1.0 - 0.34 * smoothstep(0.2, 1.0, -nn.x * side) * smoothstep(1.0, 1.25, p.y) - 0.12 * smoothstep(0.2, -0.8, nn.y)))

## Palm, four slightly curled fingers and the thumb.
static func hand(side: float) -> Mesh:
	return _cached("hand%d" % int(side), func() -> Mesh:
		var s := func(x: float, y: float, z: float) -> Vector3: return Vector3(x * side, y, z)
		var parts: Array = [sweep([[s.call(0.262, 0.885, -0.034), 0.026, 0.028], [s.call(0.265, 0.855, -0.036), 0.021, 0.03], [s.call(0.268, 0.825, -0.039), 0.0195, 0.037], [s.call(0.269, 0.79, -0.04), 0.0165, 0.038]], 14)]
		for f in [[-0.067, 0.066], [-0.049, 0.076], [-0.031, 0.072], [-0.0145, 0.056]]:
			var z: float = f[0]
			var l: float = f[1]
			parts.append(sweep([[s.call(0.269, 0.8, z), 0.0112, 0.0102], [s.call(0.268, 0.79 - l * 0.45, z), 0.0108, 0.0098], [s.call(0.26, 0.79 - l * 0.8, z), 0.01, 0.0092], [s.call(0.25, 0.79 - l, z), 0.0085, 0.008]], 9))
		parts.append(sweep([[s.call(0.264, 0.85, -0.055), 0.0145, 0.016], [s.call(0.26, 0.822, -0.08), 0.0125, 0.013], [s.call(0.256, 0.795, -0.09), 0.0105, 0.0105]], 10))
		return _paint(_join(parts), func(p: Vector3, _n: Vector3) -> float: return 1.0 - 0.15 * smoothstep(0.8, 0.74, p.y)))

static func neck() -> Mesh:
	return _cached("neck", func() -> Mesh:
		return _paint(tube([[1.45, 0.078, 0.07], [1.5, 0.068, 0.066], [1.54, 0.064, 0.063, 0, -0.005], [1.58, 0.066, 0.066, 0, -0.009], [1.63, 0.075, 0.077, 0, -0.012]], 24),
			func(p: Vector3, _n: Vector3) -> float: return 1.0 - 0.42 * smoothstep(1.52, 1.6, p.y)))
