class_name ShadyPlaces
extends TownShops
## Holloway Arms (legal gun shop with a shooting range), the Keel (back-room
## dealer), the night market behind the quay, the old camper in the woods,
## the lost board in the skate park, and GULLBOX parcels on your doorsteps.

## Doorstep of each address and the way the parcel faces.
const STEPS := {"room": Vector3(-16.2, 0, -8.0), "garage": Vector3(47.2, 0, -7.8), "barn": Vector3(-36.6, 0, 43.9),
	"lockup": Vector3(125.9, 0, 44.5), "garage_west": Vector3(-79.6, 0, -7.7), "loft": Vector3(26.3, 0, -68.9), "house": Vector3(-6.4, 0, 77.1),
	"motel": Vector3(-109.6, 0, -7.6), "bungalow": Vector3(-97.2, 0, 78.0), "warehouse": Vector3(-105.6, 0, -69.0), "mansion": Vector3(131.6, 0, -68.8)}
const HOLLOW := Color(0.95, 0.75, 0.35)
const RED := Color(1.0, 0.2, 0.15)

var market: TownShops         # everything that is only there at night
var keel_door: Node3D
var keel_open: Array = []     # only there while the Keel is open
var rv_nodes: Array = []
var parcel_nodes: Dictionary = {}
var board: Interactable
var laptop: Interactable
var _slow := 0.0
var _t2 := 0.0
var _market_on := true
var _keel_on := true
var _figures: Array = []

func build(p_world: World) -> void:
	world = p_world
	var v := CityPlan.shared().venues
	_guns(v["guns"]["rect"])
	_keel(v["keel"]["rect"])
	market = TownShops.new()
	market.world = world
	add_child(market)
	_market(v["market"]["rect"])
	_camper(v["rv"]["rect"])
	_lost_board()
	_room_laptop()
	Game.session.mail.changed.connect(sync_parcels)
	sync_parcels()
	_refresh()

func _person(pos: Vector3, yaw: float, look: Dictionary, nm: String, prompt: String, cb: Callable, host: TownShops = null) -> Interactable:
	var h: TownShops = host if host != null else self
	var it := h._use(pos, Vector3(0.8, 1.9, 0.6), prompt, {}, cb)
	it.rotation.y = yaw
	Character.build(it, look)
	_figures.append(it)
	Geo.label(it, nm, Vector3(0, 2.3, 0), 44, Color(1.0, 0.9, 0.7), true)
	return it

func _hang_gun(host: Node, id: String, pos: Vector3, yaw: float, scl: float = 1.4) -> void:
	var h := Node3D.new()
	h.position = pos
	h.rotation.y = yaw
	h.scale = Vector3.ONE * scl
	host.add_child(h)
	GunModels.build(h, id)

# ------------------------------------------------------------ Holloway Arms
func _guns(r: Rect2) -> void:
	var c := r.get_center()
	var door := r.position.x + 3.4
	_shell(r, 3.6, Color(0.27, 0.34, 0.29), Color(0.36, 0.26, 0.18), door, 1.8)
	_upper(r, 3.68, 2, Color(0.5, 0.42, 0.34))
	_b(Vector3(8.4, 1.0, 0.12), Vector3(c.x, 3.3, r.end.y + 0.06), Color(0.1, 0.14, 0.11), false)
	_sign("HOLLOWAY ARMS", Vector3(c.x, 3.32, r.end.y + 0.14), 150, HOLLOW)
	_strip(Vector3(8.4, 0.05, 0.05), Vector3(c.x, 2.78, r.end.y + 0.14), HOLLOW)
	_sign(Loc.t("world.guns_window"), Vector3(c.x + 5.3, 1.7, r.end.y + 0.02), 40, Color(1.0, 0.95, 0.8))
	_lamp(Vector3(c.x, 2.6, r.end.y + 1.5), HOLLOW, 1.5, 7.0)
	for z in [c.y - 2.0, c.y + 2.6]:
		_lamp(Vector3(r.position.x + 3.6, 3.1, z), Color(1.0, 0.9, 0.75), 2.2, 8.0)
		_strip(Vector3(3.0, 0.06, 0.12), Vector3(r.position.x + 3.6, 3.48, z), Color(1.0, 0.95, 0.85))
	# counter with ammunition under glass, gun wall behind it
	var cx := r.position.x + 3.6
	var cz := r.position.y + 3.0
	_b(Vector3(5.4, 0.6, 0.8), Vector3(cx, 0.36, cz), Color(0.42, 0.27, 0.16))
	_glass(Vector3(5.4, 0.42, 0.8), Vector3(cx, 0.87, cz))
	_b(Vector3(5.4, 0.03, 0.78), Vector3(cx, 0.68, cz), Color(0.16, 0.3, 0.2), false)
	for i in 6:
		var am := ItemModels.build(self, Guns.AMMO[i % 3])
		am.position = Vector3(cx - 2.2 + i * 0.85, 0.7, cz)
		am.rotation.y = PI * 0.0
	_b(Vector3(5.6, 2.2, 0.08), Vector3(cx, 1.9, r.position.y + 0.32), Color(0.3, 0.2, 0.13), false)
	for y in 7:
		_b(Vector3(5.6, 0.03, 0.03), Vector3(cx, 0.95 + y * 0.3, r.position.y + 0.38), Color(0.24, 0.16, 0.1), false)
	for i in 4:
		_hang_gun(self, "g_kite" if i % 2 == 0 else "g_marsh", Vector3(cx - 0.9 + (i % 2) * 2.3, 1.55 + (i / 2) * 0.55, r.position.y + 0.45), PI / 2, 1.5)
	for i in 6:
		_hang_gun(self, "g_heron" if i % 2 == 0 else "g_pelican", Vector3(cx - 2.2 + i * 0.85, 2.6, r.position.y + 0.45), PI / 2, 1.6)
	Decor.crate(self, Vector3(r.position.x + 0.8, 0.07, r.end.y - 1.3), Vector3(0.8, 0.6, 0.7), Color(0.4, 0.45, 0.3), true)
	Decor.crate(self, Vector3(r.position.x + 0.8, 0.67, r.end.y - 1.3), Vector3(0.6, 0.4, 0.6), Color(0.45, 0.5, 0.33))
	# a stuffed fish and a deer-free trophy: the paper target champion
	_b(Vector3(0.05, 0.9, 0.7), Vector3(r.position.x + 0.3, 1.9, c.y + 0.8), Color(0.95, 0.93, 0.85), false)
	_rings(Vector3(r.position.x + 0.34, 1.9, c.y + 0.8), PI / 2, 0.3)
	var open := func(_p: Node) -> void: world.ui.open_guns(false)
	_person(Vector3(cx + 0.5, 0.07, cz - 1.0), PI, {"skin": "#d9a27a", "shirt": "#6b7a4a", "vest": "#3d3a2a", "pants": "#3a3226", "hair": "#c8c4bc", "hair_style": "bun", "glasses": true, "wrinkles": true, "height": 1.7}, "Ruth Holloway", "prompt.guns", open)
	_use(Vector3(cx, 0.07, cz + 0.5), Vector3(5.4, 1.2, 0.25), "prompt.guns", {}, open)
	# shooting range on the east side: glass wall, booth counter, three discs
	var wx := r.position.x + 7.1
	var z0 := r.position.y + WALL
	_glass(Vector3(0.06, 2.6, r.size.y - 4.2), Vector3(wx, 1.35, z0 + (r.size.y - 4.2) / 2))
	_b(Vector3(0.12, 0.12, r.size.y - 4.2), Vector3(wx, 2.7, z0 + (r.size.y - 4.2) / 2), Color(0.12, 0.13, 0.14), false)
	var lane_w := r.end.x - WALL - wx
	var lx := wx + lane_w / 2
	var bz := r.end.y - 4.0
	_b(Vector3(lane_w - 0.1, 0.95, 0.35), Vector3(lx, 0.5, bz), Color(0.2, 0.22, 0.24))
	for i in 4:
		_b(Vector3(0.06, 1.2, 1.0), Vector3(wx + 0.1 + i * (lane_w - 0.2) / 3.0, 1.5, bz), Color(0.16, 0.17, 0.19), false)
	_b(Vector3(lane_w, 3.2, 0.2), Vector3(lx, 1.65, z0 + 0.15), Color(0.13, 0.13, 0.15))
	for k in 5:
		_b(Vector3(lane_w, 0.1, 0.1), Vector3(lx, 0.4 + k * 0.6, z0 + 0.27), Color(0.2, 0.17, 0.14), false)
	_strip(Vector3(lane_w - 0.6, 0.05, 0.1), Vector3(lx, 3.45, z0 + 1.0), Color(1.0, 0.98, 0.9))
	_lamp(Vector3(lx, 3.0, z0 + 1.6), Color(1.0, 0.97, 0.9), 2.4, 7.0)
	for i in 3:
		var t := Node3D.new()
		t.position = Vector3(wx + lane_w * (i + 0.5) / 3.0, 1.55, z0 + 0.75)
		add_child(t)
		t.add_to_group("range_targets")
		_rings(Vector3.ZERO, 0.0, 0.38, t)
		_b(Vector3(0.03, 1.4, 0.03), t.position + Vector3(0, 1.1, -0.02), Color(0.5, 0.5, 0.52), false)
	_sign(Loc.t("world.range"), Vector3(lx, 2.45, z0 + 0.9), 60, HOLLOW)

func _rings(pos: Vector3, yaw: float, rad: float, host: Node3D = null) -> void:
	var h := Node3D.new()
	h.position = pos
	h.rotation.y = yaw
	(host if host != null else self).add_child(h)
	for i in 5:
		var d := Geo.cylinder(h, rad * (1.0 - i * 0.2), 0.01, Vector3(0, 0, i * 0.006), [Color(0.95, 0.94, 0.9), Color(0.12, 0.12, 0.14), Color(0.25, 0.5, 0.85), Color(0.85, 0.2, 0.18), Color(1.0, 0.85, 0.2)][i])
		d.rotation.x = PI / 2

# ----------------------------------------------------------------- the Keel
func _keel(r: Rect2) -> void:
	var c := r.get_center()
	var wall := Color(0.27, 0.25, 0.27)
	var h := 3.4
	_b(Vector3(r.size.x, 0.06, r.size.y), Vector3(c.x, 0.04, c.y), Color(0.2, 0.19, 0.19))
	_b(Vector3(r.size.x, 0.16, r.size.y), Vector3(c.x, h, c.y), wall.darkened(0.4))
	_b(Vector3(r.size.x, h, WALL), Vector3(c.x, h / 2, r.position.y + WALL / 2), wall)
	for x in [r.position.x + WALL / 2, r.end.x - WALL / 2]:
		_b(Vector3(WALL, h, r.size.y), Vector3(x, h / 2, c.y), wall)
	var z := r.end.y - WALL / 2
	for s in [-1.0, 1.0]:
		var w := (r.size.x - 1.3) / 2
		_b(Vector3(w, h, WALL), Vector3(c.x + s * (0.65 + w / 2), h / 2, z), wall)
	_b(Vector3(1.3, h - 2.2, WALL), Vector3(c.x, 2.2 + (h - 2.2) / 2, z), wall)
	_upper(r, h + 0.08, 1, Color(0.33, 0.27, 0.27))
	# planks over the windows, a ship's keel as the only sign, red lamp
	for s in [-1.0, 1.0]:
		_b(Vector3(1.8, 1.2, 0.06), Vector3(c.x + s * 3.2, 1.7, r.end.y + 0.03), Color(0.09, 0.1, 0.12), false)
		for k in 3:
			var pl := _b(Vector3(2.1, 0.2, 0.05), Vector3(c.x + s * 3.2, 1.3 + k * 0.4, r.end.y + 0.08), Color(0.4, 0.3, 0.2), false)
			pl.rotation.z = (k - 1) * 0.09 * s
	var beam := _b(Vector3(1.9, 0.14, 0.18), Vector3(c.x, 2.75, r.end.y + 0.14), Color(0.32, 0.22, 0.14), false)
	beam.rotation.z = 0.05
	for k in 5:
		_b(Vector3(0.06, 0.3 - absf(k - 2) * 0.05, 0.1), Vector3(c.x - 0.7 + k * 0.35, 2.92, r.end.y + 0.14), Color(0.32, 0.22, 0.14), false)
	keel_door = _b(Vector3(1.24, 2.16, 0.1), Vector3(c.x, 1.12, z), Color(0.35, 0.16, 0.13))
	_b(Vector3(0.4, 0.12, 0.03), Vector3(0, 0.55, 0.06), Color(0.08, 0.08, 0.09), false).reparent(keel_door, false)
	_use(Vector3(c.x, 0.07, r.end.y + 0.25), Vector3(1.2, 2.1, 0.1), "prompt.keel_door", {}, _knock).name = "Knock"
	# inside
	Decor.hanging_lamp(self, Vector3(c.x, 2.4, c.y + 0.2), h, Color(1.0, 0.62, 0.35), 2.6, 9.0, false)
	_lamp(Vector3(c.x, 2.4, r.end.y - 1.4), RED, 1.0, 5.0)
	var tz := r.position.y + 3.4
	_b(Vector3(4.6, 0.8, 1.1), Vector3(c.x, 0.47, tz), Color(0.24, 0.17, 0.12))
	_b(Vector3(4.7, 0.03, 1.2), Vector3(c.x, 0.885, tz), Color(0.4, 0.1, 0.12), false)
	for i in 4:
		var id: String = Guns.ILLEGAL[i]
		var g := Node3D.new()
		g.position = Vector3(c.x - 1.7 + i * 1.1, 0.95, tz + 0.05)
		g.rotation = Vector3(0, 0.6, PI / 2)
		g.scale = Vector3.ONE * 1.35
		add_child(g)
		GunModels.build(g, id)
	for i in 5:
		Decor.crate(self, Vector3(r.position.x + 1.0 + (i % 2) * 1.0, 0.07 + (0.65 if i == 4 else 0.0), r.position.y + 1.0 + (i / 2) * 1.0), Vector3(0.9, 0.62, 0.8), Color(0.38, 0.42, 0.28).darkened(0.05 * i), i < 4)
	Decor.filled_shelf(self, Vector3(r.end.x - 1.8, 0.07, r.position.y + 0.6), 2.4, 2.1, 0.5, 0.0, 811)
	for i in 3:
		Geo.cylinder(self, 0.3, 0.9, Vector3(r.end.x - 0.9, 0.52, c.y + 0.6 + i * 0.8), Color(0.2, 0.32, 0.4))
	_b(Vector3(2.4, 1.5, 0.05), Vector3(c.x, 1.95, r.position.y + 0.3), Color(0.5, 0.42, 0.3), false)
	for i in 6:
		_b(Vector3(0.4, 0.3, 0.01), Vector3(c.x - 0.85 + (i % 3) * 0.8, 1.6 + (i / 3) * 0.6, r.position.y + 0.34), Color(0.92, 0.9, 0.82), false)
	var open := func(_p: Node) -> void: world.ui.open_guns(true)
	keel_open = [
		_person(Vector3(c.x, 0.07, tz - 1.1), PI, {"skin": "#b98a66", "shirt": "#1d1d20", "jacket": "#3a2a22", "pants": "#202024", "hair": "#2a2320", "hair_style": "beanie", "cap": "#5a2020", "beard": true, "beard_style": "full", "shades": true, "glasses": true, "height": 1.92}, "Grist", "prompt.keel", open),
		_use(Vector3(c.x, 0.07, tz + 0.7), Vector3(4.6, 1.2, 0.2), "prompt.keel", {}, open)]

func _knock(_p: Node) -> void:
	Sfx.play(self, "door", 0.7)
	var s := Game.session
	s.toast.emit(Loc.t("keel.closed") if s.rank >= Guns.KEEL_RANK else Loc.t("err.keel_rank"))

# ------------------------------------------------------------- night market
func _market(r: Rect2) -> void:
	var c := r.get_center()
	World.street_slab(self, Vector3(r.size.x, 0.05, r.size.y), Vector3(c.x, 0.035, c.y), "asphalt")
	# fence on three sides with a wide gap to the quay
	for e in [[Vector3(r.size.x, 2.0, 0.08), Vector3(c.x, 1.0, r.position.y + 0.1)], [Vector3(0.08, 2.0, r.size.y), Vector3(r.position.x + 0.1, 1.0, c.y)], [Vector3(0.08, 2.0, r.size.y), Vector3(r.end.x - 0.1, 1.0, c.y)]]:
		_b(e[0], e[1], Color(0.32, 0.34, 0.33))
	for x in [r.position.x + 1.0, r.end.x - 1.0]:
		for k in 2:
			_b(Vector3(1.6, 0.14, 1.6), Vector3(x, 0.13 + k * 0.16, r.end.y - 1.2), Color(0.55, 0.42, 0.26))
	# always there: containers along the back
	for i in 3:
		var col: Color = [Color(0.5, 0.22, 0.16), Color(0.2, 0.36, 0.42), Color(0.55, 0.45, 0.2)][i]
		_b(Vector3(6.4, 2.5, 2.3), Vector3(r.position.x + 4.4 + i * 7.6, 1.31, r.position.y + 1.6), col)
		for k in 12:
			_b(Vector3(0.12, 2.3, 0.05), Vector3(r.position.x + 1.6 + i * 7.6 + k * 0.5, 1.3, r.position.y + 2.78), col.darkened(0.18), false)
	# only at night: three stalls, lights, a burning barrel, visitors
	var stalls := [["goods", c.x - 7.6, Color(0.55, 0.15, 0.4), "Nim", {"skin": "#8a5a3a", "shirt": "#2b2b30", "vest": "#6a2050", "pants": "#1d1e22", "hair": "#101012", "hair_style": "mohawk", "height": 1.76}],
		["bulk", c.x, Color(0.15, 0.4, 0.35), "Tallow", {"skin": "#e2b48c", "shirt": "#d8d2c4", "vest": "#24443c", "pants": "#26221f", "hair": "#77706a", "hair_style": "cap", "cap": "#24443c", "beard": true, "height": 1.88}],
		["papers", c.x + 7.6, Color(0.45, 0.35, 0.12), "Inky", {"skin": "#cfa58a", "shirt": "#38384a", "pants": "#2a2a30", "hair": "#d8d8dc", "hair_style": "long", "glasses": true, "height": 1.66}]]
	for st in stalls:
		_stall(String(st[0]), Vector3(float(st[1]), 0.07, c.y + 1.2), st[2], String(st[3]), st[4])
	for i in 14:
		var x := r.position.x + 1.2 + i * (r.size.x - 2.4) / 13.0
		market._b(Vector3(0.09, 0.12, 0.09), Vector3(x, 3.35 - 0.35 * sin(PI * fmod(i, 5) / 4.0), r.end.y - 1.9), [Color(1.0, 0.7, 0.3), Color(1.0, 0.35, 0.5), Color(0.4, 0.9, 1.0)][i % 3], false, 3.0)
	for x in [r.position.x + 1.2, c.x - 3.8, c.x + 3.8, r.end.x - 1.2]:
		market._b(Vector3(0.07, 3.4, 0.07), Vector3(x, 1.7, r.end.y - 1.9), Color(0.2, 0.2, 0.22), false)
	Geo.cylinder(market, 0.32, 0.85, Vector3(c.x + 3.8, 0.5, c.y + 3.4), Color(0.3, 0.18, 0.12))
	Geo.cylinder(market, 0.27, 0.1, Vector3(c.x + 3.8, 0.94, c.y + 3.4), Color(1.0, 0.45, 0.1), 4.0)
	market._lamp(Vector3(c.x + 3.8, 1.5, c.y + 3.4), Color(1.0, 0.5, 0.2), 2.2, 7.0)
	for i in 4:
		var n := Node3D.new()
		n.position = Vector3([c.x + 3.0, c.x + 4.7, c.x - 4.6, c.x - 3.6][i], 0.07, c.y + [3.0, 3.9, 3.2, 3.5][i])
		n.rotation.y = [-1.9, 1.2, -1.4, 1.5][i]
		market.add_child(n)
		Character.build(n, [{"skin": "#a27a5c", "shirt": "#444c5a", "hair_style": "beanie", "cap": "#aa3a2a", "hair": "#222222"}, {"skin": "#e8c090", "shirt": "#7a3a2a", "hair": "#6a4a2a", "hair_style": "short", "beard": true}, {"skin": "#6b4630", "shirt": "#c8b040", "hair": "#111111", "hair_style": "short", "shades": true, "glasses": true}, {"skin": "#d8a878", "shirt": "#26303a", "hair": "#b04a6a", "hair_style": "long"}][i])
		_figures.append(n)

func _stall(kind: String, p: Vector3, col: Color, nm: String, look: Dictionary) -> void:
	var m := market
	m._b(Vector3(4.2, 0.85, 1.1), p + Vector3(0, 0.43, 0), Color(0.36, 0.26, 0.18))
	m._b(Vector3(4.3, 0.04, 1.2), p + Vector3(0, 0.88, 0), col, false)
	m._b(Vector3(4.2, 0.5, 0.02), p + Vector3(0, 0.6, 0.57), col.darkened(0.2), false)
	for sx in [-2.05, 2.05]:
		for sz in [-0.9, 0.7]:
			m._b(Vector3(0.06, 2.6, 0.06), p + Vector3(sx, 1.3, sz), Color(0.2, 0.2, 0.22), false)
	for k in 6:
		var roof := m._b(Vector3(0.74, 0.05, 2.1), p + Vector3(-1.82 + k * 0.73, 2.68, 0), col if k % 2 == 0 else Color(0.88, 0.85, 0.78), false)
		roof.rotation.x = 0.12
	m._lamp(p + Vector3(0, 2.3, 0.4), Color(1.0, 0.8, 0.5), 2.0, 6.0)
	m._b(Vector3(0.14, 0.14, 0.14), p + Vector3(0, 2.4, 0.3), Color(1.0, 0.85, 0.55), false, 4.0)
	m._sign(Loc.t("market.sign_" + kind), p + Vector3(0, 0.62, 0.6), 64, Color(1.0, 0.92, 0.75))
	var show: Array = {"goods": ["glowspore", "w_bat", "nightberry", "v_camera", "baggie", "w_machete"], "bulk": ["coke_brick", "meth_brick", "haze_herb", "lumen_vial"], "papers": ["label", "v_oldphone", "label"]}[kind]
	for i in show.size():
		var im := ItemModels.build(m, show[i])
		im.position = p + Vector3(-1.7 + i * 3.4 / maxf(1, show.size() - 1), 0.9, 0.05)
		im.rotation.y = 0.3 * (i % 3 - 1)
	var open := func(_p: Node) -> void: world.ui.open_market(kind)
	_person(p + Vector3(0, 0, -1.0), PI, look, nm, "prompt.market_" + kind, open, m)
	m._use(p + Vector3(0, 0, 0.7), Vector3(4.2, 1.2, 0.2), "prompt.market_" + kind, {}, open)

# ------------------------------------------------------------------- camper
func _camper(r: Rect2) -> void:
	var c := Vector3(r.get_center().x, 0.0, r.get_center().y)
	_b(Vector3(r.size.x - 1.5, 0.03, r.size.y - 1.5), c + Vector3(0, 0.02, 0), Color(0.3, 0.22, 0.14), false)
	var L := 7.0
	var W := 2.7
	var y0 := 0.55
	var cream := Color(0.6, 0.54, 0.42)
	var rust := Color(0.62, 0.33, 0.18)
	_b(Vector3(L, 0.14, W), c + Vector3(0, y0, 0), Color(0.42, 0.32, 0.24))
	_b(Vector3(L + 0.2, 0.12, W + 0.1), c + Vector3(0, y0 + 2.35, 0), cream.darkened(0.1))
	_b(Vector3(L, 2.3, 0.08), c + Vector3(0, y0 + 1.15, -W / 2), cream)
	_b(Vector3(L, 0.3, 0.09), c + Vector3(0, y0 + 0.75, -W / 2 - 0.01), rust, false)
	for sx in [-1.0, 1.0]:
		_b(Vector3(0.08, 2.3, W), c + Vector3(sx * L / 2, y0 + 1.15, 0), cream)
	# front side with the door opening
	_b(Vector3(3.9, 2.3, 0.08), c + Vector3(-1.55, y0 + 1.15, W / 2), cream)
	_b(Vector3(2.0, 2.3, 0.08), c + Vector3(2.5, y0 + 1.15, W / 2), cream)
	_b(Vector3(1.1, 0.35, 0.08), c + Vector3(0.95, y0 + 2.13, W / 2), cream)
	for e in [[-1.55, 3.9], [2.5, 2.0]]:
		_b(Vector3(float(e[1]), 0.3, 0.09), c + Vector3(float(e[0]), y0 + 0.75, W / 2 + 0.01), rust, false)
	for x in [-2.4, -0.9]:
		_b(Vector3(1.0, 0.65, 0.05), c + Vector3(x, y0 + 1.5, W / 2 + 0.05), Color(0.16, 0.2, 0.24), false)
	var door := _b(Vector3(0.06, 1.9, 1.0), c + Vector3(1.55, y0 + 1.05, W / 2 + 0.5), cream.darkened(0.15), false)
	door.rotation.y = 0.3
	for k in 2:
		_b(Vector3(1.1, 0.2, 0.42), c + Vector3(0.95, 0.12 + k * 0.2, W / 2 + 0.72 - k * 0.36), Color(0.45, 0.45, 0.47), false)
	# feet can't climb steps, so an invisible ramp lies over them
	var ramp := _b(Vector3(1.1, 0.06, 1.55), c + Vector3(0.95, 0.29, W / 2 + 0.68), cream)
	ramp.rotation.x = atan2(0.62, 1.4)
	ramp.visible = false
	# cab, wheels, a mast lamp that still works
	_b(Vector3(1.5, 1.5, W - 0.2), c + Vector3(-L / 2 - 0.75, y0 + 0.7, 0), rust.darkened(0.1))
	_b(Vector3(0.05, 0.7, W - 0.5), c + Vector3(-L / 2 - 1.5, y0 + 1.05, 0), Color(0.14, 0.18, 0.22), false)
	for sx in [-3.6, 2.2]:
		for sz in [-1.0, 1.0]:
			var wh := Geo.cylinder(self, 0.4, 0.24, c + Vector3(sx, 0.38, sz * (W / 2 - 0.1)), Color(0.1, 0.1, 0.11))
			wh.rotation.x = PI / 2
	_lamp(c + Vector3(0.4, y0 + 1.95, 0.0), Color(1.0, 0.75, 0.45), 0.9, 4.0)
	# inside: work ledge, sleeping bench, jars
	_b(Vector3(2.0, 0.45, 0.8), c + Vector3(2.35, y0 + 0.3, -0.85), Color(0.4, 0.25, 0.2))
	_b(Vector3(1.9, 0.14, 0.75), c + Vector3(2.35, y0 + 0.6, -0.85), Color(0.35, 0.45, 0.5), false)
	_b(Vector3(1.5, 0.85, 0.5), c + Vector3(0.4, y0 + 0.5, -1.05), Color(0.5, 0.38, 0.26))
	for k in 3:
		Decor.jar(self, c + Vector3(0.05 + k * 0.28, y0 + 0.92, -1.08), [Color(0.3, 1.0, 0.9), Color(0.6, 0.3, 1.0), Color(1.0, 0.6, 0.3)][k], 0.8, 0.14)
	# loot: one thing each, matching Finds.RV_LOOT
	var spots := [Vector3(-2.3, y0 + 0.07, -0.25), Vector3(-0.7, y0 + 0.07, 0.95), Vector3(0.95, y0 + 0.92, -0.98), Vector3(2.2, y0 + 0.68, -0.85), Vector3(2.9, y0 + 0.68, -0.7), Vector3(3.2, y0 + 0.07, 0.6)]
	for i in Finds.RV_LOOT.size():
		var l: Array = Finds.RV_LOOT[i]
		var idx := i
		var frame := String(l[0]) == "furn"
		var it := _use(c + spots[i], Vector3(1.4, 1.75, 1.0) if frame else Vector3(0.45, 0.4, 0.4), "prompt.rv_take", {"what": _loot_name(l)}, func(_p: Node) -> void: _rv_take(idx))
		if frame:
			FurnitureModels.build(it, String(l[1]))
		elif String(l[0]) == "cash":
			for k in 3:
				Geo.box(it, Vector3(0.18, 0.05, 0.1), Vector3(0.03 * k, 0.03 + k * 0.05, 0), Color(0.35, 0.6, 0.38), false)
		elif String(l[1]) == "w_bat":
			WeaponModels.build(it, "w_bat").rotation.z = 0.25
		else:
			ItemModels.build(it, String(l[1]))
		rv_nodes.append(it)

func _loot_name(l: Array) -> String:
	match String(l[0]):
		"furn": return Loc.t(String(Game.db.furniture[l[1]]["name_key"]))
		"cash": return "$%d" % int(l[2])
	return "%d × %s" % [int(l[2]), Game.db.item_name(String(l[1]))]

func _rv_take(i: int) -> void:
	var s := Game.session
	# in daylight somebody walking by may call it in
	var seen := world.street_life.witness_at(world.player.global_position) != ""
	var r := s.finds.rv_take(i, seen)
	Sfx.play(self, "done" if r["ok"] else "error")
	if not r["ok"]:
		s.toast.emit(Loc.t(String(r["err"])))
	_refresh()

func _lost_board() -> void:
	board = _use(Vector3(101.6, 0.06, 68.4), Vector3(0.6, 0.35, 1.0), "prompt.take_board", {}, func(_p: Node) -> void:
		var r := Game.session.finds.take_board()
		Sfx.play(self, "done" if r["ok"] else "error")
		_refresh())
	var m := ItemModels.build(board, "board_drift")
	m.scale = Vector3.ONE * 2.0
	m.rotation.y = 0.7

func _room_laptop() -> void:
	laptop = _use(World.ROOM + Vector3(-1.68, 0, -3.05), Vector3(0.9, 1.1, 0.55), "prompt.laptop", {}, func(_p: Node) -> void: world.ui.open_laptop())
	Geo.box(laptop, Vector3(0.9, 0.04, 0.5), Vector3(0, 0.72, 0), Color(0.42, 0.3, 0.2), false)
	for sx in [-0.4, 0.4]:
		Geo.box(laptop, Vector3(0.05, 0.72, 0.45), Vector3(sx, 0.36, 0), Color(0.3, 0.21, 0.14), false)
	FurnitureModels.laptop(laptop, Vector3(0, 0.74, 0.0), PI)

## Laptop table takes part in build mode like the other room things.
func register_places() -> void:
	world.placement.register("room_laptop", laptop, "room", Vector2(0.9, 0.55), "furn.laptop_table")

# ------------------------------------------------------------------ parcels
func sync_parcels() -> void:
	var there: Dictionary = {}
	for p: Dictionary in Game.session.mail.parcels:
		if bool(p["there"]):
			there[int(p["id"])] = p
	for id in parcel_nodes.keys():
		if not there.has(id):
			(parcel_nodes[id] as Node).queue_free()
			parcel_nodes.erase(id)
	for id in there:
		if parcel_nodes.has(id):
			continue
		var p: Dictionary = there[id]
		var big := not (p["furn"] as Dictionary).is_empty()
		var sz := Vector3(0.95, 0.7, 0.7) if big else Vector3(0.55, 0.4, 0.42)
		var n := int(id) % 4
		var it := _use((STEPS[p["addr"]] as Vector3) + Vector3((n % 2) * 1.05, 0.05, (n / 2) * 0.8), sz, "prompt.parcel", {}, func(_p: Node) -> void: world.ui.open_parcel(id))
		it.rotation.y = 0.12 * (n - 1)
		parcel_box(it, sz)
		parcel_nodes[id] = it

static func parcel_box(h: Node3D, sz: Vector3) -> void:
	Geo.box(h, sz, Vector3(0, sz.y / 2, 0), Color(0.76, 0.58, 0.36), false)
	Geo.box(h, Vector3(sz.x + 0.01, 0.01, 0.08), Vector3(0, sz.y + 0.002, 0), Color(0.12, 0.44, 0.55), false)
	Geo.box(h, Vector3(0.012, sz.y * 0.5, 0.08), Vector3(sz.x / 2, sz.y * 0.75, 0), Color(0.12, 0.44, 0.55), false)
	Geo.box(h, Vector3(0.24, 0.15, 0.006), Vector3(sz.x * 0.18, sz.y * 0.55, sz.z / 2 + 0.002), Color(0.95, 0.95, 0.92), false)
	var l := Geo.label(h, "GULLBOX", Vector3(0, sz.y * 0.22, sz.z / 2 + 0.006), 26, Color(0.12, 0.44, 0.55))
	l.outline_size = 0

# ------------------------------------------------------------------- update
func _process(delta: float) -> void:
	if world == null or world.player == null or Game.session == null or get_tree().paused:
		return
	_t2 += delta
	var pp := world.player.global_position
	for i in _figures.size():
		var f: Node3D = _figures[i]
		if f.is_visible_in_tree() and f.global_position.distance_squared_to(pp) < 900.0:
			Character.animate(f.get_node("Body"), false, _t2 + i * 1.7)
	_slow -= delta
	if _slow <= 0.0:
		_slow = 0.5
		_refresh()
		_discover(pp)

func _show_it(n: CollisionObject3D, on: bool) -> void:
	n.visible = on
	n.collision_layer = (1 | 2) if on else 0

func _refresh() -> void:
	var s := Game.session
	var m_on := s.night_market.is_open()
	if m_on != _market_on:
		_market_on = m_on
		market.visible = m_on
		for b in market.find_children("*", "CollisionObject3D", true, false):
			(b as CollisionObject3D).collision_layer = ((1 | 2) if b is Interactable else 1) if m_on else 0
	var k_on := s.guns.shop_open(true) and s.rank >= Guns.KEEL_RANK
	if k_on != _keel_on:
		_keel_on = k_on
		(keel_door as CollisionObject3D).collision_layer = 0 if k_on else 1
		keel_door.visible = not k_on
		_show_it(get_node("Knock"), not k_on)
		for n in keel_open:
			_show_it(n, k_on)
	var left := s.finds.rv_left()
	for i in rv_nodes.size():
		_show_it(rv_nodes[i], i in left)
	_show_it(board, not s.vehicles.has("board_drift"))

## Secret places appear on the map once you have been there.
func _discover(pp: Vector3) -> void:
	var v := CityPlan.shared().venues
	for id in v:
		if bool(v[id].get("secret", false)) and not Game.session.finds.known(id) and (v[id]["rect"] as Rect2).grow(5.0).has_point(Vector2(pp.x, pp.z)):
			Game.session.finds.reveal(id)
			Game.session.toast.emit(Loc.t("toast.place_found", {"place": Loc.t(String(v[id]["name_key"]))}))
