class_name RentalPlaces
extends TownShops
## The newer places to rent or buy: a small lock-up in Saltwick, a workshop
## garage in the west, a loft on Beacon Avenue and a house in the south.
## Gate and sign until they are yours, then stations, storage, bed and safe.
## What is inside comes from data/properties.json.

const YELLOW := Color(0.95, 0.85, 0.2)

## Stations that look like the ones you can buy and place yourself.
const MODEL_OF := {"pack_pro": "st_pack2", "chem_station": "st_chem", "lab_oven": "st_oven", "brick_press": "st_press"}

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
	_motel(v["motel"]["rect"])
	_bungalow(v["bungalow"]["rect"])
	_warehouse(v["warehouse"]["rect"])
	_mansion(v["mansion"]["rect"])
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

## Thin inner skin, so a room can have other colours than its front.
func _lining(r: Rect2, h: float, wall: Color, top: Color, door_x: float, door_w: float, door_h: float, surf: String = "plaster") -> void:
	var c := r.get_center()
	var t := 0.012
	var i := r.grow(-WALL - t / 2)
	Geo.box(self, Vector3(i.size.x, t, i.size.y), Vector3(c.x, h - 0.09, c.y), top, false, 0.0, "plaster")
	Geo.box(self, Vector3(i.size.x, h, t), Vector3(c.x, h / 2, i.position.y), wall, false, 0.0, surf)
	for x in [i.position.x, i.end.x]:
		Geo.box(self, Vector3(t, h, i.size.y), Vector3(x, h / 2, c.y), wall, false, 0.0, surf)
	for seg in [[i.position.x, door_x - door_w / 2 - 0.08], [door_x + door_w / 2 + 0.08, i.end.x]]:
		Geo.box(self, Vector3(seg[1] - seg[0], h, t), Vector3((seg[0] + seg[1]) / 2, h / 2, i.end.y), wall, false, 0.0, surf)
	Geo.box(self, Vector3(door_w + 0.16, h - door_h - 0.12, t), Vector3(door_x, (h + door_h + 0.12) / 2, i.end.y), wall, false, 0.0, surf)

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
	Geo.box(it, Vector3(1.24, 0.66, 0.05), Vector3(0, 1.4, 0), YELLOW, false, 0.12)
	Geo.label(it, Loc.t("world.for_rent"), Vector3(0, 1.52, 0.04), 32, Color(0.1, 0.1, 0.1)).outline_size = 0
	Geo.label(it, "$%d / $%d" % [int(pd["deposit"]), int(pd["price"])], Vector3(0, 1.27, 0.04), 30, Color(0.55, 0.1, 0.1)).outline_size = 0
	signs[pid] = it

# ---------------------------------------------------------------- contents
func _item(pid: String, uid: String, pos: Vector3, yaw: float, size: Vector3, prompt: String, args: Dictionary, cb: Callable, name_key: String) -> Interactable:
	var it := _use(pos, size, prompt, args, cb)
	it.rotation.y = yaw
	items[uid] = [it, Vector2(size.x, size.z), name_key, pid]
	return it

func _station(pid: String, uid: String, pos: Vector3, yaw: float) -> void:
	var type := String(Game.db.properties[pid]["stations"][uid])
	var model := String(MODEL_OF.get(type, ""))
	var fs: Array = Game.db.furniture[model]["size"] if model != "" else [1, 1]
	var size: Vector3 = Vector3(float(fs[0]), FurnitureModels.height(model), float(fs[1])) if model != "" else {"mix_station": Vector3(1.6, 1.4, 1.4), "pack_table": Vector3(2.6, 1.0, 1.0), "drying_rack": Vector3(1.9, 2.1, 0.7), "lab_table": Vector3(2.4, 1.0, 1.0), "roll_table": Vector3(1.6, 1.0, 0.7), "mixer_pro": Vector3(1.0, 1.1, 0.7)}[type]
	var it := _item(pid, uid, pos, yaw, size, "prompt.use_station", {"name": Loc.t("station." + type)}, func(_p: Node) -> void:
		if Game.session.stations.has(uid):
			world.ui.open_station(Game.session.stations[uid]), "station." + type)
	if model != "":
		FurnitureModels.build(it, model)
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
	_sign("LOCK-UP 12", Vector3(c.x, 3.1, z + 0.09), 70, Color(0.13, 0.1, 0.09))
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
	_sign("BEACON LOFTS", Vector3(c.x, 2.95, z + 0.06), 70, Color(0.13, 0.24, 0.28))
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
	_for_rent("house", Vector3(dx - 3.2, 0, z + 1.75))

## Picture, TV or sign on the wall: looks only, nothing to bump into.
func _hang(id: String, pos: Vector3, yaw: float) -> void:
	var h := Node3D.new()
	h.position = pos
	h.rotation.y = yaw
	add_child(h)
	FurnitureModels.build(h, id)

## Hipped roof: ridge along X, w by d at the eaves.
func _hip(w: float, d: float, h: float, at: Vector3, col: Color) -> void:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var a := Vector3(-w / 2, 0, -d / 2)
	var b := Vector3(w / 2, 0, -d / 2)
	var c := Vector3(w / 2, 0, d / 2)
	var e := Vector3(-w / 2, 0, d / 2)
	var l := Vector3(-(w - d) / 2, h, 0)
	var r := Vector3((w - d) / 2, h, 0)
	for t in [[e, l, r], [e, r, c], [b, r, l], [b, l, a], [c, r, b], [a, l, e]]:
		for p: Vector3 in t:
			st.set_uv(Vector2(p.x + p.y, p.z + p.y) * 0.25)
			st.add_vertex(p)
	st.generate_normals()
	var m := MeshInstance3D.new()
	m.mesh = st.commit()
	m.material_override = Geo.mat(col, 0.0, 0.85)
	m.position = at
	add_child(m)

func _window(x: float, y: float, z: float, w: float, h: float, frame: Color, lit: Color = Color(1.0, 0.84, 0.58), em: float = 0.5) -> void:
	_b(Vector3(w + 0.2, h + 0.2, 0.05), Vector3(x, y, z + 0.02), frame, false)
	_b(Vector3(w, h, 0.06), Vector3(x, y, z + 0.025), lit, false, em)
	_b(Vector3(0.05, h, 0.08), Vector3(x, y, z + 0.03), frame, false)
	_b(Vector3(w, 0.05, 0.08), Vector3(x, y, z + 0.03), frame, false)

## Two floors of doors along a walkway; only room 7 at the end is real.
func _motel(all: Rect2) -> void:
	var wall := Color(0.88, 0.62, 0.52)
	var teal := Color(0.1, 0.42, 0.42)
	var cream := Color(0.93, 0.88, 0.78)
	var r := Rect2(all.end.x - 8.0, all.position.y, 8.0, all.size.y)
	var c := r.get_center()
	var z := r.end.y
	_walls(r, 3.0, wall, Color(0.56, 0.4, 0.28), c.x, 1.3, 2.25, "plaster")
	_front_door("motel", c.x, z - 0.12, 1.26, teal)
	var w := all.size.x - r.size.x
	var lx := all.position.x + w / 2
	_b(Vector3(w, 3.08, r.size.y), Vector3(lx, 1.54, c.y), wall)
	_b(Vector3(all.size.x, 2.9, r.size.y - 1.4), Vector3(all.get_center().x, 4.62, c.y - 0.7), wall)
	_b(Vector3(all.size.x + 0.8, 0.22, r.size.y + 1.6), Vector3(all.get_center().x, 6.18, c.y + 0.4), cream, false)
	_b(Vector3(all.size.x + 0.84, 0.1, 0.1), Vector3(all.get_center().x, 6.18, z + 1.2), teal, false, 0.5)
	# walkway with railing on the upper floor
	_b(Vector3(all.size.x, 0.16, 1.5), Vector3(all.get_center().x, 3.16, z + 0.5), cream, false)
	_b(Vector3(all.size.x, 0.07, 0.07), Vector3(all.get_center().x, 4.2, z + 1.2), teal, false)
	for k in 41:
		_b(Vector3(0.035, 1.0, 0.035), Vector3(all.position.x + 0.05 + k * (all.size.x - 0.1) / 40, 3.72, z + 1.2), teal, false)
	for k in 5:
		_b(Vector3(0.14, 6.0, 0.14), Vector3(all.position.x + 0.1 + k * (all.size.x - 0.2) / 4, 3.05, z + 1.18), cream, false)
	for k in 5:
		var x := all.position.x + 2.0 + k * 4.0
		for f in 2:
			var fz := z if f == 0 else z - 1.4
			var y := 0.0 if f == 0 else 3.24
			var real := f == 0 and k > 2
			if not real:
				_b(Vector3(1.0, 2.1, 0.06), Vector3(x - 0.7, y + 1.05, fz + 0.03), teal, false)
				_sign(str(k + 1 + f * 5), Vector3(x - 0.7, y + 1.65, fz + 0.07), 34, cream)
				_window(x + 0.75, y + 1.45, fz, 1.2, 1.0, cream, [Color(1.0, 0.8, 0.5), Color(0.25, 0.3, 0.42), Color(0.55, 0.7, 1.0)][(k + f) % 3], [0.55, 0.0, 0.4][(k + f) % 3])
	for s in [-1.0, 1.0]:
		_window(c.x + s * 2.4, 1.6, z, 1.6, 1.1, cream)
	_sign("7", Vector3(c.x + 0.95, 1.75, z + 0.03), 50, teal)
	_lamp(Vector3(c.x, 2.4, z + 0.8), Color(1.0, 0.75, 0.55), 1.3, 5.5)
	# neon sign on a pole
	var px := all.position.x + 1.4
	_b(Vector3(0.22, 7.6, 0.22), Vector3(px, 3.8, z + 1.75), Decor.METAL_DARK)
	_b(Vector3(3.6, 1.7, 0.25), Vector3(px + 0.9, 7.5, z + 1.75), Color(0.12, 0.08, 0.16), false)
	_b(Vector3(3.7, 0.07, 0.3), Vector3(px + 0.9, 8.38, z + 1.75), Color(1.0, 0.45, 0.2), false, 2.0)
	_b(Vector3(3.7, 0.07, 0.3), Vector3(px + 0.9, 6.62, z + 1.75), Color(1.0, 0.45, 0.2), false, 2.0)
	_sign(Loc.t("world.motel"), Vector3(px + 0.9, 7.8, z + 1.89), 100, Color(1.0, 0.55, 0.65))
	_sign(Loc.t("world.vacancy"), Vector3(px + 0.9, 7.0, z + 1.89), 72, Color(0.4, 1.0, 0.85))
	_lamp(Vector3(px + 0.9, 7.2, z + 2.8), Color(1.0, 0.45, 0.5), 1.4, 7.0)
	# inside: one room, the shower corner behind a thin wall
	Decor.hanging_lamp(self, Vector3(c.x - 1.0, 2.3, c.y + 1.2), 3.0, Color(1.0, 0.74, 0.5), 1.6, 7.0, false)
	var n := r.position.y + 0.25
	_b(Vector3(0.1, 2.9, 3.0), Vector3(c.x + 1.3, 1.5, n + 1.5), wall.lightened(0.25))
	fixed.append(["motel", Rect2(c.x + 1.2, n, 0.2, 3.0)])
	_b(Vector3(2.3, 0.02, 3.0), Vector3(c.x + 2.55, 0.08, n + 1.5), Color(0.75, 0.82, 0.82), false)
	_furn("motel", "toilet_used", Vector3(r.end.x - 0.8, 0.07, n + 0.5), PI)
	_b(Vector3(0.6, 0.85, 0.45), Vector3(c.x + 1.75, 0.5, n + 0.35), Color(0.92, 0.92, 0.9))
	fixed.append(["motel", Rect2(c.x + 1.4, n, 0.7, 0.6)])
	_b(Vector3(0.55, 0.7, 0.03), Vector3(c.x + 1.75, 1.6, n + 0.03), Color(0.75, 0.85, 0.9), false, 0.15)
	Decor.hanging_lamp(self, Vector3(c.x + 2.5, 2.4, n + 1.5), 3.0, Color(0.85, 0.95, 1.0), 0.9, 4.0, false)
	_bed("motel", Vector3(r.position.x + 1.5, 0.07, n + 2.4), 0.0, Color(0.75, 0.42, 0.2))
	_store("motel", "motel_store", Vector3(r.position.x + 0.65, 0.07, n + 0.5), PI)
	_furn("motel", "armchair", Vector3(r.position.x + 0.95, 0.07, z - 1.1), -PI / 2)
	_furn("motel", "floor_lamp", Vector3(r.position.x + 0.6, 0.07, n + 3.7), 0.0)
	_furn("motel", "tv_stand", Vector3(r.end.x - 0.6, 0.07, c.y + 1.6), PI / 2)
	_hang("art_5", Vector3(r.position.x + 0.29, 1.45, n + 2.4), -PI / 2)
	Decor.rug(self, Vector3(c.x - 0.6, 0.0, c.y + 1.9), Vector2(2.6, 2.0), Color(0.25, 0.42, 0.42))
	_for_rent("motel", Vector3(c.x - 1.7, 0, z + 0.7))

func _bungalow(r: Rect2) -> void:
	var c := r.get_center()
	var z := r.end.y
	var wood := Color(0.55, 0.36, 0.22)
	var white := Color(0.92, 0.91, 0.87)
	var green := Color(0.4, 0.52, 0.42)
	_walls(r, 3.1, green, Color(0.58, 0.42, 0.28), c.x, 1.5, 2.25, "planks")
	_lining(r, 3.1, Color(0.8, 0.74, 0.62), Color(0.86, 0.84, 0.78), c.x, 1.5, 2.25)
	_front_door("bungalow", c.x, z - 0.12, 1.46, Color(0.85, 0.55, 0.16))
	# low hipped roof with wide eaves
	_b(Vector3(r.size.x + 1.8, 0.2, r.size.y + 1.8), Vector3(c.x, 3.28, c.y), white, false)
	_hip(r.size.x + 1.7, r.size.y + 1.7, 1.8, Vector3(c.x, 3.38, c.y), Color(0.3, 0.27, 0.27))
	_b(Vector3(0.9, 2.2, 0.9), Vector3(c.x + 3.4, 4.6, c.y - 1.6), Color(0.6, 0.57, 0.52), false)
	# porch along the whole front
	_b(Vector3(r.size.x, 0.12, 1.7), Vector3(c.x, 0.03, z + 0.85), wood, false)
	_b(Vector3(r.size.x + 1.0, 0.14, 2.0), Vector3(c.x, 2.92, z + 0.95), white, false)
	for k in 6:
		if k in [2, 3]:
			continue
		var x := r.position.x + 0.3 + k * (r.size.x - 0.6) / 5
		_b(Vector3(0.5, 0.9, 0.5), Vector3(x, 0.5, z + 1.6), Color(0.55, 0.5, 0.45))
		_b(Vector3(0.2, 2.0, 0.2), Vector3(x, 1.9, z + 1.6), white, false)
	for s in [-1.0, 1.0]:
		_b(Vector3(5.0, 0.08, 0.08), Vector3(c.x + s * 4.2, 0.95, z + 1.6), white, false)
		for k in 16:
			_b(Vector3(0.05, 0.85, 0.05), Vector3(c.x + s * (1.9 + k * 0.31), 0.5, z + 1.6), white, false)
		_window(c.x + s * 4.0, 1.65, z, 2.4, 1.2, white)
	# a bench swing for quiet evenings
	_b(Vector3(1.5, 0.08, 0.5), Vector3(c.x - 4.2, 0.55, z + 0.9), wood.lightened(0.1), false)
	_b(Vector3(1.5, 0.5, 0.06), Vector3(c.x - 4.2, 0.85, z + 0.66), wood.lightened(0.1), false)
	for s in [-0.72, 0.72]:
		_b(Vector3(0.02, 2.3, 0.02), Vector3(c.x - 4.2 + s, 1.72, z + 0.9), Decor.METAL, false)
	_lamp(Vector3(c.x, 2.4, z + 0.9), Color(1.0, 0.82, 0.55), 1.5, 6.0)
	_sign("31", Vector3(c.x + 1.05, 1.75, z + 0.03), 56, white)
	for e in [[-3.6, -1.6], [-3.6, 2.6], [3.6, -1.6], [3.6, 2.6]]:
		Decor.hanging_lamp(self, Vector3(c.x + e[0], 2.4, c.y + e[1]), 3.1, Color(1.0, 0.83, 0.6), 1.7, 7.5, false)
	var n := r.position.y + 0.25
	_b(Vector3(0.12, 3.0, 4.6), Vector3(c.x - 1.2, 1.55, n + 2.3), Color(0.82, 0.8, 0.72))
	fixed.append(["bungalow", Rect2(c.x - 1.3, n, 0.2, 4.6)])
	_bed("bungalow", Vector3(r.position.x + 1.5, 0.07, n + 1.2), 0.0, Color(0.3, 0.45, 0.36))
	_store("bungalow", "bungalow_store2", Vector3(c.x - 1.9, 0.07, n + 0.5), PI)
	_furn("bungalow", "coffee_table", Vector3(r.position.x + 2.6, 0.07, c.y + 2.6), PI / 2)
	_furn("bungalow", "sofa", Vector3(r.position.x + 0.8, 0.07, c.y + 2.6), -PI / 2)
	_hang("tv", Vector3(c.x - 1.3, 1.2, n + 3.6), PI / 2)
	_hang("art_4", Vector3(r.position.x + 0.29, 1.4, c.y + 2.6), -PI / 2)
	_furn("bungalow", "plant", Vector3(r.position.x + 0.7, 0.07, z - 0.8), 0.5)
	Decor.rug(self, Vector3(r.position.x + 2.6, 0.0, c.y + 2.6), Vector2(3.2, 2.6), Color(0.55, 0.35, 0.2))
	_station("bungalow", "bungalow_dry", Vector3(c.x + 0.4, 0.07, n + 0.55), PI)
	_station("bungalow", "bungalow_pack", Vector3(c.x + 3.4, 0.07, n + 0.75), PI)
	_store("bungalow", "bungalow_store1", Vector3(r.end.x - 0.75, 0.07, c.y + 0.3), PI / 2)
	_furn("bungalow", "fridge", Vector3(r.end.x - 0.75, 0.07, z - 1.0), PI / 2)
	_furn("bungalow", "table_wood", Vector3(c.x + 3.4, 0.07, c.y + 2.4), 0.0)
	_for_rent("bungalow", Vector3(c.x - 2.2, 0, z + 2.2))

func _warehouse(r: Rect2) -> void:
	var c := r.get_center()
	var z := r.end.y
	var tin := Color(0.47, 0.5, 0.52)
	var orange := Color(0.88, 0.42, 0.12)
	_walls(r, 5.6, tin, Color(0.4, 0.4, 0.41), c.x, 4.6, 3.8, "concrete")
	_lining(r, 5.6, Color(0.68, 0.65, 0.6), Color(0.6, 0.59, 0.57), c.x, 4.6, 3.8, "brick")
	_roller_gate("warehouse", c.x, z - 0.1, 4.6, 3.8, orange)
	# ribbed cladding and a saw-tooth roof
	for k in int(r.size.x / 0.5) + 1:
		var x := r.position.x + k * 0.5
		if absf(x - c.x) > 2.6:
			_b(Vector3(0.08, 5.6, 0.05), Vector3(x, 2.8, z + 0.02), tin.darkened(0.14), false)
	_b(Vector3(r.size.x, 0.5, 0.08), Vector3(c.x, 5.35, z + 0.05), orange, false)
	for k in 4:
		var x := r.position.x + 2.75 + k * 5.5
		var m := MeshInstance3D.new()
		var pm := PrismMesh.new()
		pm.left_to_right = 0.0
		pm.size = Vector3(5.5, 1.7, r.size.y)
		m.mesh = pm
		m.material_override = Geo.mat(tin.darkened(0.3))
		m.position = Vector3(x, 6.5, c.y)
		add_child(m)
		_b(Vector3(0.06, 1.1, r.size.y - 1.0), Vector3(x - 2.77, 6.45, c.y), Color(0.7, 0.85, 0.95), false, 0.35)
	_b(Vector3(9.0, 1.1, 0.12), Vector3(c.x, 4.7, z + 0.1), Color(0.12, 0.15, 0.18), false)
	_sign(Loc.t("world.warehouse"), Vector3(c.x, 4.7, z + 0.18), 130, orange.lightened(0.25))
	for s in [-1.0, 1.0]:
		_window(c.x + s * 6.8, 3.3, z, 3.2, 1.0, Color(0.2, 0.22, 0.25), Color(0.7, 0.85, 0.95), 0.3)
		_lamp(Vector3(c.x + s * 3.1, 3.6, z + 1.0), Color(1.0, 0.85, 0.6), 1.5, 7.0)
		_b(Vector3(0.18, 1.0, 0.18), Vector3(c.x + s * 2.7, 0.5, z + 0.5), Color(0.95, 0.75, 0.1))
	for e in [[-6.5, -3.5], [0.0, -3.5], [6.5, -3.5], [-6.5, 3.0], [0.0, 3.0], [6.5, 3.0]]:
		Decor.hanging_lamp(self, Vector3(c.x + e[0], 4.3, c.y + e[1]), 5.6, Color(0.93, 0.97, 1.0), 2.8, 10.0, false)
	# steel beams, floor lines
	for k in 4:
		_b(Vector3(r.size.x - 0.5, 0.3, 0.2), Vector3(c.x, 5.3, r.position.y + 2.0 + k * 4.0), Color(0.5, 0.2, 0.14), false)
	for s in [-1.0, 1.0]:
		_b(Vector3(0.1, 0.01, 9.0), Vector3(c.x + s * 2.4, 0.075, c.y + 3.0), YELLOW, false)
	var n := r.position.y + 0.25
	_station("warehouse", "warehouse_mix", Vector3(c.x - 6.2, 0.07, n + 1.1), PI)
	_station("warehouse", "warehouse_chem", Vector3(c.x - 3.2, 0.07, n + 0.6), PI)
	_station("warehouse", "warehouse_pack", Vector3(c.x - 0.2, 0.07, n + 0.7), PI)
	_station("warehouse", "warehouse_press", Vector3(c.x + 2.5, 0.07, n + 0.7), PI)
	for k in 4:
		_store("warehouse", "warehouse_store%d" % (k + 1), Vector3(r.position.x + 0.75, 0.07, n + 3.8 + k * 2.9), -PI / 2)
	# glazed office in the back corner
	var ox := r.end.x - 5.6
	var oz := n + 4.6
	var glass := Color(0.6, 0.78, 0.85)
	_b(Vector3(0.12, 1.0, 4.6), Vector3(ox, 0.55, n + 2.3), Color(0.75, 0.77, 0.78))
	_glass(Vector3(0.06, 1.5, 4.6), Vector3(ox, 1.8, n + 2.3))
	_b(Vector3(0.14, 0.12, 4.6), Vector3(ox, 2.6, n + 2.3), glass.darkened(0.6), false)
	_b(Vector3(3.6, 1.0, 0.12), Vector3(r.end.x - 2.05, 0.55, oz), Color(0.75, 0.77, 0.78))
	_glass(Vector3(3.6, 1.5, 0.06), Vector3(r.end.x - 2.05, 1.8, oz))
	_b(Vector3(5.4, 0.12, 0.14), Vector3(ox + 2.7, 2.6, oz), glass.darkened(0.6), false)
	fixed.append(["warehouse", Rect2(ox - 0.1, n, 0.2, 4.7)])
	fixed.append(["warehouse", Rect2(r.end.x - 3.85, oz - 0.1, 3.6, 0.2)])
	_furn("warehouse", "folding_table", Vector3(r.end.x - 2.4, 0.07, n + 1.5), PI)
	_furn("warehouse", "office_chair", Vector3(r.end.x - 2.4, 0.07, n + 0.7), PI)
	_furn("warehouse", "plant", Vector3(r.end.x - 0.7, 0.07, n + 4.0), 0.4)
	_hang("clock_wall", Vector3(r.end.x - 2.4, 1.9, n + 0.05), PI)
	# pallets with crates
	for e in [[4.2, 1.6], [6.6, 1.6], [6.6, 4.6]]:
		var p := Vector3(c.x + e[0], 0.07, c.y + e[1])
		_b(Vector3(1.6, 0.14, 1.2), p + Vector3(0, 0.07, 0), Color(0.6, 0.45, 0.27))
		Decor.crate(self, p + Vector3(-0.38, 0.14, 0), Vector3(0.72, 0.72, 0.9), Color(0.6, 0.45, 0.27), true)
		Decor.crate(self, p + Vector3(0.38, 0.14, 0), Vector3(0.72, 0.6, 0.9), Color(0.66, 0.5, 0.3), true)
		Decor.crate(self, p + Vector3(-0.1, 0.86, 0), Vector3(0.7, 0.55, 0.7), Color(0.55, 0.4, 0.24))
		fixed.append(["warehouse", Rect2(p.x - 0.8, p.z - 0.6, 1.6, 1.2)])
	_for_rent("warehouse", Vector3(c.x + 3.6, 0, z + 0.7))

func _mansion(r: Rect2) -> void:
	var c := r.get_center()
	var z := r.end.y
	var stone := Color(0.78, 0.66, 0.5)
	var trim := Color(0.86, 0.84, 0.8)
	var gold := Color(0.85, 0.65, 0.25)
	var slate := Color(0.24, 0.27, 0.33)
	_walls(r, 4.2, stone, Color(0.74, 0.73, 0.71), c.x, 2.2, 2.7, "plaster")
	_front_door("mansion", c.x, z - 0.12, 2.16, Color(0.3, 0.14, 0.09))
	_b(Vector3(2.2, 0.5, 0.1), Vector3(c.x, 2.45, z - 0.12), Color(1.0, 0.85, 0.6), false, 0.6)
	# upper floor, cornices, hipped slate roof
	_b(Vector3(r.size.x + 0.5, 0.25, r.size.y + 0.5), Vector3(c.x, 4.35, c.y), trim, false)
	_b(Vector3(r.size.x - 0.4, 3.4, r.size.y - 0.4), Vector3(c.x, 6.1, c.y), stone, false)
	_b(Vector3(r.size.x + 0.7, 0.3, r.size.y + 0.7), Vector3(c.x, 7.9, c.y), trim, false)
	_hip(r.size.x + 0.6, r.size.y + 0.6, 5.2, Vector3(c.x, 8.05, c.y), slate)
	for s in [-1.0, 1.0]:
		_b(Vector3(0.9, 2.4, 0.9), Vector3(c.x + s * 7.2, 11.0, c.y + 1.0), Color(0.62, 0.42, 0.34), false)
		for x in [4.6, 8.2]:
			_window(c.x + s * x, 2.1, z, 1.7, 2.1, trim, Color(0.95, 0.78, 0.5), 0.15)
			_window(c.x + s * x, 6.1, z - 0.2, 1.7, 1.9, trim, Color(0.45, 0.56, 0.68), 0.1)
			_b(Vector3(2.2, 0.18, 0.3), Vector3(c.x + s * x, 3.35, z + 0.1), trim, false)
	_window(c.x, 6.0, z - 0.2, 2.2, 2.3, trim, Color(0.95, 0.78, 0.5), 0.15)
	# portico with four columns and a gable
	for x in [-3.0, -1.55, 1.55, 3.0]:
		_b(Vector3(0.6, 0.25, 0.6), Vector3(c.x + x, 0.14, z + 1.5), trim)
		Geo.cylinder(self, 0.21, 3.7, Vector3(c.x + x, 2.1, z + 1.5), trim)
		_b(Vector3(0.56, 0.2, 0.56), Vector3(c.x + x, 4.0, z + 1.5), trim, false)
	_b(Vector3(7.2, 0.4, 2.1), Vector3(c.x, 4.3, z + 0.95), trim, false)
	var gm := MeshInstance3D.new()
	var gable := PrismMesh.new()
	gable.size = Vector3(7.2, 1.5, 2.0)
	gm.mesh = gable
	gm.material_override = Geo.mat(trim)
	gm.position = Vector3(c.x, 5.25, z + 0.95)
	add_child(gm)
	Geo.cylinder(self, 0.42, 0.06, Vector3(c.x, 5.05, z + 1.98), gold, 0.2).rotation.x = PI / 2
	_sign("V", Vector3(c.x, 5.05, z + 2.03), 90, Color(0.2, 0.1, 0.05))
	_b(Vector3(5.6, 0.05, 1.9), Vector3(c.x, 0.05, z + 0.95), Color(0.85, 0.83, 0.8), false)
	_lamp(Vector3(c.x, 3.4, z + 1.1), Color(1.0, 0.85, 0.6), 2.0, 8.0)
	for s in [-1.0, 1.0]:
		_b(Vector3(6.2, 0.8, 0.7), Vector3(c.x + s * 7.2, 0.4, z + 0.8), Color(0.18, 0.38, 0.17), true)
		ItemModels._m(self, ItemModels._sph(0.55), Vector3(c.x + s * 3.9, 1.1, z + 0.8), Color(0.18, 0.4, 0.17))
	# marble hall: checker floor, two chandeliers, golden trims
	for i in 10:
		for j in 14:
			if (i + j) % 2 == 0:
				_b(Vector3(1.0, 0.004, 1.0), Vector3(c.x - 4.5 + i, 0.075, r.position.y + 1.3 + j), Color(0.2, 0.2, 0.23), false)
	for e in [Vector3(0, 0, -2.6), Vector3(0, 0, 3.4)]:
		_chandelier(Vector3(c.x, 3.0, c.y) + e, 4.2)
	for e in [[-8.0, -4.0], [-8.0, 3.4], [8.0, -4.0], [8.0, 3.4]]:
		Decor.hanging_lamp(self, Vector3(c.x + e[0], 3.2, c.y + e[1]), 4.2, Color(1.0, 0.84, 0.6), 1.5, 9.0, false)
	var n := r.position.y + 0.25
	for s in [-1.0, 1.0]:
		var wx: float = c.x + s * 5.2
		for seg in [[0.0, 5.2], [8.2, 15.5]]:
			var l: float = seg[1] - seg[0]
			_b(Vector3(0.2, 4.1, l), Vector3(wx, 2.1, n + seg[0] + l / 2), stone.darkened(0.05))
			_b(Vector3(0.24, 0.12, l), Vector3(wx, 0.13, n + seg[0] + l / 2), gold, false)
			fixed.append(["mansion", Rect2(wx - 0.12, n + seg[0], 0.24, l)])
		_b(Vector3(0.22, 1.2, 3.0), Vector3(wx, 3.55, n + 6.7), stone.darkened(0.05), false)
		_furn("mansion", "clock_grand" if s < 0.0 else "display_cabinet", Vector3(wx - s * 0.36, 0.07, n + 3.2), s * PI / 2)
		_hang("art_3" if s < 0.0 else "art_6", Vector3(wx - s * 0.14, 1.5, n + 11.6), s * PI / 2)
		_furn("mansion", "plant", Vector3(c.x + s * 4.5, 0.07, n + 0.8), s)
	var rug := Node3D.new()
	rug.position = Vector3(c.x, 0.08, c.y + 1.0)
	rug.scale = Vector3(1.3, 1.0, 1.3)
	add_child(rug)
	FurnitureModels.build(rug, "rug_persian")
	# west wing: bedroom, lounge, very golden bathroom corner
	_bed("mansion", Vector3(r.position.x + 1.5, 0.07, n + 1.8), 0.0, Color(0.5, 0.1, 0.16))
	_safe("mansion", Vector3(c.x - 6.4, 0.07, n + 0.65), PI)
	_store("mansion", "mansion_store3", Vector3(c.x - 7.9, 0.07, n + 0.5), PI)
	_furn("mansion", "toilet_gold", Vector3(r.position.x + 0.75, 0.07, n + 5.4), -PI / 2)
	_furn("mansion", "sofa", Vector3(r.position.x + 0.8, 0.07, c.y + 4.2), -PI / 2)
	_furn("mansion", "coffee_table", Vector3(r.position.x + 2.2, 0.07, c.y + 4.2), PI / 2)
	_furn("mansion", "armchair", Vector3(r.position.x + 2.2, 0.07, z - 1.0), 0.0)
	_hang("tv", Vector3(c.x - 5.38, 1.2, c.y + 4.2), PI / 2)
	_hang("art_1", Vector3(r.position.x + 0.29, 1.6, c.y + 4.2), -PI / 2)
	_hang("art_5", Vector3(r.position.x + 0.29, 1.5, n + 1.8), -PI / 2)
	Decor.rug(self, Vector3(r.position.x + 2.3, 0.0, c.y + 4.2), Vector2(3.4, 3.0), Color(0.35, 0.12, 0.16))
	# east wing: the part the neighbours do not know about
	_station("mansion", "mansion_mix", Vector3(c.x + 6.5, 0.07, n + 1.1), PI)
	_station("mansion", "mansion_oven", Vector3(c.x + 8.4, 0.07, n + 0.65), PI)
	_station("mansion", "mansion_pack", Vector3(r.end.x - 0.85, 0.07, n + 3.6), PI / 2)
	_store("mansion", "mansion_store1", Vector3(r.end.x - 0.75, 0.07, c.y + 1.8), PI / 2)
	_store("mansion", "mansion_store2", Vector3(r.end.x - 0.75, 0.07, c.y + 4.8), PI / 2)
	_for_rent("mansion", Vector3(c.x - 4.6, 0, z + 1.7))

func _chandelier(at: Vector3, ceil_h: float) -> void:
	var gold := Color(0.9, 0.7, 0.28)
	Geo.cylinder(self, 0.015, ceil_h - at.y, Vector3(at.x, (ceil_h + at.y) / 2, at.z), gold)
	ItemModels._m(self, ItemModels._sph(0.12), at, gold, 0.1)
	for ring in [[0.75, 10, -0.1], [0.42, 6, 0.18]]:
		var t := TorusMesh.new()
		t.inner_radius = float(ring[0]) - 0.018
		t.outer_radius = float(ring[0]) + 0.018
		ItemModels._m(self, t, at + Vector3(0, ring[2], 0), gold, 0.1)
		for k in int(ring[1]):
			var a := TAU * k / int(ring[1])
			var p := at + Vector3(cos(a) * float(ring[0]), float(ring[2]), sin(a) * float(ring[0]))
			Geo.cylinder(self, 0.018, 0.12, p + Vector3(0, 0.07, 0), Color(0.98, 0.96, 0.9))
			ItemModels._m(self, ItemModels._sph(0.032), p + Vector3(0, 0.16, 0), Color(1.0, 0.82, 0.5), 3.0, Vector3.ZERO, Vector3(1, 1.6, 1))
			ItemModels._m(self, ItemModels._sph(0.028), p + Vector3(0, -0.09, 0), Color(0.85, 0.95, 1.0), 0.6, Vector3.ZERO, Vector3(1, 1.7, 1))
	_lamp(at + Vector3(0, -0.3, 0), Color(1.0, 0.84, 0.6), 1.5, 9.0)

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
	for uid: String in items:
		if uid.ends_with("_safe"):
			(items[uid][0] as Interactable).prompt_args = {"cash": s.safe_cash}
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
		elif st != null and st.type_id == "roll_table":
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
