class_name CityPlan
extends RefCounted
## Layout of the whole town as pure data: coastlines, roads with pavements,
## foot paths, parks, venues and the building lots along the streets. Lots
## are placed by fixed rules from a fixed seed, so the town is always the
## same. No nodes, testable without a scene. Coordinates are (x, z) metres.

const SEED := 7071

class Lot:
	var pos: Vector2          # centre
	var size: Vector2         # x along the street, y = depth
	var yaw: float            # local +Z faces the street
	var style: String
	var height: float
	var seed_v: int
	var door: Vector2         # point on the pavement in front

	func poly(grow: float = 0.0) -> PackedVector2Array:
		return CityPlan.obb(pos, size + Vector2(grow, grow) * 2.0, yaw)

var lands: Dictionary = {}     # id -> PackedVector2Array
var roads: Array = []          # Dictionary: id, name, pts [Vector2], w, sw, core
var paths: Array = []          # PackedVector2Array
var parks: Array = []          # {"id", "rect", "name_key"}
var venues: Dictionary = {}    # id -> {"rect", "name_key"}
var keep: Array = []           # Rect2, hand-built areas
var zones: Array = []
var lots: Array = []           # Lot
var segs: Array = []           # {"a","b","w","sw","road"} every straight piece

static var _shared: CityPlan

static func shared() -> CityPlan:
	if _shared == null:
		_shared = CityPlan.new()
		_shared.load_file()
	return _shared

func load_file(path: String = "res://data/city.json") -> void:
	var f := FileAccess.open(path, FileAccess.READ)
	if f == null:
		push_error("CityPlan: cannot open " + path)
		return
	var d: Dictionary = JSON.parse_string(f.get_as_text())
	for id in d["lands"]:
		lands[id] = _coast(_pts(d["lands"][id]))
	for r in d["roads"]:
		var rd := {"id": String(r["id"]), "name": String(r["name"]), "pts": _pts(r["pts"]), "w": float(r["w"]), "sw": float(r["sw"]), "core": bool(r.get("core", false))}
		roads.append(rd)
		for i in rd["pts"].size() - 1:
			segs.append({"a": rd["pts"][i], "b": rd["pts"][i + 1], "w": rd["w"], "sw": rd["sw"], "road": rd})
	for r in roads:
		r["ends"] = [_joint(r, r["pts"][0]), _joint(r, r["pts"][r["pts"].size() - 1])]
	for p in d["paths"]:
		paths.append(_pts(p))
	for r in d["keep"]:
		keep.append(_rect(r))
	for p in d["parks"]:
		parks.append({"id": String(p["id"]), "rect": _rect(p["rect"]), "name_key": String(p["name_key"])})
	for v in d["venues"]:
		venues[v] = {"rect": _rect(d["venues"][v]["rect"]), "name_key": String(d["venues"][v]["name_key"])}
	for z in d["zones"]:
		zones.append({"style": String(z["style"]), "rect": _rect(z["rect"])})
	_place_lots()

## Another road that touches this road's end point (null for a dead end).
func _joint(r: Dictionary, p: Vector2) -> Variant:
	for s in segs:
		if not is_same(s["road"], r) and p.distance_to(Geometry2D.get_closest_point_to_segment(p, s["a"], s["b"])) < 1.0:
			return s["road"]
	return null

## Road centre line, lengthened into the joined roads. walk = up to the far
## edge of their pavement, otherwise up to the far edge of their asphalt.
func full_line(r: Dictionary, walk: bool) -> PackedVector2Array:
	var pts: PackedVector2Array = (r["pts"] as PackedVector2Array).duplicate()
	var n := pts.size()
	for e in 2:
		var o: Variant = r["ends"][e]
		if o == null or String(o["name"]) == String(r["name"]):
			continue
		var add: float = float(o["w"]) / 2.0 + (float(o["sw"]) if walk else 0.0)
		if e == 0:
			pts[0] = pts[0] + (pts[0] - pts[1]).normalized() * add
		else:
			pts[n - 1] = pts[n - 1] + (pts[n - 1] - pts[n - 2]).normalized() * add
	return pts

static func _pts(a: Array) -> PackedVector2Array:
	var out := PackedVector2Array()
	for p in a:
		out.append(Vector2(float(p[0]), float(p[1])))
	return out

static func _rect(a: Array) -> Rect2:
	return Rect2(float(a[0]), float(a[1]), float(a[2]), float(a[3]))

## Roughen long natural edges a little; quays (short or axis-parallel edges
## next to the canal) stay straight.
static func _coast(p: PackedVector2Array) -> PackedVector2Array:
	var out := PackedVector2Array()
	for i in p.size():
		var a := p[i]
		var b := p[(i + 1) % p.size()]
		out.append(a)
		var straight := is_equal_approx(a.x, b.x) or is_equal_approx(a.y, b.y)
		if straight or a.distance_to(b) < 22.0:
			continue
		var n := int(a.distance_to(b) / 9.0)
		var side := (b - a).orthogonal().normalized()
		for k in range(1, n):
			var t := float(k) / n
			var q := a.lerp(b, t)
			out.append(q + side * (sin(q.x * 0.31 + q.y * 0.17) * 2.2 + sin(t * PI) * 2.0))
	return out

## Rectangle turned by yaw (Godot Y rotation) as polygon.
static func obb(c: Vector2, size: Vector2, yaw: float) -> PackedVector2Array:
	var ax := Vector2(cos(yaw), -sin(yaw))
	var az := Vector2(sin(yaw), cos(yaw))
	var h := size / 2.0
	return PackedVector2Array([c - ax * h.x - az * h.y, c + ax * h.x - az * h.y, c + ax * h.x + az * h.y, c - ax * h.x + az * h.y])

static func rect_poly(r: Rect2) -> PackedVector2Array:
	return PackedVector2Array([r.position, Vector2(r.end.x, r.position.y), r.end, Vector2(r.position.x, r.end.y)])

static func seg_poly(a: Vector2, b: Vector2, width: float, extend: float = 0.0) -> PackedVector2Array:
	var d := (b - a).normalized()
	var n := d.orthogonal() * width / 2.0
	return PackedVector2Array([a - d * extend - n, b + d * extend - n, b + d * extend + n, a - d * extend + n])

## Separating axis test for two convex polygons.
static func overlap(p: PackedVector2Array, q: PackedVector2Array) -> bool:
	for poly in [p, q]:
		for i in poly.size():
			var ax: Vector2 = (poly[(i + 1) % poly.size()] - poly[i]).orthogonal()
			var a0 := INF
			var a1 := -INF
			var b0 := INF
			var b1 := -INF
			for v in p:
				var d := ax.dot(v)
				a0 = minf(a0, d)
				a1 = maxf(a1, d)
			for v in q:
				var d := ax.dot(v)
				b0 = minf(b0, d)
				b1 = maxf(b1, d)
			if a1 <= b0 + 0.001 or b1 <= a0 + 0.001:
				return false
	return true

# ------------------------------------------------------------------ queries
func land_at(p: Vector2) -> String:
	for id in lands:
		if Geometry2D.is_point_in_polygon(p, lands[id]):
			return id
	return ""

func coast_dist(p: Vector2) -> float:
	var best := INF
	for id in lands:
		var poly: PackedVector2Array = lands[id]
		for i in poly.size():
			best = minf(best, p.distance_squared_to(Geometry2D.get_closest_point_to_segment(p, poly[i], poly[(i + 1) % poly.size()])))
	return sqrt(best)

## Distance from p to the edge of the nearest road's pavement (negative = on it).
func road_dist(p: Vector2, with_walk: bool = true, skip: Variant = null) -> float:
	var best := INF
	for s in segs:
		if skip != null and is_same(s["road"], skip):
			continue
		var d := p.distance_to(Geometry2D.get_closest_point_to_segment(p, s["a"], s["b"])) - float(s["w"]) / 2.0
		if with_walk:
			d -= float(s["sw"])
		best = minf(best, d)
	return best

func path_dist(p: Vector2) -> float:
	var best := INF
	for path in paths:
		for i in path.size() - 1:
			best = minf(best, p.distance_to(Geometry2D.get_closest_point_to_segment(p, path[i], path[i + 1])))
	return best

func style_at(p: Vector2) -> String:
	for z in zones:
		if (z["rect"] as Rect2).has_point(p):
			return z["style"]
	return "row"

func in_keep(p: Vector2, grow: float = 0.0) -> bool:
	for r in keep:
		if (r as Rect2).grow(grow).has_point(p):
			return true
	return false

func in_reserved(p: Vector2, grow: float = 0.0) -> bool:
	for v in venues:
		if (venues[v]["rect"] as Rect2).grow(grow).has_point(p):
			return true
	return false

func park_at(p: Vector2) -> String:
	for k in parks:
		if (k["rect"] as Rect2).has_point(p):
			return k["id"]
	return ""

## True when a road piece at p runs over water (a bridge).
func is_bridge(p: Vector2) -> bool:
	return land_at(p) == ""

# ------------------------------------------------------------------ lots
const STYLES := {
	"downtown": {"w": [9.0, 15.0], "d": [10.0, 12.0], "h": [9.0, 21.0], "set": 0.2, "gap": [0.0, 0.6]},
	"row": {"w": [8.0, 12.0], "d": [9.0, 11.0], "h": [6.5, 11.0], "set": 1.2, "gap": [0.8, 5.0]},
	"industrial": {"w": [13.0, 20.0], "d": [12.0, 15.0], "h": [6.0, 9.0], "set": 2.0, "gap": [2.0, 8.0]},
	"house": {"w": [8.0, 11.0], "d": [7.5, 9.0], "h": [3.4, 5.8], "set": 4.5, "gap": [3.5, 7.0]},
	"villa": {"w": [12.0, 16.0], "d": [10.0, 12.0], "h": [5.6, 6.4], "set": 6.0, "gap": [8.0, 12.0]}}

func _place_lots() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = SEED
	var blocked: Array = []
	for r in keep:
		blocked.append(rect_poly(r))
	for v in venues:
		blocked.append(rect_poly(venues[v]["rect"]))
	for k in parks:
		blocked.append(rect_poly((k["rect"] as Rect2).grow(1.0)))
	for s in segs:
		blocked.append(seg_poly(s["a"], s["b"], float(s["w"]) + 2.0 * float(s["sw"]) + 0.2, float(s["w"]) / 2.0))
	for path in paths:
		for i in path.size() - 1:
			blocked.append(seg_poly(path[i], path[i + 1], 3.6, 1.0))
	for s in segs:
		if s["road"]["core"]:
			continue
		var a: Vector2 = s["a"]
		var b: Vector2 = s["b"]
		var dir := (b - a).normalized()
		var length := a.distance_to(b)
		for side in [-1.0, 1.0]:
			var n: Vector2 = dir.orthogonal() * side
			var t := 1.0
			while t < length - 6.0:
				var st: Dictionary = STYLES[style_at(a + dir * t + n * 10.0)]
				var size := Vector2(snappedf(rng.randf_range(st["w"][0], st["w"][1]), 0.5), snappedf(rng.randf_range(st["d"][0], st["d"][1]), 0.5))
				var base := float(s["w"]) / 2.0 + float(s["sw"]) + float(st["set"])
				var lot := Lot.new()
				lot.pos = a + dir * (t + size.x / 2.0) + n * (base + size.y / 2.0)
				lot.size = size
				lot.yaw = atan2(-n.x, -n.y)
				lot.style = style_at(lot.pos)
				lot.height = snappedf(rng.randf_range(st["h"][0], st["h"][1]), 0.5)
				lot.seed_v = rng.randi() % 100000
				lot.door = a + dir * (t + size.x / 2.0) + n * (float(s["w"]) / 2.0 + float(s["sw"]) * 0.6)
				if t + size.x <= length - 0.5 and _free(lot, blocked):
					blocked.append(lot.poly(0.0 if lot.style == "downtown" else 0.6))
					lots.append(lot)
					t += size.x + rng.randf_range(st["gap"][0], st["gap"][1])
				else:
					t += 1.5

func _free(lot: Lot, blocked: Array) -> bool:
	var p := lot.poly()
	for v in p:
		if land_at(v) == "" or coast_dist(v) < 3.0:
			return false
	for q in blocked:
		if overlap(p, q):
			return false
	return true

# ------------------------------------------------------------------ pavements
## Centre lines of all pavements: [[points], road] with points every `step`.
func walk_lines(step: float = 3.0) -> Array:
	var out: Array = []
	for r in roads:
		if r["core"] and r["id"] == "main":
			continue  # the main street keeps its own rows (data/places.json)
		var pts := full_line(r, true)
		for side in [-1.0, 1.0]:
			var off: float = side * (float(r["w"]) / 2.0 + float(r["sw"]) / 2.0)
			var line := offset_line(pts, off)
			out.append([resample(line, step), r])
	return out

static func offset_line(pts: PackedVector2Array, off: float) -> PackedVector2Array:
	var out := PackedVector2Array()
	for i in pts.size():
		var n := Vector2.ZERO
		if i > 0:
			n += (pts[i] - pts[i - 1]).normalized().orthogonal()
		if i < pts.size() - 1:
			n += (pts[i + 1] - pts[i]).normalized().orthogonal()
		n = n.normalized()
		var k := 1.0
		if i > 0 and i < pts.size() - 1:
			k = 1.0 / maxf(0.5, n.dot((pts[i] - pts[i - 1]).normalized().orthogonal()))
		out.append(pts[i] + n * off * k)
	return out

static func resample(pts: PackedVector2Array, step: float) -> PackedVector2Array:
	var out := PackedVector2Array()
	for i in pts.size() - 1:
		var n := maxi(1, int(ceil(pts[i].distance_to(pts[i + 1]) / step)))
		for k in n:
			out.append(pts[i].lerp(pts[i + 1], float(k) / n))
	out.append(pts[pts.size() - 1])
	return out

## Free ground near the water, always the same places.
func shore_spots(want: int = 34) -> Array:
	var r := RandomNumberGenerator.new()
	r.seed = 5150
	var out: Array = []
	var tries := 0
	while out.size() < want and tries < 6000:
		tries += 1
		var p := Vector2(r.randf_range(-190, 265), r.randf_range(-132, 150))
		if land_at(p) == "" or in_reserved(p, 3.0) or road_dist(p) < 3.0 or path_dist(p) < 2.5:
			continue
		var c := coast_dist(p)
		if c < 2.5 or c > 9.0 or absf(p.x - 60.0) < 8.0:
			continue
		if lots.any(func(l: Lot) -> bool: return l.pos.distance_to(p) < l.size.length() / 2.0 + 2.5):
			continue
		if out.any(func(q: Vector2) -> bool: return q.distance_to(p) < 14.0):
			continue
		out.append(p)
	return out
