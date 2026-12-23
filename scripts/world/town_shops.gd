class_name TownShops
extends Node3D
## The three walk-in shops on Beacon Avenue: the clothes shop "Tide Thrift",
## the pawn shop "Three Moons" and the car dealer "Vesper Autos" with its
## glass showroom, trucks on the forecourt and the yard where new cars wait.

const WALL := 0.25
var world: World
var spinners: Array = []      # Node3D that turn slowly
var window_dolls: Array = []
var _t := 0.0

func build(p_world: World) -> void:
	world = p_world
	var v := CityPlan.shared().venues
	_clothes(v["clothes"]["rect"])
	_pawn(v["pawn"]["rect"])
	_autos(v["autos"]["rect"])
	for k in v:
		if not k in ["autos", "market", "rv"]:
			world.map_rects.append([v[k]["rect"], Color.GRAY])

func _process(delta: float) -> void:
	for s in spinners:
		(s as Node3D).rotation.y += delta * 0.35
	_t += delta

func _b(size: Vector3, pos: Vector3, col: Color, solid: bool = true, em: float = 0.0) -> Node3D:
	return Geo.box(self, size, pos, col, solid, em)

static var _glass_m: StandardMaterial3D

func _glass(size: Vector3, pos: Vector3) -> void:
	if _glass_m == null:
		_glass_m = StandardMaterial3D.new()
		_glass_m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		_glass_m.albedo_color = Color(0.7, 0.88, 0.95, 0.16)
		_glass_m.roughness = 0.05
		_glass_m.metallic_specular = 0.9
	var g := _b(size, pos, Color.WHITE)
	(g.get_child(1) as MeshInstance3D).material_override = _glass_m
	(g.get_child(1) as MeshInstance3D).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

func _lamp(pos: Vector3, col: Color, energy: float, reach: float) -> void:
	var l := OmniLight3D.new()
	l.position = pos
	l.light_color = col
	l.light_energy = energy
	l.omni_range = reach
	l.distance_fade_enabled = true
	l.distance_fade_begin = 45.0
	add_child(l)

func _strip(size: Vector3, pos: Vector3, col: Color) -> void:
	_b(size, pos, col, false, 2.4)

func _sign(t: String, pos: Vector3, px: int, col: Color) -> void:
	var l := Geo.label(self, t, pos, px, col)
	l.double_sided = false
	l.shaded = false

## Walls on three sides, a glass front to the south with a door gap.
func _shell(r: Rect2, h: float, wall: Color, floor_c: Color, door_x: float, door_w: float) -> void:
	var c := r.get_center()
	_b(Vector3(r.size.x, 0.06, r.size.y), Vector3(c.x, 0.04, c.y), floor_c)
	_b(Vector3(r.size.x, 0.16, r.size.y), Vector3(c.x, h, c.y), wall.darkened(0.3))
	_b(Vector3(r.size.x, h, WALL), Vector3(c.x, h / 2, r.position.y + WALL / 2), wall)
	for x in [r.position.x + WALL / 2, r.end.x - WALL / 2]:
		_b(Vector3(WALL, h, r.size.y), Vector3(x, h / 2, c.y), wall)
	var z := r.end.y - WALL / 2
	_b(Vector3(r.size.x, h - 2.9, WALL), Vector3(c.x, 2.9 + (h - 2.9) / 2, z), wall)
	for seg in [[r.position.x, door_x - door_w / 2], [door_x + door_w / 2, r.end.x]]:
		var w: float = seg[1] - seg[0]
		var m: float = (seg[0] + seg[1]) / 2
		_b(Vector3(w, 0.45, WALL), Vector3(m, 0.225, z), wall.darkened(0.35))
		_glass(Vector3(w, 2.45, 0.06), Vector3(m, 1.675, z))
		var n := maxi(1, int(w / 2.2))
		for k in n + 1:
			_b(Vector3(0.1, 2.9, WALL), Vector3(lerpf(seg[0] + 0.05, seg[1] - 0.05, float(k) / n), 1.45, z), wall.darkened(0.5), false)

## A fake upper floor with windows so the shop fits the street.
func _upper(r: Rect2, from_y: float, storeys: int, col: Color) -> void:
	var h := storeys * 3.0
	var c := r.get_center()
	var f := Transform3D(Basis(), Vector3(c.x, 0, c.y))
	var b: Batch = world.city.batch
	b.box(f, Vector3(r.size.x, h, r.size.y), Vector3(0, from_y + h / 2, 0), col, "solid", true)
	b.box(f, Vector3(r.size.x + 0.4, 0.3, r.size.y + 0.4), Vector3(0, from_y + h, 0), col.lightened(0.3))
	b.box(f, Vector3(r.size.x + 0.3, 0.2, r.size.y + 0.3), Vector3(0, from_y + 0.1, 0), col.lightened(0.3))
	var cb := world.city.buildings
	cb.f = f
	cb.rng.seed = int(c.x * 7) + 99
	cb._windows(r.size.x, r.size.y, from_y + 0.2, from_y + h, 3.0, col.lightened(0.35))
	cb._roof_stuff(r.size.x, r.size.y, from_y + h)

func _use(pos: Vector3, size: Vector3, prompt: String, args: Dictionary, cb: Callable) -> Interactable:
	var it := Interactable.new()
	it.prompt_key = prompt
	it.prompt_args = args
	it.position = pos
	add_child(it)
	it.setup_shape(size)
	(it.get_child(0) as CollisionShape3D).position.y = size.y / 2
	it.action_cb = cb
	return it

# ------------------------------------------------------------------ clothes
const PINK := Color(1.0, 0.35, 0.65)

func _clothes(r: Rect2) -> void:
	var c := r.get_center()
	_shell(r, 3.8, Color(0.86, 0.78, 0.7), Color(0.55, 0.4, 0.28), c.x, 2.4)
	_upper(r, 3.88, 2, Color(0.36, 0.5, 0.52))
	# checked rug, neon sign
	for i in 6:
		for k in 5:
			if (i + k) % 2 == 0:
				_b(Vector3(0.9, 0.012, 0.9), Vector3(c.x - 2.25 + i * 0.9, 0.078, c.y - 1.2 + k * 0.9), Color(0.3, 0.55, 0.55), false)
	_b(Vector3(9.4, 1.15, 0.12), Vector3(c.x, 3.4, r.end.y + 0.06), Color(0.12, 0.1, 0.14), false)
	_sign("TIDE THRIFT", Vector3(c.x, 3.4, r.end.y + 0.14), 190, PINK)
	for y in [2.84, 3.96]:
		_strip(Vector3(9.4, 0.05, 0.05), Vector3(c.x, y, r.end.y + 0.14), PINK)
	for x in [c.x - 3.6, c.x + 3.6]:
		_lamp(Vector3(x, 3.2, c.y), Color(1.0, 0.9, 0.78), 2.4, 9.0)
		_strip(Vector3(0.12, 0.06, 7.0), Vector3(x, 3.68, c.y), Color(1.0, 0.94, 0.85))
	_lamp(Vector3(c.x, 2.6, r.end.y + 1.6), PINK, 1.6, 7.0)
	# window dolls wear outfits from the shop
	var outfits := [["jacket_leather", "jeans_black", "shades", "shoes_boots"], ["hoodie_neon", "pants_cargo", "cap_black", "shoes_white"], ["suit_white", "pants_white", "fedora", "shoes_gold", "chain_gold"], ["tee_stripe", "jeans_blue", "beanie_orange", "shoes_red"]]
	for i in 4:
		var x: float = [r.position.x + 1.6, r.position.x + 4.0, r.end.x - 4.0, r.end.x - 1.6][i]
		_b(Vector3(1.4, 0.18, 1.1), Vector3(x, 0.15, r.end.y - 1.0), Color(0.93, 0.9, 0.84), false)
		var d := Node3D.new()
		d.position = Vector3(x, 0.24, r.end.y - 1.0)
		d.rotation.y = PI + (i - 1.5) * 0.16
		add_child(d)
		Character.build(d, _doll(outfits[i]))
		window_dolls.append(d)
	# racks with hanging clothes along both walls, a round rack, shelves
	for side in [-1.0, 1.0]:
		for k in 2:
			_rack(Vector3(c.x + side * (r.size.x / 2 - 0.8), 0.07, c.y - 2.6 + k * 3.2), 2.6, int(side * 3) + k + 10)
	_round_rack(Vector3(c.x - 2.6, 0.07, c.y + 0.8))
	_round_rack(Vector3(c.x + 2.6, 0.07, c.y + 0.8))
	_shoe_wall(Vector3(c.x + 3.6, 0.07, r.position.y + 0.55))
	# mirror and changing room
	var mx := c.x - 4.6
	_b(Vector3(1.5, 2.3, 0.1), Vector3(mx, 1.25, r.position.y + 0.32), Color(0.75, 0.58, 0.3))
	var mir := _b(Vector3(1.3, 2.1, 0.04), Vector3(mx, 1.25, r.position.y + 0.38), Color.WHITE, false)
	var mm := StandardMaterial3D.new()
	mm.metallic = 1.0
	mm.roughness = 0.04
	mm.albedo_color = Color(0.85, 0.9, 0.95)
	(mir as MeshInstance3D).material_override = mm
	_b(Vector3(1.9, 2.4, 0.06), Vector3(mx + 2.1, 1.25, r.position.y + 1.4), Color(0.7, 0.2, 0.35), false)
	_b(Vector3(2.0, 0.06, 0.06), Vector3(mx + 2.1, 2.48, r.position.y + 1.4), Color(0.7, 0.72, 0.75), false)
	# counter with the owner
	_b(Vector3(3.2, 1.0, 0.7), Vector3(c.x + 0.6, 0.55, r.position.y + 2.2), Color(0.28, 0.45, 0.46))
	_b(Vector3(3.3, 0.06, 0.8), Vector3(c.x + 0.6, 1.08, r.position.y + 2.2), Color(0.85, 0.75, 0.6), false)
	_b(Vector3(0.42, 0.28, 0.34), Vector3(c.x + 1.6, 1.24, r.position.y + 2.2), Color(0.15, 0.15, 0.17), false)
	var open := func(_p: Node) -> void: world.ui.open_clothes()
	var owner_n := _use(Vector3(c.x + 0.6, 0.07, r.position.y + 1.3), Vector3(0.8, 1.8, 0.6), "prompt.clothes", {}, open)
	Character.build(owner_n, {"skin": "#8a5a3a", "shirt": "#e8e6df", "stripe": "#c23b6b", "pants": "#1d1e22", "hair": "#e05a9a", "hair_style": "bun", "glasses": true, "chain": "#f0bc3a", "height": 1.74})
	owner_n.get_node("Body").rotation.y = PI
	Geo.label(owner_n, "Odessa", Vector3(0, 2.25, 0), 44, Color(1.0, 0.75, 0.88), true)
	_use(Vector3(c.x + 0.6, 0.07, r.position.y + 2.7), Vector3(3.2, 1.2, 0.3), "prompt.clothes", {}, open)
	_use(Vector3(mx, 0.07, r.position.y + 0.5), Vector3(1.4, 2.2, 0.25), "prompt.mirror", {}, open)

func _doll(ids: Array) -> Dictionary:
	var lk := {"skin": "#d9d4cc", "hair": "#d9d4cc", "hair_style": "bald", "shirt": "#e8e6df", "pants": "#17181c", "lids": 0.9, "brows": "#d9d4cc", "height": 1.75}
	for id in ids:
		var p: Dictionary = Game.db.clothes[id]["look"]
		for k in p:
			lk[k] = p[k]
	return lk

const CLOTH := [Color(0.75, 0.22, 0.2), Color(0.16, 0.25, 0.42), Color(0.9, 0.88, 0.82), Color(0.25, 0.5, 0.35), Color(0.85, 0.6, 0.2), Color(0.35, 0.23, 0.5), Color(0.12, 0.12, 0.14), Color(0.25, 0.6, 0.65)]

func _rack(pos: Vector3, length: float, seed_v: int) -> void:
	for z in [-length / 2, length / 2]:
		_b(Vector3(0.05, 1.6, 0.05), pos + Vector3(0, 0.8, z), Color(0.7, 0.72, 0.75), false)
		_b(Vector3(0.6, 0.05, 0.05), pos + Vector3(0, 0.03, z), Color(0.7, 0.72, 0.75), false)
	_b(Vector3(0.05, 0.05, length), pos + Vector3(0, 1.6, 0), Color(0.7, 0.72, 0.75), false)
	var n := int(length / 0.14)
	for i in n:
		var col: Color = CLOTH[(i * 5 + seed_v) % CLOTH.size()]
		var h := 0.75 + 0.2 * ((i * 7 + seed_v) % 3) / 2.0
		_b(Vector3(0.5, h, 0.07), pos + Vector3(0, 1.52 - h / 2, -length / 2 + 0.12 + i * 0.14), col, false)
	var body := StaticBody3D.new()
	body.position = pos + Vector3(0, 0.8, 0)
	var cs := CollisionShape3D.new()
	var sh := BoxShape3D.new()
	sh.size = Vector3(0.6, 1.6, length)
	cs.shape = sh
	body.add_child(cs)
	add_child(body)

func _round_rack(pos: Vector3) -> void:
	Geo.cylinder(self, 0.05, 1.4, pos + Vector3(0, 0.7, 0), Color(0.7, 0.72, 0.75))
	Geo.cylinder(self, 0.3, 0.05, pos + Vector3(0, 0.03, 0), Color(0.7, 0.72, 0.75))
	for i in 16:
		var a := TAU * i / 16.0
		var p := _b(Vector3(0.42, 0.75, 0.07), pos + Vector3(cos(a) * 0.36, 1.0, sin(a) * 0.36), CLOTH[(i * 3) % CLOTH.size()], false)
		p.rotation.y = -a

func _shoe_wall(pos: Vector3) -> void:
	for y in 4:
		_b(Vector3(3.6, 0.05, 0.4), pos + Vector3(0, 0.5 + y * 0.5, 0), Color(0.9, 0.86, 0.78), y == 1)
		for k in 6:
			for s in [-0.07, 0.07]:
				var m := MeshInstance3D.new()
				m.mesh = CharMesh.shoe()
				m.material_override = Character.stuff("fabric", CLOTH[(k * 3 + y) % CLOTH.size()])
				m.position = pos + Vector3(-1.5 + k * 0.6 + s, 0.565 + y * 0.5, 0.05)
				m.rotation.y = PI
				add_child(m)

# --------------------------------------------------------------------- pawn
const AMBER := Color(1.0, 0.72, 0.25)

func _pawn(r: Rect2) -> void:
	var c := r.get_center()
	_shell(r, 3.6, Color(0.3, 0.22, 0.2), Color(0.24, 0.17, 0.13), c.x, 2.0)
	_upper(r, 3.68, 3, Color(0.44, 0.24, 0.19))
	# the three golden balls and the sign
	for k in 3:
		var p: Vector3 = [Vector3(-0.42, 0.3, 0), Vector3(0.42, 0.3, 0), Vector3(0, -0.35, 0)][k]
		var s := MeshInstance3D.new()
		s.mesh = Character._ball(0.32)
		s.material_override = Geo.mat(Color(1.0, 0.76, 0.28), 0.5, 0.2)
		s.position = Vector3(r.end.x - 1.0, 4.9, r.end.y + 1.0) + p
		add_child(s)
	_b(Vector3(0.08, 0.08, 1.3), Vector3(r.end.x - 1.0, 5.7, r.end.y + 0.55), Color(0.12, 0.12, 0.13), false)
	_b(Vector3(7.6, 0.95, 0.12), Vector3(c.x - 1.0, 3.25, r.end.y + 0.06), Color(0.1, 0.07, 0.06), false)
	_sign("THREE MOONS PAWN", Vector3(c.x - 1.0, 3.25, r.end.y + 0.14), 120, AMBER)
	_strip(Vector3(7.6, 0.05, 0.05), Vector3(c.x - 1.0, 2.76, r.end.y + 0.14), AMBER)
	_sign(Loc.t("world.pawn_window"), Vector3(r.position.x + 1.6, 2.2, r.end.y + 0.02), 60, Color(0.4, 1.0, 0.7))
	_lamp(Vector3(c.x, 2.5, r.end.y + 1.5), AMBER, 1.6, 7.0)
	for x in [c.x - 2.8, c.x + 2.8]:
		Decor.hanging_lamp(self, Vector3(x, 2.6, c.y + 0.5), 3.6, Color(1.0, 0.8, 0.5), 2.4, 8.0, false)
	# glass counter with treasures
	var cz := c.y - 1.6
	_b(Vector3(7.0, 0.5, 0.8), Vector3(c.x, 0.32, cz), Color(0.35, 0.22, 0.14))
	_glass(Vector3(7.0, 0.5, 0.8), Vector3(c.x, 0.82, cz))
	_b(Vector3(7.0, 0.04, 0.8), Vector3(c.x, 0.6, cz), Color(0.45, 0.08, 0.12), false)
	_strip(Vector3(6.8, 0.03, 0.03), Vector3(c.x, 1.03, cz + 0.36), Color(1.0, 0.95, 0.8))
	var ids := ["v_watch", "v_ring", "v_camera", "v_necklace", "v_handheld", "v_lighter", "v_oldphone", "v_record"]
	for i in ids.size():
		var m := ItemModels.build(self, ids[i])
		m.position = Vector3(c.x - 3.0 + i * 0.86, 0.63, cz)
		m.scale = Vector3.ONE * 1.1
	# weapon board on the back wall, all eight pieces
	var bz := r.position.y + 0.3
	_b(Vector3(5.4, 1.9, 0.08), Vector3(c.x - 1.6, 1.95, bz), Color(0.16, 0.26, 0.2), false)
	var wp := ["w_golf", "w_bat", "w_machete", "w_baton", "w_tennis", "w_knife", "w_bottle", "w_knuckles"]
	for i in wp.size():
		var h := Node3D.new()
		h.position = Vector3(c.x - 3.9 + i * 0.66, 1.3 if i < 5 else 1.75, bz + 0.1)
		h.rotation.y = PI / 2
		h.scale = Vector3.ONE * (1.15 if i < 5 else 1.8)
		add_child(h)
		WeaponModels.build(h, wp[i])
	# guitars, TV tower, shelves, old jukebox
	for i in 3:
		var g := ItemModels.build(self, "v_guitar")
		g.scale = Vector3.ONE * 2.6
		g.position = Vector3(r.end.x - 0.5, 1.2, c.y - 0.5 + i * 1.1)
		g.rotation.y = PI / 2 + 0.75 + PI
	for i in 5:
		var tp := Vector3(r.position.x + 0.65, 0.07 + (i / 2) * 0.62, c.y - 0.6 + (i % 2) * 0.95 + (0.45 if i == 4 else 0.0))
		_b(Vector3(0.7, 0.6, 0.85), tp + Vector3(0, 0.3, 0), [Color(0.35, 0.24, 0.16), Color(0.2, 0.2, 0.22), Color(0.6, 0.58, 0.52)][i % 3])
		_b(Vector3(0.02, 0.42, 0.6), tp + Vector3(0.36, 0.32, 0.06), [Color(0.4, 0.8, 1.0), Color(0.2, 0.3, 0.4), Color(1.0, 0.5, 0.7), Color(0.3, 0.9, 0.6), Color(0.9, 0.85, 0.6)][i], false, 1.2)
	var jp := Vector3(r.position.x + 0.9, 0.07, r.end.y - 2.0)
	_b(Vector3(0.7, 1.3, 1.0), jp + Vector3(0, 0.65, 0), Color(0.5, 0.15, 0.1))
	_strip(Vector3(0.05, 0.9, 0.08), jp + Vector3(0.37, 0.8, -0.4), Color(1.0, 0.5, 0.2))
	_strip(Vector3(0.05, 0.9, 0.08), jp + Vector3(0.37, 0.8, 0.4), Color(0.4, 0.6, 1.0))
	_strip(Vector3(0.05, 0.35, 0.6), jp + Vector3(0.37, 0.95, 0), Color(1.0, 0.85, 0.5))
	Decor.filled_shelf(self, Vector3(c.x + 3.4, 0.07, r.position.y + 0.6), 2.4, 2.3, 0.5, 0.0, 777)
	Decor.crate(self, Vector3(r.end.x - 1.2, 0.07, r.end.y - 1.3), Vector3(0.8, 0.6, 0.8), Color(0.55, 0.4, 0.22), true)
	var open := func(_p: Node) -> void: world.ui.open_pawn()
	var k := _use(Vector3(c.x + 0.4, 0.07, cz - 0.95), Vector3(0.8, 1.9, 0.6), "prompt.pawn", {}, open)
	Character.build(k, {"skin": "#dba06d", "shirt": "#7a2430", "vest": "#2a2420", "pants": "#26221f", "hair": "#8a8a90", "hair_style": "long", "beard": true, "beard_style": "full", "glasses": true, "chain": "#f0bc3a", "wrinkles": true, "height": 1.84})
	k.get_node("Body").rotation.y = PI
	Geo.label(k, "Moss", Vector3(0, 2.3, 0), 44, Color(1.0, 0.88, 0.6), true)
	_use(Vector3(c.x, 0.07, cz + 0.5), Vector3(7.0, 1.2, 0.25), "prompt.pawn", {}, open)

# -------------------------------------------------------------------- autos
const TURQ := Color(0.2, 0.95, 0.9)
const SHOW_D := 12.0

func _autos(r: Rect2) -> void:
	var c := r.get_center()
	World.street_slab(self, Vector3(r.size.x, 0.05, r.size.y), Vector3(c.x, 0.035, c.y), "asphalt")
	world.map_rects.append([r, Color.GRAY, "lot"])
	var sr := Rect2(r.position, Vector2(r.size.x, SHOW_D))
	world.map_rects.append([sr, Color.GRAY])
	_shell(sr, 5.2, Color(0.74, 0.71, 0.66), Color(0.46, 0.44, 0.42), sr.get_center().x, 3.2)
	_b(Vector3(sr.size.x + 1.2, 0.5, sr.size.y + 1.6), Vector3(sr.get_center().x, 5.45, sr.get_center().y + 0.3), Color(0.14, 0.16, 0.2), false)
	_strip(Vector3(sr.size.x + 1.2, 0.1, 0.06), Vector3(sr.get_center().x, 5.3, sr.end.y + 1.12), TURQ)
	_b(Vector3(13.0, 1.7, 0.3), Vector3(sr.get_center().x, 6.6, sr.end.y + 0.4), Color(0.1, 0.12, 0.16), false)
	_sign("VESPER AUTOS", Vector3(sr.get_center().x, 6.6, sr.end.y + 0.58), 300, TURQ)
	for i in 4:
		_lamp(Vector3(sr.position.x + 4.0 + i * 7.7, 4.4, sr.get_center().y), Color(0.95, 0.98, 1.0), 1.4, 9.0)
		_strip(Vector3(0.2, 0.06, 8.0), Vector3(sr.position.x + 4.0 + i * 7.7, 5.08, sr.get_center().y), Color(0.95, 0.98, 1.0))
	# showroom: five cars, two of them on turntables
	var ids := ["pebble", "zephyr", "harrow", "bandit", "tern", "ridge"]
	for i in ids.size():
		var p := Vector3(sr.position.x + 2.8 + i * 5.05 + (0.35 if i > 2 else 0.0), 0.12, sr.position.y + 5.2)
		_show(ids[i], p, i % 4, i in [1, 3])
	# forecourt: trucks side by side
	_show("mule", Vector3(r.position.x + 4.0, 0.06, sr.end.y + 4.6), 0, false, PI / 2)
	_show("docker", Vector3(r.position.x + 12.2, 0.06, sr.end.y + 4.6), 1, false, PI / 2)
	_show("goliath", Vector3(r.position.x + 23.5, 0.06, sr.end.y + 4.6), 2, false, PI / 2)
	# yard markings, flags, price pylon
	for i in 7:
		_b(Vector3(0.12, 0.012, 6.0), Vector3(68.8 + i * 4.4, 0.068, -75.0), Color(0.9, 0.9, 0.85), false)
	for sx in [r.position.x + 0.4, r.end.x - 0.4]:
		for k in 4:
			var fz := sr.end.y + 2.0 + k * 4.4
			Geo.cylinder(self, 0.05, 5.0, Vector3(sx, 2.5, fz), Color(0.8, 0.82, 0.85))
			_b(Vector3(0.02, 1.7, 0.7), Vector3(sx, 4.0, fz + 0.38), [TURQ, Color(1.0, 0.45, 0.2)][k % 2], false, 0.3)
	_b(Vector3(1.6, 4.6, 0.4), Vector3(r.end.x - 2.0, 2.3, r.end.y - 0.6), Color(0.12, 0.14, 0.18))
	_sign("LEASE\n& BUY", Vector3(r.end.x - 2.0, 3.3, r.end.y - 0.38), 130, Color(1.0, 0.75, 0.3))
	_strip(Vector3(1.6, 0.08, 0.06), Vector3(r.end.x - 2.0, 4.55, r.end.y - 0.38), TURQ)
	# sales desk
	var dz := sr.end.y - 2.4
	var dx := sr.get_center().x + 4.6
	_b(Vector3(2.6, 0.95, 0.9), Vector3(dx, 0.55, dz), Color(0.2, 0.22, 0.27))
	_b(Vector3(2.7, 0.05, 1.0), Vector3(dx, 1.04, dz), Color(0.9, 0.9, 0.92), false)
	_b(Vector3(0.6, 0.4, 0.04), Vector3(dx + 0.6, 1.32, dz - 0.1), Color(0.3, 0.7, 0.9), false, 0.7)
	for k in 2:
		Geo.cylinder(self, 0.22, 0.45, Vector3(dx - 1.9, 0.3, dz - 0.8 + k * 1.5), Color(0.7, 0.7, 0.72))
		Geo.cylinder(self, 0.05, 0.9, Vector3(dx - 1.9, 0.9, dz - 0.8 + k * 1.5), Color(0.2, 0.45, 0.2))
	var open := func(_p: Node) -> void: world.ui.open_autos()
	var kx := _use(Vector3(dx, 0.07, dz - 0.9), Vector3(0.8, 1.9, 0.6), "prompt.autos", {}, open)
	Character.build(kx, {"skin": "#c99a72", "shirt": "#eef1f5", "tie": "#13b5b0", "jacket": "#22304a", "pants": "#22304a", "hair": "#191310", "hair_style": "short", "mood": 1.0, "beard": true, "beard_style": "mustache", "height": 1.8})
	kx.get_node("Body").rotation.y = PI
	Geo.label(kx, "Rocco", Vector3(0, 2.3, 0), 44, Color(0.7, 1.0, 0.97), true)
	_use(Vector3(dx, 0.07, dz + 0.55), Vector3(2.6, 1.2, 0.25), "prompt.autos", {}, open)

func _show(id: String, pos: Vector3, col: int, turns: bool, yaw: float = PI + 0.35) -> void:
	var d: Dictionary = Game.db.cars[id]
	var size := CarModels.size_of(id)
	var hold := Node3D.new()
	hold.position = pos
	hold.rotation.y = yaw
	add_child(hold)
	if turns:
		Geo.cylinder(self, size.z / 2 + 0.2, 0.14, pos + Vector3(0, -0.02, 0), Color(0.25, 0.27, 0.32))
		_ring(size.z / 2 + 0.22, pos + Vector3(0, 0.03, 0))
		hold.position.y += 0.06
		spinners.append(hold)
	CarModels.build(hold, id, col)
	var it := _use(pos, Vector3(size.x, size.y, size.z) if not turns else Vector3(size.z * 0.75, size.y, size.z * 0.75), "prompt.car_offer", {"car": String(d["name"]), "price": int(d["price"])}, func(_p: Node) -> void: world.ui.open_autos(id))
	it.rotation.y = yaw
	# price card
	var card := Geo.label(self, "%s\n$%d" % [d["name"], int(d["price"])], pos + Vector3(0, size.y + 0.45, 0), 40, Color(1.0, 0.95, 0.8), true)
	card.visibility_range_end = 16.0

func _ring(rad: float, pos: Vector3) -> void:
	var t := TorusMesh.new()
	t.inner_radius = rad - 0.05
	t.outer_radius = rad
	t.rings = 48
	t.ring_segments = 6
	var m := MeshInstance3D.new()
	m.mesh = t
	m.material_override = Geo.mat(TURQ, 2.2)
	m.position = pos
	add_child(m)
