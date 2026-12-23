class_name LoungeShops
extends ShadyPlaces
## "Green Tide", the weed shop with ready-rolled joints, and the shisha
## lounge "Blue Anchor", where you sit down and smoke (rules: Shisha).

const LEAF := Color(0.45, 1.0, 0.5)
const BLUE := Color(0.35, 0.7, 1.0)
const GOLD := Color(1.0, 0.76, 0.35)

var seat_cam: Camera3D
var _open_nodes: Array = []      # owner and guests, only there while open
var _guests: Array = []          # [body, next puff, colour, table position]
var _lounge_on := true
var _hoses: Array = []
var _coals: Array = []
var _own_hose: Node3D
var _table := Vector3.ZERO
var _puff_t := 0.0
var _t3 := 0.0

func build(p_world: World) -> void:
	world = p_world
	var v := CityPlan.shared().venues
	_weed(v["weed"]["rect"])
	_shisha(v["shisha"]["rect"])
	_sync()

# --------------------------------------------------------------- Green Tide
func _weed(r: Rect2) -> void:
	var c := r.get_center()
	var top := r.position.y
	_shell(r, 3.7, Color(0.24, 0.36, 0.29), Color(0.62, 0.48, 0.33), c.x, 2.2)
	_upper(r, 3.78, 2, Color(0.55, 0.52, 0.42))
	_b(Vector3(8.6, 1.05, 0.12), Vector3(c.x, 3.35, r.end.y + 0.06), Color(0.07, 0.13, 0.09), false)
	_sign("GREEN TIDE", Vector3(c.x - 0.4, 3.36, r.end.y + 0.14), 170, LEAF)
	for y in [2.8, 3.9]:
		_strip(Vector3(8.6, 0.05, 0.05), Vector3(c.x, y, r.end.y + 0.14), LEAF)
	for x in [c.x - 3.75, c.x + 3.75]:
		_neon_leaf(Vector3(x, 3.08, r.end.y + 0.16), 0.5)
	_lamp(Vector3(c.x, 2.6, r.end.y + 1.5), LEAF, 1.5, 7.0)
	for x in [c.x - 3.2, c.x + 3.2]:
		_lamp(Vector3(x, 3.1, c.y), Color(1.0, 0.93, 0.8), 2.3, 9.0)
		_strip(Vector3(0.12, 0.06, 7.4), Vector3(x, 3.58, c.y), Color(1.0, 0.96, 0.86))
	# wooden slats and lit shelves full of jars behind the counter
	for i in 22:
		_b(Vector3(0.1, 3.3, 0.05), Vector3(r.position.x + 0.7 + i * 0.505, 1.72, top + 0.3), Color(0.5, 0.35, 0.22), false)
	for k in 3:
		var y := 1.25 + k * 0.62
		_b(Vector3(8.2, 0.05, 0.36), Vector3(c.x, y, top + 0.5), Color(0.72, 0.54, 0.36), k == 0)
		_strip(Vector3(8.2, 0.02, 0.03), Vector3(c.x, y - 0.04, top + 0.68), Color(0.8, 1.0, 0.7))
		for i in 17:
			var bud: Color = [Color(0.35, 0.6, 0.25), Color(0.5, 0.62, 0.28), Color(0.45, 0.4, 0.62), Color(0.3, 0.5, 0.35)][(i * 3 + k) % 4]
			Decor.jar(self, Vector3(c.x - 3.9 + i * 0.487, y + 0.03, top + 0.5), bud, 0.12, 0.3)
	# glass counter with the ready-rolled ones
	var cz := top + 2.7
	_b(Vector3(6.6, 0.62, 0.85), Vector3(c.x, 0.38, cz), Color(0.42, 0.29, 0.18))
	for i in 13:
		_b(Vector3(0.05, 0.6, 0.02), Vector3(c.x - 3.1 + i * 0.517, 0.38, cz + 0.435), Color(0.3, 0.2, 0.13), false)
	_glass(Vector3(6.6, 0.42, 0.85), Vector3(c.x, 0.9, cz))
	_b(Vector3(6.5, 0.03, 0.8), Vector3(c.x, 0.71, cz), Color(0.13, 0.2, 0.15), false)
	_strip(Vector3(6.4, 0.02, 0.03), Vector3(c.x, 1.07, cz + 0.38), Color(0.95, 1.0, 0.85))
	var goods := ["preroll_og", "preroll_lemon", "preroll_frost", "joint", "preroll_og", "carbon_filter", "preroll_lemon", "rolling_papers", "preroll_frost", "lighter", "scissors", "preroll_og"]
	for i in goods.size():
		var m := ItemModels.build(self, goods[i])
		m.position = Vector3(c.x - 3.0 + i * 0.545, 0.73, cz + 0.05)
		m.scale = Vector3.ONE * 0.9
	_b(Vector3(0.4, 0.26, 0.32), Vector3(c.x + 2.4, 1.25, cz - 0.1), Color(0.13, 0.14, 0.15), false)
	_b(Vector3(0.3, 0.16, 0.02), Vector3(c.x + 2.4, 1.29, cz + 0.07), LEAF, false, 1.0)
	# menu boards
	for i in 3:
		var x := c.x - 2.9 + i * 2.9
		_b(Vector3(1.9, 0.62, 0.05), Vector3(x, 3.18, top + 0.62), Color(0.06, 0.09, 0.07), false)
		_sign(Game.db.item_name(["preroll_og", "preroll_lemon", "preroll_frost"][i]), Vector3(x, 3.27, top + 0.66), 30, [LEAF, Color(1.0, 0.9, 0.35), Color(0.6, 0.9, 1.0)][i])
		_sign("$%d" % int(Game.session._shop_entry("weed", "items", "item", ["preroll_og", "preroll_lemon", "preroll_frost"][i]).get("price", 0)), Vector3(x, 3.03, top + 0.66), 40, Color(1, 1, 1))
	# grow window on the left, seats and a rolling corner on the right
	for i in 3:
		var p := Vector3(r.position.x + 1.0, 0.07, c.y - 1.2 + i * 1.6)
		_b(Vector3(0.95, 0.5, 1.2), p + Vector3(0, 0.25, 0), Color(0.16, 0.18, 0.17))
		_b(Vector3(0.85, 0.05, 1.1), p + Vector3(0, 0.51, 0), Color(0.2, 0.13, 0.08), false)
		for k in 2:
			_hemp(p + Vector3(0, 0.52, -0.28 + k * 0.56), 0.95 + 0.12 * ((i + k) % 2))
	_glass(Vector3(0.05, 2.3, 4.9), Vector3(r.position.x + 1.62, 1.2, c.y + 0.4))
	_strip(Vector3(0.5, 0.05, 4.6), Vector3(r.position.x + 1.0, 2.3, c.y + 0.4), Color(1.0, 0.45, 0.95))
	_lamp(Vector3(r.position.x + 1.1, 1.9, c.y + 0.4), Color(1.0, 0.5, 0.95), 1.2, 3.2)
	var so := _furn("sofa", Vector3(r.end.x - 0.85, 0.07, c.y + 0.6), PI / 2)
	so.name = "Sofa"
	_b(Vector3(0.7, 0.38, 1.1), Vector3(r.end.x - 2.2, 0.26, c.y + 0.6), Color(0.5, 0.35, 0.22))
	for e in [["rolling_papers", -0.3], ["joint", 0.05], ["lighter", 0.32]]:
		var m := ItemModels.build(self, String(e[0]))
		m.scale = Vector3.ONE * 0.6
		m.position = Vector3(r.end.x - 2.2, 0.45, c.y + 0.6 + float(e[1]))
	_furn("plant", Vector3(r.end.x - 0.8, 0.07, r.end.y - 0.9), 0.4)
	_furn("plant", Vector3(r.end.x - 0.8, 0.07, c.y - 1.2), 1.4)
	Decor.rug(self, Vector3(c.x, 0.0, c.y + 1.4), Vector2(4.0, 2.6), Color(0.16, 0.36, 0.24))
	for e in [[Vector3(r.end.x - 0.29, 2.0, c.y + 0.6), "HIGH TIDE", Color(0.2, 0.5, 0.3)], [Vector3(r.end.x - 0.29, 2.0, c.y + 2.7), "EASY", Color(0.75, 0.5, 0.2)]]:
		Decor.poster(self, e[0], -PI / 2, e[2], e[1])
	var open := func(_p: Node) -> void:
		if not Game.session.shop_open("weed"):
			Game.session.toast.emit(Loc.t("err.shop_closed"))
			return
		world.ui.open_shop("weed")
	_person(Vector3(c.x - 0.6, 0.07, cz - 1.1), PI, {"skin": "#c98f63", "shirt": "#5a8a4a", "vest": "#e0c070", "pants": "#3a3a44", "hair": "#3a2415", "hair_style": "long", "beard": true, "beard_style": "full", "cap": "#2f6a40", "height": 1.84}, "Juniper", "prompt.weed", open)
	_use(Vector3(c.x, 0.07, cz + 0.55), Vector3(6.4, 1.2, 0.25), "prompt.weed", {}, open)

func _furn(id: String, pos: Vector3, yaw: float) -> Node3D:
	var sz: Array = Game.db.furniture[id]["size"]
	var body := StaticBody3D.new()
	body.position = pos
	body.rotation.y = yaw
	add_child(body)
	FurnitureModels.build(body, id)
	_block(body, Vector3(float(sz[0]), FurnitureModels.height(id), float(sz[1])))
	return body

static func _block(body: Node3D, size: Vector3) -> void:
	var cs := CollisionShape3D.new()
	var sh := BoxShape3D.new()
	sh.size = size
	cs.shape = sh
	cs.position.y = size.y / 2
	body.add_child(cs)

func _neon_leaf(pos: Vector3, h: float) -> void:
	for i in 7:
		var a := (i - 3) * 0.48
		var l := h * (1.0 - absf(i - 3) * 0.2)
		var m := ItemModels._m(self, GeoMesh.leaf(l, l * 0.24, 0.0, 0.0), pos, LEAF, 2.2)
		m.basis = Basis(Vector3(0, 0, 1), -a) * Basis(Vector3.RIGHT, PI / 2) * Basis(Vector3.RIGHT, -PI / 2)

## Bushy plant with seven-finger leaves.
static var _plant: ArrayMesh

## One bushy plant: fan leaves on every knot of the stem and thick buds on
## top, baked into a single mesh.
func _hemp(pos: Vector3, h: float) -> void:
	if _plant == null:
		_plant = ArrayMesh.new()
		var green := [SurfaceTool.new(), SurfaceTool.new(), SurfaceTool.new()]
		for st: SurfaceTool in green:
			st.begin(Mesh.PRIMITIVE_TRIANGLES)
		for k in 8:
			var y := 0.16 + k * 0.095
			var size := 0.42 - k * 0.032
			for s in 4:
				var yaw := k * 0.8 + s * TAU / 4
				var tip := Vector3(sin(yaw) * (0.2 - k * 0.018), y + 0.04, cos(yaw) * (0.2 - k * 0.018))
				for f in 7:
					var d := absf(f - 3)
					(green[k % 2] as SurfaceTool).append_from(GeoMesh.leaf(snappedf(size * (1.0 - d * 0.18), 0.02), 0.07, 0.6), 0, Transform3D(Basis(Vector3.UP, yaw + (f - 3) * 0.45) * Basis(Vector3.RIGHT, 1.05), tip))
		(green[2] as SurfaceTool).append_from(GeoMesh.cylinder(0.02, 0.95, 0.01, 12), 0, Transform3D(Basis(), Vector3(0, 0.475, 0)))
		for k in 7:
			var a := k * 2.4
			var r := 0.0 if k > 4 else 0.13
			(green[2] as SurfaceTool).append_from(ItemModels._sph(0.06), 0, Transform3D(Basis().scaled(Vector3(0.85, 1.6, 0.85)), Vector3(sin(a) * r, (0.72 + 0.03 * k) if k < 5 else 0.92 + 0.1 * (k - 5), cos(a) * r)))
		for st: SurfaceTool in green:
			st.commit(_plant)
		for k in 3:
			_plant.surface_set_material(k, Geo.mat([Color(0.13, 0.36, 0.11), Color(0.2, 0.46, 0.15), Color(0.45, 0.55, 0.22)][k], 0.0, 0.75))
	var mi := MeshInstance3D.new()
	mi.mesh = _plant
	mi.position = pos
	mi.rotation.y = pos.z * 3.0
	mi.scale = Vector3.ONE * h
	add_child(mi)

# -------------------------------------------------------------- Blue Anchor
func _shisha(r: Rect2) -> void:
	var c := r.get_center()
	var top := r.position.y
	_shell(r, 3.7, Color(0.16, 0.17, 0.3), Color(0.2, 0.15, 0.14), c.x, 2.0)
	_upper(r, 3.78, 1, Color(0.42, 0.36, 0.4))
	_b(Vector3(8.8, 1.05, 0.12), Vector3(c.x, 3.35, r.end.y + 0.06), Color(0.05, 0.06, 0.13), false)
	_sign("BLUE ANCHOR", Vector3(c.x, 3.42, r.end.y + 0.14), 150, BLUE)
	_sign("SHISHA LOUNGE", Vector3(c.x, 3.0, r.end.y + 0.14), 54, GOLD)
	for y in [2.8, 3.9]:
		_strip(Vector3(8.8, 0.05, 0.05), Vector3(c.x, y, r.end.y + 0.14), BLUE)
	_lamp(Vector3(c.x, 2.6, r.end.y + 1.5), BLUE, 1.6, 7.0)
	# mosaic lanterns
	for i in 5:
		var p := Vector3(c.x + [-3.4, 3.4, 0.0, -3.4, 3.4][i], 2.55 + 0.12 * (i % 2), c.y + [-1.6, -1.6, 0.6, 2.6, 2.6][i])
		var col: Color = [Color(1.0, 0.55, 0.25), Color(0.35, 0.7, 1.0), Color(1.0, 0.75, 0.35), Color(0.8, 0.4, 1.0), Color(1.0, 0.4, 0.45)][i]
		Geo.cylinder(self, 0.01, 3.6 - p.y, Vector3(p.x, (3.6 + p.y) / 2, p.z), Color(0.5, 0.4, 0.2))
		ItemModels._m(self, ItemModels._sph(0.2), p, col, 1.5, Vector3.ZERO, Vector3(1, 1.15, 1))
		for k in 3:
			Geo.cylinder(self, 0.205 - absf(k - 1) * 0.045, 0.02, p + Vector3(0, (k - 1) * 0.13, 0), Color(0.75, 0.58, 0.25))
		_lamp(p + Vector3(0, -0.35, 0), col.lerp(Color(1.0, 0.8, 0.55), 0.45), 1.5, 5.5)
	for x in [r.position.x + 0.3, r.end.x - 0.3]:
		_strip(Vector3(0.04, 0.05, r.size.y - 1.0), Vector3(x, 3.45, c.y), Color(0.45, 0.35, 1.0))
	# round arches on the walls
	for s in [-1.0, 1.0]:
		for k in 3:
			_b(Vector3(0.06, 1.7, 1.8), Vector3(c.x + s * (r.size.x / 2 - 0.29), 2.1, c.y - 2.4 + k * 2.6), [Color(0.2, 0.3, 0.55), Color(0.45, 0.2, 0.35), Color(0.2, 0.4, 0.42)][k], false)
			_b(Vector3(0.03, 1.55, 1.62), Vector3(c.x + s * (r.size.x / 2 - 0.255), 2.1, c.y - 2.4 + k * 2.6), Color(0.1, 0.12, 0.22), false)
	# bar with glasses and hookahs for sale
	var cz := top + 2.4
	_b(Vector3(5.6, 1.05, 0.7), Vector3(c.x, 0.58, cz), Color(0.13, 0.14, 0.26))
	_b(Vector3(5.8, 0.06, 0.85), Vector3(c.x, 1.13, cz), Color(0.5, 0.33, 0.2), false)
	_strip(Vector3(5.6, 0.04, 0.04), Vector3(c.x, 0.16, cz + 0.37), BLUE)
	for k in 2:
		_b(Vector3(7.6, 0.05, 0.4), Vector3(c.x, 1.3 + k * 0.95, top + 0.5), Color(0.45, 0.3, 0.2), k == 0)
		_strip(Vector3(7.6, 0.02, 0.03), Vector3(c.x, 1.26 + k * 0.95, top + 0.7), GOLD)
	for i in 7:
		var h := _hookah(Vector3(c.x - 3.3 + i * 1.1, 1.33, top + 0.5), _flavor_col(i), false)
		h.scale = Vector3.ONE * 0.95
	for i in 16:
		Geo.cylinder(self, 0.05, 0.3, Vector3(c.x - 3.4 + i * 0.45, 2.43, top + 0.5), [Color(0.3, 0.6, 0.5), Color(0.7, 0.4, 0.2), Color(0.4, 0.3, 0.6)][i % 3], 0.1, "", 0.02)
	# four booths: a sofa on each side wall, low table, hookah
	for i in 4:
		var s := -1.0 if i % 2 == 0 else 1.0
		var z := c.y - 0.3 if i < 2 else c.y + 3.3
		_booth(Vector3(c.x + s * 4.2, 0.07, z), s, i)
	Decor.rug(self, Vector3(c.x, 0.0, c.y + 1.4), Vector2(3.4, 5.2), Color(0.4, 0.13, 0.17))
	Decor.rug(self, Vector3(c.x, 0.004, c.y + 1.4), Vector2(2.8, 4.6), Color(0.75, 0.55, 0.28))
	Decor.rug(self, Vector3(c.x, 0.008, c.y + 1.4), Vector2(2.6, 4.4), Color(0.4, 0.13, 0.17))
	var menu := func(_p: Node) -> void: world.ui.open_shisha()
	var boss := _person(Vector3(c.x + 0.4, 0.07, cz - 0.95), PI, {"skin": "#a8744c", "shirt": "#e8e2d2", "vest": "#24305c", "pants": "#1d1e28", "hair": "#17120f", "hair_style": "bun", "chain": "#f0bc3a", "height": 1.72}, "Yara", "prompt.shisha", menu)
	_open_nodes.append(boss)
	_use(Vector3(c.x, 0.07, cz + 0.5), Vector3(5.4, 1.2, 0.25), "prompt.shisha", {}, menu)
	seat_cam = Camera3D.new()
	seat_cam.fov = 72.0
	add_child(seat_cam)
	seat_cam.look_at_from_position(Vector3(r.position.x + 1.05, 1.27, c.y - 0.55), Vector3(c.x + 0.6, 0.72, c.y + 0.3), Vector3.UP)

func _flavor_col(i: int) -> Color:
	var ids: Array = Game.db.shisha.keys()
	return Color(String(Game.db.shisha[ids[i % ids.size()]]["color"]))

func _booth(p: Vector3, s: float, i: int) -> void:
	# sofa against the wall, seat towards the middle
	_furn("sofa", p + Vector3(s * 1.15, 0, 0), s * PI / 2)
	var t := p + Vector3(-s * 0.15, 0, 0)
	Geo.cylinder(self, 0.52, 0.05, t + Vector3(0, 0.4, 0), Color(0.62, 0.45, 0.2))
	Geo.cylinder(self, 0.45, 0.012, t + Vector3(0, 0.43, 0), Color(0.18, 0.2, 0.36))
	Geo.cylinder(self, 0.09, 0.38, t + Vector3(0, 0.2, 0), Color(0.4, 0.28, 0.16))
	Geo.cylinder(self, 0.3, 0.03, t + Vector3(0, 0.02, 0), Color(0.4, 0.28, 0.16))
	var body := StaticBody3D.new()
	body.position = t
	add_child(body)
	_block(body, Vector3(0.8, 0.9, 0.8))
	_hookah(t + Vector3(0, 0.43, 0), _flavor_col(i * 2 + 1), true)
	for k in 2:
		Geo.cylinder(self, 0.035, 0.09, t + Vector3(s * 0.3, 0.48, -0.25 + k * 0.45), Color(0.75, 0.4, 0.15), 0.1, "", 0.042)
	for k in 2:
		var pf := Geo.cylinder(self, 0.27, 0.36, p + Vector3(-s * 1.15, 0.19, -0.45 + k * 0.9), [Color(0.55, 0.2, 0.25), Color(0.2, 0.3, 0.5)][k], 0.0, "fabric")
		pf.rotation.y = k
	if i == 0:
		_table = t
		var it := _use(t, Vector3(1.2, 1.3, 1.2), "prompt.shisha", {}, func(_p: Node) -> void: world.ui.open_shisha())
		it.name = "Seat"
		return
	# guests on the other sofas
	var looks := [{}, {"skin": "#d8a878", "shirt": "#b04a5a", "pants": "#22242c", "hair": "#4a2a18", "hair_style": "long", "height": 1.68}, {"skin": "#6b4630", "shirt": "#e0b040", "pants": "#26303a", "hair": "#111111", "hair_style": "short", "height": 1.8}, {"skin": "#e8c090", "shirt": "#3a6a7a", "pants": "#2a2a30", "hair": "#c8a050", "hair_style": "bun", "glasses": true, "height": 1.7}]
	for k in (2 if i == 3 else 1):
		var n := Node3D.new()
		n.position = p + Vector3(s * 1.05, 0.02, -0.42 + k * 0.85 if i == 3 else 0.1)
		n.rotation.y = s * PI / 2
		add_child(n)
		var lk: Dictionary = (looks[i] as Dictionary).duplicate()
		if k == 1:
			lk["shirt"] = "#7a4a9a"
			lk["hair_style"] = "beanie"
			lk["cap"] = "#2a2a34"
			lk["skin"] = "#b98a66"
		var b := Character.build(n, lk)
		Character.sit(b, true)
		_open_nodes.append(n)
		_guests.append([n, 2.0 + 2.7 * _guests.size(), _flavor_col(i * 2 + 1)])

## Hookah, about 0.8 m tall: glass vase, brass stem, bowl with glowing coal.
func _hookah(pos: Vector3, col: Color, hose: bool) -> Node3D:
	var h := Node3D.new()
	h.position = pos
	add_child(h)
	var brass := Color(0.85, 0.65, 0.28)
	var vase := MeshInstance3D.new()
	vase.mesh = GeoMesh.lathe([[0.0, 0.0], [0.0, 0.085], [0.03, 0.115], [0.09, 0.12], [0.16, 0.075], [0.22, 0.036], [0.27, 0.032], [0.29, 0.042]], 32)
	var gm := StandardMaterial3D.new()
	gm.albedo_color = Color(col, 0.62)
	gm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	gm.roughness = 0.05
	gm.emission_enabled = true
	gm.emission = col
	gm.emission_energy_multiplier = 0.35
	vase.material_override = gm
	h.add_child(vase)
	Geo.cylinder(h, 0.108, 0.075, Vector3(0, 0.05, 0), col.darkened(0.2), 0.25)
	Geo.cylinder(h, 0.04, 0.03, Vector3(0, 0.295, 0), brass)
	Geo.cylinder(h, 0.016, 0.34, Vector3(0, 0.46, 0), brass)
	for y in [0.36, 0.45, 0.54]:
		ItemModels._m(h, ItemModels._sph(0.03), Vector3(0, y, 0), brass, 0.0, Vector3.ZERO, Vector3(1, 0.8, 1))
	Geo.cylinder(h, 0.09, 0.012, Vector3(0, 0.62, 0), brass, 0.0, "", 0.1)
	Geo.cylinder(h, 0.022, 0.07, Vector3(0, 0.66, 0), Color(0.7, 0.35, 0.22), 0.0, "", 0.045)
	Geo.cylinder(h, 0.046, 0.012, Vector3(0, 0.698, 0), Color(0.8, 0.8, 0.82))
	for k in 3:
		var a := k * TAU / 3
		var coal := ItemModels._m(h, ItemModels._box(Vector3(0.026, 0.02, 0.026)), Vector3(cos(a) * 0.022, 0.714, sin(a) * 0.022), Color(1.0, 0.38, 0.1) if hose else Color(0.15, 0.14, 0.14), 3.0 if hose else 0.0)
		coal.rotation.y = a
	var port := Geo.cylinder(h, 0.012, 0.07, Vector3(0.045, 0.31, 0.02), brass)
	port.rotation.z = -1.1
	if hose:
		tube(h, [Vector3(0.075, 0.325, 0.03), Vector3(0.2, 0.32, 0.1), Vector3(0.3, 0.12, 0.2), Vector3(0.28, 0.03, 0.32), Vector3(0.1, 0.03, 0.4), Vector3(-0.1, 0.05, 0.34)], 0.013, col.darkened(0.45))
	return h

## Smooth bent tube through the points.
static func tube(parent: Node3D, pts: Array, r: float, col: Color) -> void:
	var cv := Curve3D.new()
	for i in pts.size():
		var a: Vector3 = pts[maxi(0, i - 1)]
		var b: Vector3 = pts[mini(pts.size() - 1, i + 1)]
		cv.add_point(pts[i], (a - b) / 6.0, (b - a) / 6.0)
	var p := cv.tessellate_even_length(5, 0.03)
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var seg := 10
	var side := Vector3.UP
	for i in p.size():
		var d := (p[mini(i + 1, p.size() - 1)] - p[maxi(i - 1, 0)]).normalized()
		side = (side - d * side.dot(d)).normalized()
		if side.length() < 0.5:
			side = d.cross(Vector3.RIGHT).normalized()
		var up := d.cross(side)
		var rr := r * (1.0 + 0.1 * (i % 2))
		for k in seg + 1:
			var n := side * cos(TAU * k / seg) + up * sin(TAU * k / seg)
			st.set_normal(n)
			st.add_vertex(p[i] + n * rr)
	for i in p.size() - 1:
		for k in seg:
			var q := i * (seg + 1) + k
			for v in [q, q + 1, q + seg + 1, q + 1, q + seg + 2, q + seg + 1]:
				st.add_index(v)
	var mi := MeshInstance3D.new()
	mi.mesh = st.commit()
	var m := Geo.mat(col, 0.0, 0.5).duplicate() as StandardMaterial3D
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	mi.material_override = m
	parent.add_child(mi)

# ----------------------------------------------------------------- smoking
## Sit down on the first sofa: own camera, the mouthpiece in your hand.
func sit_down(col: Color) -> void:
	seat_cam.make_current()
	world.player.hide()
	if _own_hose != null:
		_own_hose.queue_free()
	_own_hose = Node3D.new()
	seat_cam.add_child(_own_hose)
	tube(_own_hose, [Vector3(0, 0, 0.0), Vector3(0, -0.05, -0.12), Vector3(0.04, -0.2, -0.24), Vector3(0.0, -0.4, -0.34)], 0.014, col.darkened(0.45))
	var mp := Geo.cylinder(_own_hose, 0.011, 0.16, Vector3(0, 0.015, 0.06), Color(0.85, 0.65, 0.28), 0.0, "", 0.007)
	mp.rotation.x = PI / 2 - 0.2
	var f := Node3D.new()
	f.position = Vector3(0, -0.02, 0.0)
	_own_hose.add_child(f)
	Character.fist(f, Game.session.wardrobe.look())
	hold_hose(0.0)

## k 0..1: from the lap up to the mouth.
func hold_hose(k: float) -> void:
	if _own_hose != null:
		_own_hose.position = Vector3(0.22, -0.24, -0.5).lerp(Vector3(0.03, -0.13, -0.33), k)
		_own_hose.rotation = Vector3(0.1, 0.35, 0).lerp(Vector3(0.0, 0.05, 0), k)

func stand_up() -> void:
	if _own_hose != null:
		_own_hose.queue_free()
		_own_hose = null
	world.player.show()
	world.player.camera.make_current()

func exhale(kind: String, col: Color) -> void:
	var tr := seat_cam.global_transform
	var fwd := -tr.basis.z
	var from := tr.origin + fwd * 0.4 - tr.basis.y * 0.08
	var c := Color(0.93, 0.94, 0.97).lerp(col, 0.22)
	match kind:
		"ring":
			for i in 3:
				_smoke_ring(from + fwd * 0.1, fwd, c, i * 0.28)
			world.hand_use.puff_at(from, fwd * 0.6, Color(c, 0.16), 10)
		"cloud":
			world.hand_use.puff_at(from, fwd * 1.0 + Vector3.UP * 0.15, Color(c, 0.4), 34, 3.0)
		"thin":
			world.hand_use.puff_at(from, fwd * 0.8, Color(c, 0.14), 9)
		"cough":
			for i in 3:
				var tw := create_tween()
				tw.tween_interval(i * 0.28)
				tw.tween_callback(func() -> void:
					Sfx.play(self, "cough", 1.0 + 0.1 * i)
					world.hand_use.puff_at(from, fwd * 1.3, Color(c, 0.35), 12, 1.6))

func _smoke_ring(pos: Vector3, fwd: Vector3, col: Color, wait: float) -> void:
	var t := TorusMesh.new()
	t.inner_radius = 0.045
	t.outer_radius = 0.075
	t.rings = 36
	t.ring_segments = 12
	var mi := MeshInstance3D.new()
	mi.mesh = t
	var m := StandardMaterial3D.new()
	m.albedo_color = Color(col, 0.0)
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mi.material_override = m
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(mi)
	mi.global_position = pos
	mi.global_basis = Basis(Quaternion(Vector3.UP, fwd))
	var tw := mi.create_tween()
	tw.tween_interval(wait)
	tw.tween_property(m, "albedo_color:a", 0.6, 0.1)
	tw.set_parallel(true)
	tw.tween_property(mi, "global_position", pos + fwd * 2.6 + Vector3.UP * 0.25, 2.6).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_QUAD)
	tw.tween_property(mi, "scale", Vector3(5.5, 2.2, 5.5), 2.6).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_QUAD)
	tw.tween_property(m, "albedo_color:a", 0.0, 1.6).set_delay(1.0)
	tw.chain().tween_callback(mi.queue_free)

# ------------------------------------------------------------------- update
func _process(delta: float) -> void:
	if world == null or world.player == null or Game.session == null or get_tree().paused:
		return
	_t3 += delta
	var pp := world.player.global_position
	for i in _figures.size():
		var f: Node3D = _figures[i]
		if f.is_visible_in_tree() and f.global_position.distance_squared_to(pp) < 900.0:
			Character.animate(f.get_node("Body"), false, _t3 + i * 1.7)
	_puff_t += delta
	if _puff_t > 0.5:
		_puff_t = 0.0
		_sync()
	for g in _guests:
		var n: Node3D = g[0]
		if not n.visible or n.global_position.distance_squared_to(pp) > 400.0:
			continue
		Character.alive(n.get_node("Body"), _t3 + float(g[1]))
		g[1] = float(g[1]) - delta
		if float(g[1]) <= 0.0:
			g[1] = randf_range(6.0, 11.0)
			var fw := -n.global_basis.z
			world.hand_use.puff_at(n.global_position + Vector3(0, 1.2, 0) + fw * 0.2, fw * 0.6 + Vector3.UP * 0.25, Color(Color(0.93, 0.94, 0.97).lerp(g[2], 0.2), 0.3), 14, 2.6)

func _sync() -> void:
	var on := Game.session.shisha.open_now()
	if on == _lounge_on:
		return
	_lounge_on = on
	for n in _open_nodes:
		if n is CollisionObject3D:
			_show_it(n, on)
		else:
			(n as Node3D).visible = on
