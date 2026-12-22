class_name Saltwick
extends Node3D
## Second district east of Lantern Row, across the canal bridge: fish market,
## container yard with a crane, warehouses and the quay. Customers here have
## their own standing (GameSession.rep["saltwick"]).

const X0 := 63.0
const X1 := 108.0
## East of the street: the casino plaza, up to the edge of town.
const EDGE := 134.0

var world: Node

func build(p_world: Node) -> void:
	world = p_world
	var w := world as World
	_canal()
	# street, sidewalks, lane marks
	Geo.box(self, Vector3(X1 - X0 + 2, 0.02, 10), Vector3((X0 + X1) / 2, 0.01, 0), Color(0.08, 0.08, 0.09), false)
	for z in [-6.5, 6.5]:
		Geo.box(self, Vector3(X1 - X0 + 2, 0.06, 3), Vector3((X0 + X1) / 2, 0.03, z), Color(0.33, 0.31, 0.3))
	for x in range(int(X0) + 2, int(X1), 6):
		Geo.box(self, Vector3(2.5, 0.03, 0.18), Vector3(x, 0.03, 0), Color(0.8, 0.75, 0.4), false, 0.2)
	for i in 6:
		Geo.box(self, Vector3(2.4, 0.025, 0.6), Vector3(84, 0.03, -3.75 + i * 1.5), Color(0.85, 0.85, 0.85), false)
	# end of town
	Geo.box(self, Vector3(2, 6, 60), Vector3(EDGE + 2, 3, 0), Color(0.15, 0.15, 0.2))
	Geo.label(self, Loc.t("world.city_edge"), Vector3(EDGE + 0.9, 3.5, 15), 96, UIKit.ACCENT2).rotation.y = -PI / 2
	for z in [-27.0, 22.0]:
		Geo.box(self, Vector3(EDGE - X0 + 6, 6, 2), Vector3((X0 + EDGE) / 2, 3, z), Color(0.15, 0.15, 0.2))
	# north row: Lyra's house, container yard with crane, Mott's warehouse
	w._bld(Vector3(12, 9, 12), Vector3(70, 4.5, -14), Color(0.22, 0.27, 0.3))
	Geo.box(self, Vector3(1.4, 2.3, 0.1), Vector3(70, 1.15, -7.95), Color(0.2, 0.8, 0.8), false, 0.6)
	_container_yard(Vector3(86, 0, -16))
	_warehouse(Vector3(102, 0, -14), Vector3(12, 8, 12), Color(0.3, 0.24, 0.2), "KAI 4")
	Geo.box(self, Vector3(1.4, 2.3, 0.1), Vector3(102, 1.15, -7.95), Color(0.9, 0.9, 0.95), false, 0.6)
	# south row: fish market hall, Hask's house, the quay
	_fish_market(Vector3(77, 0, 12.5))
	w._bld(Vector3(7, 11, 9), Vector3(91, 5.5, 12.5), Color(0.28, 0.2, 0.24))
	Geo.box(self, Vector3(1.4, 2.3, 0.1), Vector3(91, 1.15, 7.95), Color(0.95, 0.5, 0.2), false, 0.6)
	_quay(Vector3(102, 0, 8))
	var casino := CasinoBuilding.new()
	add_child(casino)
	casino.build(w)
	# lamps
	for x in range(66, int(X1), 12):
		for z in [-5.4, 5.4]:
			Geo.box(self, Vector3(0.18, 4.5, 0.18), Vector3(x, 2.25, z), Color(0.2, 0.2, 0.22))
			Geo.box(self, Vector3(0.6, 0.15, 0.4), Vector3(x, 4.5, z), Color(0.7, 0.9, 1.0), false, 2.0)
			var l := OmniLight3D.new()
			l.position = Vector3(x, 4.3, z)
			l.light_color = Color(0.7, 0.85, 1.0)
			l.light_energy = 1.5
			l.omni_range = 11.0
			add_child(l)
			w.street_lights.append(l)
	Geo.label(self, Loc.t("world.saltwick"), Vector3(70, 7.6, -7.9), 200, Color(0.3, 0.9, 1.0))
	var front := Geo.label(self, Loc.t("district.saltwick"), Vector3(60, 3.6, -8.6), 72, Color(0.3, 0.9, 1.0))
	front.rotation.y = -PI / 2
	front.double_sided = false
	var back := Geo.label(self, Loc.t("district.lantern"), Vector3(60, 3.6, 8.6), 72, UIKit.ACCENT)
	back.rotation.y = PI / 2
	back.double_sided = false
	w.map_rects.append([Rect2(X0, -5, X1 - X0, 10), Color(0.2, 0.2, 0.22), "road"])

## Canal between the districts, crossed by a bridge on the main street.
func _canal() -> void:
	var w := world as World
	for zz in [[-30.0, -8.6], [8.6, 30.0]]:
		var len_z: float = zz[1] - zz[0]
		var cz: float = (zz[0] + zz[1]) / 2.0
		Geo.box(self, Vector3(5.6, 0.04, len_z), Vector3(60, 0.02, cz), Color(0.05, 0.14, 0.22), false, 0.2)
		for x in [57.1, 62.9]:
			Geo.box(self, Vector3(0.25, 1.0, len_z), Vector3(x, 0.5, cz), Color(0.35, 0.35, 0.38))
		w.map_rects.append([Rect2(57.2, zz[0], 5.6, len_z), Color(0.1, 0.25, 0.4), "water"])
	# bridge deck with railings
	Geo.box(self, Vector3(7, 0.08, 17), Vector3(60, 0.04, 0), Color(0.3, 0.3, 0.32))
	for z in [-8.4, 8.4]:
		Geo.box(self, Vector3(6, 1.0, 0.15), Vector3(60, 0.5, z), Color(0.45, 0.47, 0.5))
		for x in [57.2, 60, 62.8]:
			Geo.box(self, Vector3(0.3, 1.25, 0.3), Vector3(x, 0.62, z), Color(0.5, 0.5, 0.55))
	Geo.label(self, Loc.t("world.bridge"), Vector3(60, 1.25, -8.3), 40, Color(0.9, 0.9, 0.9))

func _container_yard(c: Vector3) -> void:
	var w := world as World
	# fence along the back and the sides; open towards the street
	for x in [c.x - 8, c.x + 8]:
		Geo.box(self, Vector3(0.1, 2.2, 12), Vector3(x, 1.1, c.z), Color(0.5, 0.55, 0.55))
	Geo.box(self, Vector3(16, 2.2, 0.1), Vector3(c.x, 1.1, c.z - 6), Color(0.5, 0.55, 0.55))
	var cols := [Color(0.75, 0.25, 0.15), Color(0.15, 0.4, 0.7), Color(0.85, 0.65, 0.15), Color(0.2, 0.55, 0.35)]
	var spots := [Vector3(-5, 0, -3.5), Vector3(-5, 2.6, -3.5), Vector3(-1, 0, -3.5), Vector3(4.5, 0, -3.5), Vector3(4.5, 2.6, -3.5), Vector3(4.5, 0, 0.5)]
	for i in spots.size():
		var p: Vector3 = c + (spots[i] as Vector3)
		var col: Color = cols[i % cols.size()]
		var box := Geo.box(self, Vector3(3.6, 2.6, 2.4), p + Vector3(0, 1.3, 0), col)
		for k in 7:
			Geo.box(box, Vector3(0.06, 2.4, 0.04), Vector3(-1.5 + k * 0.5, 0, -1.22), col.darkened(0.2), false)
	# crane
	var cr := c + Vector3(0.5, 0, 0)
	for sx in [-1.2, 1.2]:
		Geo.box(self, Vector3(0.35, 11, 0.35), cr + Vector3(sx, 5.5, -1.5), Color(0.95, 0.7, 0.1))
	Geo.box(self, Vector3(3.0, 0.5, 0.5), cr + Vector3(0, 11, -1.5), Color(0.95, 0.7, 0.1), false)
	Geo.box(self, Vector3(0.6, 0.6, 14), cr + Vector3(0, 11.4, 2.5), Color(0.95, 0.7, 0.1), false)
	Geo.box(self, Vector3(1.6, 1.4, 1.6), cr + Vector3(0, 10.2, -1.5), Color(0.2, 0.2, 0.25), false)
	Geo.cylinder(self, 0.03, 6, cr + Vector3(0, 8.3, 6), Color(0.1, 0.1, 0.1))
	Geo.box(self, Vector3(1.0, 0.3, 0.6), cr + Vector3(0, 5.2, 6), Color(0.9, 0.6, 0.1), false)
	var warn := OmniLight3D.new()
	warn.position = cr + Vector3(0, 12, 9)
	warn.light_color = Color(1.0, 0.3, 0.1)
	warn.light_energy = 1.0
	warn.omni_range = 6.0
	add_child(warn)
	Geo.label(self, Loc.t("world.docks"), c + Vector3(0, 3.0, 6.1), 72, Color(1.0, 0.8, 0.3))
	w.map_rects.append([Rect2(c.x - 8, c.z - 6, 16, 12), Color(0.45, 0.4, 0.3), "lot"])

func _warehouse(c: Vector3, size: Vector3, col: Color, sign_text: String) -> void:
	var w := world as World
	w._bld(size, c + Vector3(0, size.y / 2, 0), col)
	Geo.box(self, Vector3(4, 3.2, 0.1), c + Vector3(-3, 1.6, size.z / 2 + 0.02), Color(0.4, 0.42, 0.45), false)
	for i in 9:
		Geo.box(self, Vector3(4, 0.04, 0.05), c + Vector3(-3, 0.3 + i * 0.34, size.z / 2 + 0.08), Color(0.3, 0.32, 0.35), false)
	Geo.label(self, sign_text, c + Vector3(2.5, 4.2, size.z / 2 + 0.1), 110, Color(0.95, 0.95, 0.9))

func _fish_market(c: Vector3) -> void:
	var w := world as World
	# open hall: roof on posts, stalls under striped awnings
	for x in [-6.0, -2.0, 2.0, 6.0]:
		for z in [-3.5, 3.5]:
			Geo.box(self, Vector3(0.3, 4.2, 0.3), c + Vector3(x, 2.1, z), Color(0.3, 0.32, 0.35))
	Geo.box(self, Vector3(13.5, 0.3, 8), c + Vector3(0, 4.35, 0), Color(0.25, 0.3, 0.35), false)
	Geo.box(self, Vector3(13.5, 0.06, 8), c + Vector3(0, 0.04, 0), Color(0.45, 0.47, 0.48), false)
	var aw := [Color(0.9, 0.3, 0.25), Color(0.2, 0.6, 0.85), Color(0.95, 0.8, 0.3)]
	for i in 3:
		var sx := -4.0 + i * 4.0
		Geo.box(self, Vector3(3.0, 0.9, 1.0), c + Vector3(sx, 0.45, 0.6), Color(0.55, 0.42, 0.3))
		Geo.box(self, Vector3(2.9, 0.08, 0.9), c + Vector3(sx, 0.94, 0.6), Color(0.85, 0.92, 0.95), false, 0.2)
		for k in 5:
			Geo.box(self, Vector3(0.36, 0.06, 0.14), c + Vector3(sx - 1.0 + k * 0.5, 1.0, 0.5), Color(0.6, 0.7, 0.75), false, 0.3)
		var a := Geo.box(self, Vector3(3.2, 0.06, 1.6), c + Vector3(sx, 2.3, -0.1), aw[i], false)
		a.rotation.x = 0.35
	Geo.label(self, Loc.t("world.fish_market"), c + Vector3(0, 3.6, -4.05), 90, Color(1, 1, 1)).rotation.y = PI
	w.map_rects.append([Rect2(c.x - 6.75, c.z - 4, 13.5, 8), Color(0.35, 0.5, 0.6)])

func _quay(c: Vector3) -> void:
	var w := world as World
	Geo.box(self, Vector3(12, 0.06, 6), c + Vector3(0, 0.03, 3), Color(0.4, 0.38, 0.35), false)
	Geo.box(self, Vector3(14, 0.05, 14), c + Vector3(0, -0.01, 13), Color(0.05, 0.12, 0.2), false, 0.15)
	Geo.box(self, Vector3(12, 1.0, 0.2), c + Vector3(0, 0.5, 6.1), Color(0.35, 0.35, 0.38))
	for x in [-4.5, -1.5, 1.5, 4.5]:
		Geo.cylinder(self, 0.18, 0.6, c + Vector3(x, 0.3, 5.6), Color(0.15, 0.15, 0.17))
	for sx in [-6.0, 6.0]:
		Geo.box(self, Vector3(0.2, 1.0, 6), c + Vector3(sx, 0.5, 3), Color(0.35, 0.35, 0.38))
	# a small boat
	var b := c + Vector3(0, 0, 10)
	Geo.box(self, Vector3(2.0, 0.6, 5.0), b + Vector3(0, 0.1, 0), Color(0.85, 0.85, 0.8), false)
	Geo.box(self, Vector3(1.2, 0.9, 1.2), b + Vector3(0, 0.8, 0.6), Color(0.2, 0.45, 0.7), false)
	w.map_rects.append([Rect2(c.x - 6, c.z, 12, 6), Color(0.4, 0.38, 0.35), "lot"])
