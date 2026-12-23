class_name Greenery
extends RefCounted
## Trees, bushes, hedges, flowers and grass. Dense woods at the edge of town,
## street trees along the pavements, gardens in front of the homes. Placement
## is fixed (seeded) and keeps clear of streets, paths and buildings.

var city: City
var b: Batch
var plan: CityPlan
var rng := RandomNumberGenerator.new()
var tree_count := 0
var plant_count := 0
## Tree positions for the phone map.
var trees: PackedVector2Array = PackedVector2Array()
var _lots: Dictionary = {}   # coarse grid -> [polygon]

const LEAVES := [Color(0.2, 0.42, 0.14), Color(0.27, 0.47, 0.16), Color(0.16, 0.36, 0.17), Color(0.36, 0.5, 0.17), Color(0.45, 0.47, 0.15)]
const AUTUMN := [Color(0.72, 0.38, 0.12), Color(0.78, 0.55, 0.16), Color(0.62, 0.24, 0.14)]
const BLOSSOM := Color(0.92, 0.6, 0.7)
const BLOOM := [Color(0.95, 0.35, 0.4), Color(0.98, 0.82, 0.3), Color(0.7, 0.5, 0.95), Color(0.98, 0.97, 0.92), Color(0.98, 0.55, 0.25)]

func build(p_city: City) -> void:
	city = p_city
	b = city.batch
	plan = city.plan
	rng.seed = 2207
	for l in plan.lots:
		var poly: PackedVector2Array = (l as CityPlan.Lot).poly(1.3)
		var c: Vector2 = (l as CityPlan.Lot).pos
		var key := Vector2i(floori(c.x / 24.0), floori(c.y / 24.0))
		if not _lots.has(key):
			_lots[key] = []
		_lots[key].append(poly)
	_street_trees()
	_gardens()
	_woods()
	_grass()
	_core()

func _in_lot(p: Vector2) -> bool:
	var key := Vector2i(floori(p.x / 24.0), floori(p.y / 24.0))
	for dx in [-1, 0, 1]:
		for dz in [-1, 0, 1]:
			for poly in _lots.get(key + Vector2i(dx, dz), []):
				if Geometry2D.is_point_in_polygon(p, poly):
					return true
	return false

## Room for a plant with this much clearance to everything built.
func _free(p: Vector2, clear: float) -> bool:
	return plan.road_dist(p) > clear and not plan.in_keep(p, 1.0) and not plan.in_reserved(p, 2.0) and plan.path_dist(p) > clear + 0.9 and not _in_lot(p)

# ------------------------------------------------------------------ plants
func tree(p: Vector2, kind: int, s: float, collide: bool = true) -> void:
	var o := Transform3D(Basis(Vector3.UP, rng.randf() * TAU), City.v3(p))
	tree_count += 1
	trees.append(p)
	match kind:
		0:  # broad crown
			var col: Color = LEAVES[rng.randi_range(0, 4)] if rng.randf() < 0.86 else AUTUMN[rng.randi_range(0, 2)]
			var th := 2.3 * s
			b.shape("cyl", o, Vector3(0.34 * s, th, 0.34 * s), Vector3(0, th / 2, 0), Color(0.32, 0.23, 0.16), "bark")
			b.shape("cyl", o, Vector3(0.16 * s, 1.2 * s, 0.16 * s), Vector3(0.35 * s, th, 0), Color(0.32, 0.23, 0.16), "bark", Vector3(0, 0, -0.7))
			b.shape("ball", o, Vector3(3.0, 2.5, 3.0) * s, Vector3(0, th + 1.0 * s, 0), col, "leaf")
			b.shape("ball", o, Vector3(2.1, 1.8, 2.1) * s, Vector3(1.0 * s, th + 0.5 * s, 0.4 * s), col.darkened(0.12), "leaf")
			b.shape("ball", o, Vector3(1.9, 1.7, 2.0) * s, Vector3(-0.8 * s, th + 0.7 * s, -0.7 * s), col.lightened(0.06), "leaf")
			b.shape("ball", o, Vector3(1.7, 1.4, 1.7) * s, Vector3(0.1 * s, th + 2.1 * s, 0.1 * s), col.lightened(0.12), "leaf")
		1:  # pine
			var col := Color(0.09, 0.25, 0.14).lightened(rng.randf() * 0.07)
			var h := 6.0 * s
			b.shape("cyl", o, Vector3(0.3, h * 0.4, 0.3) * Vector3(s, 1, s), Vector3(0, h * 0.2, 0), Color(0.29, 0.2, 0.14), "bark")
			for k in 6:
				var r := (3.1 - k * 0.45) * s
				b.shape("cone", o, Vector3(r, h * 0.3, r), Vector3(0, h * (0.27 + k * 0.138), 0), col.lightened(k * 0.03), "leaf", Vector3(0, k * 0.7, 0))
		2:  # birch
			var col: Color = Color(0.44, 0.56, 0.2).lerp(AUTUMN[1], rng.randf() * 0.35)
			var h := 4.4 * s
			b.shape("cyl", o, Vector3(0.2 * s, h, 0.2 * s), Vector3(0, h / 2, 0), Color(0.86, 0.85, 0.8))
			for k in 5:
				b.shape("cyl", o, Vector3(0.21 * s, 0.07, 0.21 * s), Vector3(0, 0.5 + k * h * 0.17, 0), Color(0.15, 0.15, 0.15))
			b.shape("ball", o, Vector3(1.7, 3.2, 1.7) * s, Vector3(0, h, 0), col, "leaf")
			b.shape("ball", o, Vector3(1.3, 1.9, 1.3) * s, Vector3(0.45 * s, h - 0.8 * s, 0.3 * s), col.darkened(0.1), "leaf")
		3:  # small blossom tree
			b.shape("cyl", o, Vector3(0.2 * s, 1.8 * s, 0.2 * s), Vector3(0, 0.9 * s, 0), Color(0.28, 0.2, 0.18), "bark")
			for k in 4:
				var a := k * TAU / 4.0
				b.shape("ball", o, Vector3(1.5, 1.3, 1.5) * s, Vector3(cos(a) * 0.6 * s, (2.3 + 0.25 * (k % 2)) * s, sin(a) * 0.6 * s), BLOSSOM.lightened(0.1 * (k % 2)), "leaf")
			b.shape("ball", o, Vector3(1.5, 1.2, 1.5) * s, Vector3(0, 2.9 * s, 0), BLOSSOM.lightened(0.2), "leaf")
		4:  # dead tree
			var c := Color(0.36, 0.32, 0.28)
			b.shape("cyl", o, Vector3(0.28, 3.2 * s, 0.28), Vector3(0, 1.6 * s, 0), c, "bark")
			for k in 4:
				b.shape("cyl", o, Vector3(0.1, 1.5 * s, 0.1), Vector3(cos(k * 1.7) * 0.45, (1.8 + k * 0.4) * s, sin(k * 1.7) * 0.45), c, "solid", Vector3(sin(k * 1.7) * 0.8, 0, -cos(k * 1.7) * 0.8))
	if collide:
		b.collide_cyl(City.v3(p), 0.22 * s, 3.0)

func bush(p: Vector2, s: float, col: Variant = null) -> void:
	var c: Color = col if col != null else LEAVES[rng.randi_range(0, 3)].darkened(0.08)
	var o := Transform3D(Basis(Vector3.UP, rng.randf() * TAU), City.v3(p))
	b.shape("ball", o, Vector3(1.3, 1.0, 1.3) * s, Vector3(0, 0.38 * s, 0), c, "leaf")
	b.shape("ball", o, Vector3(0.9, 0.8, 0.9) * s, Vector3(0.5 * s, 0.3 * s, 0.2 * s), c.lightened(0.08), "leaf")
	if rng.randf() < 0.3:
		for k in 4:
			b.shape("ball", o, Vector3(0.12, 0.12, 0.12), Vector3(rng.randf_range(-0.5, 0.5) * s, 0.75 * s, rng.randf_range(-0.5, 0.5) * s), BLOOM[rng.randi_range(0, 4)], "leaf")
	plant_count += 1

func tuft(p: Vector2, s: float) -> void:
	var c := Color(0.3, 0.47, 0.16).lerp(Color(0.5, 0.55, 0.22), rng.randf() * 0.7)
	b.shape("tuft", Transform3D(), Vector3(s, s, s), City.v3(p, s * 0.5), c, "leaf", Vector3(0, rng.randf() * TAU, 0))
	plant_count += 1

func flower(p: Vector2, col: Color) -> void:
	var h := rng.randf_range(0.25, 0.45)
	b.shape("flower", Transform3D(), Vector3(0.3, h, 0.3), City.v3(p, h / 2), Color(0.25, 0.45, 0.15), "leaf", Vector3(0, rng.randf() * TAU, 0))
	b.shape("ball", Transform3D(), Vector3(0.15, 0.1, 0.15), City.v3(p, h + 0.02), col, "leaf")
	plant_count += 1

func rock(p: Vector2, s: float) -> void:
	b.shape("ball", Transform3D(), Vector3(s, s * 0.7, s * 1.2), City.v3(p, s * 0.15), Color(0.42, 0.41, 0.4).lightened(rng.randf() * 0.1), "concrete", Vector3(0, rng.randf() * 6, 0))

# ------------------------------------------------------------------ placement
func _street_trees() -> void:
	for r in plan.roads:
		if r["core"] or float(r["sw"]) < 2.0:
			continue
		var line := CityPlan.resample(r["pts"], 1.0)
		for side in [-1.0, 1.0]:
			for i in range(13 if side > 0 else 4, line.size() - 4, 17):
				var n: Vector2 = (line[mini(i + 1, line.size() - 1)] - line[i]).normalized().orthogonal() * side
				var p := line[i] + n * (float(r["w"]) / 2.0 + 0.6)
				if plan.road_dist(p, true, r) < 2.0 or plan.in_keep(p) or plan.is_bridge(p) or plan.in_reserved(p, 8.0):
					continue
				b.box(Transform3D(Basis(), City.v3(p, 0.09)), Vector3(1.1, 0.03, 1.1), Vector3.ZERO, Color(0.2, 0.15, 0.1), "dirt")
				tree(p, [0, 0, 2, 3][rng.randi_range(0, 3)], rng.randf_range(0.7, 0.95))

func _gardens() -> void:
	for g in city.buildings.gardens:
		var f: Transform3D = g[0]
		var s: Vector2 = g[1]
		var x := -s.x / 2.0 + 0.4
		while x < s.x / 2.0 - 0.3:
			if absf(x - float(g[2])) > 1.6:
				var p := f * Vector3(x, 0, rng.randf_range(-0.2, 0.2) * s.y)
				var q := Vector2(p.x, p.z)
				if rng.randf() < 0.6:
					bush(q, rng.randf_range(0.55, 0.85))
				else:
					for k in 3:
						flower(q + Vector2(rng.randf_range(-0.4, 0.4), rng.randf_range(-0.4, 0.4)), BLOOM[rng.randi_range(0, 4)])
			x += 0.95

## Scattered over all open land: dense far from the streets, loose in parks.
func _woods() -> void:
	for id in plan.lands:
		var poly: PackedVector2Array = plan.lands[id]
		var r := Rect2(poly[0], Vector2.ZERO)
		for v in poly:
			r = r.expand(v)
		var x := r.position.x
		while x < r.end.x:
			var z := r.position.y
			while z < r.end.y:
				var p := Vector2(x + rng.randf_range(-1.9, 1.9), z + rng.randf_range(-1.9, 1.9))
				z += 4.6
				var roll := rng.randf()
				if not Geometry2D.is_point_in_polygon(p, poly) or not _free(p, 1.4):
					continue
				var cd := plan.coast_dist(p)
				if cd < 4.0:
					if roll < 0.12:
						tuft(p, rng.randf_range(0.5, 0.9))
					continue
				var park := plan.park_at(p)
				if park != "":
					_park_plant(p, park, roll)
					continue
				var rd := plan.road_dist(p)
				var wood := clampf((rd - 9.0) / 16.0, 0.0, 1.0) * (0.55 + 0.45 * sin(p.x * 0.06) * sin(p.y * 0.075))
				if cd < 9.0:
					wood *= 0.4
				if roll < 0.1 + wood * 0.75:
					var kind := 0
					var q := rng.randf()
					if rd > 22.0:
						kind = 1 if q < 0.55 else (2 if q < 0.72 else (4 if q > 0.97 else 0))
					else:
						kind = 1 if q < 0.15 else (2 if q < 0.35 else (3 if q < 0.45 else 0))
					tree(p, kind, rng.randf_range(0.8, 1.35))
				elif roll < 0.3 + wood * 0.7:
					bush(p, rng.randf_range(0.6, 1.4))
				elif roll > 0.985:
					rock(p, rng.randf_range(0.6, 1.8))
			x += 4.6

func _park_plant(p: Vector2, park: String, roll: float) -> void:
	if park in ["court", "skate"]:
		return
	var rel := Vector2.ZERO
	for k in plan.parks:
		if k["id"] == park:
			rel = p - (k["rect"] as Rect2).get_center()
	if park == "canal_park" and (rel.length() < 7.2 or absf(rel.x) < 2.2 or absf(rel.y) < 2.2):
		return
	if park == "cedar_park" and (Rect2(-13, -6, 14, 13).has_point(rel) or absf(rel.x - 4.5) < 2.4 or rel.distance_to(Vector2(9.5, -5)) < 4.2):
		return
	if roll < 0.35:
		tree(p, [0, 3, 2, 0][rng.randi_range(0, 3)], rng.randf_range(0.8, 1.15))
	elif roll < 0.6:
		bush(p, rng.randf_range(0.6, 1.0))
	else:
		var c: Color = BLOOM[rng.randi_range(0, 4)]
		for k in 7:
			flower(p + Vector2(rng.randf_range(-0.9, 0.9), rng.randf_range(-0.9, 0.9)), c)

func _grass() -> void:
	for id in plan.lands:
		var poly: PackedVector2Array = plan.lands[id]
		var r := Rect2(poly[0], Vector2.ZERO)
		for v in poly:
			r = r.expand(v)
		var x := r.position.x
		while x < r.end.x:
			var z := r.position.y
			while z < r.end.y:
				var p := Vector2(x + rng.randf_range(-1.2, 1.2), z + rng.randf_range(-1.2, 1.2))
				z += 2.4
				if not Geometry2D.is_point_in_polygon(p, poly) or not _free(p, 0.3) or plan.park_at(p) in ["court", "skate"]:
					continue
				if plan.coast_dist(p) < 6.0:
					continue
				for k in 2:
					tuft(p + Vector2(rng.randf_range(-0.7, 0.7), rng.randf_range(-0.7, 0.7)), rng.randf_range(0.22, 0.6))
				if rng.randf() < 0.05:
					var c: Color = BLOOM[rng.randi_range(0, 4)]
					for k in 5:
						flower(p + Vector2(rng.randf_range(-0.8, 0.8), rng.randf_range(-0.8, 0.8)), c)
			x += 2.4

## Hand-placed green inside the old core (which the scatter leaves alone).
func _core() -> void:
	for p in [Vector2(-52, 17), Vector2(-45, 18.5), Vector2(-50.5, 10.5), Vector2(-43.5, 13)]:
		tree(p, 0 if p.x < -48 else 3, 1.05)
	for p in [Vector2(-54, 31), Vector2(-53, 44), Vector2(-1.5, 31.5), Vector2(-0.5, 42), Vector2(12, 41), Vector2(15, 31), Vector2(-19.4, 40), Vector2(3, 44.5), Vector2(14.5, 45), Vector2(-9, 45), Vector2(-16, 46)]:
		tree(p, 1 if int(p.x) % 2 == 0 else 0, rng.randf_range(0.85, 1.2))
	# lawn in the park and around barn, petrol station and studio
	for i in 1500:
		var p := Vector2(rng.randf_range(-54.5, 17), rng.randf_range(29.5, 47))
		if Rect2(-52.2, 27.5, 24.5, 16.2).has_point(p) or Rect2(-20.5, 26.5, 17, 14.5).has_point(p) or Rect2(0.8, 28, 10.4, 12).has_point(p) or absf(p.x + 25) < 4.0:
			continue
		tuft(p, rng.randf_range(0.2, 0.55))
		if i % 40 == 0:
			bush(p, rng.randf_range(0.5, 0.9))
	for i in 260:
		var p := Vector2(rng.randf_range(-54.8, -42.2), rng.randf_range(8.4, 19.8))
		if p.distance_to(Vector2(-47, 13)) > 1.8 and absf(p.x + 48.5) > 1.7:
			tuft(p, rng.randf_range(0.18, 0.4))
	for x in [-54.6, -42.4]:
		for z in range(9, 20):
			bush(Vector2(x, z), 0.6, Color(0.17, 0.36, 0.15))
	# tubs with small trees along the main street
	for e in [[-34, 7.6], [-9, 7.6], [22.6, 7.6], [-31, -7.4], [12, -7.4], [38, -7.4], [66, 7.4], [98, -7.4]]:
		var p := Vector2(e[0], e[1])
		b.box(Transform3D(Basis(), City.v3(p)), Vector3(0.9, 0.55, 0.9), Vector3(0, 0.28, 0), Color(0.4, 0.38, 0.36), "solid", true)
		var o := Transform3D(Basis(), City.v3(p, 0.5))
		b.shape("cyl", o, Vector3(0.12, 1.3, 0.12), Vector3(0, 0.65, 0), Color(0.3, 0.22, 0.16))
		b.shape("ball", o, Vector3(1.2, 1.3, 1.2), Vector3(0, 1.7, 0), LEAVES[1], "leaf")
