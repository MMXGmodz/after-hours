class_name CasinoBuilding
extends Node3D
## "The Gilded Gull": the casino at the east end of Saltwick. Round corner
## towers, a half-round canopy with running bulbs, and inside slot machines,
## a card table, a roulette table, a bar and a cash machine.

const C := Vector3(125, 0, 0)
const W := 16.0      # along x
const D := 18.0      # along z
const H := 5.2
const TEAL := Color(0.09, 0.27, 0.3)
const GOLD := Color(0.86, 0.66, 0.26)
const PLUM := Color(0.24, 0.09, 0.2)

var world: World
var bulbs: Array = []
var bulb_mats: Array = []
var people: Array = []
var wheel: Node3D
var _t := 0.0

func build(w: World) -> void:
	world = w
	_plaza()
	_shell()
	_front()
	_inside()
	w.map_rects.append([Rect2(108, -8.5, 9, 17), Color(0.5, 0.4, 0.4), "lot"])
	w.map_rects.append([Rect2(C.x - W / 2, C.z - D / 2, W, D), Color(0.5, 0.2, 0.35)])

func _b(size: Vector3, pos: Vector3, col: Color, collide: bool = false, em: float = 0.0) -> Node3D:
	return Geo.box(self, size, pos, col, collide, em)

func _mesh(m: Mesh, pos: Vector3, col: Color, em: float = 0.0) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = m
	mi.position = pos
	mi.material_override = Geo.mat(col, em)
	add_child(mi)
	return mi

func _light(pos: Vector3, col: Color, energy: float, reach: float, street: bool = false) -> void:
	var l := OmniLight3D.new()
	l.position = pos
	l.light_color = col
	l.light_energy = energy
	l.omni_range = reach
	add_child(l)
	if street:
		world.street_lights.append(l)

# ----------------------------------------------------------------- outside
func _plaza() -> void:
	_b(Vector3(9, 0.05, 17), Vector3(112.6, 0.025, 0), Color(0.42, 0.3, 0.3))
	for i in 9:
		for k in 5:
			if (i + k) % 2 == 0:
				_b(Vector3(1.75, 0.02, 1.8), Vector3(109.1 + k * 1.75, 0.05, -7.6 + i * 1.9), Color(0.55, 0.42, 0.38))
	# lawn and flower tubs beside the building
	for sz in [-1.0, 1.0]:
		_b(Vector3(26, 0.04, 9), Vector3(122, 0.02, sz * 14), Color(0.16, 0.3, 0.15))
		_b(Vector3(0.9, 0.6, 2.6), Vector3(115.6, 0.3, sz * 5.4), Color(0.35, 0.22, 0.16), true)
		for k in 4:
			Geo.cylinder(self, 0.28, 0.5, Vector3(115.6, 0.75, sz * 5.4 - 0.9 + k * 0.6), [Color(0.2, 0.45, 0.2), Color(0.85, 0.3, 0.45)][k % 2])

func _shell() -> void:
	var x0 := C.x - W / 2
	var x1 := C.x + W / 2
	_b(Vector3(W, 0.06, D), C + Vector3(0, 0.03, 0), PLUM)
	_b(Vector3(0.3, H, D), Vector3(x1, H / 2, 0), TEAL, true)
	for sz in [-1.0, 1.0]:
		_b(Vector3(W, H, 0.3), C + Vector3(0, H / 2, sz * D / 2), TEAL, true)
		# front wall left and right of the entrance, with a tall window
		_b(Vector3(0.3, H, 6.2), Vector3(x0, H / 2, sz * 5.6), TEAL, true)
		_b(Vector3(0.06, 2.6, 3.6), Vector3(x0 - 0.17, 2.0, sz * 4.9), Color(1.0, 0.72, 0.4), false, 0.9)
		for k in 4:
			_b(Vector3(0.09, 2.7, 0.08), Vector3(x0 - 0.2, 2.0, sz * 4.9 - 1.8 + k * 1.2), GOLD)
		for y in [0.7, 2.3, 3.3]:
			_b(Vector3(0.09, 0.08, 3.7), Vector3(x0 - 0.2, y, sz * 4.9), GOLD)
		# gold pilasters along the side walls
		for k in 5:
			_b(Vector3(0.35, H, 0.12), Vector3(x0 + 2.6 + k * 3.0, H / 2, sz * (D / 2 + 0.2)), GOLD.darkened(0.25))
	_b(Vector3(0.3, H - 3.0, 5.0), Vector3(x0, 3.0 + (H - 3.0) / 2, 0), TEAL, true)
	# ceiling, stepped roof edge
	_b(Vector3(W, 0.2, D), C + Vector3(0, H, 0), PLUM.darkened(0.3))
	_b(Vector3(W + 0.9, 0.35, D + 0.9), C + Vector3(0, H + 0.25, 0), GOLD)
	_b(Vector3(W - 1.5, 0.9, D - 1.5), C + Vector3(0, H + 0.85, 0), TEAL.darkened(0.15))
	_b(Vector3(W - 1.2, 0.18, D - 1.2), C + Vector3(0, H + 1.35, 0), GOLD)

func _front() -> void:
	var x0 := C.x - W / 2
	# round corner towers with light rings and a cone roof
	for sz in [-1.0, 1.0]:
		var p := Vector3(x0 + 0.4, 0, sz * (D / 2 - 0.4))
		_b(Vector3(2.0, 7.0, 2.0), p + Vector3(0, 3.5, 0), TEAL, true)
		Geo.cylinder(self, 1.5, 7.4, p + Vector3(0, 3.7, 0), TEAL.lightened(0.06))
		for y in [2.6, 5.0, 7.0]:
			Geo.cylinder(self, 1.58, 0.16, p + Vector3(0, y, 0), Color(1.0, 0.45, 0.65), 1.8)
		Geo.cylinder(self, 1.7, 0.25, p + Vector3(0, 7.5, 0), GOLD)
		_mesh(CharMesh.tube([[0.0, 1.6, 1.6], [0.9, 0.75, 0.75], [1.9, 0.12, 0.12], [2.5, 0.05, 0.05]], 20), p + Vector3(0, 7.6, 0), GOLD.darkened(0.15))
	# half-round canopy over the entrance with running bulbs
	var cp := Vector3(x0, 3.4, 0)
	_mesh(CharMesh.tube([[0.0, 2.9, 4.2], [0.12, 3.1, 4.4], [0.5, 3.1, 4.4], [0.62, 2.9, 4.2]], 40), cp, PLUM.lightened(0.08))
	_mesh(CharMesh.tube([[-0.03, 2.7, 4.0], [0.0, 2.7, 4.0]], 40), cp, Color(1.0, 0.85, 0.6), 1.0)
	for i in 3:
		var m := Geo.mat(Color(1.0, 0.85, 0.45), 2.5).duplicate() as StandardMaterial3D
		bulb_mats.append(m)
	for i in 27:
		var a := PI * i / 26.0
		var b := _mesh(CharMesh.tube([[-0.07, 0.05, 0.05], [0.0, 0.085, 0.085], [0.07, 0.05, 0.05]], 8), cp + Vector3(-sin(a) * 3.12, 0.31, cos(a) * 4.42), GOLD)
		b.material_override = bulb_mats[i % 3]
	for sz in [-1.0, 1.0]:
		Geo.cylinder(self, 0.14, 3.4, Vector3(x0 - 2.3, 1.7, sz * 2.7), GOLD)
	# signs and the gilded gull above them
	var s1 := Geo.label(self, "THE GILDED GULL", Vector3(x0 - 3.2, 4.4, 0), 120, Color(1.0, 0.82, 0.4))
	var s2 := Geo.label(self, "CASINO", Vector3(x0 - 0.9, 6.45, 0), 400, Color(1.0, 0.35, 0.6))
	for l in [s1, s2]:
		l.rotation.y = -PI / 2
		l.double_sided = false
	for sz in [-1.0, 1.0]:
		var wing := _mesh(CharMesh.tube([[0.0, 0.1, 0.34], [0.9, 0.08, 0.3, 0, sz * 0.12], [1.7, 0.03, 0.08, 0, sz * 0.5]], 10), Vector3(x0 - 0.1, 8.5, sz * 0.15), GOLD, 0.7)
		wing.rotation.x = sz * 1.0
	_mesh(CharMesh.tube([[-0.45, 0.05, 0.05], [-0.2, 0.22, 0.22], [0.15, 0.24, 0.24], [0.42, 0.17, 0.17], [0.62, 0.05, 0.05]], 12), Vector3(x0 - 0.15, 8.5, 0), Color(0.98, 0.95, 0.88), 0.3)
	_light(Vector3(x0 - 2.0, 2.9, 0), Color(1.0, 0.75, 0.5), 2.2, 8.0, true)
	_light(Vector3(x0 - 3.0, 6.4, 0), Color(1.0, 0.4, 0.6), 2.0, 10.0, true)

# ------------------------------------------------------------------ inside
func _inside() -> void:
	# carpet pattern
	for i in 7:
		for k in 8:
			var d := _b(Vector3(0.75, 0.01, 0.75), C + Vector3(-6.4 + i * 2.1, 0.066, -7.6 + k * 2.15), [Color(0.5, 0.36, 0.16), Color(0.36, 0.13, 0.28)][(i + k) % 2])
			d.rotation.y = PI / 4
	# wall panels: dark wood below, gold rail, neon line under the ceiling
	for sz in [-1.0, 1.0]:
		_b(Vector3(W - 0.4, H - 1.4, 0.04), C + Vector3(0, 1.0 + (H - 1.4) / 2, sz * (D / 2 - 0.19)), Color(0.5, 0.2, 0.28))
		for i in 8:
			_b(Vector3(0.12, H - 1.4, 0.05), C + Vector3(-7.0 + i * 2.0, 1.0 + (H - 1.4) / 2, sz * (D / 2 - 0.2)), Color(0.62, 0.3, 0.34))
		_b(Vector3(W - 0.4, 1.0, 0.06), C + Vector3(0, 0.5, sz * (D / 2 - 0.2)), Color(0.25, 0.13, 0.09))
		_b(Vector3(W - 0.4, 0.06, 0.09), C + Vector3(0, 1.03, sz * (D / 2 - 0.2)), GOLD)
		_b(Vector3(W - 0.4, 0.07, 0.07), C + Vector3(0, H - 0.4, sz * (D / 2 - 0.25)), Color(1.0, 0.4, 0.65), false, 2.0)
	_b(Vector3(0.04, H - 0.4, D - 0.4), C + Vector3(W / 2 - 0.18, H / 2, 0), Color(0.5, 0.2, 0.28))
	_b(Vector3(0.07, 0.07, D - 0.4), C + Vector3(W / 2 - 0.25, H - 0.4, 0), Color(0.3, 0.9, 0.85), false, 2.0)
	for p in [Vector3(-3.5, 0, -4), Vector3(3.5, 0, -4), Vector3(-3.4, 0, 4.6), Vector3(3.4, 0, 4.6)]:
		_chandelier(C + p)
	for i in 6:
		_slot_machine(Vector3(120.2 + i * 1.9, 0, -8.2), i)
	_card_table(C + Vector3(3.6, 0, 4.9))
	_roulette_table(C + Vector3(-3.4, 0, 4.9))
	_bar()
	# guests
	var rng := RandomNumberGenerator.new()
	rng.seed = 90210
	for g in [[Vector3(120.2, 0, -7.0), 0.0], [Vector3(125.9, 0, -7.0), 0.0], [Vector3(129.4, 0, -1.6), -PI / 2], [Vector3(129.5, 0, 0.9), -PI / 2 + 0.5]]:
		_person(g[0], g[1], Character.random_look(rng))

func _person(pos: Vector3, yaw: float, look: Dictionary) -> void:
	var n := Node3D.new()
	n.position = pos
	n.rotation.y = yaw
	add_child(n)
	people.append(Character.build(n, look))

func _chandelier(p: Vector3) -> void:
	Geo.cylinder(self, 0.03, 0.8, p + Vector3(0, H - 0.4, 0), GOLD)
	Geo.cylinder(self, 0.75, 0.07, p + Vector3(0, H - 0.85, 0), GOLD)
	Geo.cylinder(self, 0.62, 0.16, p + Vector3(0, H - 0.95, 0), Color(1.0, 0.88, 0.62), 1.6)
	Geo.cylinder(self, 0.3, 0.22, p + Vector3(0, H - 1.1, 0), Color(1.0, 0.88, 0.62), 1.6)
	_light(p + Vector3(0, H - 1.6, 0), Color(1.0, 0.82, 0.62), 3.4, 11.0)

func _it(pos: Vector3, yaw: float, size: Vector3, key: String, game: String) -> Interactable:
	var it := Interactable.new()
	it.position = pos
	it.rotation.y = yaw
	it.prompt_key = key
	add_child(it)
	it.setup_shape(size)
	(it.get_child(0) as CollisionShape3D).position.y = size.y / 2.0
	it.action_cb = func(_p: Node) -> void: world.ui.open_casino(game)
	return it

## Our own cabinet: rounded lighthouse top, teal body, gold frame, front +Z.
func _slot_machine(pos: Vector3, i: int) -> void:
	var m := _it(pos, 0.0, Vector3(0.95, 1.95, 0.8), "prompt.slots", "slots")
	var body: Color = [Color(0.1, 0.38, 0.42), Color(0.45, 0.12, 0.26)][i % 2]
	Geo.box(m, Vector3(0.9, 0.85, 0.7), Vector3(0, 0.43, 0), body, false)
	Geo.box(m, Vector3(0.94, 0.06, 0.74), Vector3(0, 0.03, 0), Color(0.08, 0.07, 0.08), false)
	Geo.box(m, Vector3(0.9, 0.1, 0.92), Vector3(0, 0.86, 0.06), GOLD, false)
	Geo.box(m, Vector3(0.9, 0.85, 0.5), Vector3(0, 1.32, -0.1), body, false)
	Geo.box(m, Vector3(0.78, 0.42, 0.04), Vector3(0, 1.26, 0.15), GOLD, false)
	Geo.box(m, Vector3(0.7, 0.34, 0.04), Vector3(0, 1.26, 0.165), Color(0.97, 0.94, 0.86), false, 0.35)
	for k in 3:
		var sp := Sprite3D.new()
		sp.texture = CasinoArt.texture(Casino.SYMBOLS[(i * 2 + k * (i % 3 + 1)) % 6])
		sp.pixel_size = 0.21 / CasinoArt.N
		sp.position = Vector3(-0.23 + k * 0.23, 1.26, 0.19)
		m.add_child(sp)
		if k > 0:
			Geo.box(m, Vector3(0.012, 0.34, 0.01), Vector3(-0.345 + k * 0.23, 1.26, 0.188), Color(0.4, 0.3, 0.2), false)
	# pay sign on top and glowing sides
	var top := Geo.cylinder(m, 0.45, 0.4, Vector3(0, 1.74, -0.1), body.lightened(0.1))
	top.rotation.x = PI / 2
	var ring := Geo.cylinder(m, 0.36, 0.42, Vector3(0, 1.74, -0.1), Color(1.0, 0.8, 0.4), 0.7)
	ring.rotation.x = PI / 2
	Geo.label(m, "×500", Vector3(0, 1.86, 0.13), 40, Color(0.35, 0.08, 0.12))
	for sx in [-0.46, 0.46]:
		Geo.box(m, Vector3(0.03, 1.6, 0.05), Vector3(sx, 0.95, 0.2), [Color(1.0, 0.4, 0.65), Color(0.3, 0.95, 0.85)][i % 2], false, 2.2)
	# buttons, tray, stool
	for k in 3:
		Geo.cylinder(m, 0.05, 0.03, Vector3(-0.2 + k * 0.2, 0.92, 0.36), [Color(0.95, 0.3, 0.3), Color(1, 0.85, 0.3), Color(0.35, 0.9, 0.5)][k], 1.0)
	Geo.box(m, Vector3(0.5, 0.12, 0.08), Vector3(0, 0.35, 0.37), Color(0.07, 0.06, 0.07), false)

func _card_table(c: Vector3) -> void:
	var it := _it(c, 0.0, Vector3(3.0, 1.0, 1.9), "prompt.cards", "cards")
	_table(it, 1.5, 0.95, Color(0.36, 0.07, 0.15))
	Geo.label(it, Loc.t("casino.cards").to_upper(), Vector3(0, 0.965, 0.1), 44, Color(1.0, 0.84, 0.5)).rotation = Vector3(-PI / 2, PI, 0)
	for k in 4:
		var x := 0.9 - k * 0.6
		Geo.box(it, Vector3(0.3, 0.005, 0.42), Vector3(x, 0.962, -0.36), Color(0.52, 0.14, 0.22), false)
		var sp := Sprite3D.new()
		sp.texture = CasinoArt.texture("lantern")
		sp.pixel_size = 0.24 / CasinoArt.N
		sp.position = Vector3(x, 0.967, -0.36)
		sp.rotation = Vector3(-PI / 2, PI, 0)
		it.add_child(sp)
	Geo.box(it, Vector3(0.16, 0.09, 0.23), Vector3(-0.75, 1.0, 0.4), Color(0.15, 0.3, 0.55), false)
	_person(c + Vector3(0, 0, 1.3), 0.0, {"skin": "#c98f66", "shirt": "#f2f2f2", "vest": "#5a1428", "pants": "#1c1c22", "hair": "#241812", "hair_style": "bun", "tie": "#201018", "lids": 0.5, "height": 1.7})

func _roulette_table(c: Vector3) -> void:
	var it := _it(c, 0.0, Vector3(3.4, 1.0, 1.7), "prompt.roulette", "roulette")
	_table(it, 1.7, 0.85, Color(0.08, 0.3, 0.3))
	wheel = Node3D.new()
	wheel.position = Vector3(1.0, 0.98, 0)
	it.add_child(wheel)
	Geo.cylinder(it, 0.52, 0.07, Vector3(1.0, 0.98, 0), Color(0.3, 0.16, 0.1))
	for i in 37:
		var a := TAU * i / 37.0
		var col := Color(0.1, 0.55, 0.3) if i == 0 else (Color(0.75, 0.12, 0.14) if i % 2 else Color(0.06, 0.06, 0.07))
		var seg := Geo.box(wheel, Vector3(0.07, 0.02, 0.13), Vector3(sin(a) * 0.4, 0.045, cos(a) * 0.4), col, false)
		seg.rotation.y = a
	Geo.cylinder(wheel, 0.3, 0.03, Vector3(0, 0.045, 0), Color(0.45, 0.26, 0.14))
	Geo.cylinder(wheel, 0.05, 0.18, Vector3(0, 0.12, 0), GOLD)
	for i in 3:
		Geo.box(wheel, Vector3(0.36, 0.02, 0.025), Vector3(0, 0.16, 0), GOLD, false).rotation.y = PI * i / 3
	# betting field
	for i in 12:
		for k in 3:
			var n := i * 3 + k + 1
			Geo.box(it, Vector3(0.125, 0.005, 0.22), Vector3(0.28 - i * 0.135, 0.962, 0.3 - k * 0.235), Color(0.68, 0.12, 0.14) if n in Casino.RED else Color(0.07, 0.07, 0.08), false)
	_person(c + Vector3(-0.2, 0, 1.25), 0.0, {"skin": "#8a5a3c", "shirt": "#f2f2f2", "vest": "#14383c", "pants": "#1c1c22", "hair": "#8a8a8c", "hair_style": "short", "beard": true, "beard_style": "mustache", "tie": "#0e2a2c", "lids": 0.6, "wrinkles": true, "height": 1.8})

func _table(it: Node3D, rx: float, rz: float, felt: Color) -> void:
	for part in [[[[0.0, 0.5, 0.42], [0.06, 0.48, 0.4], [0.12, 0.2, 0.2], [0.8, 0.26, 0.24]], Color(0.22, 0.11, 0.08)],
			[[[0.8, rx * 0.8, rz * 0.8], [0.86, rx, rz], [0.95, rx, rz], [0.985, rx - 0.05, rz - 0.05], [0.95, rx - 0.12, rz - 0.12]], Color(0.12, 0.08, 0.08)],
			[[[0.93, rx - 0.12, rz - 0.12], [0.958, rx - 0.11, rz - 0.11]], felt]]:
		var mi := MeshInstance3D.new()
		mi.mesh = CharMesh.tube(part[0], 36)
		mi.material_override = Geo.mat(part[1])
		it.add_child(mi)

func _bar() -> void:
	var x := C.x + W / 2
	_b(Vector3(0.7, 1.1, 6.4), Vector3(x - 2.6, 0.55, -1.0), Color(0.28, 0.14, 0.09), true)
	_b(Vector3(0.9, 0.08, 6.6), Vector3(x - 2.6, 1.13, -1.0), GOLD.darkened(0.3))
	_b(Vector3(0.05, 0.08, 6.4), Vector3(x - 2.97, 0.3, -1.0), Color(0.3, 0.95, 0.85), false, 1.8)
	for y in [1.2, 1.75, 2.3]:
		_b(Vector3(0.35, 0.05, 5.6), Vector3(x - 0.4, y, -1.0), Color(0.3, 0.16, 0.1))
		for k in 16:
			var h := 0.26 + 0.05 * ((k * 7) % 3)
			var col: Color = [Color(0.2, 0.55, 0.3), Color(0.75, 0.45, 0.15), Color(0.6, 0.15, 0.2), Color(0.3, 0.5, 0.75), Color(0.85, 0.8, 0.6)][(k * 3 + int(y * 10)) % 5]
			Geo.cylinder(self, 0.05, h, Vector3(x - 0.4, y + 0.02 + h / 2, -3.6 + k * 0.35), col, 0.3)
	Geo.label(self, "BAR", Vector3(x - 0.35, 3.1, -1.0), 200, Color(0.3, 0.95, 0.85)).rotation.y = -PI / 2
	for z in [-3.2, -1.6, 0.0, 1.6]:
		Geo.cylinder(self, 0.05, 0.7, Vector3(x - 3.6, 0.35, z), GOLD)
		Geo.cylinder(self, 0.22, 0.1, Vector3(x - 3.6, 0.73, z), Color(0.55, 0.12, 0.2))
	_person(Vector3(x - 1.5, 0, -1.4), PI / 2, {"skin": "#e2b090", "shirt": "#22262c", "pants": "#1c1c22", "hair": "#b0582a", "hair_style": "curly", "beard": true, "beard_style": "full", "lids": 0.3, "height": 1.82})

func _process(delta: float) -> void:
	_t += delta
	if world == null or world.player == null or world.player.global_position.distance_squared_to(C) > 3600.0:
		return
	for i in 3:
		(bulb_mats[i] as StandardMaterial3D).emission_energy_multiplier = 3.2 if int(_t * 4.0) % 3 == i else 0.5
	wheel.rotation.y = _t * 0.9
	for i in people.size():
		Character.animate(people[i], false, _t + i * 1.7)
