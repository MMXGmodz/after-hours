class_name World
extends Node3D
## Builds the playable block "Lantern Row" in Port Vesper and wires the
## simulation (GameSession) to nodes, HUD and menus.

signal exit_to_menu

var player: Player
var ui: UIRoot
var sun: DirectionalLight3D
var env: Environment
var sky_mat: ProceduralSkyMaterial
var street_lights: Array = []
var npcs: Dictionary = {}
var spots: Dictionary = {}
var homes: Dictionary = {}
var markers: Dictionary = {}
var vat_mesh: Node3D
var shelf_mesh: Node3D
var desk_node: Interactable
var mixer_node: Interactable
var mixer_mesh: Node3D
var vat_light: OmniLight3D
var vat_glow: MeshInstance3D
var desk_light: OmniLight3D
var _fx_t := 0.0
var nav: NavGraph
var garage: Garage
var car_node: Interactable
var van_shelves: Node3D
var _van_key := ""
var _van_t := 0.0
var staff_views: Dictionary = {}  # worker id -> [Node3D, station uid]
var _staff_t := 0.0
var passersby: Array = []
var street_life: StreetLife
var south: SouthSide
## Building footprints for the phone map: [Rect2 (x,z), Color, label].
var map_rects: Array = []

const ROOM := Vector3(-18, 0, -12)
## Bench seats (everyone sits facing -Z). Park, club, mural, pier, south road.
const BENCHES := [Vector3(-47, 0, 13.2), Vector3(-24, 0, 10.3), Vector3(5, 0, 10.5),
	Vector3(29.5, 0, 12.9), Vector3(-20, 0, 29.4), Vector3(-44, 0, 29.4)]
var bench_taken: Dictionary = {}   # bench index -> Node
const SHOP := Vector3(16, 0, -12)

func _ready() -> void:
	add_to_group("world")
	nav = NavGraph.from_file()
	_build_environment()
	_build_city()
	_build_room()
	_build_shop()
	garage = Garage.new()
	add_child(garage)
	garage.build(self)
	_build_spots()
	_build_dealer()
	for i in [1, 2, 3]:
		var b: Vector3 = BENCHES[i]
		Geo.box(self, Vector3(2.0, 0.45, 0.6), b + Vector3(0, 0.23, 0), Color(0.4, 0.3, 0.2))
		Geo.box(self, Vector3(2.0, 0.5, 0.1), b + Vector3(0, 0.7, 0.3), Color(0.4, 0.3, 0.2), false)
	south = SouthSide.new()
	add_child(south)
	south.build(self)
	player = Player.new()
	add_child(player)
	player.global_position = ROOM + Vector3(0, 0.1, 1.5)
	player.rotation.y = PI
	var ps: Dictionary = Game.session.flags.get("player_state", {})
	if not ps.is_empty():
		player.load_state(ps)
	_build_npcs()
	_build_passersby()
	street_life = StreetLife.new()
	add_child(street_life)
	street_life.build(self)
	ui = UIRoot.new()
	add_child(ui)
	ui.build(player, self)
	player.set_input_enabled(true)
	Game.session.equipment_changed.connect(func(slot: String) -> void:
		_refresh_equipment()
		if slot == "vehicle":
			if car_node != null:
				car_node.queue_free()
				car_node = null
			_refresh_car())
	player.car_exit_requested.connect(_exit_car)
	_refresh_car()
	Game.session.rank_up.connect(func(_r: int) -> void: Sfx.play(self, "done"))
	_refresh_equipment()

func store_state() -> void:
	if player != null and Game.session != null:
		if player.ride == "car":
			# save as parked, with the player standing beside the driver door
			var p := player.global_position
			Game.session.park_car(p.x, p.z, player.rotation.y)
			var st := player.save_state()
			var side: Vector3 = player.transform.basis.x * -1.7
			st["pos"] = [p.x + side.x, p.y, p.z + side.z]
			Game.session.flags["player_state"] = st
			return
		Game.session.flags["player_state"] = player.save_state()

func _process(delta: float) -> void:
	var s := Game.session
	if s == null:
		return
	if not get_tree().paused:
		s.update(delta)
	_update_lighting()
	_update_station_fx(delta)
	_update_markers()
	_update_staff_views(delta)
	_update_van_shelves(delta)

# ------------------------------------------------------------------ environment
func _build_environment() -> void:
	var we := WorldEnvironment.new()
	env = Environment.new()
	env.background_mode = Environment.BG_SKY
	var sky := Sky.new()
	sky_mat = ProceduralSkyMaterial.new()
	sky.sky_material = sky_mat
	env.sky = sky
	env.ambient_light_source = Environment.AMBIENT_SOURCE_SKY
	env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	env.glow_enabled = true
	env.glow_intensity = 0.9
	env.glow_bloom = 0.15
	env.ssao_enabled = true
	env.ssao_radius = 1.2
	env.ssao_intensity = 2.2
	env.adjustment_enabled = true
	env.adjustment_saturation = 1.12
	env.adjustment_contrast = 1.06
	env.fog_enabled = true
	env.fog_density = 0.008
	we.environment = env
	add_child(we)
	sun = DirectionalLight3D.new()
	sun.shadow_enabled = true
	sun.directional_shadow_max_distance = 60.0
	add_child(sun)

func _update_lighting() -> void:
	var f := Game.session.clock.day_fraction()
	var hours := f * 24.0
	var angle := (hours - 6.0) / 12.0 * PI  # 0 sunrise, PI sunset
	var day := clampf(sin(angle), 0.0, 1.0)
	sun.rotation = Vector3(-maxf(angle, 0.15) if angle < PI else -0.6, deg_to_rad(-35.0), 0.0)
	sun.light_energy = 0.08 + day * 1.1
	sun.light_color = Color(0.55, 0.6, 1.0).lerp(Color(1.0, 0.92, 0.8), day)
	sky_mat.sky_top_color = Color(0.02, 0.02, 0.07).lerp(Color(0.25, 0.45, 0.8), day)
	sky_mat.sky_horizon_color = Color(0.12, 0.05, 0.18).lerp(Color(0.7, 0.75, 0.85), day)
	sky_mat.ground_horizon_color = sky_mat.sky_horizon_color
	env.ambient_light_energy = 0.18 + day * 0.55
	env.fog_light_color = sky_mat.sky_horizon_color
	var night := Game.session.clock.hour() >= 19 or Game.session.clock.hour() < 7
	for l in street_lights:
		(l as OmniLight3D).visible = night

# ------------------------------------------------------------------ city
func _build_city() -> void:
	Geo.box(self, Vector3(160, 0.1, 160), Vector3(0, -0.05, 0), Color(0.12, 0.13, 0.12))
	Geo.box(self, Vector3(110, 0.02, 10), Vector3(0, 0.01, 0), Color(0.08, 0.08, 0.09), false)
	for x in range(-50, 52, 6):
		Geo.box(self, Vector3(2.5, 0.03, 0.18), Vector3(x, 0.03, 0), Color(0.8, 0.75, 0.4), false, 0.2)
	Geo.box(self, Vector3(110, 0.06, 3), Vector3(0, 0.03, -6.5), Color(0.3, 0.3, 0.32))
	Geo.box(self, Vector3(110, 0.06, 3), Vector3(0, 0.03, 6.5), Color(0.3, 0.3, 0.32))
	# city edge so the block feels enclosed
	Geo.box(self, Vector3(2, 6, 60), Vector3(-56, 3, 0), Color(0.15, 0.15, 0.2))
	Geo.box(self, Vector3(2, 6, 60), Vector3(56, 3, 0), Color(0.15, 0.15, 0.2))
	Geo.label(self, Loc.t("world.city_edge"), Vector3(-54.9, 3.5, 0), 96, UIKit.ACCENT2).rotation.y = PI / 2
	Geo.label(self, Loc.t("world.city_edge"), Vector3(54.9, 3.5, 0), 96, UIKit.ACCENT2).rotation.y = -PI / 2
	# north row (behind room and shop)
	var north := [[-42, 14, 10, Color(0.22, 0.2, 0.26)], [-1, 12, 9, Color(0.2, 0.24, 0.26)], [36, 16, 12, Color(0.24, 0.2, 0.2)]]
	for b in north:
		_bld(Vector3(b[1], b[2], 12), Vector3(b[0], b[2] / 2.0, -14), b[3])
	Geo.box(self, Vector3(12, 9, 2), Vector3(-18, 4.5, -16.6), Color(0.25, 0.22, 0.3))
	Geo.box(self, Vector3(14, 8, 2), Vector3(16, 4, -17.1), Color(0.26, 0.24, 0.22))
	# narrow house between the middle block and Kessler: Juno's studio
	_bld(Vector3(5.4, 7, 10), Vector3(8, 3.5, -13), Color(0.24, 0.18, 0.28))
	# filler between Lantern Room and the middle block
	_bld(Vector3(5.5, 6, 10), Vector3(-10.25, 3, -13), Color(0.2, 0.2, 0.24))
	_bld(Vector3(5.5, 8, 10), Vector3(-25.75, 4, -13), Color(0.22, 0.2, 0.22))
	# south row
	_bld(Vector3(20, 10, 10), Vector3(-31, 5, 16), Color(0.14, 0.12, 0.2))
	_bld(Vector3(22, 7, 6), Vector3(4, 3.5, 15), Color(0.2, 0.2, 0.22))
	_bld(Vector3(6, 12, 6), Vector3(18, 6, 15), Color(0.18, 0.2, 0.25))
	# Dima's flat beside the mural block
	Geo.box(self, Vector3(1.4, 2.3, 0.1), Vector3(13.6, 1.15, 11.95), Color(0.3, 0.6, 0.4), false, 0.6)
	# Noor's door in the north-east block
	Geo.box(self, Vector3(1.4, 2.3, 0.1), Vector3(32, 1.15, -7.95), Color(0.85, 0.85, 0.95), false, 0.6)
	# crosswalks
	for cx in [-44, -20, 8, 28]:
		for i in 6:
			Geo.box(self, Vector3(2.4, 0.025, 0.6), Vector3(cx, 0.03, -3.75 + i * 1.5), Color(0.85, 0.85, 0.85), false)
	_build_park()
	# pier + water
	Geo.box(self, Vector3(20, 0.06, 6), Vector3(34, 0.03, 11), Color(0.35, 0.28, 0.2))
	Geo.box(self, Vector3(30, 0.05, 20), Vector3(34, -0.02, 24), Color(0.05, 0.12, 0.2), false, 0.15)
	for x in [26, 30, 34, 38, 42]:
		Geo.box(self, Vector3(0.3, 1.1, 0.3), Vector3(x, 0.85, 13.9), Color(0.3, 0.25, 0.2))
	# street lamps
	for x in range(-48, 50, 12):
		for z in [-5.4, 5.4]:
			Geo.box(self, Vector3(0.18, 4.5, 0.18), Vector3(x, 2.25, z), Color(0.2, 0.2, 0.22))
			Geo.box(self, Vector3(0.6, 0.15, 0.4), Vector3(x, 4.5, z), Color(1.0, 0.8, 0.5), false, 2.0)
			var l := OmniLight3D.new()
			l.position = Vector3(x, 4.3, z)
			l.light_color = Color(1.0, 0.75, 0.45)
			l.light_energy = 1.6
			l.omni_range = 11.0
			add_child(l)
			street_lights.append(l)
	# neon identity
	Geo.label(self, "PORT VESPER", Vector3(-1, 10.5, -7.9), 220, UIKit.ACCENT)
	Geo.label(self, "LANTERN ROW", Vector3(-1, 9.2, -7.9), 110, UIKit.ACCENT2)

func _bld(size: Vector3, pos: Vector3, color: Color) -> void:
	Geo.box(self, size, pos, color)
	_facade_windows(size, pos)
	map_rects.append([Rect2(pos.x - size.x / 2, pos.z - size.z / 2, size.x, size.z), color.lightened(0.15)])

## Window grid on the street-facing side; some windows are lit warm, some cool.
func _facade_windows(size: Vector3, pos: Vector3) -> void:
	var face_z := pos.z - size.z / 2 - 0.03 if pos.z > 0 else pos.z + size.z / 2 + 0.03
	var seed_v := int(absf(pos.x) * 13 + absf(pos.z) * 7)
	var cols := int((size.x - 1.0) / 2.4)
	var rows := int((size.y - 3.0) / 2.8)
	for r in rows:
		for c in cols:
			var x := pos.x - (cols - 1) * 1.2 + c * 2.4
			var y := 3.6 + r * 2.8
			var h := (seed_v + r * 5 + c * 3) % 7
			var col := Color(1.0, 0.75, 0.45) if h < 2 else (Color(0.5, 0.8, 1.0) if h == 2 else Color(0.08, 0.09, 0.12))
			Geo.box(self, Vector3(1.1, 1.4, 0.04), Vector3(x, y, face_z), col, false, 1.4 if h <= 2 else 0.0)
			Geo.box(self, Vector3(1.3, 0.08, 0.14), Vector3(x, y - 0.74, face_z), color_sill(), false)

func color_sill() -> Color:
	return Color(0.55, 0.53, 0.5)

func _build_park() -> void:
	var c := Vector3(-48.5, 0, 14)
	Geo.box(self, Vector3(13, 0.05, 12), c + Vector3(0, 0.03, 0), Color(0.12, 0.25, 0.12), false)
	map_rects.append([Rect2(c.x - 6.5, c.z - 6, 13, 12), Color(0.15, 0.35, 0.15)])
	for p in [Vector3(-52, 0, 17), Vector3(-45, 0, 18.5), Vector3(-50.5, 0, 10.5), Vector3(-43.5, 0, 13)]:
		Geo.cylinder(self, 0.18, 2.4, p + Vector3(0, 1.2, 0), Color(0.3, 0.22, 0.15))
		var crown := Geo.cylinder(self, 1.3, 1.8, p + Vector3(0, 3.1, 0), Color(0.15, 0.4, 0.2))
		crown.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
	Geo.box(self, Vector3(2.0, 0.45, 0.6), Vector3(-47, 0.23, 13.2), Color(0.4, 0.3, 0.2))
	Geo.label(self, Loc.t("spot.park"), Vector3(-48.5, 2.2, 8.3), 80, Color(0.7, 1, 0.7)).rotation.y = PI

# ------------------------------------------------------------------ player room
func _build_room() -> void:
	Geo.room(self, ROOM, 9.0, 7.0, 3.2, Decor.WOOD_DARK, Decor.FLOOR_B, "south")
	_decorate_room()
	Geo.label(self, Loc.t("world.laundry_sign"), ROOM + Vector3(0, 3.6, 3.62), 90, UIKit.ACCENT)
	# Vat
	var vat := _interactable(ROOM + Vector3(-3.0, 0, -2.4), Vector3(1.2, 1.2, 1.2), "prompt.use_station", {"name": ""})
	vat.action_cb = func(_p: Node) -> void: ui.open_station(Game.session.stations["room_vat"])
	vat.set_meta("station", "room_vat")
	vat_mesh = Node3D.new()
	vat.add_child(vat_mesh)
	# Bench
	var bench := _interactable(ROOM + Vector3(0, 0, -2.9), Vector3(2.2, 1.0, 0.8), "prompt.use_station", {"name": Loc.t("station.bench_basic")})
	Geo.box(bench, Vector3(2.2, 0.9, 0.8), Vector3(0, 0.45, 0), Color(0.45, 0.33, 0.22), false)
	Geo.box(bench, Vector3(0.5, 0.25, 0.3), Vector3(-0.5, 1.02, 0), Color(0.6, 0.9, 1.0), false, 0.8)
	bench.action_cb = func(_p: Node) -> void: ui.open_station(Game.session.stations["room_bench"])
	# Shelf
	var shelf := _interactable(ROOM + Vector3(3.8, 0, -1.5), Vector3(0.8, 2.0, 2.0), "prompt.open", {"name": ""})
	shelf_mesh = Node3D.new()
	shelf.add_child(shelf_mesh)
	shelf.action_cb = func(_p: Node) -> void:
		var st: Dictionary = Game.session.storages["room_shelf"]
		ui.open_container(st["inv"], Loc.t(String(Game.db.stations[st["type"]]["name_key"])))
	# Bed
	var bed := _interactable(ROOM + Vector3(-3.0, 0, 1.6), Vector3(2.0, 0.6, 1.2), "prompt.sleep", {})
	Geo.box(bed, Vector3(2.0, 0.5, 1.2), Vector3(0, 0.25, 0), Color(0.3, 0.35, 0.55), false)
	Geo.box(bed, Vector3(0.5, 0.15, 1.0), Vector3(-0.7, 0.57, 0), Color(0.85, 0.85, 0.9), false)
	bed.action_cb = func(_p: Node) -> void: _sleep()
	# Wall note for orientation
	Geo.label(self, Loc.t("world.room_note"), ROOM + Vector3(0, 2.25, -3.33), 40, Color(1, 0.95, 0.8))
	map_rects.append([Rect2(ROOM.x - 4.5, ROOM.z - 3.5, 9, 7), Color(0.55, 0.45, 0.65)])
	# Soldering desk (only present once bought)
	desk_node = _interactable(ROOM + Vector3(3.3, 0, 1.9), Vector3(1.6, 1.0, 0.9), "prompt.use_station", {"name": Loc.t("station.desk_basic")})
	Geo.box(desk_node, Vector3(1.6, 0.08, 0.9), Vector3(0, 0.82, 0), Color(0.35, 0.3, 0.28), false)
	for dx in [-0.7, 0.7]:
		Geo.box(desk_node, Vector3(0.08, 0.8, 0.8), Vector3(dx, 0.4, 0), Color(0.25, 0.25, 0.25), false)
	Geo.box(desk_node, Vector3(0.6, 0.04, 0.4), Vector3(-0.2, 0.88, 0), Color(0.1, 0.5, 0.25), false, 0.4)
	Geo.cylinder(desk_node, 0.05, 0.3, Vector3(0.5, 1.0, -0.2), Color(1.0, 0.5, 0.2), 1.5)
	desk_node.action_cb = func(_p: Node) -> void:
		if Game.session.stations.has("room_desk"):
			ui.open_station(Game.session.stations["room_desk"])
	# Liquid mixer between bench and shelf (only present once bought)
	mixer_node = _interactable(ROOM + Vector3(2.3, 0, -2.9), Vector3(1.0, 1.1, 0.7), "prompt.use_station", {"name": ""})
	Geo.box(mixer_node, Vector3(1.0, 0.8, 0.6), Vector3(0, 0.4, 0), Color(0.3, 0.3, 0.34), false)
	mixer_mesh = Node3D.new()
	mixer_mesh.position = Vector3(0, 0.8, 0)
	mixer_node.add_child(mixer_mesh)
	mixer_node.action_cb = func(_p: Node) -> void:
		if Game.session.stations.has("room_mixer"):
			ui.open_station(Game.session.stations["room_mixer"])
	# Drop locker outside, next to the laundromat entrance (supplier deliveries)
	var locker := _interactable(Vector3(-14.4, 0, -8.15), Vector3(1.0, 1.9, 0.5), "prompt.open", {"name": Loc.t("station.drop_locker")})
	Geo.box(locker, Vector3(1.0, 1.9, 0.5), Vector3(0, 0.95, 0), Color(0.35, 0.4, 0.45), false)
	for i in 3:
		Geo.box(locker, Vector3(0.9, 0.55, 0.04), Vector3(0, 0.35 + i * 0.6, 0.26), Color(0.45, 0.5, 0.55), false)
	Geo.box(locker, Vector3(0.12, 0.12, 0.05), Vector3(0.35, 1.75, 0.27), UIKit.ACCENT, false, 2.0)
	# cash machine on the laundromat wall
	var atm := _interactable(Vector3(-11.9, 0, -8.2), Vector3(0.8, 1.8, 0.5), "prompt.atm", {})
	Geo.box(atm, Vector3(0.8, 1.8, 0.45), Vector3(0, 0.9, 0), Color(0.22, 0.24, 0.28), false)
	Geo.box(atm, Vector3(0.5, 0.35, 0.04), Vector3(0, 1.35, 0.24), Color(0.3, 0.75, 1.0), false, 1.4)
	Geo.box(atm, Vector3(0.5, 0.2, 0.1), Vector3(0, 1.0, 0.27), Color(0.15, 0.15, 0.17), false)
	Geo.label(atm, "ATM", Vector3(0, 1.95, 0.24), 56, UIKit.ACCENT)
	atm.action_cb = func(_p: Node) -> void: ui.open_bank()
	locker.action_cb = func(_p: Node) -> void:
		var st: Dictionary = Game.session.storages["laundry_drop"]
		ui.open_container(st["inv"], Loc.t("station.drop_locker"))

func _decorate_room() -> void:
	Decor.planks_floor(self, ROOM, 9.0, 7.0)
	Decor.planks_walls(self, ROOM, 9.0, 7.0, 3.2)
	for wz in [-0.6, 1.9]:
		Decor.window(self, ROOM + Vector3(-4.36, 1.85, wz), true)
	Decor.window(self, ROOM + Vector3(4.36, 1.85, 0.4), true)
	Decor.hanging_lamp(self, ROOM + Vector3(-0.6, 2.55, -0.6), 3.2, Color(1.0, 0.72, 0.42), 2.4, 9.0, true)
	Decor.rug(self, ROOM + Vector3(0.2, 0, 0.9), Vector2(2.6, 1.7), Color(0.45, 0.16, 0.14))
	Decor.filled_shelf(self, ROOM + Vector3(2.2, 0, -3.1), 1.4, 1.9, 0.4, 0.0, 77)
	Decor.crate(self, ROOM + Vector3(-1.6, 0, 2.95), Vector3(0.6, 0.5, 0.5))
	Decor.crate(self, ROOM + Vector3(-1.6, 0.5, 2.95), Vector3(0.5, 0.35, 0.45), Color(0.7, 0.52, 0.28))
	Geo.cylinder(self, 0.22, 0.6, ROOM + Vector3(1.6, 0.33, 3.0), Decor.METAL_DARK)
	Decor.poster(self, ROOM + Vector3(-3.6, 2.15, -3.34), 0.0, Color(0.15, 0.55, 0.6), "LANTERN ROW")
	Decor.poster(self, ROOM + Vector3(4.34, 1.75, -2.95), -PI / 2, Color(0.6, 0.2, 0.45), "THE HUM")
	# bench clutter: glowing jars, a scale, a tray
	for j in 3:
		Decor.jar(self, ROOM + Vector3(0.45 + j * 0.18, 0.9, -3.05), Color(0.3, 1.0, 0.9), 1.2, 0.16)
	Geo.box(self, Vector3(0.3, 0.06, 0.25), ROOM + Vector3(-0.8, 0.93, -2.8), Decor.METAL, false)
	Geo.box(self, Vector3(0.2, 0.02, 0.14), ROOM + Vector3(-0.8, 0.97, -2.88), Color(0.4, 1.0, 0.6), false, 1.0)
	# bedside lamp
	Geo.box(self, Vector3(0.45, 0.5, 0.45), ROOM + Vector3(-3.95, 0.25, 0.6), Decor.WOOD_MID)
	Geo.cylinder(self, 0.1, 0.22, ROOM + Vector3(-3.95, 0.62, 0.6), Color(1.0, 0.8, 0.55), 1.5)
	var bl := OmniLight3D.new()
	bl.position = ROOM + Vector3(-3.95, 0.9, 0.6)
	bl.light_color = Color(1.0, 0.7, 0.4)
	bl.light_energy = 0.8
	bl.omni_range = 3.0
	add_child(bl)
	# accent lights: Lumen glow from the vat, violet desk lamp
	vat_light = OmniLight3D.new()
	vat_light.position = ROOM + Vector3(-3.0, 1.6, -2.4)
	vat_light.light_color = Color(0.3, 1.0, 0.9)
	vat_light.light_energy = 0.0
	vat_light.omni_range = 4.5
	add_child(vat_light)
	desk_light = OmniLight3D.new()
	desk_light.position = ROOM + Vector3(3.3, 1.4, 1.9)
	desk_light.light_color = Color(0.7, 0.35, 1.0)
	desk_light.light_energy = 0.6
	desk_light.omni_range = 2.2
	add_child(desk_light)

func _update_station_fx(delta: float) -> void:
	_fx_t += delta
	var vat: Station = Game.session.stations.get("room_vat")
	var busy := vat != null and vat.is_busy()
	var target := 2.6 + sin(_fx_t * 3.0) * 0.5 if busy else 0.15
	vat_light.light_energy = lerpf(vat_light.light_energy, target, 0.08)
	if vat_glow != null:
		vat_glow.visible = busy
	desk_light.visible = Game.session.stations.has("room_desk")

func _refresh_equipment() -> void:
	UIKit.clear(vat_mesh)
	var pro: bool = Game.session.equipment.get("vat", "") == "vat_pro"
	var c := Color(0.75, 0.55, 1.0) if pro else Color(0.4, 0.6, 0.5)
	var r := 0.55 if pro else 0.45
	var vh := 0.75 if pro else 0.6
	var base := 0.45
	# frame with four legs and a ring, burner glow under the pot
	for a in 4:
		var ang := a * PI / 2 + PI / 4
		Geo.box(vat_mesh, Vector3(0.06, base, 0.06), Vector3(cos(ang) * (r + 0.12), base / 2, sin(ang) * (r + 0.12)), Decor.METAL_DARK, false)
	Geo.cylinder(vat_mesh, r + 0.16, 0.06, Vector3(0, base, 0), Decor.METAL_DARK)
	vat_glow = Geo.cylinder(vat_mesh, r + 0.025, 0.07, Vector3(0, base + 0.08, 0), Color(1.0, 0.45, 0.1), 5.0)
	Geo.cylinder(vat_mesh, r, vh, Vector3(0, base + vh / 2 + 0.03, 0), Color(0.18, 0.18, 0.2))
	Geo.cylinder(vat_mesh, r + 0.03, 0.05, Vector3(0, base + vh + 0.03, 0), Decor.METAL)
	Geo.cylinder(vat_mesh, r - 0.04, 0.02, Vector3(0, base + vh - 0.02, 0), c, 2.0)
	# side shelf with a tray, like a small work ledge
	Geo.box(vat_mesh, Vector3(0.5, 0.04, 0.4), Vector3(r + 0.4, 0.8, 0), Decor.METAL, false)
	Geo.box(vat_mesh, Vector3(0.04, 0.8, 0.04), Vector3(r + 0.6, 0.4, 0), Decor.METAL_DARK, false)
	var vat_node := vat_mesh.get_parent() as Interactable
	vat_node.prompt_args = {"name": Loc.t("station." + String(Game.session.equipment.get("vat", "vat_basic")))}
	UIKit.clear(shelf_mesh)
	var large: bool = Game.session.equipment.get("shelf", "") == "shelf_large"
	var h := 2.0 if large else 1.4
	for sy in [-0.85, 0.85]:
		for sx in [-0.25, 0.25]:
			Geo.box(shelf_mesh, Vector3(0.04, h, 0.04), Vector3(sx, h / 2, sy), Decor.METAL_DARK, false)
	for i in (4 if large else 3):
		var y := 0.3 + i * 0.5
		Geo.box(shelf_mesh, Vector3(0.6, 0.04, 1.8), Vector3(0, y, 0), Color(0.6, 0.45, 0.3), false)
		for j in 3:
			Decor.crate(shelf_mesh, Vector3(0, y + 0.02, -0.55 + j * 0.55), Vector3(0.4, 0.18 + 0.06 * ((i + j) % 2), 0.38), Color(0.72, 0.52, 0.28).darkened(0.08 * ((i * 3 + j) % 3)))
	(shelf_mesh.get_parent() as Interactable).prompt_args = {"name": Loc.t("station." + String(Game.session.equipment.get("shelf", "shelf_small")))}
	var mixer_id := String(Game.session.equipment.get("mixer", ""))
	mixer_node.visible = mixer_id != ""
	mixer_node.collision_layer = (1 | 2) if mixer_id != "" else 0
	UIKit.clear(mixer_mesh)
	if mixer_id != "":
		ItemModels.build(mixer_mesh, mixer_id).scale = Vector3.ONE * 2.2
		mixer_node.prompt_args = {"name": Loc.t("station." + mixer_id)}
	var has_desk: bool = Game.session.stations.has("room_desk")
	desk_node.visible = has_desk
	desk_node.collision_layer = (1 | 2) if has_desk else 0

func _sleep() -> void:
	var s := Game.session
	var h := s.clock.hour()
	if h >= 7 and h < 18:
		s.toast.emit(Loc.t("err.too_early_sleep"))
		return
	s.sleep_until_morning()
	for n in npcs.values():
		(n as CustomerNPC).snap_to_schedule()
	Game.save_game()
	s.toast.emit(Loc.t("toast.slept"))

# ------------------------------------------------------------------ shop
func _build_shop() -> void:
	Geo.room(self, SHOP, 10.0, 8.0, 3.4, Color(0.34, 0.36, 0.32), Color(0.5, 0.5, 0.47), "south", 2.2)
	Geo.label(self, "KESSLER SUPPLY", SHOP + Vector3(0, 3.9, 4.12), 110, Color(0.5, 1.0, 0.5))
	for lx in [-2.5, 2.5]:
		Decor.hanging_lamp(self, SHOP + Vector3(lx, 2.75, -0.5), 3.4, Color(1.0, 0.92, 0.75), 2.0, 8.0, lx < 0)
	Geo.box(self, Vector3(5.0, 1.0, 0.8), SHOP + Vector3(0, 0.5, -1.5), Color(0.45, 0.32, 0.2))
	Geo.box(self, Vector3(5.1, 0.06, 0.9), SHOP + Vector3(0, 1.03, -1.5), Color(0.36, 0.35, 0.33), false)
	Geo.box(self, Vector3(0.45, 0.3, 0.35), SHOP + Vector3(1.6, 1.21, -1.5), Decor.METAL_DARK, false)
	Geo.box(self, Vector3(0.3, 0.12, 0.02), SHOP + Vector3(1.6, 1.3, -1.32), Color(0.3, 1.0, 0.5), false, 1.5)
	for j in 4:
		Decor.jar(self, SHOP + Vector3(-1.8 + j * 0.2, 1.06, -1.45), [Color(0.5, 0.3, 0.6), Color(0.95, 0.95, 0.9), Color(0.9, 0.85, 0.3), Color(0.5, 0.45, 0.4)][j], 0.15)
	for i in 3:
		Decor.filled_shelf(self, SHOP + Vector3(-3 + i * 3, 0, -3.5), 1.8, 2.3, 0.5, 0.0, 300 + i)
	Decor.filled_shelf(self, SHOP + Vector3(-4.6, 0, 1.2), 2.0, 2.0, 0.5, PI / 2, 310)
	Decor.crate(self, SHOP + Vector3(4.0, 0, 2.6), Vector3(0.7, 0.6, 0.7), Color(0.62, 0.45, 0.25), true)
	Decor.crate(self, SHOP + Vector3(4.0, 0.6, 2.6), Vector3(0.6, 0.45, 0.6), Color(0.7, 0.5, 0.28))
	var keeper := _interactable(SHOP + Vector3(0, 0, -2.4), Vector3(0.8, 1.8, 0.6), "prompt.shop", {})
	Character.build(keeper, {"skin": "#e8c090", "shirt": "#3a7a4a", "pants": "#2a2a2a", "hair": "#888888", "hair_style": "short", "height": 1.78, "lids": 0.3, "glasses": true, "vest": "#4a5a3a"}).rotation.y = PI
	Geo.label(keeper, "Kessler", Vector3(0, 2.3, 0), 48, Color(0.8, 1, 0.8), true)
	keeper.action_cb = func(_p: Node) -> void:
		if not Game.session.shop_open():
			Game.session.toast.emit(Loc.t("err.shop_closed"))
			return
		ui.open_shop("kessler")
	# counter blocks the keeper, so let the player reach via a larger shape in front
	var counter_use := _interactable(SHOP + Vector3(0, 0, -1.0), Vector3(5.0, 1.2, 0.3), "prompt.shop", {})
	counter_use.action_cb = keeper.action_cb

# ------------------------------------------------------------------ vehicles
const DEALER := Vector3(41.5, 0, 9.6)

## "Pier Motors": a kiosk on the pier with a board and scooter on display.
func _build_dealer() -> void:
	Geo.box(self, Vector3(3.0, 0.12, 2.0), DEALER + Vector3(0, 0.06, -0.2), Color(0.25, 0.25, 0.28), false)
	Geo.box(self, Vector3(3.0, 2.6, 0.12), DEALER + Vector3(0, 1.3, 0.9), Color(0.2, 0.2, 0.24))
	Geo.box(self, Vector3(3.2, 0.12, 2.2), DEALER + Vector3(0, 2.66, -0.2), Color(0.85, 0.35, 0.2), false, 0.4)
	Geo.label(self, "PIER MOTORS", DEALER + Vector3(0, 3.05, -1.25), 72, Color(1.0, 0.6, 0.3)).rotation.y = PI
	var board := ItemModels.build(self, "skateboard")
	board.position = DEALER + Vector3(-0.9, 0.14, -0.4)
	board.scale = Vector3.ONE * 2.0
	board.rotation.y = 0.4
	var sc := ItemModels.build(self, "escooter")
	sc.position = DEALER + Vector3(0.9, 0.12, -0.3)
	sc.scale = Vector3.ONE * 3.0
	sc.rotation.y = -0.5
	var keeper := _interactable(DEALER + Vector3(0, 0.12, 0.3), Vector3(1.0, 1.8, 0.8), "prompt.dealer", {})
	Character.build(keeper, {"skin": "#a8774f", "shirt": "#c85a2a", "pants": "#2a2a34", "hair": "#1a1a1a", "hair_style": "short", "height": 1.8, "lids": 0.2})
	keeper.rotation.y = PI
	Geo.label(keeper, "Pier Motors", Vector3(0, 2.3, 0), 44, Color(1.0, 0.75, 0.5), true)
	keeper.action_cb = func(_p: Node) -> void: ui.open_vehicles()

## Show the parked car (with a trunk you can open) where it was left.
func _refresh_car() -> void:
	var s := Game.session
	if not s.vehicles.has("car") or player.ride == "car":
		if car_node != null:
			car_node.queue_free()
			car_node = null
		return
	var st: Dictionary = s.vehicles["car"]
	var pos: Array = st.get("pos", [44.0, -3.6])
	if car_node == null:
		car_node = Interactable.new()
		car_node.prompt_key = "prompt.car"
		add_child(car_node)
		var van := s.vehicles.has("van")
		car_node.setup_shape(Vector3(1.9, 1.9, 4.5) if van else Vector3(1.8, 1.4, 3.9))
		(car_node.get_child(0) as CollisionShape3D).position.y = 0.95 if van else 0.7
		ItemModels.build(car_node, "van" if van else "car").scale = Vector3.ONE * 10.0
		if van:
			van_shelves = Node3D.new()
			car_node.add_child(van_shelves)
			_van_key = ""
		var trunk := Interactable.new()
		trunk.prompt_key = "prompt.trunk"
		trunk.position = Vector3(0, 0, 2.55 if van else 2.05)
		car_node.add_child(trunk)
		trunk.setup_shape(Vector3(1.5, 0.9, 0.3))
		(trunk.get_child(0) as CollisionShape3D).position.y = 0.6
		trunk.action_cb = func(_p: Node) -> void:
			var inv: Inventory = Game.session.storages["car_trunk"]["inv"]
			ui.open_container(inv, Loc.t("station.car_trunk"))
		car_node.action_cb = func(_p: Node) -> void: _enter_car()
	car_node.global_position = Vector3(float(pos[0]), 0.0, float(pos[1]))
	car_node.rotation.y = float(st.get("yaw", 0.0))

## The van's cargo shelves show what is in the hold (up to 14 stacks).
func _update_van_shelves(delta: float) -> void:
	_van_t += delta
	if _van_t < 0.5 or van_shelves == null or not is_instance_valid(van_shelves):
		return
	_van_t = 0.0
	var st: Dictionary = Game.session.storages.get("car_trunk", {})
	if st.is_empty():
		return
	var inv: Inventory = st["inv"]
	var key := str(inv.to_array())
	if key == _van_key:
		return
	_van_key = key
	UIKit.clear(van_shelves)
	var k := 0
	for i in inv.size():
		var it := inv.get_slot(i)
		if it == null:
			continue
		var m := ItemModels.build(van_shelves, it.id)
		m.scale = Vector3.ONE * 1.5
		m.position = Vector3(-0.7 + (k % 7) * 0.23, 0.87 + (k / 7) * 0.5, 1.2)
		k += 1
		if k >= 14:
			return

func _enter_car() -> void:
	if car_node == null:
		return
	if player.ride != "":
		player._set_ride("")
	var pos := car_node.global_position
	var yaw := car_node.rotation.y
	car_node.queue_free()
	car_node = null
	player.enter_car(pos, yaw)
	Sfx.play(self, "door")

func _exit_car() -> void:
	var p := player.global_position
	var yaw := player.rotation.y
	if not player.exit_car():
		Game.session.toast.emit(Loc.t("toast.car_exit_blocked"))
		return
	Game.session.park_car(p.x, p.z, yaw)
	_refresh_car()
	Sfx.play(self, "door")

# ------------------------------------------------------------------ meeting spots
func _build_spots() -> void:
	for pname in ["club_door", "mural_wall", "pier"]:
		spots[pname] = nav.place_pos(pname)
	for pname in nav.places:
		homes[pname] = nav.place_pos(pname)
	# doors of the new homes
	for door in [[Vector3(-44, 1.15, -7.95), Color(0.3, 0.5, 0.8)], [Vector3(-4, 1.15, -7.95), Color(0.8, 0.5, 0.3)], [Vector3(8, 1.15, -7.95), Color(0.5, 0.2, 0.6)]]:
		Geo.box(self, Vector3(1.4, 2.3, 0.1), door[0], door[1], false, 0.6)
	Geo.box(self, Vector3(1.4, 2.3, 0.1), Vector3(18, 1.15, 11.95), Color(0.9, 0.7, 0.2), false, 0.6)
	# club "The Hum"
	Geo.box(self, Vector3(1.8, 2.5, 0.1), Vector3(-28, 1.25, 10.95), Color(1.0, 0.3, 0.8), false, 1.2)
	Geo.label(self, "THE HUM", Vector3(-31, 6.5, 10.9), 160, UIKit.ACCENT2).rotation.y = PI
	Geo.box(self, Vector3(1.0, 2.0, 0.1), Vector3(-38, 1.0, 10.95), Color(0.3, 0.3, 0.4), false)
	# mural wall: stripes of glowing ink
	var cols := [Color(0.2, 1, 0.8), Color(1, 0.3, 0.7), Color(0.9, 0.9, 0.2), Color(0.4, 0.5, 1)]
	for i in 8:
		Geo.box(self, Vector3(2.2, 3.5, 0.05), Vector3(-6 + i * 2.3, 2.0, 11.98), cols[i % 4], false, 0.9 if i % 2 == 0 else 0.3)
	Geo.label(self, Loc.t("world.mural"), Vector3(2, 4.6, 11.9), 90, Color(1, 1, 1)).rotation.y = PI
	Geo.label(self, Loc.t("world.pier"), Vector3(32, 2.2, 13.8), 80, UIKit.ACCENT).rotation.y = PI
	for spot in spots:
		var m := Node3D.new()
		m.position = spots[spot]
		add_child(m)
		Geo.cylinder(m, 0.9, 0.04, Vector3(0, 0.05, 0), UIKit.ACCENT2, 2.5)
		var beam := Geo.cylinder(m, 0.08, 6.0, Vector3(0, 3.0, 0), UIKit.ACCENT2, 3.0)
		beam.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		var lbl := Geo.label(m, "", Vector3(0, 3.0, 0), 64, UIKit.ACCENT2, true)
		lbl.name = "Label"
		m.visible = false
		markers[spot] = m

func _update_markers() -> void:
	var active: Dictionary = {}
	for x in Game.session.deals:
		if x.status == Deal.Status.ACCEPTED:
			active[x.spot] = x
	for spot in markers:
		var m: Node3D = markers[spot]
		m.visible = active.has(spot)
		if m.visible:
			var x: Deal = active[spot]
			(m.get_node("Label") as Label3D).text = "%s\n%d× · %s–%s" % [Game.session.contact_name(x.customer), x.qty, Game.session._fmt_time(x.window_start), Game.session._fmt_time(x.window_end)]

func _build_npcs() -> void:
	var colors := {"otto": Color(0.8, 0.4, 0.2), "juno": Color(0.3, 0.8, 0.7), "sable": Color(0.7, 0.3, 0.9),
		"pike": Color(0.6, 0.6, 0.2), "ines": Color(0.9, 0.5, 0.6), "wren": Color(0.3, 0.5, 0.95)}
	for cid in Game.db.customers:
		var d: Dictionary = Game.db.customers[cid]
		var n := CustomerNPC.new()
		n.customer_id = cid
		n.nav = nav
		n.spot_pos = nav.place_pos(String(d["spot"]))
		n.home_pos = nav.place_pos(String(d["home"]))
		n.color = colors.get(cid, Color.GRAY)
		add_child(n)
		n.build()
		npcs[cid] = n

func _build_passersby() -> void:
	var cols := [Color(0.35, 0.35, 0.4), Color(0.45, 0.3, 0.3), Color(0.3, 0.4, 0.35), Color(0.5, 0.45, 0.35), Color(0.25, 0.3, 0.45)]
	for i in 8:
		var p := Passerby.new()
		p.nav = nav
		add_child(p)
		p.build(1000 + i * 17, cols[i % cols.size()])
		passersby.append(p)

func _interactable(pos: Vector3, size: Vector3, key: String, args: Dictionary) -> Interactable:
	var it := Interactable.new()
	it.position = pos
	it.prompt_key = key
	it.prompt_args = args
	add_child(it)
	it.setup_shape(size)
	(it.get_child(0) as CollisionShape3D).position.y = size.y / 2.0
	return it

## Claim the closest free bench within max_d; returns its index or -1.
func claim_bench(who: Node, pos: Vector3, max_d: float = 16.0) -> int:
	var best := -1
	var bd := max_d
	for i in BENCHES.size():
		var other: Variant = bench_taken.get(i)
		if other != null and other != who and is_instance_valid(other):
			continue
		var d := Vector2(pos.x - BENCHES[i].x, pos.z - BENCHES[i].z).length()
		if d < bd:
			bd = d
			best = i
	if best >= 0:
		bench_taken[best] = who
	return best

func release_bench(who: Node) -> void:
	for i in bench_taken.keys():
		if bench_taken[i] == who:
			bench_taken.erase(i)

# ------------------------------------------------------------------ staff
## Where a worker stands for each station (in front of it, facing it).
func station_stand_pos(uid: String) -> Vector3:
	match uid:
		"room_vat": return ROOM + Vector3(-3.0, 0, -1.3)
		"room_bench": return ROOM + Vector3(0.6, 0, -2.0)
		"room_desk": return ROOM + Vector3(3.3, 0, 1.0)
		"room_mixer": return ROOM + Vector3(2.3, 0, -2.0)
		"garage_sieve": return Garage.CENTER + Vector3(-3.0, 0, -2.0)
		"garage_freezer": return Garage.CENTER + Vector3(0, 0, -2.4)
		"garage_press": return Garage.CENTER + Vector3(3.0, 0, -2.0)
	if uid.begins_with("barn_"):
		return Barn.stand_pos(uid)
	return Vector3.INF

func _update_staff_views(delta: float) -> void:
	_staff_t += delta
	if _staff_t < 0.5:
		return
	_staff_t = 0.0
	var s := Game.session
	for wid in staff_views.keys():
		var v: Array = staff_views[wid]
		if not s.staff.has(wid) or String(s.staff[wid]["station"]) != String(v[1]):
			(v[0] as Node3D).queue_free()
			staff_views.erase(wid)
	for wid in s.staff:
		var uid := String(s.staff[wid]["station"])
		if uid == "" or staff_views.has(wid):
			continue
		var pos := station_stand_pos(uid)
		if pos == Vector3.INF:
			continue
		var holder := Node3D.new()
		add_child(holder)
		holder.position = pos
		Character.build(holder, Game.db.workers[wid].get("look", {}))
		# characters face -Z; stations are further in -Z, except the desk
		if uid == "room_desk":
			holder.rotation.y = PI
		elif uid.begins_with("barn_bed"):
			holder.rotation.y = PI / 2
		elif uid.begins_with("barn_"):
			holder.rotation.y = PI
		staff_views[wid] = [holder, uid]

# ------------------------------------------------------------------ flow
func back_to_menu() -> void:
	exit_to_menu.emit()

func reload_from_save() -> void:
	if not SaveSystem.has_save(Game.profile):
		Game.session.toast.emit(Loc.t("err.no_save"))
		return
	var main := get_parent()
	main.call_deferred("load_profile", Game.profile)
