class_name World
extends Node3D
## Builds the playable block "Lantern Row" in Port Vesper and wires the
## simulation (GameSession) to nodes, HUD and menus.

signal exit_to_menu

var player: Player
var ui: UIRoot
var sun: DirectionalLight3D
## Soft light from the viewer that only reaches characters, so that faces stay
## readable when the sun is behind them.
var face_light: DirectionalLight3D
var env: Environment
var skies: SkyWeather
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
var roller_node: Interactable
var roller_show: Node3D
var _roller_key := ""
var vat_light: OmniLight3D
var vat_glow: MeshInstance3D
var desk_light: OmniLight3D
var _fx_t := 0.0
var nav: NavGraph
var city: City
var garage: Garage
var car_node: Interactable
var van_shelves: Node3D
var _van_key := ""
var _van_t := 0.0
var staff_views: Dictionary = {}  # worker id -> [Node3D, station uid]
var _staff_t := 0.0
var passersby: Array = []
var street_life: StreetLife
var shops: TownShops
var melee: Melee
var gunplay: Gunplay
var shady: ShadyPlaces
var hand_use: HandUse
var gadgets: Gadgets
var lounges: LoungeShops
var rentals: RentalPlaces
var boulders: Boulders
var traffic: Traffic
var events: StreetEvents
var fleet_view: FleetView
var south: SouthSide
var saltwick: Saltwick
var station: PoliceStation
var placement: Placement
var room_items: Dictionary = {}  # place key -> node (room)
var _grime_t := 0.0
var _district_t := 0.0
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
	city = City.new()
	add_child(city)
	city.build(self)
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
	saltwick = Saltwick.new()
	add_child(saltwick)
	saltwick.build(self)
	shops = TownShops.new()
	add_child(shops)
	shops.build(self)
	shady = ShadyPlaces.new()
	add_child(shady)
	shady.build(self)
	lounges = LoungeShops.new()
	add_child(lounges)
	lounges.build(self)
	rentals = RentalPlaces.new()
	add_child(rentals)
	rentals.build(self)
	var art := Graffiti.new()
	add_child(art)
	art.build(city.plan)
	city.finish()
	player = Player.new()
	add_child(player)
	player.global_position = ROOM + Vector3(0, 0.1, 1.5)
	player.rotation.y = PI
	var ps: Dictionary = Game.session.flags.get("player_state", {})
	if not ps.is_empty():
		player.load_state(ps)
	_setup_placement()
	shady.register_places()
	rentals.register_places()
	_build_npcs()
	_build_passersby()
	street_life = StreetLife.new()
	add_child(street_life)
	street_life.build(self)
	melee = Melee.new()
	add_child(melee)
	melee.build(self)
	gunplay = Gunplay.new()
	add_child(gunplay)
	gunplay.build(self)
	gunplay.targets = get_tree().get_nodes_in_group("range_targets")
	player.attack_requested.connect(func() -> void:
		if gunplay.gun_id != "":
			gunplay.trigger()
		elif melee.weapon_id != "":
			melee.swing()
		elif not gadgets.trigger():
			hand_use.trigger())
	hand_use = HandUse.new()
	add_child(hand_use)
	hand_use.build(self)
	gadgets = Gadgets.new()
	add_child(gadgets)
	gadgets.build(self)
	boulders = Boulders.new()
	add_child(boulders)
	boulders.build(self)
	traffic = Traffic.new()
	add_child(traffic)
	traffic.build(self)
	events = StreetEvents.new()
	add_child(events)
	events.build(self)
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
	fleet_view = FleetView.new()
	add_child(fleet_view)
	fleet_view.build(self)
	_refresh_car()
	Game.session.rank_up.connect(func(_r: int) -> void: Sfx.play(self, "done"))
	_refresh_equipment()
	_thin_out()

## Small props are only drawn up close and tiny ones cast no shadow: from
## further away nobody sees them, but each one costs a draw call.
func _thin_out() -> void:
	for g in find_children("*", "MeshInstance3D", true, false):
		var m := g as MeshInstance3D
		if m.mesh == null or m.visibility_range_end > 0.0 or player.is_ancestor_of(m):
			continue
		var s := m.get_aabb().size * m.global_basis.get_scale()
		var big := maxf(s.x, maxf(s.y, s.z))
		var mid := s.x + s.y + s.z - big - minf(s.x, minf(s.y, s.z))
		if mid < 0.16:
			m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		var glow: bool = m.material_override is StandardMaterial3D and (m.material_override as StandardMaterial3D).emission_enabled
		if big < 1.6 and not glow:
			m.visibility_range_end = clampf(12.0 + big * 45.0, 14.0, 70.0)

func store_state() -> void:
	if player != null and Game.session != null:
		if player.ride == "car":
			# save as parked, with the player standing beside the driver door
			var p := player.global_position
			park_driven()
			var st := player.save_state()
			var side: Vector3 = player.transform.basis.x * (-2.1 if player.drive_id > 0 else -1.7)
			st["pos"] = [p.x + side.x, p.y, p.z + side.z]
			Game.session.flags["player_state"] = st
			return
		Game.session.flags["player_state"] = player.save_state()

## Remember where the car you drive stands now.
func park_driven() -> void:
	var p := player.global_position
	if player.drive_id > 0:
		Game.session.fleet.park(player.drive_id, p.x, p.z, player.rotation.y)
	else:
		Game.session.park_car(p.x, p.z, player.rotation.y)

func _process(delta: float) -> void:
	var s := Game.session
	if s == null:
		return
	if not get_tree().paused:
		s.update(delta)
	_update_lighting(delta)
	_update_station_fx(delta)
	_update_markers()
	_update_staff_views(delta)
	_update_van_shelves(delta)
	_update_grime(delta)
	_update_roller()
	_update_district(delta)

# ------------------------------------------------------------------ environment
func _build_environment() -> void:
	var we := WorldEnvironment.new()
	env = Environment.new()
	env.background_mode = Environment.BG_SKY
	var sky := Sky.new()
	env.sky = sky
	env.tonemap_mode = Environment.TONE_MAPPER_ACES
	env.tonemap_white = 6.0
	env.tonemap_exposure = 1.12
	env.glow_enabled = true
	env.glow_intensity = 0.9
	env.glow_bloom = 0.06
	env.glow_hdr_threshold = 1.15
	env.ssao_enabled = true
	env.ssao_radius = 1.4
	env.ssao_intensity = 2.8
	env.ssao_light_affect = 0.18
	env.ssil_radius = 4.0
	env.ssr_max_steps = 48
	env.volumetric_fog_density = 0.006
	env.volumetric_fog_length = 70.0
	env.volumetric_fog_sky_affect = 0.0
	env.adjustment_enabled = true
	env.adjustment_saturation = 1.1
	env.adjustment_contrast = 1.04
	env.fog_enabled = true
	env.fog_density = 0.008
	we.environment = env
	add_child(we)
	sun = DirectionalLight3D.new()
	sun.shadow_enabled = true
	sun.directional_shadow_blend_splits = true
	sun.directional_shadow_fade_start = 0.85
	sun.shadow_normal_bias = 1.2
	sun.shadow_bias = 0.04
	add_child(sun)
	face_light = DirectionalLight3D.new()
	face_light.shadow_enabled = false
	face_light.light_specular = 0.0
	face_light.light_cull_mask = Character.LIGHT_LAYER
	face_light.sky_mode = DirectionalLight3D.SKY_MODE_LIGHT_ONLY
	add_child(face_light)
	skies = SkyWeather.new()
	add_child(skies)
	skies.build(self)
	Graphics.bind(env, sun)

func _update_lighting(delta: float) -> void:
	skies.update(delta)
	Graphics.watch(delta)
	if player != null:
		face_light.rotation = Vector3(deg_to_rad(-20.0), player.rotation.y, 0.0)
	var dark := skies.night > 0.45 or float(skies.cur["cloud"]) > 0.95 and float(skies.cur["rain"]) > 0.8
	for l in street_lights:
		(l as OmniLight3D).visible = dark
	var cam := get_viewport().get_camera_3d()
	city.update(delta, cam.global_position if cam != null else Vector3.ZERO, dark)

# ------------------------------------------------------------------ city
func _build_city() -> void:
	street_slab(self, Vector3(112, 0.02, 10), Vector3(1, 0.015, 0), "asphalt")
	# Kessler Cut and Gull Street meet the core pavements
	street_slab(self, Vector3(4, 0.02, 3.2), Vector3(24.5, 0.066, -6.5), "asphalt")
	for x in range(-50, 52, 6):
		Geo.box(self, Vector3(2.5, 0.03, 0.18), Vector3(x, 0.03, 0), Color(0.8, 0.75, 0.4), false, 0.2)
	street_slab(self, Vector3(112, 0.07, 3), Vector3(1, 0.035, -6.5), "pave")
	street_slab(self, Vector3(112, 0.07, 3), Vector3(1, 0.035, 6.5), "pave")
	# north row (behind room and shop)
	var north := [[-42, 14, 10, Color(0.22, 0.2, 0.26)], [36, 16, 12, Color(0.24, 0.2, 0.2)]]
	for b in north:
		_bld(Vector3(b[1], b[2], 12), Vector3(b[0], b[2] / 2.0, -14), b[3])
	Geo.box(self, Vector3(12, 9, 2), Vector3(-18, 4.5, -16.6), Color(0.42, 0.25, 0.2), true, 0.0, "brick")
	Geo.box(self, Vector3(14, 8, 2), Vector3(16, 4, -17.1), Color(0.4, 0.3, 0.27), true, 0.0, "brick")
	station = PoliceStation.new()
	add_child(station)
	station.build(self)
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
	Geo.box(self, Vector3(20, 0.06, 6), Vector3(34, 0.03, 11), Color(0.42, 0.31, 0.21), true, 0.0, "planks")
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
			l.light_energy = 3.2
			l.omni_range = 12.0
			add_child(l)
			street_lights.append(l)
	# neon identity
	Geo.label(self, "PORT VESPER", Vector3(-1, 10.5, -7.9), 220, UIKit.ACCENT)
	Geo.label(self, "LANTERN ROW", Vector3(-1, 9.2, -7.9), 110, UIKit.ACCENT2)

## Flat slab with the shared asphalt or paving shader (gets wet in the rain).
static func street_slab(parent: Node, size: Vector3, pos: Vector3, kind: String) -> void:
	var mi := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = size
	mi.mesh = bm
	mi.position = pos
	mi.material_override = CityMats.get_mat(kind)
	parent.add_child(mi)

func _bld(size: Vector3, pos: Vector3, color: Color) -> void:
	# old flat greys get the brick tones, cornice and roof of the new town
	color = (CityBuildings.BRICK[int(absf(pos.x) + size.x) % 8] as Color).lerp(color, 0.25)
	var o := Transform3D(Basis(), Vector3(pos.x, 0, pos.z))
	city.batch.box(o, size, Vector3(0, pos.y, 0), color, "brick", true)
	city.batch.box(o, Vector3(size.x + 0.12, 0.6, size.z + 0.12), Vector3(0, 0.3, 0), Color(0.36, 0.35, 0.34), "concrete")
	# street side of the core: +z for the north row, -z for the south row
	city.buildings.f = o * Transform3D(Basis(Vector3.UP, 0.0 if pos.z < 0.0 else PI), Vector3.ZERO)
	city.buildings.rng.seed = int(absf(pos.x) * 10)
	city.buildings._cornice(size.x, size.z, size.y, CityBuildings.TRIM.lerp(color, 0.4))
	city.buildings._roof_stuff(size.x, size.z, size.y)
	_facade_windows(size, pos, 1.0)
	_facade_windows(size, pos, -1.0)
	map_rects.append([Rect2(pos.x - size.x / 2, pos.z - size.z / 2, size.x, size.z), color.lightened(0.15)])

## Window grid on the street-facing side; some windows are lit warm, some cool.
func _facade_windows(size: Vector3, pos: Vector3, side: float) -> void:
	var face_z := pos.z - signf(pos.z) * side * (size.z / 2 + 0.03)
	var seed_v := int(absf(pos.x) * 13 + absf(pos.z) * 7 + side * 2)
	var cols := int((size.x - 1.0) / 2.4)
	var rows := int((size.y - 3.0) / 2.8)
	for r in rows:
		for c in cols:
			var x := pos.x - (cols - 1) * 1.2 + c * 2.4
			var y := 3.6 + r * 2.8
			var keep := city.buildings.f
			city.buildings.f = Transform3D(Basis(Vector3.UP, 0.0 if face_z > pos.z else PI), Vector3(x, 0, face_z - signf(face_z - pos.z) * 0.03))
			city.buildings.rng.seed = seed_v + r * 53 + c * 7
			city.buildings._win(0, 0.0, y, 0.0, 0.0, 1.15, 1.45, color_sill())
			city.buildings.f = keep

func color_sill() -> Color:
	return Color(0.55, 0.53, 0.5)

func _build_park() -> void:
	var c := Vector3(-48.5, 0, 14)
	Geo.box(self, Vector3(13, 0.05, 12), c + Vector3(0, 0.0, 0), Color(0.2, 0.34, 0.13), false, 0.0, "grass")
	map_rects.append([Rect2(c.x - 6.5, c.z - 6, 13, 12), Color(0.15, 0.35, 0.15), "green"])
	Geo.box(self, Vector3(2.0, 0.45, 0.6), Vector3(-47, 0.23, 13.2), Color(0.4, 0.3, 0.2))
	Geo.label(self, Loc.t("spot.park"), Vector3(-48.5, 2.2, 8.3), 80, Color(0.7, 1, 0.7)).rotation.y = PI

# ------------------------------------------------------------------ player room
func _build_room() -> void:
	Geo.room(self, ROOM, 9.0, 7.0, 3.2, Decor.WOOD_MID, Decor.FLOOR_A, "south", 1.6, "planks", "planks")
	Geo.label(self, Loc.t("world.laundry_sign"), ROOM + Vector3(0, 3.6, 3.62), 90, UIKit.ACCENT)
	# Vat
	var vat := _interactable(ROOM + Vector3(-3.0, 0, -2.4), Vector3(1.2, 1.2, 1.2), "prompt.use_station", {"name": ""})
	vat.action_cb = func(_p: Node) -> void: ui.open_station(Game.session.stations["room_vat"])
	vat.set_meta("station", "room_vat")
	vat_mesh = Node3D.new()
	vat.add_child(vat_mesh)
	room_items["room_vat"] = vat
	# Bench
	var bench := _interactable(ROOM + Vector3(0, 0, -2.9), Vector3(2.2, 1.0, 0.8), "prompt.use_station", {"name": Loc.t("station.bench_basic")})
	Geo.box(bench, Vector3(2.2, 0.9, 0.8), Vector3(0, 0.45, 0), Color(0.45, 0.33, 0.22), false)
	Geo.box(bench, Vector3(0.5, 0.25, 0.3), Vector3(-0.5, 1.02, 0), Color(0.6, 0.9, 1.0), false, 0.8)
	bench.action_cb = func(_p: Node) -> void: ui.open_station(Game.session.stations["room_bench"])
	bench.set_meta("station", "room_bench")
	room_items["room_bench"] = bench
	# bench clutter: glowing jars, a scale, a tray (moves with the bench)
	for j in 3:
		Decor.jar(bench, Vector3(0.45 + j * 0.18, 0.9, -0.15), Color(0.3, 1.0, 0.9), 1.2, 0.16)
	Geo.box(bench, Vector3(0.3, 0.06, 0.25), Vector3(-0.8, 0.93, 0.1), Decor.METAL, false)
	Geo.box(bench, Vector3(0.2, 0.02, 0.14), Vector3(-0.8, 0.97, 0.02), Color(0.4, 1.0, 0.6), false, 1.0)
	# Shelf
	var shelf := _interactable(ROOM + Vector3(3.8, 0, -1.5), Vector3(0.8, 2.0, 2.0), "prompt.open", {"name": ""})
	shelf_mesh = Node3D.new()
	shelf.add_child(shelf_mesh)
	room_items["room_shelf"] = shelf
	shelf.action_cb = func(_p: Node) -> void:
		var st: Dictionary = Game.session.storages["room_shelf"]
		ui.open_container(st["inv"], Loc.t(String(Game.db.stations[st["type"]]["name_key"])))
	# Bed
	var bed := _interactable(ROOM + Vector3(-3.0, 0, 1.6), Vector3(2.0, 0.6, 1.2), "prompt.sleep", {})
	FurnitureModels.bed(bed, Vector2(2.0, 1.2), Color(0.24, 0.32, 0.52))
	bed.action_cb = func(_p: Node) -> void: _sleep()
	room_items["room_bed"] = bed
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
	room_items["room_desk"] = desk_node
	desk_node.action_cb = func(_p: Node) -> void:
		if Game.session.stations.has("room_desk"):
			ui.open_station(Game.session.stations["room_desk"])
	# Liquid mixer between bench and shelf (only present once bought)
	mixer_node = _interactable(ROOM + Vector3(2.3, 0, -2.9), Vector3(1.0, 1.1, 0.7), "prompt.use_station", {"name": ""})
	Geo.box(mixer_node, Vector3(1.0, 0.8, 0.6), Vector3(0, 0.4, 0), Color(0.3, 0.3, 0.34), false)
	mixer_mesh = Node3D.new()
	mixer_mesh.position = Vector3(0, 0.8, 0)
	mixer_node.add_child(mixer_mesh)
	room_items["room_mixer"] = mixer_node
	mixer_node.action_cb = func(_p: Node) -> void:
		if Game.session.stations.has("room_mixer"):
			ui.open_station(Game.session.stations["room_mixer"])
	# Rolling table at the east wall (only present once bought)
	roller_node = _interactable(ROOM + Vector3(3.9, 0, 0.45), Vector3(1.6, 1.0, 0.7), "prompt.use_station", {"name": Loc.t("station.roll_table")})
	roller_node.rotation.y = -PI / 2
	SmokeModels.table(roller_node)
	roller_show = Node3D.new()
	roller_node.add_child(roller_show)
	room_items["room_roller"] = roller_node
	roller_node.action_cb = func(_p: Node) -> void:
		if Game.session.stations.has("room_roller"):
			ui.open_station(Game.session.stations["room_roller"])
	# Drop locker outside, next to the laundromat entrance (supplier deliveries)
	var locker := _interactable(Vector3(-14.4, 0, -8.15), Vector3(1.0, 1.9, 0.5), "prompt.open", {"name": Loc.t("station.drop_locker")})
	Geo.box(locker, Vector3(1.0, 1.9, 0.5), Vector3(0, 0.95, 0), Color(0.35, 0.4, 0.45), false)
	for i in 3:
		Geo.box(locker, Vector3(0.9, 0.55, 0.04), Vector3(0, 0.35 + i * 0.6, 0.26), Color(0.45, 0.5, 0.55), false)
	Geo.box(locker, Vector3(0.12, 0.12, 0.05), Vector3(0.35, 1.75, 0.27), UIKit.ACCENT, false, 2.0)
	for a in ATMS:
		_atm(a[0], a[1])
	locker.action_cb = func(_p: Node) -> void:
		var st: Dictionary = Game.session.storages["laundry_drop"]
		ui.open_container(st["inv"], Loc.t("station.drop_locker"))
	_decorate_room()

## Cash machines around town: [position, yaw]. The map shows them all.
const ATMS := [
	[Vector3(-11.9, 0, -8.2), 0.0],     # laundromat
	[Vector3(3.2, 0, -7.75), 0.0],      # middle block
	[Vector3(39.0, 0, -7.75), 0.0],     # north-east block
	[Vector3(-23.6, 0, 10.75), PI],     # THE HUM
	[Vector3(9.4, 0, 11.75), PI],       # mural block
	[Vector3(-3.6, 0, 31.2), PI],       # Vesper Fuel
	[Vector3(66.0, 0, -7.75), 0.0],     # Saltwick, west end
	[Vector3(88.7, 0, 7.75), PI],       # Saltwick, south row
	[Vector3(117.75, 0, -5.2), PI / 2]] # inside the casino

func _atm(pos: Vector3, yaw: float) -> void:
	var atm := _interactable(pos, Vector3(0.85, 1.9, 0.5), "prompt.atm", {})
	atm.rotation.y = yaw
	var shell := Color(0.82, 0.84, 0.86)
	Geo.box(atm, Vector3(0.85, 1.0, 0.5), Vector3(0, 0.5, 0), shell, false)
	Geo.box(atm, Vector3(0.85, 0.75, 0.3), Vector3(0, 1.35, -0.1), shell, false)
	for sx in [-0.41, 0.41]:
		Geo.box(atm, Vector3(0.05, 1.9, 0.56), Vector3(sx, 0.95, 0), Color(0.1, 0.45, 0.42), false)
	Geo.box(atm, Vector3(0.87, 0.24, 0.5), Vector3(0, 1.82, -0.02), Color(0.1, 0.55, 0.5), false, 0.5)
	Geo.box(atm, Vector3(0.44, 0.32, 0.03), Vector3(-0.08, 1.38, 0.06), Color(0.15, 0.45, 0.85), false, 1.1)
	for i in 3:
		Geo.box(atm, Vector3(0.05, 0.04, 0.02), Vector3(0.24, 1.48 - i * 0.09, 0.06), Color(0.3, 0.32, 0.35), false)
	Geo.box(atm, Vector3(0.3, 0.03, 0.16), Vector3(-0.1, 1.02, 0.12), Color(0.2, 0.22, 0.25), false)
	Geo.box(atm, Vector3(0.44, 0.05, 0.03), Vector3(0, 0.72, 0.25), Color(0.08, 0.08, 0.1), false)
	Geo.label(atm, "ATM", Vector3(0, 1.82, 0.24), 44, Color(1, 1, 1))
	atm.action_cb = func(_p: Node) -> void: ui.open_bank()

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
	# bedside lamp
	Geo.box(self, Vector3(0.45, 0.5, 0.45), ROOM + Vector3(-3.95, 0.25, 0.6), Decor.WOOD_MID)
	Geo.cylinder(self, 0.06, 0.03, ROOM + Vector3(-3.95, 0.515, 0.6), Decor.METAL_DARK)
	Geo.cylinder(self, 0.012, 0.16, ROOM + Vector3(-3.95, 0.6, 0.6), Decor.METAL_DARK)
	Geo.cylinder(self, 0.13, 0.17, ROOM + Vector3(-3.95, 0.73, 0.6), Color(1.0, 0.8, 0.55), 1.3, "", 0.08)
	var bl := OmniLight3D.new()
	bl.position = ROOM + Vector3(-3.95, 0.9, 0.6)
	bl.light_color = Color(1.0, 0.7, 0.4)
	bl.light_energy = 0.8
	bl.omni_range = 3.0
	add_child(bl)
	# accent lights: Lumen glow from the vat, violet desk lamp
	vat_light = OmniLight3D.new()
	vat_light.position = Vector3(0, 1.6, 0)
	vat_light.light_color = Color(0.3, 1.0, 0.9)
	vat_light.light_energy = 0.0
	vat_light.omni_range = 4.5
	room_items["room_vat"].add_child(vat_light)
	desk_light = OmniLight3D.new()
	desk_light.position = Vector3(0, 1.4, 0)
	desk_light.light_color = Color(0.7, 0.35, 1.0)
	desk_light.light_energy = 0.6
	desk_light.omni_range = 2.2
	desk_node.add_child(desk_light)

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
	var has_roller: bool = Game.session.stations.has("room_roller")
	roller_node.visible = has_roller
	roller_node.collision_layer = (1 | 2) if has_roller else 0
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
	skies.snap()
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
	for i in 5:
		var wb := ItemModels.build(self, ["board_feather", "board_cruiser", "board_trail", "board_gold", "skateboard"][i])
		wb.scale = Vector3.ONE * 2.0
		wb.position = DEALER + Vector3(-1.1 + i * 0.55, 1.75, 0.74)
		wb.rotation = Vector3(PI / 2, 0, 0)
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
	if not s.vehicles.has("car") or (player.ride == "car" and player.drive_id == 0):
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
	player.drive_id = 0
	Game.session.fleet.active = 0
	player.enter_car(pos, yaw)
	Sfx.play(self, "door")

func _exit_car() -> void:
	park_driven()
	if not player.exit_car():
		Game.session.toast.emit(Loc.t("toast.car_exit_blocked"))
		return
	_refresh_car()
	fleet_view.refresh()
	Sfx.play(self, "door")

# ------------------------------------------------------------------ meeting spots
func _build_spots() -> void:
	for pname in ["club_door", "mural_wall", "pier", "dock_market", "crane_yard"]:
		spots[pname] = nav.place_pos(pname)
	for pname in nav.places:
		homes[pname] = nav.place_pos(pname)
	# doors of the new homes
	for door in [[Vector3(-44, 1.15, -7.95), Color(0.3, 0.5, 0.8)], [Vector3(-39, 1.15, -7.95), Color(0.8, 0.5, 0.3)], [Vector3(8, 1.15, -7.95), Color(0.5, 0.2, 0.6)]]:
		Decor.door(self, (door[0] as Vector3) * Vector3(1, 0, 1), 0.0, door[1])
	Decor.door(self, Vector3(18, 0, 11.95), PI, Color(0.9, 0.7, 0.2))
	# club "The Hum"
	Decor.door(self, Vector3(-28, 0, 10.95), PI, Color(1.0, 0.3, 0.8), Vector2(1.8, 2.5), 1.6)
	Geo.label(self, "THE HUM", Vector3(-31, 6.5, 10.9), 160, UIKit.ACCENT2).rotation.y = PI
	Decor.door(self, Vector3(-38, 0, 10.95), PI, Color(0.3, 0.3, 0.4), Vector2(1.0, 2.0))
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
	for i in 24:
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

# ------------------------------------------------------------------ placement
func _setup_placement() -> void:
	placement = Placement.new()
	add_child(placement)
	placement.setup(self)
	var sizes := {"room_vat": Vector2(1.5, 1.3), "room_bench": Vector2(2.2, 0.8), "room_shelf": Vector2(0.8, 2.0),
		"room_bed": Vector2(2.0, 1.2), "room_desk": Vector2(1.6, 0.9), "room_mixer": Vector2(1.0, 0.7), "room_roller": Vector2(1.6, 0.7)}
	for key in room_items:
		placement.register(key, room_items[key], "room", sizes[key], "furn.bed" if key == "room_bed" else "")
	for r in [[Vector3(2.2, 0, -3.1), Vector2(1.4, 0.4)], [Vector3(-1.6, 0, 2.95), Vector2(0.6, 0.5)],
			[Vector3(1.6, 0, 3.0), Vector2(0.45, 0.45)], [Vector3(-3.95, 0, 0.6), Vector2(0.45, 0.45)]]:
		var c: Vector3 = ROOM + (r[0] as Vector3)
		placement.add_fixed("room", Rect2(c.x - r[1].x / 2, c.z - r[1].y / 2, r[1].x, r[1].y))
	var gsz := {"sieve": Vector2(1.8, 1.0), "freezer": Vector2(1.4, 0.9), "press": Vector2(1.2, 0.9), "rack": Vector2(0.8, 2.4)}
	for slot in gsz:
		placement.register("garage_" + String(slot), garage.slots[slot], "garage", gsz[slot], "station.garage_rack" if slot == "rack" else "")
	var gc := Garage.CENTER + Vector3(-3.8, 0, 3.4)
	placement.add_fixed("garage", Rect2(gc.x - 0.4, gc.z - 0.4, 0.8, 0.8))
	var b := south.barn
	var bsz := {"bed": Vector2(3.0, 2.2), "rack": Vector2(1.9, 0.7), "barn_lab": Vector2(2.4, 1.0), "barn_reactor": Vector2(1.4, 1.4),
		"barn_mix": Vector2(1.4, 1.4), "barn_press": Vector2(1.6, 1.2), "barn_pack": Vector2(2.6, 1.0), "barn_pill": Vector2(1.8, 1.0), "store": Vector2(0.9, 3.4), "barn_safe": Vector2(1.1, 0.9)}
	for uid in b.items:
		var k := String(uid)
		var sz: Vector2 = bsz.get(k, Vector2(1, 1))
		if k.begins_with("barn_bed"):
			sz = bsz["bed"]
		elif k.begins_with("barn_rack"):
			sz = bsz["rack"]
		elif k.begins_with("barn_store"):
			sz = bsz["store"]
		placement.register(k, b.items[uid], "barn", sz, "station.barn_storage" if k.begins_with("barn_store") else ("prompt.safe_name" if k == "barn_safe" else ""))
	var hc := Barn.CENTER + Vector3(-5.75, 0, 0)
	placement.add_fixed("barn", Rect2(hc.x - 0.7, hc.z - 0.6, 1.4, 1.2))
	for x in [-7.0, 0.0, 7.0]:
		var pc := Barn.CENTER + Vector3(x, 0, Barn.D / 2 - 0.4)
		placement.add_fixed("barn", Rect2(pc.x - 0.2, pc.z - 0.2, 0.4, 0.4))
	placement.moved.connect(func(_k: String) -> void: _clear_staff_views())

func _clear_staff_views() -> void:
	for wid in staff_views:
		(staff_views[wid][0] as Node3D).queue_free()
	staff_views.clear()

## Rolled goods lie on the tray of the rolling table until collected.
func _update_roller() -> void:
	var st: Station = Game.session.stations.get("room_roller")
	if st == null:
		return
	var key := "%s|%d" % [st.output.to_array(), int(st.is_busy())]
	if key == _roller_key:
		return
	_roller_key = key
	UIKit.clear(roller_show)
	SmokeModels.tray(roller_show, st.output, st.is_busy())

## Floor stains on grimy stations (one per 20 % grime).
func _update_grime(delta: float) -> void:
	_grime_t += delta
	if _grime_t < 1.0:
		return
	_grime_t = 0.0
	for uid in Game.session.stations:
		var n := placement.node_of(String(uid))
		if n == null:
			continue
		var st: Station = Game.session.stations[uid]
		var want := int(st.dirt / 20.0)
		var g := n.get_node_or_null("Grime") as Node3D
		if g != null and int(g.get_meta("n", -1)) == want:
			continue
		if g == null:
			g = Node3D.new()
			g.name = "Grime"
			n.add_child(g)
		UIKit.clear(g)
		g.set_meta("n", want)
		var sz: Vector2 = placement.items[uid]["size"]
		var rng := RandomNumberGenerator.new()
		rng.seed = hash(uid)
		for i in want:
			var p := Vector3(rng.randf_range(-0.5, 0.5) * (sz.x + 0.6), 0.03, (0.5 if i % 2 == 0 else -0.5) * (sz.y + 0.5) + rng.randf_range(-0.15, 0.15))
			var spot := Geo.cylinder(g, rng.randf_range(0.18, 0.32), 0.01, p, Color(0.22, 0.17, 0.1))
			spot.scale.x = rng.randf_range(1.0, 1.8)

## District under the player: HUD line, toast on entering, Mara's intro.
func _update_district(delta: float) -> void:
	_district_t += delta
	if _district_t < 0.5 or player == null:
		return
	_district_t = 0.0
	var s := Game.session
	var d := s.district_at(player.global_position.x, player.global_position.z)
	if d == s.player_district:
		return
	s.player_district = d
	var dn := Loc.t(String(Game.db.districts[d]["name_key"]))
	s.toast.emit(Loc.t("toast.district", {"district": dn, "tier": Loc.t("rep.tier%d" % s.rep_tier(d))}))
	if d == "saltwick" and not bool(s.flags.get("saltwick_seen", false)):
		s.flags["saltwick_seen"] = true
		s.send_message("mara", "msg.mara.saltwick")

# ------------------------------------------------------------------ staff
## Where a worker stands for a station or storage (in front of it, facing
## it), following the station if it was moved in build mode.
func station_stand_pos(uid: String) -> Vector3:
	var base := _base_stand_pos(uid)
	if base != Vector3.INF:
		return placement.follow(uid, base)
	var n := placement.node_of(uid)
	if n == null:
		return Vector3.INF
	# storages and furniture: step towards the middle of the room
	var a: Dictionary = Layout.AREAS.get(String(placement.items[uid]["area"]), {})
	var mid := (a["rect"] as Rect2).get_center() if not a.is_empty() else Vector2(n.global_position.x, n.global_position.z + 1)
	var dir := Vector2(mid.x - n.global_position.x, mid.y - n.global_position.z).normalized()
	var reach := 0.5 + 0.5 * maxf(placement.items[uid]["size"].x, placement.items[uid]["size"].y) * 0.5 + 0.4
	return n.global_position + Vector3(dir.x, 0, dir.y) * reach

func _stand_yaw(uid: String, pos: Vector3) -> float:
	var n := placement.node_of(uid)
	if n == null:
		return 0.0
	var d := n.global_position - pos
	# characters face -Z
	return atan2(-d.x, -d.z)

func _base_stand_pos(uid: String) -> Vector3:
	match uid:
		"room_vat": return ROOM + Vector3(-3.0, 0, -1.3)
		"room_bench": return ROOM + Vector3(0.6, 0, -2.0)
		"room_desk": return ROOM + Vector3(2.1, 0, 1.9)
		"room_roller": return ROOM + Vector3(3.0, 0, 0.45)
		"room_mixer": return ROOM + Vector3(2.3, 0, -2.0)
		"garage_sieve": return Garage.CENTER + Vector3(-3.0, 0, -2.0)
		"garage_freezer": return Garage.CENTER + Vector3(0, 0, -2.4)
		"garage_press": return Garage.CENTER + Vector3(3.0, 0, -2.0)
	if uid.begins_with("barn_bed") or uid.begins_with("barn_rack") or uid in ["barn_lab", "barn_reactor", "barn_mix", "barn_press", "barn_pack", "barn_pill"]:
		return Barn.stand_pos(uid)
	return rentals.stand_pos(uid)

func _update_staff_views(delta: float) -> void:
	_staff_t += delta
	if _staff_t < 0.5:
		return
	_staff_t = 0.0
	var s := Game.session
	for wid in staff_views.keys():
		var v: Array = staff_views[wid]
		if not s.staff.has(wid) or _staff_spot(s.staff[wid]) != String(v[1]):
			(v[0] as Node3D).queue_free()
			staff_views.erase(wid)
	for wid in s.staff:
		var uid := _staff_spot(s.staff[wid])
		if uid == "" or staff_views.has(wid):
			continue
		var pos := station_stand_pos(uid)
		if pos == Vector3.INF:
			continue
		var holder := Node3D.new()
		add_child(holder)
		holder.position = pos
		Character.build(holder, Game.db.workers[wid].get("look", {}))
		holder.rotation.y = _stand_yaw(uid, pos)
		staff_views[wid] = [holder, uid]

## Station or storage a worker is at right now.
func _staff_spot(w: Dictionary) -> String:
	var role := String(w.get("role", "produce"))
	if role == "produce":
		return String(w["station"])
	return String(w.get("at", ""))

# ------------------------------------------------------------------ flow
func back_to_menu() -> void:
	exit_to_menu.emit()

func reload_from_save() -> void:
	if not SaveSystem.has_save(Game.profile):
		Game.session.toast.emit(Loc.t("err.no_save"))
		return
	var main := get_parent()
	main.call_deferred("load_profile", Game.profile)
