class_name City
extends Node3D
## Builds everything of the town that comes from CityPlan: ground, coast and
## sea, streets with pavements, bridges, lamps and street furniture. The
## buildings and plants are added by CityBuildings and Greenery through the
## same Batch.

const GRID := 8.0
const LAMP_POOL := 12
const SEA_Y := -0.9

var world: World
var plan: CityPlan
var batch := Batch.new()
var lamp_points: PackedVector3Array = PackedVector3Array()
var _pool: Array = []
var _pool_t := 1.0
var night := false
var _asphalt: Array = []      # polygons of all asphalt
var buildings: CityBuildings
var greenery: Greenery

func build(p_world: World) -> void:
	world = p_world
	plan = CityPlan.shared()
	for s in plan.segs:
		_asphalt.append(CityPlan.seg_poly(s["a"], s["b"], s["w"]))
	_ground()
	_coast()
	_streets()
	_bridges()
	_lamps()
	buildings = CityBuildings.new()
	buildings.build(self)
	greenery = Greenery.new()
	greenery.build(self)
	for i in LAMP_POOL:
		var l := OmniLight3D.new()
		l.light_color = Color(1.0, 0.76, 0.48)
		l.light_energy = 4.5
		l.omni_range = 15.0
		l.visible = false
		add_child(l)
		_pool.append(l)

## Call once everything has been added to the batch.
func finish() -> void:
	batch.commit(self)

## Only the closest lamps carry a real light.
func update(delta: float, eye: Vector3, is_night: bool) -> void:
	_pool_t += delta
	if _pool_t < 0.35 and is_night == night:
		return
	_pool_t = 0.0
	night = is_night
	if not night:
		for l in _pool:
			(l as OmniLight3D).visible = false
		return
	var near: Array = []
	for p in lamp_points:
		var d := p.distance_squared_to(eye)
		if d < 4900.0:
			near.append([d, p])
	near.sort_custom(func(a: Array, b: Array) -> bool: return a[0] < b[0])
	for i in _pool.size():
		var l: OmniLight3D = _pool[i]
		l.visible = i < near.size()
		if l.visible:
			l.position = near[i][1]

static func v3(p: Vector2, y: float = 0.0) -> Vector3:
	return Vector3(p.x, y, p.y)

# ------------------------------------------------------------------ ground
const GRASS_A := Color(0.2, 0.34, 0.13)
const GRASS_B := Color(0.29, 0.41, 0.16)
const SAND := Color(0.68, 0.58, 0.4)
const CONCRETE := Color(0.25, 0.25, 0.26)
const DIRT := Color(0.46, 0.38, 0.28)

func ground_color(p: Vector2) -> Color:
	if (plan.keep[0] as Rect2).has_point(p) or (plan.keep[2] as Rect2).has_point(p):
		return CONCRETE
	var k := 0.5 + 0.5 * sin(p.x * 0.07 + sin(p.y * 0.05) * 2.0) * cos(p.y * 0.06)
	var c := GRASS_A.lerp(GRASS_B, k)
	var cd := plan.coast_dist(p)
	var quay := absf(p.x - 60.0) < 9.0 or Rect2(14, 10, 48, 62).has_point(p)
	if cd < 9.0 and not quay:
		c = SAND.lerp(c, clampf((cd - 3.5) / 5.5, 0.0, 1.0))
	return c

func _ground() -> void:
	var cells: Dictionary = {}
	for id in plan.lands:
		var poly: PackedVector2Array = plan.lands[id]
		var r := Rect2(poly[0], Vector2.ZERO)
		for v in poly:
			r = r.expand(v)
		var x0 := floori(r.position.x / GRID)
		var z0 := floori(r.position.y / GRID)
		for i in range(x0, ceili(r.end.x / GRID)):
			for k in range(z0, ceili(r.end.y / GRID)):
				var cr := Rect2(i * GRID, k * GRID, GRID, GRID)
				var cp := CityPlan.rect_poly(cr)
				for piece in Geometry2D.intersect_polygons(cp, poly):
					var key := Vector2i(floori(i / 6.0), floori(k / 6.0))
					if not cells.has(key):
						cells[key] = []
					cells[key].append(piece)
	var cache: Dictionary = {}
	for key in cells:
		var st := SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		for piece in cells[key]:
			var idx := Geometry2D.triangulate_polygon(piece)
			for q in range(0, idx.size(), 3):
				_tri(st, piece[idx[q]], piece[idx[q + 1]], piece[idx[q + 2]], 0.0, func(p: Vector2) -> Color:
					var ck := Vector2i(roundi(p.x * 4), roundi(p.y * 4))
					if not cache.has(ck):
						cache[ck] = ground_color(p).srgb_to_linear()
					return cache[ck])
		_mesh(st, "ground").cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	# one invisible floor under everything
	var body := StaticBody3D.new()
	var cs := CollisionShape3D.new()
	var bs := BoxShape3D.new()
	bs.size = Vector3(900, 2, 900)
	cs.shape = bs
	body.add_child(cs)
	body.position = Vector3(30, -1.0, 0)
	add_child(body)
	# foot paths
	var ps := SurfaceTool.new()
	ps.begin(Mesh.PRIMITIVE_TRIANGLES)
	var dirt := func(p: Vector2) -> Color: return DIRT.srgb_to_linear()
	for path in plan.paths:
		var line := CityPlan.resample(path, 3.0)
		for i in line.size() - 1:
			_poly(ps, CityPlan.seg_poly(line[i], line[i + 1], 2.0 + 0.4 * sin(i * 1.7), 0.5), 0.012, dirt)
	_mesh(ps, "ground")

func _tri(st: SurfaceTool, a: Vector2, b: Vector2, c: Vector2, y: float, col: Variant) -> void:
	# clockwise seen from above is the front face in Godot
	var flip := (b - a).cross(c - a) < 0.0
	for p in ([a, c, b] if flip else [a, b, c]):
		st.set_normal(Vector3.UP)
		st.set_color(col.call(p) if col is Callable else col)
		st.add_vertex(Vector3(p.x, y, p.y))

func _poly(st: SurfaceTool, poly: PackedVector2Array, y: float, col: Variant = Color.WHITE) -> void:
	var idx := Geometry2D.triangulate_polygon(poly)
	for q in range(0, idx.size(), 3):
		_tri(st, poly[idx[q]], poly[idx[q + 1]], poly[idx[q + 2]], y, col)

func _mesh(st: SurfaceTool, mat: String) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = st.commit()
	mi.material_override = CityMats.get_mat(mat)
	add_child(mi)
	return mi

# ------------------------------------------------------------------ coast
func _coast() -> void:
	var sea := MeshInstance3D.new()
	var pm := PlaneMesh.new()
	pm.size = Vector2(1500, 1500)
	sea.mesh = pm
	sea.material_override = CityMats.get_mat("water")
	sea.position = Vector3(30, SEA_Y, 0)
	add_child(sea)
	var rng := RandomNumberGenerator.new()
	rng.seed = 31
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for id in plan.lands:
		var poly: PackedVector2Array = plan.lands[id]
		var ccw := not Geometry2D.is_polygon_clockwise(poly)
		for i in poly.size():
			var a := poly[i]
			var b := poly[(i + 1) % poly.size()]
			var out := (b - a).orthogonal().normalized() * (1.0 if ccw else -1.0)
			if Geometry2D.is_point_in_polygon((a + b) / 2.0 + out * 0.3, poly):
				out = -out
			var stone := _is_quay(a, b)
			var lean := 0.0 if stone else 3.0
			var top := (Color(0.42, 0.41, 0.4) if stone else SAND.darkened(0.1)).srgb_to_linear()
			var low := (Color(0.2, 0.2, 0.21) if stone else SAND.darkened(0.45)).srgb_to_linear()
			var q := [v3(a), v3(b), v3(b + out * lean, -2.2), v3(a + out * lean, -2.2)]
			var n := Vector3(out.x, 0.6 if not stone else 0.0, out.y).normalized()
			var c := [top, top, low, low]
			var face := ((q[2] - q[0]) as Vector3).cross(q[1] - q[0]).dot(n) > 0.0
			for k in ([0, 1, 2, 0, 2, 3] if face else [0, 2, 1, 0, 3, 2]):
				st.set_normal(n)
				st.set_color(c[k])
				st.add_vertex(q[k])
			# keep everybody on land, except where a bridge starts
			var line := CityPlan.resample(PackedVector2Array([a, b]), 2.0)
			for k in line.size() - 1:
				var m := (line[k] + line[k + 1]) / 2.0
				if plan.road_dist(m) < 0.2:
					continue
				var yaw := atan2(-(b - a).y, (b - a).x)
				var f := Transform3D(Basis(Vector3.UP, yaw), v3(m))
				batch.collide_box(f, Vector3(line[k].distance_to(line[k + 1]) + 0.1, 5.0, 0.3), Vector3(0, 2.5, 0))
				if stone:
					batch.box(f, Vector3(line[k].distance_to(line[k + 1]) + 0.02, 0.35, 0.45), Vector3(0, 0.1, 0), Color(0.5, 0.49, 0.47), "concrete")
					if k % 3 == 0:
						batch.shape("cyl", f, Vector3(0.09, 1.0, 0.09), Vector3(0, 0.75, 0), Color(0.18, 0.2, 0.22))
					for y in [0.7, 1.15]:
						batch.box(f, Vector3(line[k].distance_to(line[k + 1]) + 0.02, 0.05, 0.05), Vector3(0, y, 0), Color(0.18, 0.2, 0.22))
				elif rng.randf() < 0.45:
					var s := rng.randf_range(0.6, 2.2)
					batch.shape("ball", Transform3D(), Vector3(s, s * 0.7, s * 1.2), v3(m + out * rng.randf_range(0.2, 3.0), -0.35), Color(0.36, 0.35, 0.34).lightened(rng.randf() * 0.15), "concrete", Vector3(rng.randf(), rng.randf() * 6.0, 0))
	_mesh(st, "ground")
	# hills on the horizon across the water
	for i in 22:
		var ang := i * TAU / 22.0 + rng.randf() * 0.2
		var d := rng.randf_range(430, 560)
		var p := Vector3(30 + cos(ang) * d, -12, sin(ang) * d)
		var hill := MeshInstance3D.new()
		hill.mesh = Batch.mesh("ball")
		hill.material_override = Geo.mat(Color(0.16, 0.25, 0.2).lightened(rng.randf() * 0.08), 0.0, 1.0)
		hill.position = p
		hill.scale = Vector3(rng.randf_range(130, 230), rng.randf_range(50, 110), rng.randf_range(90, 150))
		hill.rotation.y = -ang + PI / 2
		hill.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(hill)

## Canal and harbour basin have stone quays; everything else is beach.
func _is_quay(a: Vector2, b: Vector2) -> bool:
	var m := (a + b) / 2.0
	return (absf(m.x - 60.0) < 3.5) or Rect2(14, 10, 46, 62).has_point(m)

# ------------------------------------------------------------------ streets
func _streets() -> void:
	var road := SurfaceTool.new()
	road.begin(Mesh.PRIMITIVE_TRIANGLES)
	var pave := SurfaceTool.new()
	pave.begin(Mesh.PRIMITIVE_TRIANGLES)
	for r in plan.roads:
		if r["core"]:
			continue
		var w: float = r["w"]
		var sw: float = r["sw"]
		var line := plan.full_line(r, false)
		var fine := CityPlan.resample(line, 24.0)
		for i in fine.size() - 1:
			_poly(road, CityPlan.seg_poly(fine[i], fine[i + 1], w), 0.02)
		for p in r["pts"]:
			_poly(road, _disc(p, w / 2.0), 0.02)
		# pavements: strips on both sides, cut where other streets pass
		var wl := plan.full_line(r, true)
		for side in [-1.0, 1.0]:
			var inner := CityPlan.offset_line(wl, side * w / 2.0)
			var outer := CityPlan.offset_line(wl, side * (w / 2.0 + sw))
			for i in wl.size() - 1:
				_pave_strip(pave, inner[i], inner[i + 1], outer[i + 1], outer[i], r)
		_markings(r)
	_mesh(road, "asphalt")
	_mesh(pave, "pave")

func _disc(c: Vector2, rad: float) -> PackedVector2Array:
	var out := PackedVector2Array()
	for i in 16:
		out.append(c + Vector2(cos(i * TAU / 16.0), sin(i * TAU / 16.0)) * rad)
	return out

func _pave_strip(st: SurfaceTool, a: Vector2, b: Vector2, c: Vector2, d: Vector2, r: Dictionary) -> void:
	var todo: Array = [PackedVector2Array([a, b, c, d])]
	for i in plan.segs.size():
		if is_same(plan.segs[i]["road"], r) and String(r["id"]) != "west":
			continue
		var next: Array = []
		for poly in todo:
			if not CityPlan.overlap(poly, _asphalt[i]) and (poly as PackedVector2Array).size() == 4:
				next.append(poly)
				continue
			for q in Geometry2D.clip_polygons(poly, _asphalt[i]):
				if not Geometry2D.is_polygon_clockwise(q):
					next.append(q)
				elif Geometry2D.triangulate_polygon(q).size() > 0:
					next.append(q)
		todo = next
	for poly in todo:
		_poly(st, poly, 0.07)
		# kerb
		for i in poly.size():
			var p: Vector2 = poly[i]
			var q: Vector2 = poly[(i + 1) % poly.size()]
			var n := Vector3(-(q - p).orthogonal().x, 0, -(q - p).orthogonal().y).normalized()
			var v := [v3(p, 0.07), v3(q, 0.07), v3(q, 0.0), v3(p, 0.0)]
			for k in [0, 1, 2, 0, 2, 3, 0, 2, 1, 0, 3, 2]:
				st.set_normal(n)
				st.set_color(Color.WHITE)
				st.add_vertex(v[k])

const LINE := Color(0.82, 0.78, 0.5)
const WHITE := Color(0.86, 0.86, 0.86)

## Dashed centre line and zebra crossings at the side streets.
func _markings(r: Dictionary) -> void:
	var w: float = r["w"]
	if w >= 6.0:
		var line := CityPlan.resample(r["pts"], 3.0)
		for i in range(0, line.size() - 1, 2):
			var m := (line[i] + line[i + 1]) / 2.0
			if plan.road_dist(m, true, r) < 1.0:
				continue
			var d := line[i + 1] - line[i]
			batch.box(Transform3D(Basis(Vector3.UP, atan2(-d.y, d.x)), v3(m, 0.028)), Vector3(1.9, 0.012, 0.16), Vector3.ZERO, LINE)
	# zebra: where this street's pavement line crosses another street
	for s in plan.segs:
		if is_same(s["road"], r) or String(s["road"]["name"]) == String(r["name"]):
			continue
		var wl := plan.full_line(r, true)
		for side in [-1.0, 1.0]:
			var off := CityPlan.offset_line(wl, side * (w / 2.0 + float(r["sw"]) / 2.0))
			for i in off.size() - 1:
				var hit: Variant = Geometry2D.segment_intersects_segment(off[i], off[i + 1], s["a"], s["b"])
				if hit == null:
					continue
				if String(s["road"]["id"]) == "main" and absf((hit as Vector2).x - 60.0) < 200.0 and absf((hit as Vector2).y) < 0.1 and (hit as Vector2).x > -52.0 and String(r["id"]) != "cut":
					continue
				var d := (off[i + 1] - off[i]).normalized()
				var f := Transform3D(Basis(Vector3.UP, atan2(-d.y, d.x)), v3(hit, 0.03))
				var sw := float(s["w"])
				var n := int(sw / 1.1)
				for k in n:
					batch.box(f, Vector3(0.55, 0.014, minf(2.2, float(r["sw"]) * 0.85)), Vector3((k - (n - 1) / 2.0) * (sw / n), 0, 0), WHITE)

# ------------------------------------------------------------------ bridges
func _bridges() -> void:
	for r in plan.roads:
		if r["core"]:
			continue
		var full: float = float(r["w"]) + 2.0 * float(r["sw"])
		var line := CityPlan.resample(r["pts"], 2.0)
		for i in line.size() - 1:
			var m := (line[i] + line[i + 1]) / 2.0
			if not plan.is_bridge(m) and not plan.is_bridge(line[i]) and not plan.is_bridge(line[i + 1]):
				continue
			var d := line[i + 1] - line[i]
			var f := Transform3D(Basis(Vector3.UP, atan2(-d.y, d.x)), v3(m))
			var l := d.length() + 0.02
			batch.box(f, Vector3(l, 0.5, full + 0.5), Vector3(0, -0.26, 0), Color(0.4, 0.4, 0.42), "concrete")
			for sz in [-1.0, 1.0]:
				var z: float = sz * (full / 2.0 + 0.05)
				batch.box(f, Vector3(l, 0.16, 0.22), Vector3(0, 1.05, z), Color(0.62, 0.3, 0.2))
				batch.box(f, Vector3(l, 0.06, 0.08), Vector3(0, 0.55, z), Color(0.5, 0.25, 0.18))
				batch.box(f, Vector3(0.18, 1.1, 0.18), Vector3(0, 0.5, z), Color(0.55, 0.27, 0.18))
				batch.collide_box(f, Vector3(l, 4.0, 0.25), Vector3(0, 2.0, z))
			if i % 8 == 0:
				for sz in [-1.0, 1.0]:
					batch.box(f, Vector3(1.2, 3.0, 1.2), Vector3(0, -1.9, sz * full * 0.32), Color(0.35, 0.35, 0.37))

# ------------------------------------------------------------------ lamps, furniture
func _lamps() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 77
	for r in plan.roads:
		if r["core"]:
			continue
		var w: float = r["w"]
		var line := CityPlan.resample(r["pts"], 1.0)
		var k := 0
		for i in range(7, line.size() - 4, 17):
			var side := 1.0 if k % 2 == 0 else -1.0
			k += 1
			var d := (line[i + 1] - line[i]).normalized()
			var n := d.orthogonal() * side
			var p := line[i] + n * (w / 2.0 + 0.45)
			if plan.road_dist(p, true, r) < 0.6 or plan.in_keep(p):
				continue
			var f := Transform3D(Basis(Vector3.UP, atan2(n.x, n.y)), v3(p))  # +Z away from the street
			var post := Color(0.13, 0.16, 0.17)
			batch.shape("cyl", f, Vector3(0.3, 0.5, 0.3), Vector3(0, 0.25, 0), post)
			batch.shape("cyl", f, Vector3(0.13, 4.8, 0.13), Vector3(0, 2.4, 0), post)
			batch.box(f, Vector3(0.09, 0.09, 1.3), Vector3(0, 4.75, -0.6), post)
			batch.box(f, Vector3(0.34, 0.12, 0.7), Vector3(0, 4.7, -1.2), post)
			batch.box(f, Vector3(0.26, 0.05, 0.6), Vector3(0, 4.62, -1.2), Color(1.0, 0.82, 0.55), "neon")
			batch.collide_cyl(v3(p), 0.12, 4.0)
			lamp_points.append(f * Vector3(0, 4.4, -1.2))
			_furniture(r, line[mini(i + 6, line.size() - 1)], d, side, rng)

func _furniture(r: Dictionary, c: Vector2, d: Vector2, side: float, rng: RandomNumberGenerator) -> void:
	if float(r["sw"]) < 2.4:
		return
	var n := d.orthogonal() * side
	var p := c + n * (float(r["w"]) / 2.0 + 0.55)
	if plan.road_dist(p, true, r) < 1.2 or plan.in_keep(p) or plan.is_bridge(p):
		return
	var f := Transform3D(Basis(Vector3.UP, atan2(n.x, n.y)), v3(p, 0.07))
	match rng.randi_range(0, 6):
		0, 1:  # bench facing the pavement
			batch.box(f, Vector3(1.8, 0.07, 0.45), Vector3(0, 0.45, 0), Color(0.5, 0.34, 0.2), "wood", true)
			batch.box(f, Vector3(1.8, 0.45, 0.06), Vector3(0, 0.75, -0.24), Color(0.5, 0.34, 0.2))
			for x in [-0.7, 0.7]:
				batch.box(f, Vector3(0.07, 0.45, 0.42), Vector3(x, 0.22, 0), Color(0.12, 0.13, 0.14))
		2:  # bin
			batch.shape("cyl", f, Vector3(0.5, 0.85, 0.5), Vector3(0, 0.43, 0), Color(0.15, 0.32, 0.24))
			batch.shape("cyl", f, Vector3(0.54, 0.08, 0.54), Vector3(0, 0.88, 0), Color(0.08, 0.1, 0.1))
			batch.collide_cyl(v3(p), 0.25, 0.9)
		3:  # hydrant
			batch.shape("cyl", f, Vector3(0.26, 0.6, 0.26), Vector3(0, 0.3, 0), Color(0.82, 0.2, 0.14))
			batch.shape("ball", f, Vector3(0.3, 0.26, 0.3), Vector3(0, 0.62, 0), Color(0.82, 0.2, 0.14))
			batch.box(f, Vector3(0.44, 0.12, 0.12), Vector3(0, 0.42, 0), Color(0.75, 0.7, 0.3))
			batch.collide_cyl(v3(p), 0.18, 0.7)
		4:  # newspaper boxes
			for k in 2:
				batch.box(f, Vector3(0.5, 0.65, 0.45), Vector3(-0.3 + k * 0.6, 0.65, 0), [Color(0.15, 0.35, 0.7), Color(0.85, 0.6, 0.1)][k], "solid", true)
				batch.box(f, Vector3(0.38, 0.3, 0.02), Vector3(-0.3 + k * 0.6, 0.75, 0.23), Color(0.85, 0.85, 0.8))
				batch.box(f, Vector3(0.1, 0.35, 0.1), Vector3(-0.3 + k * 0.6, 0.17, 0), Color(0.1, 0.1, 0.1))
		5:  # planter
			batch.box(f, Vector3(1.6, 0.5, 0.6), Vector3(0, 0.25, 0), Color(0.45, 0.43, 0.4), "concrete", true)
			for k in 5:
				batch.shape("ball", f, Vector3(0.42, 0.42, 0.42), Vector3(-0.6 + k * 0.3, 0.62, rng.randf_range(-0.08, 0.08)), [Color(0.25, 0.45, 0.2), Color(0.85, 0.35, 0.45), Color(0.9, 0.75, 0.3)][k % 3], "leaf")
		6:  # parking meter
			batch.shape("cyl", f, Vector3(0.07, 1.1, 0.07), Vector3(0, 0.55, 0), Color(0.3, 0.32, 0.34))
			batch.box(f, Vector3(0.2, 0.34, 0.16), Vector3(0, 1.2, 0), Color(0.35, 0.4, 0.45))
