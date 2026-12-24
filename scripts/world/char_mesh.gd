class_name CharMesh
extends RefCounted
## Procedural body-part meshes for Character: smooth lofted shapes instead of
## stacked primitives. Face details (brows, mouth, beard, wrinkles, eye
## shadow) are thin patches that follow the head surface, so they read as
## painted on. Meshes hold shape only (colour comes from the material), which
## lets every person share the same cached meshes. Faces -Z.

const SEG := 22
## Head outline from chin to crown: [y, half width, half depth].
const HEAD := [
	[-0.262, 0.0, 0.0], [-0.255, 0.052, 0.056], [-0.235, 0.088, 0.094], [-0.20, 0.116, 0.122],
	[-0.15, 0.137, 0.143], [-0.09, 0.153, 0.159], [-0.02, 0.167, 0.173], [0.06, 0.178, 0.184],
	[0.13, 0.177, 0.184], [0.18, 0.164, 0.172], [0.22, 0.139, 0.147], [0.245, 0.106, 0.113],
	[0.262, 0.06, 0.065], [0.268, 0.0, 0.0]]
const EYE_X := 0.073
const EYE_Y := 0.045
const EYE_Z := -0.138
const EYE_R := 0.057
const TORSO := [
	[0.90, 0.132, 0.092], [1.00, 0.131, 0.09], [1.12, 0.137, 0.094], [1.25, 0.15, 0.1],
	[1.36, 0.165, 0.102], [1.43, 0.163, 0.095], [1.475, 0.128, 0.082], [1.505, 0.084, 0.078], [1.518, 0.074, 0.073]]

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
		return grid(rows))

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
	for i in 6:
		var t := i / 5.0          # inner end -> outer end
		var mid := 0.122 + 0.011 * sin(t * PI * 0.8) - 0.006 * t
		var hh := lerpf(0.0145, 0.0095, t)
		cols.append([side * lerpf(0.024, 0.13, t), mid - hh, mid + hh])
	if side < 0.0:
		cols.reverse()
	return strip("brow%d" % int(side), cols, 0.011)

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
			cols.append(Color(1, 1, 1, pow(1.0 - t, 1.4) * 0.8))
		return grid(rows, true, true, cols))

## Eyelid shell over the eyeball, opening like a visor. from/to: angle in
## front (0 = straight ahead, + = up).
static func lid(from_deg: float, to_deg: float) -> Mesh:
	return _cached("lid%d_%d" % [int(from_deg), int(to_deg)], func() -> Mesh:
		var r := EYE_R + 0.0035
		var rows: Array = []
		for k in 9:
			# last/first row folds in to give the lid an edge
			var ph := deg_to_rad(lerpf(from_deg, to_deg, clampf((k - 1) / 6.0, 0.0, 1.0)))
			var rr := r - 0.006 if k == 0 or k == 8 else r
			var row: Array = []
			for i in 17:
				var th := PI - PI * i / 16.0
				row.append(Vector3(cos(th) * rr, sin(th) * sin(ph) * rr, -sin(th) * cos(ph) * rr))
			rows.append(row)
		return grid(rows))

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
## Shell over the skull. line: Callable(angle 0..PI) -> lower edge height;
## off: Callable(angle, t 0..1 up) -> distance from the skin.
static func _shell(line: Callable, off: Callable, seg: int, rings: int, smooth: bool) -> Mesh:
	var rows: Array = []
	for r in rings + 2:
		var row: Array = []
		for i in seg + 1:
			var a := TAU * i / seg
			var aa := absf(wrapf(a, -PI, PI))
			var y0: float = line.call(aa)
			var t := clampf((r - 1) / float(rings), 0.0, 1.0)
			var y := lerpf(y0, 0.267, sin(t * PI / 2))
			var o: float = 0.0 if r == 0 else off.call(aa, t)
			var p := _on(HEAD, a, y, o)
			p.y += o * t * t * 1.1
			row.append(p)
		rows.append(row)
	return grid(rows, false, smooth)

static func _hairline(aa: float) -> float:
	# front fringe, dip at the sideburns, low at the nape
	var y := lerpf(0.172, 0.15, smoothstep(0.0, 0.7, aa))
	y = lerpf(y, 0.0, smoothstep(0.85, 1.25, aa))
	y = lerpf(y, 0.06, smoothstep(1.35, 1.6, aa))
	return lerpf(y, -0.12, smoothstep(1.7, 2.3, aa))

static func hair(style: String) -> Mesh:
	return _cached("hair_" + style, func() -> Mesh:
		match style:
			"long":
				var line := func(aa: float) -> float: return lerpf(0.165, -0.25, smoothstep(0.75, 1.15, aa))
				var off := func(aa: float, t: float) -> float: return lerpf(0.045 * smoothstep(0.8, 1.6, aa) + 0.014, 0.026, t)
				return _shell(line, off, 20, 7, false)
			"under":   # what shows below a hat
				var line2 := func(aa: float) -> float: return minf(_hairline(aa), 0.158)
				return _shell(line2, func(_a: float, _t: float) -> float: return 0.008, 24, 5, false)
			"curly":
				return _shell(_hairline, func(aa: float, t: float) -> float: return 0.03 + 0.012 * sin(aa * 9.0 + t * 7.0), 18, 6, false)
		return _shell(_hairline, func(aa: float, t: float) -> float: return lerpf(0.011, 0.024, t) + 0.004 * sin(aa * 5.0), 24, 5, false))

static func hat(style: String) -> Mesh:
	return _cached("hat_" + style, func() -> Mesh:
		if style == "beanie":
			var line := func(aa: float) -> float: return lerpf(0.14, 0.05, smoothstep(0.6, 2.4, aa))
			return _shell(line, func(_a: float, t: float) -> float: return 0.026 if t < 0.25 else 0.018 + 0.02 * t, 20, 7, true)
		if style == "helmet":
			var line4 := func(aa: float) -> float: return lerpf(0.13, -0.09, smoothstep(0.75, 1.3, aa))
			return _shell(line4, func(_a: float, t: float) -> float: return 0.036 + 0.008 * t, 24, 7, true)
		var line3 := func(aa: float) -> float: return lerpf(0.15, 0.10, smoothstep(0.6, 2.4, aa))
		return _shell(line3, func(_a: float, t: float) -> float: return 0.016 + 0.014 * t, 20, 6, true))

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
		var rows: Array = [[], [], [], []]
		for i in 13:
			var a := lerpf(-1.05, 1.05, i / 12.0)
			var reach := 0.1 * pow(cos(a * 1.35), 0.6) if absf(a) < 1.05 else 0.02
			var inn := _on(HEAD, a, 0.155, 0.008)
			var out := inn + Vector3(sin(a) * reach * 0.5, -0.024 - 0.02 * absf(a), -reach)
			rows[0].append(inn + Vector3(0, -0.006, 0))
			rows[1].append(out + Vector3(0, -0.005, 0))
			rows[2].append(out + Vector3(0, 0.004, 0))
			rows[3].append(inn + Vector3(0, 0.006, 0))
		return grid(rows, false, false))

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
static func torso() -> Mesh:
	return _cached("torso", func() -> Mesh: return tube(TORSO, 18))

## Ring around the chest between two heights (reflective stripes).
static func torso_band(y0: float, y1: float, off: float) -> Mesh:
	return _cached("tband%.2f_%.2f" % [y0, y1], func() -> Mesh:
		var rings: Array = []
		for r in 4:
			var y := y0 if r < 2 else y1
			var p := _profile(TORSO, y)
			var o := off if r in [1, 2] else 0.0
			rings.append([y, p.x + o, p.y + o])
		return tube(rings, 24))

## Open jacket or vest: cloth shell around the torso with a gap in front.
static func coat(gap: float, y0: float, y1: float, off: float) -> Mesh:
	return _cached("coat%.2f_%.2f_%.2f" % [gap, y0, y1], func() -> Mesh:
		var rows: Array = []
		for r in 12:
			var t := clampf((r - 1) / 9.0, 0.0, 1.0)
			var y := lerpf(y0, y1, t)
			var o := 0.0 if r == 0 or r == 11 else off * lerpf(1.5, 1.0, t)
			var row: Array = []
			for i in 25:
				var a := lerpf(gap, TAU - gap, clampf((i - 1) / 22.0, 0.0, 1.0))
				row.append(_on(TORSO, a, y, 0.0 if i == 0 or i == 24 else o))
			rows.append(row)
		return grid(rows))

## Leg, centred on its own origin so the sitting pose can bend it.
static func leg() -> Mesh:
	return _cached("leg", func() -> Mesh:
		return tube([[-0.405, 0.044, 0.05, 0, 0.01], [-0.39, 0.05, 0.056, 0, 0.01], [-0.2, 0.053, 0.06, 0, 0.012],
			[0.0, 0.056, 0.062], [0.2, 0.068, 0.076], [0.38, 0.076, 0.088], [0.46, 0.07, 0.086]], 12))

static func hips() -> Mesh:
	return _cached("hips", func() -> Mesh:
		return tube([[0.80, 0.09, 0.07], [0.83, 0.135, 0.092], [0.89, 0.143, 0.1], [0.96, 0.138, 0.097]], 18))

static func belt() -> Mesh:
	return _cached("belt", func() -> Mesh:
		return tube([[0.945, 0.141, 0.1], [0.95, 0.144, 0.103], [0.98, 0.143, 0.102], [0.985, 0.139, 0.098]], 18))

static func shoe() -> Mesh:
	return _cached("shoe", func() -> Mesh:
		return tube([[-0.04, 0.05, 0.115, 0, -0.03], [-0.025, 0.056, 0.125, 0, -0.03], [0.0, 0.054, 0.115, 0, -0.025],
			[0.025, 0.048, 0.08, 0, 0.0], [0.06, 0.044, 0.055, 0, 0.015]], 12))

## Arm from wrist to shoulder, hanging slightly out. t0..t1 selects a part
## (1 = shoulder), grow widens it for sleeves.
static func arm(side: float, t0: float, t1: float, grow: float) -> Mesh:
	return _cached("arm%d_%.2f_%.2f" % [int(side), t0, t1], func() -> Mesh:
		var rings: Array = []
		for i in 10:
			var t := lerpf(t0, t1, i / 9.0)
			var y := lerpf(0.87, 1.455, t)
			var x := side * (0.262 - 0.118 * pow(t, 1.7))
			var rad := lerpf(0.03, 0.052, smoothstep(0.0, 0.9, t)) + grow
			if t > 0.9:
				rad *= lerpf(1.0, 0.72, (t - 0.9) / 0.1)
			rings.append([y, rad, rad * 1.1, x, -0.03 * (1.0 - t)])
		return tube(rings, 12))

static func hand(side: float) -> Mesh:
	return _cached("hand%d" % int(side), func() -> Mesh:
		return tube([[0.735, 0.012, 0.022, side * 0.272, -0.045], [0.755, 0.019, 0.034, side * 0.273, -0.042],
			[0.80, 0.023, 0.042, side * 0.27, -0.036], [0.845, 0.022, 0.034, side * 0.266, -0.032], [0.89, 0.025, 0.027, side * 0.262, -0.03]], 10))

static func thumb(side: float) -> Mesh:
	return _cached("thumb%d" % int(side), func() -> Mesh:
		return tube([[0.765, 0.01, 0.011, side * 0.262, -0.09], [0.79, 0.013, 0.014, side * 0.262, -0.084], [0.83, 0.013, 0.018, side * 0.263, -0.06]], 8))

static func neck() -> Mesh:
	return _cached("neck", func() -> Mesh:
		return tube([[1.46, 0.066, 0.064], [1.53, 0.063, 0.062, 0, -0.005], [1.62, 0.068, 0.07, 0, -0.012]], 14))
