class_name SmokeModels
extends RefCounted
## Models for the rolling table: tobacco, papers, filters, joints,
## cigarettes and kokarettes. Same scale as ItemModels (0.4 m for icons).

const IDS := ["tobacco", "rolling_papers", "filter_tip", "joint", "cigarette", "kokarette", "roll_table"]
const PAPER := Color(0.96, 0.94, 0.89)
const CORK := Color(0.86, 0.58, 0.28)

static func has(id: String) -> bool:
	return id in IDS

static func _m(n: Node3D, mesh: Mesh, pos: Vector3, color: Color, emission: float = 0.0, rot: Vector3 = Vector3.ZERO) -> MeshInstance3D:
	return ItemModels._m(n, mesh, pos, color, emission, rot)

## One stick lying along x, `len` long, mouth end at -x.
static func stick(parent: Node3D, id: String, pos: Vector3, length: float, yaw: float = 0.0, tilt: float = 0.0) -> Node3D:
	var n := Node3D.new()
	n.position = pos
	n.rotation = Vector3(0, yaw, tilt)
	parent.add_child(n)
	var side := Vector3(0, 0, PI / 2)
	var r := length * 0.05
	if id == "joint":
		# cone: thin paper tip, wide twisted end
		_m(n, ItemModels._cyl(r * 0.75, length * 0.2), Vector3(-length * 0.4, 0, 0), Color(0.86, 0.8, 0.64), 0.0, side)
		_m(n, ItemModels._cyl(r * 1.5, length * 0.68, r * 0.8), Vector3(length * 0.04, 0, 0), PAPER, 0.0, side)
		_m(n, ItemModels._cyl(r * 0.25, length * 0.12, r * 1.4), Vector3(length * 0.44, 0, 0), PAPER.darkened(0.08), 0.0, side)
	else:
		_m(n, ItemModels._cyl(r, length * 0.28), Vector3(-length * 0.36, 0, 0), CORK, 0.0, side)
		_m(n, ItemModels._cyl(r * 0.98, length * 0.7), Vector3(length * 0.13, 0, 0), PAPER, 0.0, side)
		if id == "kokarette":
			_m(n, ItemModels._cyl(r * 1.04, length * 0.05), Vector3(-length * 0.18, 0, 0), Color(0.85, 0.2, 0.25), 0.3, side)
			_m(n, ItemModels._cyl(r * 1.02, length * 0.12), Vector3(length * 0.43, 0, 0), Color(1, 1, 1), 0.5, side)
		else:
			_m(n, ItemModels._cyl(r * 0.9, length * 0.02), Vector3(length * 0.485, 0, 0), Color(0.5, 0.33, 0.16), 0.0, side)
	return n

static func build(n: Node3D, id: String) -> void:
	match id:
		"tobacco":
			_m(n, ItemModels._box(Vector3(0.3, 0.2, 0.09)), Vector3(0, 0.1, 0), Color(0.5, 0.16, 0.12))
			_m(n, ItemModels._box(Vector3(0.3, 0.09, 0.1)), Vector3(0, 0.22, 0.01), Color(0.6, 0.2, 0.14), 0.0, Vector3(0.25, 0, 0))
			_m(n, ItemModels._box(Vector3(0.16, 0.08, 0.005)), Vector3(0, 0.09, 0.048), Color(0.92, 0.8, 0.5))
			for i in 7:
				_m(n, ItemModels._box(Vector3(0.09, 0.012, 0.012)), Vector3(-0.09 + i * 0.03, 0.012, 0.1 + (i % 3) * 0.02), Color(0.55, 0.36, 0.18), 0.0, Vector3(0, i * 0.9, 0))
		"rolling_papers":
			_m(n, ItemModels._box(Vector3(0.3, 0.03, 0.12)), Vector3(0, 0.015, 0.03), Color(0.15, 0.45, 0.6))
			_m(n, ItemModels._box(Vector3(0.3, 0.12, 0.01)), Vector3(0, 0.08, -0.05), Color(0.18, 0.52, 0.68), 0.0, Vector3(-0.3, 0, 0))
			_m(n, ItemModels._box(Vector3(0.12, 0.05, 0.012)), Vector3(0, 0.085, -0.045), Color(0.95, 0.8, 0.3), 0.2, Vector3(-0.3, 0, 0))
			for i in 3:
				_m(n, ItemModels._box(Vector3(0.28, 0.003, 0.1)), Vector3(0.0, 0.035 + i * 0.012, 0.05 + i * 0.012), PAPER, 0.0, Vector3(0.15 * i, 0, 0))
		"filter_tip":
			for p in [Vector3(-0.09, 0, 0), Vector3(0, 0, 0.02), Vector3(0.09, 0, -0.01), Vector3(-0.04, 0, -0.09), Vector3(0.05, 0, 0.1)]:
				_m(n, ItemModels._cyl(0.035, 0.14), p + Vector3(0, 0.07, 0), Color(0.95, 0.93, 0.88))
				_m(n, ItemModels._cyl(0.0355, 0.05), p + Vector3(0, 0.03, 0), CORK)
		"joint":
			stick(n, id, Vector3(0, 0.13, 0), 0.42, 0.5, 0.35)
		"cigarette":
			for i in 3:
				stick(n, id, Vector3(-0.02, 0.05 + (i % 2) * 0.055, -0.07 + i * 0.07), 0.36, 0.5)
		"kokarette":
			stick(n, id, Vector3(0, 0.05, 0.05), 0.38, 0.5)
			stick(n, id, Vector3(0, 0.13, -0.03), 0.38, 0.5, 0.25)
		"roll_table":
			_m(n, ItemModels._box(Vector3(0.38, 0.025, 0.2)), Vector3(0, 0.2, 0), Color(0.5, 0.34, 0.2))
			for sx in [-0.16, 0.16]:
				_m(n, ItemModels._box(Vector3(0.025, 0.2, 0.17)), Vector3(sx, 0.1, 0), Color(0.36, 0.24, 0.15))
			_m(n, ItemModels._box(Vector3(0.18, 0.01, 0.12)), Vector3(0.05, 0.218, 0), Color(0.15, 0.4, 0.3))
			stick(n, "joint", Vector3(0.05, 0.235, 0), 0.13, 0.4)
			_m(n, ItemModels._box(Vector3(0.07, 0.06, 0.04)), Vector3(-0.12, 0.24, 0), Color(0.5, 0.16, 0.12))

## The table in the room; the player stands at +z.
static func table(it: Node3D) -> void:
	var wood := Color(0.5, 0.34, 0.2)
	Geo.box(it, Vector3(1.6, 0.06, 0.7), Vector3(0, 0.83, 0), wood, false)
	for sx in [-0.72, 0.72]:
		Geo.box(it, Vector3(0.07, 0.8, 0.62), Vector3(sx, 0.4, 0), wood.darkened(0.3), false)
	Geo.box(it, Vector3(1.4, 0.04, 0.55), Vector3(0, 0.3, 0), wood.darkened(0.2), false)
	# tray with a raised rim
	Geo.box(it, Vector3(0.66, 0.02, 0.42), Vector3(0.12, 0.87, 0.06), Color(0.13, 0.36, 0.28), false)
	for sz in [-1.0, 1.0]:
		Geo.box(it, Vector3(0.68, 0.045, 0.02), Vector3(0.12, 0.88, 0.06 + sz * 0.21), Color(0.75, 0.62, 0.3), false)
	for sx in [-1.0, 1.0]:
		Geo.box(it, Vector3(0.02, 0.045, 0.42), Vector3(0.12 + sx * 0.33, 0.88, 0.06), Color(0.75, 0.62, 0.3), false)
	var props := [["tobacco", Vector3(-0.55, 0.86, -0.1), 0.75], ["rolling_papers", Vector3(-0.42, 0.86, 0.2), 0.5], ["filter_tip", Vector3(0.62, 0.86, -0.12), 0.45]]
	for p in props:
		var m := ItemModels.build(it, p[0])
		m.position = p[1]
		m.scale = Vector3.ONE * float(p[2])
	# grinder and a small lamp
	Geo.cylinder(it, 0.045, 0.05, Vector3(0.62, 0.885, 0.16), Color(0.7, 0.72, 0.76))
	Geo.cylinder(it, 0.06, 0.02, Vector3(-0.2, 0.87, -0.26), Color(0.12, 0.12, 0.14))
	Geo.cylinder(it, 0.012, 0.36, Vector3(-0.2, 1.05, -0.26), Color(0.12, 0.12, 0.14))
	Geo.box(it, Vector3(0.22, 0.05, 0.14), Vector3(-0.14, 1.24, -0.2), Color(1.0, 0.82, 0.5), false, 1.6)
	Geo.box(it, Vector3(1.4, 0.18, 0.3), Vector3(0, 0.41, 0), Color(0.55, 0.45, 0.33), false)

## Finished sticks in rows on the tray, loose filling while a job runs.
static func tray(n: Node3D, out: Inventory, busy: bool) -> void:
	var k := 0
	for i in out.size():
		var st := out.get_slot(i)
		if st == null:
			continue
		for j in st.qty:
			if k >= 24:
				return
			stick(n, st.id, Vector3(-0.06 + (k / 12) * 0.28, 0.892, -0.1 + (k % 12) * 0.029), 0.2)
			k += 1
	if busy and k == 0:
		_m(n, ItemModels._box(Vector3(0.24, 0.004, 0.1)), Vector3(0.12, 0.884, 0.08), PAPER)
		for i in 10:
			_m(n, ItemModels._box(Vector3(0.03, 0.01, 0.012)), Vector3(0.03 + i * 0.02, 0.892, 0.08 + (i % 3 - 1) * 0.012), Color(0.4, 0.5, 0.24), 0.0, Vector3(0, i * 1.1, 0))
