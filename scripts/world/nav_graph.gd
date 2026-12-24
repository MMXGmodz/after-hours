class_name NavGraph
extends RefCounted
## Walkable waypoint graph of Lantern Row: two sidewalk rows, crosswalks and
## named places (doors, meeting spots). Pure data + AStar3D, so it is testable
## without a scene. Built from data/places.json.

var astar := AStar3D.new()
var places: Dictionary = {}       # name -> Vector3
var place_ids: Dictionary = {}    # name -> astar point id
var sidewalk_ids: Array = []      # ids of plain sidewalk nodes (for passers-by)
var _next_id := 0

static func from_file(path: String = "res://data/places.json") -> NavGraph:
	var g := NavGraph.new()
	var f := FileAccess.open(path, FileAccess.READ)
	if f == null:
		push_error("NavGraph: cannot open " + path)
		return g
	var d: Variant = JSON.parse_string(f.get_as_text())
	if d is Dictionary:
		g.build(d, CityPlan.shared())
	return g

func _add(p: Vector3) -> int:
	var id := _next_id
	_next_id += 1
	astar.add_point(id, p)
	return id

func build(d: Dictionary, city: CityPlan = null) -> void:
	var sw: Dictionary = d.get("sidewalks", {})
	var rows: Array = sw.get("rows_z", [-6.5, 6.5])
	var x0 := int(sw.get("x_from", -52))
	var x1 := int(sw.get("x_to", 52))
	var step := maxi(1, int(sw.get("step", 4)))
	var grid: Dictionary = {}  # "x:z" -> id
	for z in rows:
		var prev := -1
		var x := x0
		while x <= x1:
			var id := _add(Vector3(x, 0, float(z)))
			grid["%d:%s" % [x, z]] = id
			sidewalk_ids.append(id)
			if prev >= 0:
				astar.connect_points(prev, id)
			prev = id
			x += step
	for cx in d.get("crossings_x", []):
		for i in rows.size() - 1:
			var a: Variant = grid.get("%d:%s" % [int(cx), rows[i]])
			var b: Variant = grid.get("%d:%s" % [int(cx), rows[i + 1]])
			if a != null and b != null:
				astar.connect_points(int(a), int(b))
	if city != null:
		_add_city(city)
	var pl: Dictionary = d.get("places", {})
	for pname in pl:
		var e: Dictionary = pl[pname]
		var pos := _v(e["pos"])
		var pid := _add(pos)
		places[pname] = pos
		place_ids[pname] = pid
		var chain: Array = e.get("via", [])
		var last := pid
		for i in range(chain.size() - 1, -1, -1):
			var vid := _add(_v(chain[i]))
			astar.connect_points(last, vid)
			last = vid
		astar.connect_points(last, _nearest_sidewalk(astar.get_point_position(last)))

## Pavements of all other streets. Lines run straight across side streets
## (that is where the zebra crossings are) and join where they meet.
func _add_city(city: CityPlan) -> void:
	var cells: Dictionary = {}   # coarse grid -> [[id, line]]
	var put := func(id: int, line: int, p: Vector3) -> void:
		var key := Vector2i(floori(p.x / 4.0), floori(p.z / 4.0))
		if not cells.has(key):
			cells[key] = []
		cells[key].append([id, line])
	for id in sidewalk_ids:
		put.call(id, -1, astar.get_point_position(id))
	var li := 0
	for l in city.walk_lines():
		var prev := -1
		for p in l[0]:
			var id := _add(Vector3(p.x, 0, p.y))
			sidewalk_ids.append(id)
			if prev >= 0:
				astar.connect_points(prev, id)
			prev = id
			put.call(id, li, Vector3(p.x, 0, p.y))
		li += 1
	for key in cells:
		for e in cells[key]:
			var pe := astar.get_point_position(e[0])
			for dx in [-1, 0, 1]:
				for dz in [-1, 0, 1]:
					for o in cells.get(key + Vector2i(dx, dz), []):
						if o[0] > e[0] and o[1] != e[1] and pe.distance_to(astar.get_point_position(o[0])) < 2.6:
							astar.connect_points(e[0], o[0])

func _v(a: Array) -> Vector3:
	return Vector3(float(a[0]), 0, float(a[1]))

func _nearest_sidewalk(p: Vector3) -> int:
	var best := -1
	var bd := INF
	for id in sidewalk_ids:
		var dd := astar.get_point_position(id).distance_squared_to(p)
		if dd < bd:
			bd = dd
			best = id
	return best

func has_place(pname: String) -> bool:
	return places.has(pname)

func place_pos(pname: String) -> Vector3:
	return places.get(pname, Vector3.ZERO)

## Waypoints from an arbitrary position to a named place (ends exactly on it).
func path_to_place(from: Vector3, pname: String) -> PackedVector3Array:
	if not place_ids.has(pname):
		return PackedVector3Array()
	return path_between(from, astar.get_point_position(int(place_ids[pname])))

func path_between(from: Vector3, to: Vector3) -> PackedVector3Array:
	var a := astar.get_closest_point(from)
	var b := astar.get_closest_point(to)
	var pts := astar.get_point_path(a, b)
	if pts.is_empty():
		return pts
	if pts[pts.size() - 1].distance_to(to) > 0.01:
		pts.append(to)
	return pts

func random_sidewalk_point(rng: RandomNumberGenerator) -> Vector3:
	return astar.get_point_position(int(sidewalk_ids[rng.randi_range(0, sidewalk_ids.size() - 1)]))

static func path_length(pts: PackedVector3Array) -> float:
	var n := 0.0
	for i in pts.size() - 1:
		n += pts[i].distance_to(pts[i + 1])
	return n
