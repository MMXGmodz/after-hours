class_name RentalPlaces
extends TownShops
## The newer places to rent or buy: a small lock-up in Saltwick, a workshop
## garage in the west, a loft on Beacon Avenue and a house in the south.
## Gate and sign until they are yours, then stations, storage, bed and safe.
## What is inside comes from data/properties.json.

const YELLOW := Color(0.95, 0.85, 0.2)

var doors: Dictionary = {}       # pid -> [Node3D]
var signs: Dictionary = {}       # pid -> Interactable
var items: Dictionary = {}       # uid -> [Interactable, size, name key, pid]
var shows: Dictionary = {}       # uid -> Node3D with the live content
var fixed: Array = []            # [area, Rect2] for build mode
var _last: Dictionary = {}
var _slow := 0.0

func build(p_world: World) -> void:
	world = p_world
	var v := CityPlan.shared().venues
	_lockup(v["lockup"]["rect"])
	_garage_west(v["garage_west"]["rect"])
	_loft(v["loft"]["rect"])
	_house(v["house"]["rect"])
	Game.session.equipment_changed.connect(func(_x: String) -> void: refresh())
	refresh()

# ------------------------------------------------------------------ shells
## Closed walls with one door in the south wall.
func _walls(r: Rect2, h: float, wall: Color, floor_c: Color, door_x: float, door_w: float, door_h: float, surf: String = "") -> void:
	var c := r.get_center()
	Geo.box(self, Vector3(r.size.x, 0.06, r.size.y), Vector3(c.x, 0.04, c.y), floor_c, true, 0.0, "planks" if floor_c.s > 0.3 else "concrete")
	Geo.box(self, Vector3(r.size.x, 0.16, r.size.y), Vector3(c.x, h, c.y), wall.lightened(0.1))
	Geo.box(self, Vector3(r.size.x, h, WALL), Vector3(c.x, h / 2, r.position.y + WALL / 2), wall, true, 0.0, surf)
	for x in [r.position.x + WALL / 2, r.end.x - WALL / 2]:
		Geo.box(self, Vector3(WALL, h, r.size.y), Vector3(x, h / 2, c.y), wall, true, 0.0, surf)
	var z := r.end.y - WALL / 2
	for seg in [[r.position.x, door_x - door_w / 2], [door_x + door_w / 2, r.end.x]]:
		var w: float = seg[1] - seg[0]
		Geo.box(self, Vector3(w, h, WALL), Vector3((seg[0] + seg[1]) / 2, h / 2, z), wall, true, 0.0, surf)
	Geo.box(self, Vector3(door_w, h - door_h, WALL), Vector3(door_x, door_h + (h - door_h) / 2, z), wall, true, 0.0, surf)
	for s in [-1.0, 1.0]:
		_b(Vector3(0.12, door_h, WALL + 0.1), Vector3(door_x + s * (door_w / 2 + 0.02), door_h / 2, z), wall.darkened(0.45), false)
	_b(Vector3(door_w + 0.28, 0.14, WALL + 0.1), Vector3(door_x, door_h + 0.05, z), wall.darkened(0.45), false)

func _roller_gate(pid: String, x: float, z: float, w: float, h: float, col: Color) -> void:
	var g := _b(Vector3(w, h, 0.1), Vector3(x, h / 2, z), col)
	for i in int(h / 0.3):
		Geo.box(g, Vector3(w, 0.04, 0.03), Vector3(0, -h / 2 + 0.2 + i * 0.3, 0.06), col.darkened(0.18), false)
	Geo.box(g, Vector3(0.5, 0.06, 0.05), Vector3(0, -h / 2 + 0.75, 0.08), Color(0.12, 0.12, 0.13), false)
	doors[pid] = [g]
	# box where the open gate is rolled up
	_b(Vector3(w + 0.3, 0.42, 0.42), Vector3(x, h + 0.2, z - 0.3), col.darkened(0.25), false)

func _front_door(pid: String, x: float, z: float, w: float, col: Color) -> void:
	var g := _b(Vector3(w, 2.2, 0.09), Vector3(x, 1.1, z), col)
	for k in 2:
		Geo.box(g, Vector3(w * 0.62, 0.78, 0.02), Vector3(0, -0.52 + k * 0.98, 0.05), col.lightened(0.12), false)
	Geo.box(g, Vector3(0.05, 0.2, 0.08), Vector3(w * 0.38, 0, 0.08), Color(0.8, 0.75, 0.6), false)
	doors[pid] = [g]

## Yellow board that opens the property list.
func _for_rent(pid: String, pos: Vector3) -> void:
	var pd: Dictionary = Game.db.properties[pid]
	var it := _use(pos, Vector3(0.9, 1.7, 0.3), "prompt.estate", {"name": Loc.t(String(pd["name_key"]))}, func(_p: Node) -> void: world.ui.open_estate(pid))
	Geo.box(it, Vector3(0.08, 1.2, 0.08), Vector3(0, 0.6, 0), Decor.METAL_DARK, false)
	Geo.box(it, Vector3(1.0, 0.62, 0.05), Vector3(0, 1.4, 0), YELLOW, false, 0.5)
	Geo.label(it, Loc.t("world.for_rent"), Vector3(0, 1.5, 0.04), 38, Color(0.1, 0.1, 0.1)).outline_size = 0
	Geo.label(it, "$%d / $%d" % [int(pd["deposit"]), int(pd["price"])], Vector3(0, 1.28, 0.04), 30, Color(0.55, 0.1, 0.1)).outline_size = 0
	signs[pid] = it

# ---------------------------------------------------------------- contents
func _item(pid: String, uid: String, pos: Vector3, yaw: float, size: Vector3, prompt: String, args: Dictionary, cb: Callable, name_key: String) -> Interactable:
	var it := _use(pos, size, prompt, args, cb)
	it.rotation.y = yaw
	items[uid] = [it, Vector2(size.x, size.z), name_key, pid]
	return it

func _station(pid: String, uid: String, pos: Vector3, yaw: float) -> void:
	var type := String(Game.db.properties[pid]["stations"][uid])
	var size: Vector3 = {"mix_station": Vector3(1.6, 1.4, 1.4), "pack_table": Vector3(2.6, 1.0, 1.0), "drying_rack": Vector3(1.9, 2.1, 0.7), "lab_table": Vector3(2.4, 1.0, 1.0), "roll_table": Vector3(1.6, 1.0, 0.7), "mixer_pro": Vector3(1.0, 1.1, 0.7)}[type]
	var it := _item(pid, uid, pos, yaw, size, "prompt.use_station", {"name": Loc.t("station." + type)}, func(_p: Node) -> void:
		if Game.session.stations.has(uid):
			world.ui.open_station(Game.session.stations[uid]), "station." + type)
	match type:
		"mix_station": Barn._mix_mesh(it)
		"pack_table": Barn._pack_mesh(it)
		"drying_rack": Barn._rack_mesh(it)
		"lab_table": Barn._lab_mesh(it)
		"roll_table":
			var h := Node3D.new()
			h.rotation.y = PI
			it.add_child(h)
			SmokeModels.table(h)
		"mixer_pro":
			Geo.box(it, Vector3(1.0, 0.8, 0.6), Vector3(0, 0.4, 0), Color(0.3, 0.3, 0.34), false)
			var m := ItemModels.build(it, "mixer_pro")
			m.position.y = 0.8
			m.rotation.y = PI
			m.scale = Vector3.ONE * 2.2
	if type in ["drying_rack", "roll_table"]:
		var show := Node3D.new()
		if type == "roll_table":
			show.rotation.y = PI
		it.add_child(show)
		shows[uid] = show

func _store(pid: String, uid: String, pos: Vector3, yaw: float) -> void:
	var type := String(Game.db.properties[pid]["storages"][uid])
	var rack := type == "garage_rack"
	var key := String(Game.db.stations[type]["name_key"])
	var it := _item(pid, uid, pos, yaw, Vector3(2.4, 2.2, 0.7) if rack else Vector3(0.6, 1.3, 0.6), "prompt.open", {"name": Loc.t(key)}, func(_p: Node) -> void:
		var st: Dictionary = Game.session.storages.get(uid, {})
		if not st.is_empty():
			world.ui.open_container(st["inv"], Loc.t(key)), key)
	if not rack:
		FurnitureModels.build(it, "cabinet")
		return
	for sx in [-1.15, 0.0, 1.15]:
		for sz in [-0.3, 0.3]:
			Geo.box(it, Vector3(0.05, 2.2, 0.05), Vector3(sx, 1.1, sz), Color(0.2, 0.3, 0.45), false)
	for i in 4:
		Geo.box(it, Vector3(2.35, 0.04, 0.64), Vector3(0, 0.2 + i * 0.6, 0), Color(0.68, 0.48, 0.26), false)
	var show := Node3D.new()
	it.add_child(show)
	shows[uid] = show

func _bed(pid: String, pos: Vector3, yaw: float, col: Color) -> void:
	var it := _item(pid, pid + "_bed", pos, yaw, Vector3(2.0, 0.6, 1.5), "prompt.sleep", {}, func(_p: Node) -> void: world._sleep(), "furn.bed")
	FurnitureModels.bed(it, Vector2(2.0, 1.5), col)

func _safe(pid: String, pos: Vector3, yaw: float) -> void:
	var it := _item(pid, pid + "_safe", pos, yaw, Vector3(1.0, 1.55, 0.85), "prompt.safe", {"cash": 0}, func(_p: Node) -> void: world.ui.open_safe(), "prompt.safe_name")
	Barn._safe_mesh(it)

func _furn(pid: String, id: String, pos: Vector3, yaw: float) -> void:
	var sz: Array = Game.db.furniture[id]["size"]
	var body := StaticBody3D.new()
	body.position = pos
	body.rotation.y = yaw
	add_child(body)
	FurnitureModels.build(body, id)
	LoungeShops._block(body, Vector3(float(sz[0]), FurnitureModels.height(id), float(sz[1])))
	var turned := absf(sin(yaw)) > 0.7
	var w := float(sz[1 if turned else 0])
	var d := float(sz[0 if turned else 1])
	fixed.append([pid, Rect2(pos.x - w / 2, pos.z - d / 2, w, d)])

# ------------------------------------------------------------------ places
func _lockup(r: Rect2) -> void:
	var c := r.get_center()
	var z := r.end.y
	_walls(r, 3.4, Color(0.45, 0.47, 0.48), Color(0.4, 0.4, 0.4), c.x, 3.2, 2.7, "concrete")
	_roller_gate("lockup", c.x, z - 0.1, 3.2, 2.7, Color(0.85, 0.42, 0.16))
	_b(Vector3(r.size.x + 0.4, 0.22, r.size.y + 0.4), Vector3(c.x, 3.55, c.y), Color(0.26, 0.27, 0.29), false)
	_b(Vector3(r.size.x, 0.34, 0.06), Vector3(c.x, 3.1, z + 0.04), Color(0.85, 0.42, 0.16), false)
	_sign("LOCK-UP 12", Vector3(c.x, 3.1, z + 0.09), 70, Color(1, 1, 1))
	_strip(Vector3(0.5, 0.08, 0.2), Vector3(c.x - 2.6, 2.6, z + 0.12), Color(1.0, 0.9, 0.7))
	_lamp(Vector3(c.x - 2.6, 2.4, z + 0.8), Color(1.0, 0.85, 0.6), 1.3, 5.0)
	Decor.hanging_lamp(self, Vector3(c.x, 2.8, c.y), 3.4, Color(0.95, 0.97, 1.0), 2.4, 9.0, false)
	var n := r.position.y + 0.25
	_station("lockup", "lockup_mix", Vector3(c.x - 2.2, 0.07, n + 1.1), PI)
	_store("lockup", "lockup_store", Vector3(c.x + 2.2, 0.07, n + 0.5), PI)
	Decor.crate(self, Vector3(r.position.x + 0.8, 0.07, z - 1.2), Vector3(0.8, 0.6, 0.8), Color(0.55, 0.42, 0.25), true)
	Decor.crate(self, Vector3(r.position.x + 0.8, 0.67, z - 1.2), Vector3(0.6, 0.4, 0.6), Color(0.62, 0.48, 0.28))
	fixed.append(["lockup", Rect2(r.position.x + 0.4, z - 1.6, 0.8, 0.8)])
	for k in 3:
		var t := MeshInstance3D.new()
		t.mesh = GeoMesh.tyre(0.33, 0.22)
		t.material_override = Geo.mat(Color(0.08, 0.08, 0.09), 0.0, 0.9)
		t.position = Vector3(r.end.x - 0.75, 0.19 + k * 0.23, z - 1.1)
		t.rotation = Vector3(0, 0, PI / 2)
		add_child(t)
	fixed.append(["lockup", Rect2(r.end.x - 1.1, z - 1.45, 0.7, 0.7)])
	_for_rent("lockup", Vector3(c.x + 2.4, 0, z + 0.6))

func _garage_west(r: Rect2) -> void:
	var c := r.get_center()
	var z := r.end.y
	_walls(r, 4.0, Color(0.5, 0.27, 0.2), Color(0.42, 0.42, 0.43), c.x, 3.6, 3.0, "brick")
	_roller_gate("garage_west", c.x, z - 0.1, 3.6, 3.0, Color(0.3, 0.45, 0.55))
	_b(Vector3(r.size.x + 0.3, 0.5, r.size.y + 0.3), Vector3(c.x, 4.25, c.y), Color(0.3, 0.29, 0.3), false)
	_b(Vector3(7.4, 0.75, 0.1), Vector3(c.x, 3.55, z + 0.06), Color(0.14, 0.2, 0.26), false)
	_sign("WESTSIDE GARAGE", Vector3(c.x, 3.55, z + 0.13), 110, Color(0.6, 0.9, 1.0))
	for s in [-1.0, 1.0]:
		_b(Vector3(1.8, 1.1, 0.06), Vector3(c.x + s * 4.1, 2.1, z + 0.02), Color(0.22, 0.24, 0.27), false)
		_b(Vector3(1.66, 0.96, 0.07), Vector3(c.x + s * 4.1, 2.1, z + 0.025), Color(0.55, 0.7, 0.75), false, 0.25)
		_b(Vector3(0.05, 0.96, 0.08), Vector3(c.x + s * 4.1, 2.1, z + 0.03), Color(0.22, 0.24, 0.27), false)
		Decor.hanging_lamp(self, Vector3(c.x + s * 2.9, 3.2, c.y - 0.5), 4.0, Color(0.9, 0.97, 1.0), 2.4, 10.0, false)
	_lamp(Vector3(c.x, 2.9, z + 1.2), Color(0.6, 0.9, 1.0), 1.2, 6.0)
	# striped floor lines, a car lift post and tools on the wall
	for s in [-1.0, 1.0]:
		_b(Vector3(0.1, 0.01, 5.0), Vector3(c.x + s * 1.7, 0.075, c.y + 1.6), YELLOW, false)
	var n := r.position.y + 0.25
	_station("garage_west", "west_mix", Vector3(c.x - 4.4, 0.07, n + 1.1), PI)
	_station("garage_west", "west_pack", Vector3(c.x - 1.6, 0.07, n + 0.75), PI)
	_station("garage_west", "west_dry", Vector3(c.x + 1.1, 0.07, n + 0.55), PI)
	_store("garage_west", "west_store1", Vector3(r.end.x - 0.75, 0.07, c.y - 2.2), PI / 2)
	_store("garage_west", "west_store2", Vector3(r.end.x - 0.75, 0.07, c.y + 0.6), PI / 2)
	_b(Vector3(0.05, 1.3, 2.6), Vector3(r.position.x + 0.29, 1.8, c.y + 1.2), Color(0.55, 0.42, 0.28), false)
	for k in 7:
		_b(Vector3(0.03, 0.35 + 0.1 * (k % 3), 0.05), Vector3(r.position.x + 0.33, 1.95 - 0.05 * (k % 3), c.y + 0.15 + k * 0.35), [Color(0.7, 0.72, 0.75), Color(0.8, 0.2, 0.15)][k % 2], false)
	_b(Vector3(0.6, 0.9, 1.6), Vector3(r.position.x + 0.65, 0.5, c.y + 1.2), Color(0.7, 0.16, 0.13))
	for k in 4:
		_b(Vector3(0.02, 0.16, 1.45), Vector3(r.position.x + 0.96, 0.2 + k * 0.2, c.y + 1.2), Color(0.8, 0.25, 0.2), false)
	fixed.append(["garage_west", Rect2(r.position.x + 0.3, c.y + 0.4, 0.7, 1.6)])
	_for_rent("garage_west", Vector3(c.x + 2.8, 0, z + 0.6))

func _loft(r: Rect2) -> void:
	var c := r.get_center()
	var z := r.end.y
	_walls(r, 3.6, Color(0.75, 0.7, 0.64), Color(0.5, 0.34, 0.22), c.x, 1.4, 2.25, "plaster")
	_front_door("loft", c.x, z - 0.12, 1.36, Color(0.16, 0.28, 0.32))
	_upper(r, 3.68, 2, Color(0.4, 0.27, 0.24))
	for s in [-1.0, 1.0]:
		_b(Vector3(1.7, 1.7, 0.05), Vector3(c.x + s * 2.5, 1.75, z + 0.02), Color(0.16, 0.17, 0.2), false)
		_b(Vector3(1.55, 1.55, 0.06), Vector3(c.x + s * 2.5, 1.75, z + 0.025), Color(1.0, 0.82, 0.55), false, 0.55)
		_b(Vector3(0.05, 1.55, 0.07), Vector3(c.x + s * 2.5, 1.75, z + 0.03), Color(0.16, 0.17, 0.2), false)
	_b(Vector3(2.2, 0.1, 1.0), Vector3(c.x, 2.6, z + 0.45), Color(0.16, 0.28, 0.32), false)
	_sign("BEACON LOFTS", Vector3(c.x, 2.95, z + 0.06), 64, Color(1.0, 0.85, 0.6))
	_lamp(Vector3(c.x, 2.3, z + 0.9), Color(1.0, 0.8, 0.55), 1.2, 5.0)
	Decor.hanging_lamp(self, Vector3(c.x - 0.6, 2.6, c.y - 1.6), 3.6, Color(1.0, 0.8, 0.55), 2.0, 8.0, false)
	Decor.hanging_lamp(self, Vector3(c.x + 0.8, 2.6, c.y + 2.2), 3.6, Color(1.0, 0.8, 0.55), 1.8, 8.0, false)
	var n := r.position.y + 0.25
	# brick back wall
	Geo.box(self, Vector3(r.size.x - 0.5, 3.4, 0.05), Vector3(c.x, 1.8, n + 0.02), Color(0.55, 0.3, 0.22), false, 0.0, "brick")
	_bed("loft", Vector3(r.position.x + 1.4, 0.07, n + 1.0), 0.0, Color(0.55, 0.25, 0.3))
	_station("loft", "loft_roller", Vector3(r.end.x - 1.4, 0.07, n + 0.55), PI)
	_station("loft", "loft_mixer", Vector3(r.end.x - 0.7, 0.07, n + 2.2), PI / 2)
	_store("loft", "loft_store", Vector3(r.end.x - 0.65, 0.07, n + 3.5), PI / 2)
	_furn("loft", "sofa", Vector3(r.position.x + 0.8, 0.07, c.y + 1.6), -PI / 2)
	_furn("loft", "tv_stand", Vector3(r.end.x - 0.6, 0.07, c.y + 1.6), PI / 2)
	_furn("loft", "plant", Vector3(r.position.x + 0.7, 0.07, z - 0.8), 0.3)
	_furn("loft", "floor_lamp", Vector3(r.position.x + 0.6, 0.07, c.y + 0.1), 0.0)
	Decor.rug(self, Vector3(c.x, 0.0, c.y + 1.6), Vector2(3.0, 2.2), Color(0.2, 0.35, 0.4))
	Decor.poster(self, Vector3(r.position.x + 0.29, 2.1, c.y + 1.6), PI / 2, Color(0.8, 0.45, 0.2), "BEACON")
	_for_rent("loft", Vector3(c.x - 1.6, 0, z + 0.6))

func _house(r: Rect2) -> void:
	var c := r.get_center()
	var z := r.end.y
	var dx := c.x
	var cream := Color(0.86, 0.82, 0.72)
	var trim := Color(0.95, 0.95, 0.93)
	_walls(r, 3.3, cream, Color(0.55, 0.38, 0.25), dx, 1.5, 2.25, "plaster")
	_front_door("house", dx, z - 0.12, 1.46, Color(0.55, 0.16, 0.14))
	# gable roof with chimney, windows with shutters, porch
	for s in [-1.0, 1.0]:
		var roof := Geo.box(self, Vector3(r.size.x + 1.0, 0.18, r.size.y / 2 * 1.28), Vector3(c.x, 4.75, c.y + s * r.size.y / 4 * 1.04), Color(0.33, 0.2, 0.18), false)
		roof.rotation.x = s * 0.52
	var gable := PrismMesh.new()
	gable.size = Vector3(r.size.y, 3.0, r.size.x - 0.1)
	var gm := MeshInstance3D.new()
	gm.mesh = gable
	gm.material_override = Geo.mat(cream.darkened(0.06))
	gm.position = Vector3(c.x, 4.75, c.y)
	gm.rotation.y = PI / 2
	add_child(gm)
	_b(Vector3(0.8, 2.6, 0.8), Vector3(c.x + 3.6, 5.8, c.y - 1.4), Color(0.5, 0.27, 0.2), false)
	for s in [-1.0, 1.0]:
		var wx: float = c.x + s * 4.0
		_b(Vector3(1.9, 1.4, 0.05), Vector3(wx, 1.75, z + 0.02), trim, false)
		_b(Vector3(1.7, 1.2, 0.06), Vector3(wx, 1.75, z + 0.025), Color(1.0, 0.84, 0.58), false, 0.5)
		_b(Vector3(0.06, 1.2, 0.08), Vector3(wx, 1.75, z + 0.03), trim, false)
		_b(Vector3(1.7, 0.06, 0.08), Vector3(wx, 1.75, z + 0.03), trim, false)
		for k in [-1.0, 1.0]:
			_b(Vector3(0.45, 1.4, 0.06), Vector3(wx + k * 1.2, 1.75, z + 0.03), Color(0.25, 0.4, 0.42), false)
		_b(Vector3(2.0, 0.25, 0.32), Vector3(wx, 0.92, z + 0.2), Color(0.45, 0.3, 0.2), false)
		for k in 7:
			ItemModels._m(self, ItemModels._sph(0.09), Vector3(wx - 0.8 + k * 0.27, 1.1, z + 0.22), [Color(0.95, 0.35, 0.4), Color(1.0, 0.8, 0.3), Color(0.85, 0.5, 0.95)][k % 3])
		_b(Vector3(0.14, 2.6, 0.14), Vector3(dx + s * 1.5, 1.3, z + 1.5), trim, false)
	_b(Vector3(3.6, 0.14, 1.9), Vector3(dx, 2.66, z + 0.85), Color(0.33, 0.2, 0.18), false)
	_lamp(Vector3(dx, 2.3, z + 0.8), Color(1.0, 0.82, 0.55), 1.4, 5.5)
	_sign("14", Vector3(dx + 1.05, 1.75, z + 0.03), 56, Color(0.25, 0.4, 0.42))
	# inside: living room on the west side, workroom behind a half wall
	for e in [[-3.6, -1.8], [-3.6, 2.4], [3.4, -1.8], [3.4, 2.4]]:
		Decor.hanging_lamp(self, Vector3(c.x + e[0], 2.55, c.y + e[1]), 3.3, Color(1.0, 0.82, 0.58), 1.7, 7.5, false)
	var n := r.position.y + 0.25
	_b(Vector3(0.14, 3.2, 5.4), Vector3(c.x + 0.2, 1.65, n + 2.7), cream.darkened(0.08))
	fixed.append(["house", Rect2(c.x + 0.1, n, 0.2, 5.4)])
	_bed("house", Vector3(r.position.x + 1.5, 0.07, n + 1.1), 0.0, Color(0.2, 0.35, 0.5))
	_safe("house", Vector3(c.x - 0.7, 0.07, n + 0.65), PI)
	_store("house", "house_store2", Vector3(c.x - 1.9, 0.07, n + 0.5), PI)
	_furn("house", "sofa", Vector3(r.position.x + 0.8, 0.07, c.y + 2.0), -PI / 2)
	_furn("house", "armchair", Vector3(r.position.x + 1.9, 0.07, z - 0.95), 0.0)
	_furn("house", "tv_stand", Vector3(c.x - 2.2, 0.07, c.y + 2.0), PI / 2)
	_furn("house", "plant", Vector3(r.position.x + 0.7, 0.07, c.y + 0.3), 0.7)
	_furn("house", "fridge", Vector3(r.end.x - 0.75, 0.07, z - 1.0), PI / 2)
	Decor.rug(self, Vector3(r.position.x + 2.6, 0.0, c.y + 2.0), Vector2(2.6, 2.2), Color(0.5, 0.25, 0.2))
	_station("house", "house_lab", Vector3(c.x + 1.9, 0.07, n + 0.7), PI)
	_station("house", "house_mix", Vector3(r.end.x - 1.3, 0.07, n + 1.1), PI)
	_station("house", "house_pack", Vector3(r.end.x - 0.85, 0.07, c.y + 0.2), PI / 2)
	_store("house", "house_store1", Vector3(c.x + 0.75, 0.07, n + 3.4), -PI / 2)
	Decor.poster(self, Vector3(r.position.x + 0.29, 2.1, c.y + 2.0), PI / 2, Color(0.2, 0.45, 0.6), "PORT VESPER")
	# front garden: path, fence, hedges, mailbox
	for s in [-1.0, 1.0]:
		_b(Vector3(3.6, 0.7, 0.6), Vector3(c.x + s * 4.2, 0.35, z + 0.75), Color(0.2, 0.4, 0.18), true)
	_for_rent("house", Vector3(dx - 2.05, 0, z + 1.5))

# -------------------------------------------------------------- live state
func refresh() -> void:
	var s := Game.session
	for pid in doors:
		var mine: bool = s.properties.has(pid)
		for d in doors[pid]:
			(d as Node3D).visible = not mine
			(d as CollisionObject3D).collision_layer = 0 if mine else 1
		var sg: Interactable = signs[pid]
		sg.visible = not mine
		sg.collision_layer = 0 if mine else (1 | 2)
	for uid in items:
		(items[uid][0] as Interactable).collision_layer = (1 | 2) if s.properties.has(items[uid][3]) else 0
	_last.clear()

func _process(delta: float) -> void:
	super(delta)
	_slow -= delta
	var s := Game.session
	if _slow > 0.0 or s == null:
		return
	_slow = 0.5
	if s.properties.has("house"):
		(items["house_safe"][0] as Interactable).prompt_args = {"cash": s.safe_cash}
	for uid in shows:
		var st: Station = s.stations.get(uid)
		var inv: Inventory = s.storages[uid]["inv"] if s.storages.has(uid) else null
		var key := ""
		if st != null:
			key = "%s|%s" % [st.output.to_array(), st.is_busy()]
		elif inv != null:
			key = str(inv.to_array())
		if String(_last.get(uid, "-")) == key:
			continue
		_last[uid] = key
		UIKit.clear(shows[uid])
		if inv != null:
			_show_goods(shows[uid], inv)
		elif st != null and st.type == "roll_table":
			SmokeModels.tray(shows[uid], st.output, st.is_busy())
		elif st != null:
			Barn._show_rack(shows[uid], st)

func _show_goods(show: Node3D, inv: Inventory) -> void:
	var k := 0
	for i in inv.size():
		var st := inv.get_slot(i)
		if st == null or k >= 20:
			continue
		var m := ItemModels.build(show, st.id)
		m.scale = Vector3.ONE * 1.2
		m.position = Vector3(-0.92 + (k % 5) * 0.46, 0.225 + (k / 5) * 0.6, 0)
		m.rotation.y = PI
		k += 1

## Furniture and stations take part in build mode.
func register_places() -> void:
	for uid in items:
		var e: Array = items[uid]
		world.placement.register(uid, e[0], String(e[3]), e[1], String(e[2]))
	for f in fixed:
		world.placement.add_fixed(f[0], f[1])

## In front of the station (its front is -Z).
func stand_pos(uid: String) -> Vector3:
	if not items.has(uid):
		return Vector3.INF
	var n: Node3D = items[uid][0]
	return n.position + Vector3(0, 0, -((items[uid][1] as Vector2).y / 2 + 0.55)).rotated(Vector3.UP, n.rotation.y)
