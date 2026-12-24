class_name Barn
extends Node3D
## The barn on the field lane south of the park: a furnished production site
## for mushrooms, cocaine and meth. Mushroom beds show the crop growing,
## drying racks and the big storage racks show what lies on them, plus a
## brick press, lab table, crystal reactor, mixing station and a safe.
## Closed with a rent sign until rented.

const CENTER := Vector3(-40, 0, 36)
const W := 22.0
const D := 14.0
const H := 5.2
const WOOD := Color(0.42, 0.13, 0.11)

var world: Node
var doors: Array = []
var sign_it: Interactable
var items: Dictionary = {}       # uid -> Interactable
var shows: Dictionary = {}       # uid -> Node3D holder for live content
var _t := 0.0
var _last: Dictionary = {}
var _harvest: Dictionary = {}    # bed uid -> clusters still standing
const CLUSTERS := 8

static func spot(uid: String) -> Vector3:
	match uid:
		"barn_bed1": return CENTER + Vector3(-8.0, 0, -2.5)
		"barn_bed2": return CENTER + Vector3(-3.5, 0, -2.5)
		"barn_bed3": return CENTER + Vector3(-8.0, 0, 2.5)
		"barn_bed4": return CENTER + Vector3(-3.5, 0, 2.5)
		"barn_rack1": return CENTER + Vector3(-0.5, 0, 6.0)
		"barn_rack2": return CENTER + Vector3(2.0, 0, 6.0)
		"barn_lab": return CENTER + Vector3(3.0, 0, 1.2)
		"barn_reactor": return CENTER + Vector3(6.5, 0, 1.2)
		"barn_mix": return CENTER + Vector3(3.0, 0, -4.2)
		"barn_press": return CENTER + Vector3(6.5, 0, -4.2)
		"barn_store1": return CENTER + Vector3(10.2, 0, -3.8)
		"barn_store2": return CENTER + Vector3(10.2, 0, 0.2)
		"barn_store3": return CENTER + Vector3(10.2, 0, 4.2)
		"barn_safe": return CENTER + Vector3(-9.8, 0, 5.6)
		"barn_pill": return CENTER + Vector3(0.0, 0, 1.2)
		"barn_pack": return CENTER + Vector3(6.0, 0, 5.9)
	return Vector3.INF

## Where a worker stands to run a barn station.
static func stand_pos(uid: String) -> Vector3:
	var p := spot(uid)
	if p == Vector3.INF:
		return p
	if uid.begins_with("barn_bed"):
		return p + Vector3(1.75, 0, 0)
	if uid.begins_with("barn_rack"):
		return p + Vector3(0, 0, -1.1)
	return p + Vector3(0, 0, -1.2)

func build(p_world: Node) -> void:
	world = p_world
	_shell()
	_road()
	var s := Game.session
	for uid in ["barn_bed1", "barn_bed2", "barn_bed3", "barn_bed4"]:
		_station_item(uid, Vector3(3.0, 0.9, 2.2), _bed_mesh)
	for uid in ["barn_rack1", "barn_rack2"]:
		_station_item(uid, Vector3(1.9, 2.1, 0.7), _rack_mesh)
	_station_item("barn_lab", Vector3(2.4, 1.0, 1.0), _lab_mesh)
	_station_item("barn_reactor", Vector3(1.4, 1.9, 1.4), _reactor_mesh)
	_station_item("barn_mix", Vector3(1.4, 1.4, 1.4), _mix_mesh)
	_station_item("barn_press", Vector3(1.6, 2.4, 1.2), _press_mesh)
	_station_item("barn_pill", Vector3(1.8, 1.9, 1.0), _pill_mesh)
	_station_item("barn_pack", Vector3(2.6, 1.0, 1.0), _pack_mesh)
	for uid in ["barn_store1", "barn_store2", "barn_store3"]:
		var it := _it(spot(uid), Vector3(0.9, 2.5, 3.4), "prompt.open", {"name": Loc.t("station.barn_storage")})
		it.set_meta("uid", uid)
		_storage_mesh(it)
		var u: String = uid
		it.action_cb = func(_p: Node) -> void:
			var st: Dictionary = Game.session.storages.get(u, {})
			if not st.is_empty():
				(world as World).ui.open_container(st["inv"], Loc.t("station.barn_storage"))
		items[uid] = it
	var safe := _it(spot("barn_safe"), Vector3(1.1, 1.6, 0.9), "prompt.safe", {"cash": 0})
	_safe_mesh(safe)
	safe.action_cb = func(_p: Node) -> void: (world as World).ui.open_safe()
	items["barn_safe"] = safe
	_humidifier(CENTER + Vector3(-5.75, 0, 0))
	s.equipment_changed.connect(func(_x: String) -> void: refresh())
	refresh()

# ------------------------------------------------------------------ shell
func _shell() -> void:
	var c := CENTER
	Geo.box(self, Vector3(W, 0.04, D), c + Vector3(0, 0.02, 0), Color(0.55, 0.55, 0.53))
	# walls with a wide door on the north side
	var t := 0.25
	Geo.box(self, Vector3(t, H, D), c + Vector3(-W / 2, H / 2, 0), WOOD)
	Geo.box(self, Vector3(t, H, D), c + Vector3(W / 2, H / 2, 0), WOOD)
	Geo.box(self, Vector3(W, H, t), c + Vector3(0, H / 2, D / 2), WOOD)
	var door_w := 4.0
	var seg := (W - door_w) / 2.0
	for sx in [-1.0, 1.0]:
		Geo.box(self, Vector3(seg, H, t), c + Vector3(sx * (W / 2 - seg / 2), H / 2, -D / 2), WOOD)
	Geo.box(self, Vector3(door_w, H - 3.2, t), c + Vector3(0, 3.2 + (H - 3.2) / 2, -D / 2), WOOD)
	# white trim around the door and the corners, typical barn look
	for sx in [-1.0, 1.0]:
		Geo.box(self, Vector3(0.18, 3.2, 0.06), c + Vector3(sx * door_w / 2, 1.6, -D / 2 - 0.15), Color(0.92, 0.92, 0.9), false)
		Geo.box(self, Vector3(0.2, H, 0.2), c + Vector3(sx * W / 2, H / 2, -D / 2 - 0.05), Color(0.92, 0.92, 0.9), false)
	Geo.box(self, Vector3(door_w + 0.2, 0.18, 0.06), c + Vector3(0, 3.2, -D / 2 - 0.15), Color(0.92, 0.92, 0.9), false)
	# vertical boards outside
	for i in int(W / 0.9):
		var x := -W / 2 + 0.45 + i * 0.9
		if absf(x) > door_w / 2 + 0.2:
			Geo.box(self, Vector3(0.05, H, 0.04), c + Vector3(x, H / 2, -D / 2 - 0.14), WOOD.darkened(0.25), false)
	# ceiling and gable roof
	Geo.box(self, Vector3(W, 0.12, D), c + Vector3(0, H, 0), Color(0.25, 0.2, 0.18), false)
	for sz in [-1.0, 1.0]:
		var roof := Geo.box(self, Vector3(W + 0.8, 0.2, D / 2 * 1.25), c + Vector3(0, H + 1.6, sz * D / 4), Color(0.22, 0.22, 0.25), false)
		roof.rotation.x = sz * 0.5
	for sx in [-1.0, 1.0]:
		Geo.box(self, Vector3(0.2, 1.6, D * 0.62), c + Vector3(sx * W / 2, H + 0.8, 0), WOOD, false)
		Geo.box(self, Vector3(0.2, 1.4, D * 0.3), c + Vector3(sx * W / 2, H + 2.2, 0), WOOD, false)
	# inside: beams, lamps, windows
	for x in [-7.0, 0.0, 7.0]:
		Geo.box(self, Vector3(0.3, 0.35, D), c + Vector3(x, H - 0.3, 0), Color(0.3, 0.24, 0.2), false)
		Geo.box(self, Vector3(0.3, H, 0.3), c + Vector3(x, H / 2, D / 2 - 0.4), Color(0.3, 0.24, 0.2), x != 0.0)
	for p in [Vector3(-6, 0, -2), Vector3(-6, 0, 3), Vector3(1.5, 0, -2), Vector3(5, 0, 3), Vector3(8, 0, -3)]:
		Decor.hanging_lamp(self, c + Vector3(p.x, H - 0.9, p.z), H, Color(1.0, 0.85, 0.55), 2.0, 9.0, false)
	for z in [-3.0, 3.0]:
		Decor.window(self, c + Vector3(-W / 2 + 0.14, 2.6, z), true)
	Geo.label(self, Loc.t("world.barn"), c + Vector3(0, H + 0.6, -D / 2 - 0.25), 120, Color(0.95, 0.92, 0.85)).rotation.y = PI
	(world as World).map_rects.append([Rect2(c.x - W / 2, c.z - D / 2, W, D), Color(0.55, 0.2, 0.18)])
	# sliding doors (closed until rented)
	for sx in [-1.0, 1.0]:
		var d := Geo.box(self, Vector3(door_w / 2, 3.2, 0.12), c + Vector3(sx * door_w / 4, 1.6, -D / 2 - 0.08), WOOD.lightened(0.05))
		Geo.box(d, Vector3(door_w / 2 - 0.2, 0.12, 0.02), Vector3(0, 0, -0.08), Color(0.92, 0.92, 0.9), false).rotation.z = sx * 0.95
		doors.append(d)
	sign_it = Interactable.new()
	sign_it.position = c + Vector3(3.2, 0, -D / 2 - 1.0)
	sign_it.prompt_key = "prompt.rent"
	var pd: Dictionary = Game.db.properties["barn"]
	sign_it.prompt_args = {"name": Loc.t("property.barn"), "deposit": int(pd["deposit"])}
	add_child(sign_it)
	sign_it.setup_shape(Vector3(0.9, 1.6, 0.3))
	(sign_it.get_child(0) as CollisionShape3D).position.y = 0.8
	Geo.box(sign_it, Vector3(0.08, 1.2, 0.08), Vector3(0, 0.6, 0), Decor.METAL_DARK, false)
	var board := Geo.box(sign_it, Vector3(0.9, 0.55, 0.05), Vector3(0, 1.35, 0), Color(0.95, 0.85, 0.2), false, 0.5)
	board.rotation.y = PI
	Geo.label(sign_it, Loc.t("world.for_rent"), Vector3(0, 1.35, -0.04), 40, Color(0.1, 0.1, 0.1)).rotation.y = PI
	sign_it.action_cb = func(_p: Node) -> void:
		var r := Game.session.rent_property("barn")
		if r["ok"]:
			Sfx.play(self, "done")
		else:
			Sfx.play(self, "error")
			Game.session.toast.emit(Loc.t(String(r["err"])))

## Field lane from the park to the barn, with a few haystacks and a fence.
func _road() -> void:
	var c := CENTER
	Geo.box(self, Vector3(5, 0.03, 6), c + Vector3(0, 0.02, -D / 2 - 3.5), Color(0.45, 0.38, 0.28), false)
	for x in [-13.5, 13.5]:
		Geo.cylinder(self, 0.8, 1.0, c + Vector3(x, 0.5, -3.0), Color(0.85, 0.72, 0.35)).rotation.z = PI / 2
	for i in 9:
		Geo.box(self, Vector3(0.1, 1.0, 0.1), Vector3(c.x - W / 2 - 1.5, 0.5, c.z - D / 2 + i * 1.75), Color(0.5, 0.38, 0.25), false)
	Geo.box(self, Vector3(0.06, 0.08, D), Vector3(c.x - W / 2 - 1.5, 0.85, c.z), Color(0.5, 0.38, 0.25), false)

func _humidifier(pos: Vector3) -> void:
	var b := Geo.box(self, Vector3(1.3, 1.25, 1.1), pos + Vector3(0, 0.75, 0), Color(0.93, 0.94, 0.95))
	Geo.box(self, Vector3(1.35, 0.25, 1.15), pos + Vector3(0, 0.12, 0), Color(0.12, 0.12, 0.14), false)
	Geo.box(self, Vector3(0.8, 0.4, 0.04), pos + Vector3(0, 0.85, -0.56), Color(0.1, 0.1, 0.12), false)
	var cols := [Color(0.2, 0.6, 1.0), Color(0.25, 0.25, 0.28), Color(1.0, 0.25, 0.2)]
	for i in 3:
		Geo.cylinder(self, 0.06, 0.05, pos + Vector3(-0.22 + i * 0.22, 0.85, -0.6), cols[i], 1.2).rotation.x = PI / 2
	b.set_meta("decor", true)

# ------------------------------------------------------------------ stations
func _it(pos: Vector3, size: Vector3, key: String, args: Dictionary) -> Interactable:
	var it := Interactable.new()
	it.position = pos
	it.prompt_key = key
	it.prompt_args = args
	add_child(it)
	it.setup_shape(size)
	(it.get_child(0) as CollisionShape3D).position.y = size.y / 2.0
	return it

func _station_item(uid: String, size: Vector3, mesh_fn: Callable) -> void:
	var type := String(Game.db.properties["barn"]["stations"].get(uid, "pill_press"))
	var it := _it(spot(uid), size, "prompt.use_station", {"name": Loc.t("station." + type)})
	mesh_fn.call(it)
	var show := Node3D.new()
	show.name = "Show"
	it.add_child(show)
	shows[uid] = show
	var u := uid
	it.action_cb = func(_p: Node) -> void:
		if Game.session.stations.has(u):
			(world as World).ui.open_station(Game.session.stations[u])
	items[uid] = it

func _bed_mesh(it: Node3D) -> void:
	var metal := Color(0.62, 0.64, 0.68)
	Geo.box(it, Vector3(3.0, 0.08, 2.2), Vector3(0, 0.72, 0), metal, false)
	for sx in [-1.0, 1.0]:
		Geo.box(it, Vector3(0.06, 0.25, 2.2), Vector3(sx * 1.5, 0.86, 0), metal, false)
		Geo.box(it, Vector3(3.0, 0.25, 0.06), Vector3(0, 0.86, sx * 1.1), metal, false)
		for sz in [-1.0, 1.0]:
			Geo.box(it, Vector3(0.07, 0.72, 0.07), Vector3(sx * 1.42, 0.36, sz * 1.02), metal.darkened(0.2), false)
	Geo.box(it, Vector3(2.9, 0.12, 2.1), Vector3(0, 0.82, 0), Color(0.33, 0.22, 0.13), false)

func _rack_mesh(it: Node3D) -> void:
	var w := Color(0.9, 0.9, 0.92)
	for sx in [-0.9, 0.9]:
		Geo.box(it, Vector3(0.05, 2.0, 0.05), Vector3(sx, 1.0, -0.3), w, false)
		Geo.box(it, Vector3(0.05, 2.0, 0.05), Vector3(sx, 1.0, 0.3), w, false)
	for i in 5:
		Geo.box(it, Vector3(1.8, 0.03, 0.6), Vector3(0, 0.3 + i * 0.4, 0), w, false)

func _lab_mesh(it: Node3D) -> void:
	Geo.box(it, Vector3(2.4, 0.08, 0.95), Vector3(0, 0.92, 0), Color(0.86, 0.88, 0.9), false)
	for sx in [-1.1, 1.1]:
		Geo.box(it, Vector3(0.08, 0.9, 0.85), Vector3(sx, 0.45, 0), Color(0.5, 0.52, 0.56), false)
	var a := ItemModels.build(it, "lab_reagent")
	a.position = Vector3(-0.8, 0.96, 0.1)
	a.scale = Vector3.ONE * 1.6
	var tray := ItemModels.build(it, "coca_paste")
	tray.position = Vector3(0.2, 0.96, 0)
	tray.scale = Vector3.ONE * 2.2

func _reactor_mesh(it: Node3D) -> void:
	Geo.cylinder(it, 0.55, 1.4, Vector3(0, 0.9, 0), Color(0.75, 0.77, 0.8))
	Geo.cylinder(it, 0.58, 0.1, Vector3(0, 1.62, 0), Color(0.4, 0.42, 0.46))
	Geo.cylinder(it, 0.3, 0.06, Vector3(0, 1.68, 0), Color(0.4, 0.8, 1.0), 1.4)
	for a in 3:
		var ang := a * TAU / 3
		Geo.box(it, Vector3(0.08, 0.3, 0.08), Vector3(cos(ang) * 0.45, 0.15, sin(ang) * 0.45), Color(0.2, 0.2, 0.22), false)
	Geo.box(it, Vector3(0.4, 0.3, 0.05), Vector3(0, 1.0, -0.57), Color(0.1, 0.1, 0.12), false)

func _mix_mesh(it: Node3D) -> void:
	var cyl := CylinderMesh.new()
	cyl.top_radius = 0.65
	cyl.bottom_radius = 0.45
	cyl.height = 0.9
	var mi := MeshInstance3D.new()
	mi.mesh = cyl
	mi.position = Vector3(0, 0.95, 0)
	mi.material_override = Geo.mat(Color(0.3, 0.33, 0.4), 0.0, 0.4)
	it.add_child(mi)
	Geo.cylinder(it, 0.12, 0.5, Vector3(0, 0.25, 0), Color(0.2, 0.2, 0.22))
	Geo.cylinder(it, 0.6, 0.03, Vector3(0, 1.38, 0), Color(0.12, 0.12, 0.14))
	Geo.box(it, Vector3(0.12, 1.2, 0.12), Vector3(0.75, 1.0, 0), Color(0.6, 0.62, 0.66), false)
	Geo.box(it, Vector3(0.9, 0.1, 0.12), Vector3(0.35, 1.6, 0), Color(0.6, 0.62, 0.66), false)

func _press_mesh(it: Node3D) -> void:
	var red := Color(0.8, 0.14, 0.1)
	Geo.box(it, Vector3(1.2, 0.08, 0.9), Vector3(0, 0.95, 0), Color(0.75, 0.75, 0.77), false)
	Geo.box(it, Vector3(1.25, 0.06, 0.95), Vector3(0, 0.9, 0), red, false)
	Geo.box(it, Vector3(0.5, 0.9, 0.5), Vector3(0, 0.45, 0), Color(0.15, 0.15, 0.17), false)
	# open steel mould; the ram above it is part of the live state
	Geo.box(it, Vector3(0.62, 0.05, 0.46), Vector3(-0.1, 1.01, 0.05), Color(0.1, 0.1, 0.12), false)
	for sx in [-1.0, 1.0]:
		Geo.box(it, Vector3(0.05, 0.2, 0.46), Vector3(-0.1 + sx * 0.285, 1.1, 0.05), Color(0.1, 0.1, 0.12), false)
	Geo.box(it, Vector3(0.62, 0.2, 0.05), Vector3(-0.1, 1.1, 0.255), Color(0.1, 0.1, 0.12), false)
	Geo.box(it, Vector3(0.28, 2.3, 0.28), Vector3(0.42, 1.95, 0.28), red, false)
	Geo.box(it, Vector3(0.2, 2.1, 0.12), Vector3(-0.1, 2.05, 0.36), red.darkened(0.15), false)
	# cross beam that carries the ram
	Geo.box(it, Vector3(0.95, 0.2, 0.34), Vector3(0.1, 2.45, 0.16), red, false)
	for a in 4:
		Geo.box(it, Vector3(0.35, 0.04, 0.04), Vector3(0.42, 1.9, 0.12), Color(0.7, 0.7, 0.72), false).rotation.z = a * PI / 4

## Packaging table: steel top, a shelf of zip bags, two trays, a scale.
func _pack_mesh(it: Node3D) -> void:
	var metal := Color(0.62, 0.64, 0.68)
	Geo.box(it, Vector3(2.6, 0.06, 1.0), Vector3(0, 0.92, 0), Color(0.78, 0.8, 0.82), false)
	Geo.box(it, Vector3(2.6, 0.05, 0.05), Vector3(0, 0.97, -0.48), metal, false)
	for sx in [-1.2, 1.2]:
		for sz in [-0.42, 0.42]:
			Geo.box(it, Vector3(0.06, 0.9, 0.06), Vector3(sx, 0.45, sz), metal, false)
		Geo.box(it, Vector3(0.06, 0.8, 0.06), Vector3(sx, 1.35, 0.45), metal, false)
	Geo.box(it, Vector3(2.5, 0.04, 0.3), Vector3(0, 1.45, 0.36), Color(0.2, 0.2, 0.22), false)
	Geo.box(it, Vector3(2.5, 0.04, 0.32), Vector3(0, 1.72, 0.36), Color(0.2, 0.2, 0.22), false)
	for k in 8:
		var bag := ItemModels.build(it, "baggie")
		bag.scale = Vector3.ONE * 1.6
		bag.position = Vector3(-1.0 + k * 0.28, 1.47, 0.36)
	for tx in [-0.8, -0.1]:
		Geo.box(it, Vector3(0.55, 0.03, 0.38), Vector3(tx, 0.965, -0.05), Color(0.18, 0.18, 0.2), false)
	Geo.box(it, Vector3(0.45, 0.05, 0.4), Vector3(0.75, 0.97, -0.05), Color(0.1, 0.1, 0.12), false)
	Geo.box(it, Vector3(0.08, 0.04, 0.3), Vector3(0.62, 1.01, -0.05), Color(0.7, 0.7, 0.72), false)
	Geo.box(it, Vector3(0.12, 0.05, 0.06), Vector3(0.9, 1.01, -0.2), Color(0.2, 0.9, 0.5), false, 1.0)

func _storage_mesh(it: Node3D) -> void:
	var metal := Color(0.45, 0.47, 0.5)
	for sz in [-1.65, 0.0, 1.65]:
		for sx in [-0.4, 0.4]:
			Geo.box(it, Vector3(0.06, 2.4, 0.06), Vector3(sx, 1.2, sz), metal, false)
	for i in 4:
		Geo.box(it, Vector3(0.85, 0.04, 3.3), Vector3(0, 0.2 + i * 0.7, 0), Color(0.72, 0.46, 0.2), false)
	var show := Node3D.new()
	show.name = "Show"
	it.add_child(show)
	shows[String(it.get_meta("uid", ""))] = show

func _safe_mesh(it: Node3D) -> void:
	Geo.box(it, Vector3(1.0, 1.5, 0.8), Vector3(0, 0.75, 0), Color(0.14, 0.14, 0.16), false)
	Geo.box(it, Vector3(0.8, 1.25, 0.03), Vector3(0, 0.78, -0.41), Color(0.2, 0.2, 0.22), false)
	for e in [[Vector3(0.82, 0.04, 0.02), Vector3(0, 1.41, -0.43)], [Vector3(0.82, 0.04, 0.02), Vector3(0, 0.15, -0.43)],
			[Vector3(0.04, 1.28, 0.02), Vector3(-0.41, 0.78, -0.43)], [Vector3(0.04, 1.28, 0.02), Vector3(0.41, 0.78, -0.43)]]:
		Geo.box(it, e[0], e[1], Color(1.0, 0.75, 0.2), false, 1.6)
	for a in 5:
		Geo.box(it, Vector3(0.36, 0.03, 0.03), Vector3(0, 0.8, -0.46), Color(0.75, 0.75, 0.78), false).rotation.z = a * PI / 5
	Geo.cylinder(it, 0.07, 0.04, Vector3(0.2, 1.15, -0.45), Color(0.8, 0.65, 0.3), 0.4).rotation.x = PI / 2

# ------------------------------------------------------------------ live state
func refresh() -> void:
	var rented := Game.session.properties.has("barn")
	for d in doors:
		(d as Node3D).visible = not rented
		(d as StaticBody3D).collision_layer = 0 if rented else 1
	sign_it.visible = not rented
	sign_it.collision_layer = 0 if rented else (1 | 2)
	for uid in items:
		var it: Interactable = items[uid]
		# the tablet press is bought separately
		var here: bool = uid != "barn_pill" or Game.session.stations.has(uid)
		it.visible = here
		it.collision_layer = (1 | 2) if rented and here else 0
	_last.clear()

func _process(delta: float) -> void:
	_t += delta
	if _t < 0.5:
		return
	_t = 0.0
	var s := Game.session
	if s == null or not s.properties.has("barn"):
		return
	(items["barn_safe"] as Interactable).prompt_args = {"cash": s.safe_cash}
	for uid in shows:
		if uid == "":
			continue
		var key := _state_key(uid)
		if String(_last.get(uid, "")) == key:
			continue
		_last[uid] = key
		var show: Node3D = shows[uid]
		UIKit.clear(show)
		if uid.begins_with("barn_bed"):
			_show_bed(show, s.stations.get(uid))
		elif uid.begins_with("barn_rack"):
			_show_rack(show, s.stations.get(uid))
		elif uid == "barn_pill":
			_show_pills(show, s.stations.get(uid))
		elif uid == "barn_press":
			_show_press(show, s.stations.get(uid))
		elif uid.begins_with("barn_store"):
			_show_storage(show, s.storages.get(uid, {}).get("inv"))

func _state_key(uid: String) -> String:
	var s := Game.session
	if s.stations.has(uid):
		var st: Station = s.stations[uid]
		return "%d|%d|%d|%d" % [int(st.progress() * 10.0), _inv_count(st.output), int(st.is_busy()), int(_harvest.get(uid, CLUSTERS))]
	if s.storages.has(uid):
		return str((s.storages[uid]["inv"] as Inventory).to_array())
	return ""

func _inv_count(inv: Inventory) -> int:
	var n := 0
	for i in inv.size():
		var st := inv.get_slot(i)
		if st != null:
			n += st.qty
	return n

## Rotary tablet press: cabinet, steel turret, hopper and a tray in front.
func _pill_mesh(it: Node3D) -> void:
	var body := Color(0.36, 0.3, 0.55)
	var steel := Color(0.74, 0.76, 0.8)
	Geo.box(it, Vector3(1.0, 0.95, 0.85), Vector3(0.3, 0.475, 0.05), body, false)
	Geo.box(it, Vector3(1.04, 0.06, 0.89), Vector3(0.3, 0.97, 0.05), body.lightened(0.25), false)
	Geo.box(it, Vector3(0.5, 0.3, 0.03), Vector3(0.3, 0.6, -0.385), Color(0.1, 0.1, 0.14), false)
	for i in 3:
		Geo.cylinder(it, 0.045, 0.04, Vector3(0.15 + i * 0.15, 0.6, -0.41), [Color(0.3, 0.9, 0.4), Color(1.0, 0.8, 0.2), Color(1.0, 0.3, 0.25)][i], 1.0).rotation.x = PI / 2
	Geo.cylinder(it, 0.36, 0.14, Vector3(0.3, 1.07, 0.05), steel)
	Geo.cylinder(it, 0.36, 0.08, Vector3(0.3, 1.42, 0.05), steel.darkened(0.15))
	for i in 10:
		var a := TAU * i / 10.0
		Geo.cylinder(it, 0.028, 0.3, Vector3(0.3 + cos(a) * 0.3, 1.26, 0.05 + sin(a) * 0.3), steel.lightened(0.2))
	Geo.cylinder(it, 0.05, 0.75, Vector3(0.3, 1.35, 0.05), steel.darkened(0.3))
	# chute and side table with the tray
	Geo.box(it, Vector3(0.34, 0.03, 0.2), Vector3(-0.26, 0.98, -0.1), steel, false).rotation.z = 0.35
	Geo.box(it, Vector3(0.62, 0.05, 0.85), Vector3(-0.56, 0.8, 0.05), body.lightened(0.1), false)
	for sz in [-0.3, 0.4]:
		Geo.box(it, Vector3(0.05, 0.8, 0.05), Vector3(-0.82, 0.4, sz), steel.darkened(0.4), false)
	Geo.box(it, Vector3(0.54, 0.02, 0.74), Vector3(-0.56, 0.835, 0.05), Color(0.12, 0.13, 0.16), false)
	for sz in [-0.33, 0.43]:
		Geo.box(it, Vector3(0.56, 0.06, 0.02), Vector3(-0.56, 0.86, sz), steel, false)

## Powder in the hopper has the colour of the running design, finished
## tablets lie in the tray.
func _show_pills(show: Node3D, st: Station) -> void:
	if st == null:
		return
	var powder := Color(0.9, 0.9, 0.92)
	if st.is_busy():
		var d := PillDesign.decode(String(st.job["outputs"][0]["id"]))
		if not d.is_empty():
			powder = PillDesign.color(int(d["c1"]))
	var hop := CylinderMesh.new()
	hop.top_radius = 0.3
	hop.bottom_radius = 0.07
	hop.height = 0.42
	var mi := MeshInstance3D.new()
	mi.mesh = hop
	mi.position = Vector3(0.3, 1.88, 0.05)
	mi.material_override = Geo.mat(powder if st.is_busy() else Color(0.55, 0.58, 0.64), 0.15 if st.is_busy() else 0.0)
	show.add_child(mi)
	var rng := RandomNumberGenerator.new()
	rng.seed = 9
	var k := 0
	for i in st.output.size():
		var o := st.output.get_slot(i)
		if o == null:
			continue
		for j in o.qty:
			if k >= 60:
				return
			var m := PillModels.pill(show, o.id, 0.042)
			m.position = Vector3(-0.77 + (k % 5) * 0.105 + rng.randf_range(-0.01, 0.01), 0.86 + (k / 35) * 0.026, -0.25 + ((k / 5) % 7) * 0.1 + rng.randf_range(-0.01, 0.01))
			m.rotation.y = PI + rng.randf_range(-0.5, 0.5)
			k += 1

## The ram comes down on the powder while a job runs; finished bricks are
## stacked beside the mould.
func _show_press(show: Node3D, st: Station) -> void:
	if st == null:
		return
	var p := st.progress() if st.is_busy() else 0.0
	var steel := Color(0.72, 0.73, 0.76)
	var bottom := 1.75
	if st.is_busy():
		var h := lerpf(0.2, 0.12, minf(1.0, p * 1.4))
		var white := String(st.job.get("recipe", "")) == "brick_coke"
		Geo.box(show, Vector3(0.5, h, 0.36), Vector3(-0.1, 1.035 + h / 2, 0.05), Color(0.96, 0.96, 0.97) if white else Color(0.45, 0.75, 0.95), false, 0.15)
		bottom = 1.035 + h
	Geo.box(show, Vector3(0.48, 0.08, 0.34), Vector3(-0.1, bottom + 0.04, 0.05), steel, false)
	Geo.cylinder(show, 0.05, 2.5 - bottom, Vector3(-0.1, bottom + (2.5 - bottom) / 2, 0.05), steel)
	var k := 0
	for i in st.output.size():
		var o := st.output.get_slot(i)
		if o == null:
			continue
		for j in o.qty:
			var m := ItemModels.build(show, o.id)
			m.position = Vector3(0.42, 0.99 + (k % 6) * 0.125, -0.22)
			m.rotation.y = PI / 2 + (k % 3 - 1) * 0.06
			k += 1

## Mushrooms grow with the job; finished ones wait in full size.
func _show_bed(show: Node3D, st: Station) -> void:
	if st == null:
		return
	var grown := 0.0
	var cap := BarnModels.CAP
	if st.is_busy() and String(st.job.get("recipe", "")) == "grow_shrooms":
		grown = st.progress()
	elif st.output.count("fresh_shrooms") > 0:
		_show_harvest(show, st)
		return
	else:
		_harvest.erase(st.uid)
		return
	var rng := RandomNumberGenerator.new()
	rng.seed = hash(st.uid)
	var n := 6 + int(grown * 30.0)
	for i in n:
		var p := Vector3(rng.randf_range(-1.35, 1.35), 0.88, rng.randf_range(-0.95, 0.95))
		var h := (0.06 + rng.randf() * 0.12) * clampf(grown * 1.3, 0.15, 1.0) * 1.9
		BarnModels.mushroom(show, p, h, cap.lerp(Color(0.95, 0.8, 0.5), rng.randf() * 0.3), rng.randf_range(-0.2, 0.2))

## Ripe crop: clickable clusters, each click cuts one share into your pockets.
func _show_harvest(show: Node3D, st: Station) -> void:
	var uid := st.uid
	var left := int(_harvest.get(uid, CLUSTERS))
	var rng := RandomNumberGenerator.new()
	rng.seed = hash(uid)
	for k in CLUSTERS:
		var p := Vector3(-1.05 + (k % 4) * 0.7, 0.9, -0.5 if k < 4 else 0.5) + Vector3(rng.randf_range(-0.12, 0.12), 0, rng.randf_range(-0.15, 0.15))
		if k < CLUSTERS - left:
			continue
		var it := Interactable.new()
		it.position = p
		it.prompt_key = "prompt.harvest"
		it.prompt_args = {"n": CLUSTERS - left + 1, "total": CLUSTERS}
		show.add_child(it)
		it.setup_shape(Vector3(0.5, 0.4, 0.5))
		(it.get_child(0) as CollisionShape3D).position.y = 0.2
		for j in 4:
			var off := Vector3(rng.randf_range(-0.16, 0.16), 0, rng.randf_range(-0.16, 0.16))
			BarnModels.mushroom(it, off, (0.16 + rng.randf() * 0.12) * 1.25, cap_color(rng), rng.randf_range(-0.25, 0.25))
		it.action_cb = func(_p: Node) -> void: _harvest_click(uid)

func cap_color(rng: RandomNumberGenerator) -> Color:
	return BarnModels.CAP.lerp(Color(0.95, 0.8, 0.5), rng.randf() * 0.3)

func _harvest_click(uid: String) -> void:
	var s := Game.session
	var left := int(_harvest.get(uid, CLUSTERS))
	var n := s.harvest_part(uid, left)
	if n <= 0:
		Sfx.play(self, "error")
		s.toast.emit(Loc.t("err.inventory_full"))
		return
	Sfx.play(self, "click")
	left -= 1
	if left <= 0 or (s.stations[uid] as Station).output.is_empty():
		_harvest.erase(uid)
		s.toast.emit(Loc.t("toast.harvest_done"))
	else:
		_harvest[uid] = left
		s.toast.emit(Loc.t("toast.harvest", {"n": CLUSTERS - left, "total": CLUSTERS}))
	_last.erase(uid)
	_t = 1.0

## Whatever is drying lies on the shelves.
func _show_rack(show: Node3D, st: Station) -> void:
	if st == null:
		return
	var ids: Array = []
	if st.is_busy():
		for o in st.job.get("outputs", []):
			ids.append([String(o["id"]), int(o["qty"])])
	for i in st.output.size():
		var o := st.output.get_slot(i)
		if o != null:
			ids.append([o.id, o.qty])
	var k := 0
	for e in ids:
		for q in mini(int(e[1]), 12):
			var shelf := k / 4
			if shelf > 4:
				return
			var m := ItemModels.build(show, "fresh_shrooms" if String(e[0]) == "shrooms" else ("coca_paste" if String(e[0]) == "cocaine" else String(e[0])))
			m.scale = Vector3.ONE * 0.9
			m.position = Vector3(-0.65 + (k % 4) * 0.43, 0.33 + shelf * 0.4, 0)
			k += 1

## Up to 16 stacks shown on the four boards.
func _show_storage(show: Node3D, inv: Variant) -> void:
	if inv == null:
		return
	var k := 0
	var i_inv: Inventory = inv
	for i in i_inv.size():
		var st := i_inv.get_slot(i)
		if st == null:
			continue
		var m := ItemModels.build(show, st.id)
		m.scale = Vector3.ONE * 1.4
		m.position = Vector3(0, 0.23 + (k / 4) * 0.7, -1.2 + (k % 4) * 0.8)
		m.rotation.y = PI / 2
		k += 1
		if k >= 16:
			return
