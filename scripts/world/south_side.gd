class_name SouthSide
extends Node3D
## South side of Lantern Row, reached through the park: a back road with
## lamps, pines and power lines, the Vesper Fuel gas station (shop and
## recycling machine), a closed tattoo studio, curfew signs, litter on the
## pavements, the dealers' meeting points and the barn on the field lane.

const ROAD_Z := 24.5
const FUEL := Vector3(-12, 0, 34)
const TATTOO := Vector3(6, 0, 33)
const RECYCLE := Vector3(-5.2, 0, 31.2)
## Where litter lies each morning (picked pieces come back the next day).
const LITTER := [
	Vector3(-46, 0, 6.8), Vector3(-30, 0, 7.4), Vector3(-17, 0, 6.2), Vector3(-3, 0, 7.0),
	Vector3(11, 0, 6.9), Vector3(22, 0, 6.4), Vector3(-38, 0, -6.9), Vector3(-6, 0, -6.2),
	Vector3(19, 0, -6.6), Vector3(-50, 0, 21.6), Vector3(-26, 0, 27.8), Vector3(-15, 0, 28.0),
	Vector3(-2, 0, 21.4), Vector3(10, 0, 27.6), Vector3(-48, 0, 12.0), Vector3(14, 0, 21.5)]

var world: World
var barn: Barn
var recycle_it: Interactable
var litter_items: Array = []     # [id, Interactable]
var dealer_items: Dictionary = {} # did -> Interactable
var _t := 0.0

func build(p_world: World) -> void:
	world = p_world
	_road()
	_gas_station()
	_tattoo()
	_curfew_signs()
	_bounds()
	_nature()
	_litter()
	_dealers()
	barn = Barn.new()
	add_child(barn)
	barn.build(world)
	_t = 1.0

# ------------------------------------------------------------------ road
func _road() -> void:
	World.street_slab(self, Vector3(76, 0.02, 5), Vector3(-20.5, 0.014, ROAD_Z), "asphalt")
	World.street_slab(self, Vector3(5, 0.02, 2.0), Vector3(-25, 0.066, ROAD_Z + 3.3), "asphalt")
	for x in range(-54, 16, 6):
		Geo.box(self, Vector3(2.4, 0.03, 0.16), Vector3(x, 0.03, ROAD_Z), Color(0.8, 0.75, 0.4), false, 0.2)
	World.street_slab(self, Vector3(75, 0.07, 1.2), Vector3(-20, 0.034, ROAD_Z - 3.1), "pave")
	World.street_slab(self, Vector3(75, 0.07, 1.6), Vector3(-20, 0.034, ROAD_Z + 3.3), "pave")
	# path from the park down to the road
	Geo.box(self, Vector3(3, 0.04, 2.2), Vector3(-48.5, 0.025, 20.6), Color(0.45, 0.38, 0.28), false)
	world.map_rects.append([Rect2(-56.5, ROAD_Z - 2.5, 74, 5), Color(0.2, 0.2, 0.22), "road"])
	# lamps on the south pavement
	for x in range(-50, 16, 13):
		_lamp(Vector3(x, 0, ROAD_Z + 3.6))
	# power poles with sagging wires on the north side
	var poles: Array = []
	for x in range(-54, 18, 10):
		var p := Vector3(x, 0, ROAD_Z - 3.4)
		Geo.cylinder(self, 0.12, 7.0, p + Vector3(0, 3.5, 0), Color(0.3, 0.22, 0.16))
		Geo.box(self, Vector3(1.6, 0.1, 0.1), p + Vector3(0, 6.6, 0), Color(0.3, 0.22, 0.16), false)
		poles.append(p)
	for i in poles.size() - 1:
		var a: Vector3 = poles[i]
		var b: Vector3 = poles[i + 1]
		for side in [-0.7, 0.7]:
			for seg in 4:
				var t0 := seg / 4.0
				var t1 := (seg + 1) / 4.0
				var p0 := a.lerp(b, t0) + Vector3(side, 6.7 - sin(t0 * PI) * 0.5, 0)
				var p1 := a.lerp(b, t1) + Vector3(side, 6.7 - sin(t1 * PI) * 0.5, 0)
				var w := Geo.box(self, Vector3(p0.distance_to(p1), 0.025, 0.025), (p0 + p1) / 2.0, Color(0.05, 0.05, 0.05), false)
				w.rotation.z = atan2(p1.y - p0.y, p1.x - p0.x)

func _lamp(p: Vector3) -> void:
	Geo.box(self, Vector3(0.18, 4.5, 0.18), p + Vector3(0, 2.25, 0), Color(0.2, 0.2, 0.22))
	Geo.box(self, Vector3(0.4, 0.08, 1.2), p + Vector3(0, 4.5, -0.5), Color(0.2, 0.2, 0.22), false)
	Geo.box(self, Vector3(0.5, 0.12, 0.4), p + Vector3(0, 4.42, -1.0), Color(1.0, 0.8, 0.5), false, 2.0)
	var l := OmniLight3D.new()
	l.position = p + Vector3(0, 4.2, -1.0)
	l.light_color = Color(1.0, 0.75, 0.45)
	l.light_energy = 1.6
	l.omni_range = 11.0
	add_child(l)
	world.street_lights.append(l)

# ------------------------------------------------------------------ gas station
## Shelf with the real goods of the shop, three boards of seven.
func _goods_shelf(pos: Vector3, yaw: float, rows: Array) -> void:
	var body := StaticBody3D.new()
	body.position = pos
	body.rotation.y = yaw
	add_child(body)
	var cs := CollisionShape3D.new()
	var sh := BoxShape3D.new()
	sh.size = Vector3(3.2, 1.9, 0.5)
	cs.shape = sh
	cs.position.y = 0.95
	body.add_child(cs)
	Geo.box(body, Vector3(3.2, 1.9, 0.04), Vector3(0, 0.95, -0.24), Color(0.9, 0.9, 0.92), false)
	for sx in [-1.6, 1.6]:
		Geo.box(body, Vector3(0.05, 1.9, 0.5), Vector3(sx, 0.95, 0), Color(0.85, 0.2, 0.25), false)
	for i in rows.size():
		var y := 1.3 - i * 0.56
		Geo.box(body, Vector3(3.2, 0.03, 0.46), Vector3(0, y, 0), Color(0.8, 0.8, 0.83), false)
		Geo.box(body, Vector3(3.2, 0.06, 0.02), Vector3(0, y, 0.235), Color(1.0, 0.85, 0.2), false)
		for k in (rows[i] as Array).size():
			for d in 2:
				var m := ItemModels.build(body, String(rows[i][k]))
				m.scale = Vector3.ONE * 0.95
				m.position = Vector3(-1.35 + k * 0.45, y + 0.015, 0.06 - d * 0.17) if d == 0 or String(rows[i][k]) in ["red_bolt", "cola_can", "fanto_can", "spryte_can"] else Vector3(0, -5, 0)

func _gas_station() -> void:
	var c := FUEL
	Geo.box(self, Vector3(16, 0.05, 12), c + Vector3(0, 0.025, -1), Color(0.22, 0.22, 0.24), false)
	# canopy on four pillars
	for sx in [-1.0, 1.0]:
		for sz in [-1.0, 1.0]:
			Geo.box(self, Vector3(0.35, 4.2, 0.35), c + Vector3(sx * 4.2, 2.1, -3.6 + sz * 1.8), Color(0.85, 0.85, 0.88))
	Geo.box(self, Vector3(11, 0.5, 6.4), c + Vector3(0, 4.45, -3.6), Color(0.92, 0.92, 0.95), false)
	Geo.box(self, Vector3(11.1, 0.22, 6.5), c + Vector3(0, 4.15, -3.6), Color(0.85, 0.2, 0.25), false, 0.6)
	Geo.box(self, Vector3(10.4, 0.04, 5.8), c + Vector3(0, 4.18, -3.6), Color(1.0, 0.97, 0.9), false, 1.6)
	Geo.label(self, Loc.t("world.fuel"), c + Vector3(0, 4.45, -6.83), 110, Color(0.95, 0.2, 0.25)).rotation.y = PI
	var cl := OmniLight3D.new()
	cl.position = c + Vector3(0, 3.6, -3.6)
	cl.light_color = Color(1.0, 0.97, 0.9)
	cl.light_energy = 2.2
	cl.omni_range = 10.0
	add_child(cl)
	world.street_lights.append(cl)
	# pumps on an island
	Geo.box(self, Vector3(1.2, 0.18, 4.2), c + Vector3(0, 0.09, -3.6), Color(0.5, 0.5, 0.52))
	for sz in [-1.0, 1.0]:
		var pp := c + Vector3(0, 0, -3.6 + sz * 1.2)
		Geo.box(self, Vector3(0.7, 1.7, 0.5), pp + Vector3(0, 1.03, 0), Color(0.9, 0.9, 0.92))
		Geo.box(self, Vector3(0.72, 0.35, 0.52), pp + Vector3(0, 1.75, 0), Color(0.85, 0.2, 0.25), false)
		Geo.box(self, Vector3(0.4, 0.25, 0.02), pp + Vector3(0, 1.3, -0.26), Color(0.2, 0.9, 0.5), false, 1.2)
	# shop building behind
	var shop := c + Vector3(0, 0, 3.0)
	Geo.box(self, Vector3(8, 3.4, 0.25), shop + Vector3(0, 1.7, 2.5), Color(0.8, 0.8, 0.82))
	for sx in [-1.0, 1.0]:
		Geo.box(self, Vector3(0.25, 3.4, 5), shop + Vector3(sx * 4, 1.7, 0), Color(0.8, 0.8, 0.82))
		Geo.box(self, Vector3(2.4, 3.4, 0.25), shop + Vector3(sx * 2.8, 1.7, -2.5), Color(0.8, 0.8, 0.82))
		Geo.box(self, Vector3(1.8, 1.6, 0.04), shop + Vector3(sx * 2.8, 1.6, -2.64), Color(0.55, 0.8, 0.95), false, 0.5)
	Geo.box(self, Vector3(8.2, 0.25, 5.2), shop + Vector3(0, 3.45, 0), Color(0.3, 0.3, 0.32), false)
	Geo.box(self, Vector3(3.2, 0.7, 0.04), shop + Vector3(0, 2.95, -2.66), Color(0.85, 0.2, 0.25), false, 0.4)
	Geo.label(self, "24/7 SHOP", shop + Vector3(0, 2.95, -2.7), 60, Color(1, 1, 1)).rotation.y = PI
	Geo.box(self, Vector3(8, 0.04, 5), shop + Vector3(0, 0.03, 0), Color(0.7, 0.7, 0.72), false)
	Geo.box(self, Vector3(3.0, 1.0, 0.7), shop + Vector3(0, 0.5, 1.2), Color(0.3, 0.3, 0.34))
	_goods_shelf(shop + Vector3(-3.55, 0, 0.2), PI / 2, [["red_bolt", "cola_can", "fanto_can", "spryte_can", "red_bolt", "cola_can", "milk"], ["donut", "beans", "corn", "banana", "tomato", "beans", "milk"], ["flour", "coffee_beans", "chili", "tabasco", "donut", "coffee_beans", "beans"]])
	_goods_shelf(shop + Vector3(3.55, 0, 0.2), -PI / 2, [["mouthwash", "paracetamol", "hairspray", "lighter", "mouthwash", "paracetamol", "hairspray"], ["lighter", "rolling_papers", "filter_tip", "tabasco", "lighter", "donut", "chili"], ["petrol", "motor_oil", "car_battery", "motor_oil", "petrol", "car_battery", "motor_oil"]])
	var clerk := _it(shop + Vector3(0, 0, 1.9), Vector3(1.2, 1.8, 0.6), "prompt.fuel", {})
	Character.build(clerk, {"skin": "#e0b48c", "shirt": "#c8323c", "pants": "#22232a", "hair": "#6b3a1a", "hair_style": "bun", "height": 1.68})
	var counter := _it(shop + Vector3(0, 0, 0.95), Vector3(3.0, 1.1, 0.3), "prompt.fuel", {})
	for it in [clerk, counter]:
		(it as Interactable).action_cb = func(_p: Node) -> void: world.ui.open_shop("fuel")
	world.map_rects.append([Rect2(shop.x - 4, shop.z - 2.5, 8, 5), Color(0.85, 0.3, 0.3)])
	# recycling machine beside the shop entrance
	recycle_it = _it(RECYCLE, Vector3(1.0, 1.9, 0.8), "prompt.recycle", {"n": 0, "pay": GameSession.LITTER_PAY})
	Geo.box(recycle_it, Vector3(1.0, 1.9, 0.8), Vector3(0, 0.95, 0), Color(0.2, 0.55, 0.3), false)
	Geo.box(recycle_it, Vector3(0.5, 0.35, 0.05), Vector3(0, 1.25, -0.42), Color(0.05, 0.05, 0.06), false)
	Geo.box(recycle_it, Vector3(0.35, 0.2, 0.05), Vector3(0, 0.6, -0.42), Color(0.9, 0.9, 0.3), false, 0.8)
	Geo.label(recycle_it, Loc.t("world.recycle"), Vector3(0, 1.65, -0.43), 28, Color(1, 1, 1)).rotation.y = PI
	recycle_it.rotation.y = 0.0
	recycle_it.action_cb = func(_p: Node) -> void:
		var r := Game.session.recycle_litter()
		if r["ok"]:
			Sfx.play(self, "cash")
			Game.session.toast.emit(Loc.t("toast.recycled", {"count": r["count"], "paid": r["paid"]}))
		else:
			Sfx.play(self, "error")
			Game.session.toast.emit(Loc.t(String(r["err"])))

# ------------------------------------------------------------------ tattoo
func _tattoo() -> void:
	var c := TATTOO
	Geo.box(self, Vector3(9, 4.6, 6), c + Vector3(0, 2.3, 3), Color(0.16, 0.14, 0.18))
	world.map_rects.append([Rect2(c.x - 4.5, c.z, 9, 6), Color(0.3, 0.25, 0.35)])
	var face := c.z - 0.03
	Geo.box(self, Vector3(3.0, 1.8, 0.04), Vector3(c.x - 2.4, 1.6, face), Color(0.12, 0.08, 0.16), false, 0.3)
	Geo.box(self, Vector3(1.4, 2.4, 0.06), Vector3(c.x + 2.2, 1.2, face), Color(0.3, 0.12, 0.12), false)
	Geo.label(self, Loc.t("world.tattoo"), Vector3(c.x, 3.6, face - 0.02), 96, Color(1.0, 0.35, 0.6)).rotation.y = PI
	Geo.label(self, Loc.t("world.tattoo_closed"), Vector3(c.x + 2.2, 1.6, face - 0.05), 30, Color(1, 0.9, 0.7)).rotation.y = PI
	for k in 3:
		Geo.box(self, Vector3(0.6, 0.8, 0.02), Vector3(c.x - 3.3 + k * 0.9, 1.7, face - 0.03), [Color(0.9, 0.3, 0.5), Color(0.4, 0.8, 0.9), Color(0.9, 0.8, 0.3)][k], false, 0.6)
	var nl := OmniLight3D.new()
	nl.position = Vector3(c.x, 3.4, face - 1.2)
	nl.light_color = Color(1.0, 0.35, 0.6)
	nl.light_energy = 1.6
	nl.omni_range = 7.0
	add_child(nl)

func _curfew_signs() -> void:
	for e in [[Vector3(-45.6, 0, 21.2), PI], [Vector3(12.5, 0, 8.9), PI], [Vector3(-30, 0, 28.6), PI]]:
		var p: Vector3 = e[0]
		Geo.box(self, Vector3(0.08, 2.2, 0.08), p + Vector3(0, 1.1, 0), Decor.METAL_DARK, false)
		var b := Geo.box(self, Vector3(1.1, 0.8, 0.05), p + Vector3(0, 2.25, 0), Color(0.95, 0.95, 0.95), false, 0.3)
		b.rotation.y = float(e[1])
		Geo.box(self, Vector3(1.0, 0.12, 0.06), p + Vector3(0, 2.55, 0), Color(0.85, 0.15, 0.15), false, 0.4)
		Geo.label(self, Loc.t("world.curfew"), p + Vector3(0, 2.2, -0.04), 26, Color(0.1, 0.1, 0.1)).rotation.y = float(e[1])

func _bounds() -> void:
	Geo.label(self, Loc.t("world.field_lane"), Vector3(-40, 1.6, 21.6), 50, Color(0.9, 0.85, 0.6)).rotation.y = PI

## Benches along the back road (the plants come from Greenery).
func _nature() -> void:
	for p in [Vector3(-20, 0, 29.4), Vector3(-44, 0, 29.4)]:
		Geo.box(self, Vector3(2.0, 0.45, 0.6), p + Vector3(0, 0.23, 0), Color(0.4, 0.3, 0.2))
		Geo.box(self, Vector3(2.0, 0.5, 0.1), p + Vector3(0, 0.7, 0.3), Color(0.4, 0.3, 0.2), false)

# ------------------------------------------------------------------ litter
func _litter() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 99
	for i in LITTER.size():
		var id := "l%d" % i
		var it := _it(LITTER[i] + Vector3(0, 0, 0), Vector3(0.6, 0.35, 0.6), "prompt.litter", {})
		var kind := i % 3
		if kind == 0:
			Geo.cylinder(it, 0.05, 0.13, Vector3(0, 0.05, 0), Color(0.75, 0.2, 0.2)).rotation.z = PI / 2
		elif kind == 1:
			Geo.box(it, Vector3(0.22, 0.12, 0.16), Vector3(0, 0.06, 0), Color(0.85, 0.82, 0.75), false).rotation = Vector3(0.3, rng.randf() * 3.0, 0.2)
		else:
			Geo.cylinder(it, 0.045, 0.24, Vector3(0, 0.05, 0), Color(0.3, 0.6, 0.35)).rotation.z = PI / 2
		it.rotation.y = rng.randf() * TAU
		var lid := id
		it.action_cb = func(_p: Node) -> void:
			var r := Game.session.pick_litter(lid)
			if r["ok"]:
				Sfx.play(self, "click")
				_t = 1.0
			else:
				Sfx.play(self, "error")
				Game.session.toast.emit(Loc.t(String(r["err"])))
		litter_items.append([id, it])

# ------------------------------------------------------------------ dealers
func _dealers() -> void:
	for did in Game.db.dealers:
		var d: Dictionary = Game.db.dealers[did]
		var sp: Array = d.get("spot", [0, 0])
		var it := _it(Vector3(float(sp[0]), 0, float(sp[1])), Vector3(0.8, 1.8, 0.8), "prompt.dealer_hire", {})
		Character.build(it, d.get("look", {}))
		it.rotation.y = float(d.get("yaw", 0.0))
		Geo.label(it, String(d["name"]), Vector3(0, 2.25, 0), 40, Color(0.9, 0.8, 1.0), true)
		var dd := String(did)
		it.action_cb = func(_p: Node) -> void:
			var s := Game.session
			if s.dealers.has(dd):
				world.ui.open_dealer_talk(dd)
				return
			var r := s.hire_dealer(dd)
			if r["ok"]:
				Sfx.play(self, "cash")
				_t = 1.0
			else:
				Sfx.play(self, "error")
				s.toast.emit(Loc.t(String(r["err"])))
		dealer_items[dd] = it

func _it(pos: Vector3, size: Vector3, key: String, args: Dictionary) -> Interactable:
	var it := Interactable.new()
	it.position = pos
	it.prompt_key = key
	it.prompt_args = args
	add_child(it)
	it.setup_shape(size)
	(it.get_child(0) as CollisionShape3D).position.y = size.y / 2.0
	return it

func _process(delta: float) -> void:
	_t += delta
	if _t < 0.5:
		return
	_t = 0.0
	var s := Game.session
	if s == null:
		return
	recycle_it.prompt_args = {"n": s.player_inv.count("litter"), "pay": GameSession.LITTER_PAY}
	for e in litter_items:
		var it: Interactable = e[1]
		var gone := s.litter_picked(String(e[0]))
		it.visible = not gone
		it.collision_layer = 0 if gone else (1 | 2)
	for did in dealer_items:
		var it: Interactable = dealer_items[did]
		var d: Dictionary = Game.db.dealers[did]
		if s.dealers.has(did):
			it.prompt_key = "prompt.dealer_npc"
			it.prompt_args = {"name": String(d["name"])}
		else:
			it.prompt_key = "prompt.dealer_hire"
			it.prompt_args = {"name": String(d["name"]), "cost": int(d.get("hire_cost", 0)), "rank": int(d.get("min_rank", 0))}
