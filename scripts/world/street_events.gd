class_name StreetEvents
extends Node3D
## Small things that happen around you: a street musician with listeners,
## a mugger at night, a scuffle between two gangs, fireworks over the
## harbour. Also puts today's lost things on the pavements (see Finds).

var world: World
var current := ""
var _left := 0.0
var _next := 25.0
var _root: Node3D
var _actors: Array = []
var _beat := 0.0
var _finds: Dictionary = {}     # index -> node
var _find_day := -1
var _t := 0.0
var _threat := 0.0
var rng := RandomNumberGenerator.new()

func build(p_world: World) -> void:
	world = p_world
	rng.randomize()

func _process(delta: float) -> void:
	var s := Game.session
	if s == null or get_tree().paused or world.player == null:
		return
	_t += delta
	if s.clock.day() != _find_day:
		_place_finds()
	for n in _finds.values():
		(n as Node3D).rotation.y = _t * 0.8
	if current == "":
		_next -= delta
		if _next <= 0.0 and not world.street_life.player_hidden():
			_pick()
		return
	_left -= delta
	match current:
		"musician": _musician(delta)
		"mugger": _mugger(delta)
		"brawl": _brawl(delta)
		"fireworks": _fireworks(delta)
	if _left <= 0.0:
		stop()

func _pick() -> void:
	var h := Game.session.clock.hour()
	var dry := Game.session.weather.fx(Game.session.clock.total_minutes, "rain") < 0.1
	var pool: Array = []
	if h >= 9 and h < 22 and dry:
		pool += ["musician", "musician"]
	if h >= 20 or h < 4:
		pool += ["mugger", "brawl"]
		if dry and (h >= 21 or h < 2):
			pool += ["fireworks", "fireworks"]
	if pool.is_empty():
		_next = 30.0
		return
	start(pool[rng.randi_range(0, pool.size() - 1)])

func start(id: String) -> void:
	stop()
	_root = Node3D.new()
	add_child(_root)
	_beat = 0.0
	match id:
		"musician": _start_musician()
		"mugger": _start_mugger()
		"brawl": _start_brawl()
		"fireworks":
			_left = 40.0
			Game.session.toast.emit(Loc.t("toast.fireworks"))
	current = id

func stop() -> void:
	if _root != null:
		_root.queue_free()
		_root = null
	_actors.clear()
	current = ""
	_next = rng.randf_range(45.0, 95.0)

## A pavement point some metres away from the player.
func _spot(a: float, b: float) -> Vector3:
	var p := world.player.global_position
	var best := world.nav.random_sidewalk_point(rng)
	for k in 300:
		var q := world.nav.random_sidewalk_point(rng)
		if world.city.plan.road_dist(Vector2(q.x, q.z), false) < 0.3:
			continue   # on a zebra crossing
		var d := q.distance_to(p)
		if d > a and d < b:
			return q
		if absf(d - b) < absf(best.distance_to(p) - b):
			best = q
	return best

func _person(pos: Vector3, look: Dictionary = {}) -> Node3D:
	var n := Node3D.new()
	_root.add_child(n)
	var lk := Character.random_look(rng)
	lk.merge(look, true)
	Character.build(n, lk)
	n.global_position = pos
	return n

# ------------------------------------------------------------------ musician
func _start_musician() -> void:
	_left = 100.0
	var p := _spot(14.0, 38.0)
	var m := _person(p, {"hair_style": "fedora", "cap": "#3b2c25", "shirt": Color(0.6, 0.25, 0.2)})
	# play along the pavement, so the listeners don't stand on the road
	var near := world.nav.astar.get_point_connections(world.nav.astar.get_closest_point(p))
	var to := world.nav.astar.get_point_position(near[0]) - p if not near.is_empty() else Vector3.FORWARD
	m.rotation.y = atan2(-to.x, -to.z)
	_actors.append(m)
	var g := Node3D.new()
	m.add_child(g)
	ItemModels.build(g, "v_guitar")
	g.scale = Vector3.ONE * 2.6
	g.position = Vector3(0.05, 0.75, -0.3)
	g.rotation = Vector3(0, 0, 1.1)
	var fwd := -m.global_transform.basis.z
	Geo.box(_root, Vector3(0.9, 0.1, 0.35), p + fwd * 1.1 + Vector3(0, 0.12, 0), Color(0.35, 0.12, 0.1), false)
	for k in 4:
		var q := p + fwd * (2.3 + (k / 2) * 0.9) + fwd.cross(Vector3.UP) * (0.75 if k % 2 == 0 else -0.6)
		var l := _person(q)
		l.look_at(Vector3(p.x, l.global_position.y, p.z), Vector3.UP)
		_actors.append(l)
	var it := Interactable.new()
	it.prompt_key = "prompt.tip"
	_root.add_child(it)
	it.setup_shape(Vector3(1.2, 1.8, 1.2))
	it.global_position = p + Vector3(0, 0.9, 0)
	it.collision_layer = 2
	it.action_cb = func(_pl: Node) -> void:
		var s := Game.session
		if not s.wallet.spend(5, "tips", "", s.clock.day(), s.clock.minute_of_day()):
			s.toast.emit(Loc.t("err.no_money"))
			return
		s.rep_add(s.player_district, 1.0)
		Sfx.play(self, "cash")
		Character.say(m, Loc.t("say.tip"), 3.0)
		it.queue_free()

func _musician(delta: float) -> void:
	for i in range(1, _actors.size()):
		Character.dance((_actors[i] as Node3D).get_node("Body"), _t * 0.7, i * 1.3)
	_beat -= delta
	var m: Node3D = _actors[0]
	Character.pose(m.get_node("Body"), 0.0, 0.0, 0.75 + sin(_t * 11.0) * 0.12, 1.05)
	var d := m.global_position.distance_to(world.player.global_position)
	if _beat <= 0.0 and d < 28.0:
		_beat = [0.25, 0.25, 0.5][rng.randi_range(0, 2)]
		var note: float = [1.0, 1.122, 1.26, 1.498, 1.682, 2.0][rng.randi_range(0, 5)]
		Sfx.play_at(m, "pluck", note, -2.0)
		var l := Geo.label(_root, ["♪", "♫"][rng.randi_range(0, 1)], m.global_position + Vector3(rng.randf_range(-0.4, 0.4), 1.9, 0), 60, Color.from_hsv(rng.randf(), 0.5, 1.0), true)
		var tw := l.create_tween()
		tw.tween_property(l, "position:y", l.position.y + 1.0, 1.2)
		tw.parallel().tween_property(l, "modulate:a", 0.0, 1.2)
		tw.tween_callback(l.queue_free)

# ------------------------------------------------------------------ mugger
func _thug(pos: Vector3, look: Dictionary) -> Passerby:
	var m := Passerby.new()
	m.nav = world.nav
	m.ambient = false
	_root.add_child(m)
	m.build(rng.randi(), Color.BLACK)
	for c in m.get_children():
		m.remove_child(c)
		c.queue_free()
	var lk := Character.random_look(rng)
	lk.merge(look, true)
	m.body = Character.build(m, lk)
	m.active_from = 0
	m.active_to = 24
	m.pause = 3.0
	m.global_position = pos
	m.add_to_group("muggers")
	_actors.append(m)
	return m

func _start_mugger() -> void:
	_left = 45.0
	_threat = -1.0
	_thug(_spot(16.0, 30.0), {"hair_style": "beanie", "shirt": Color(0.1, 0.1, 0.12), "pants": Color(0.12, 0.12, 0.14), "hood": true})

func _mugger(delta: float) -> void:
	var m: Passerby = _actors[0]
	var p := world.player
	if Brawler.of(m) != null:
		_left = maxf(_left, 8.0) if Brawler.busy(m) else 0.0
		return
	if p.ride == "car" or not p.input_enabled:
		return
	var to := p.global_position - m.global_position
	to.y = 0.0
	if _threat < 0.0:
		m.pause = 1.0
		m.path = PackedVector3Array([p.global_position - to.normalized() * 1.8])
		m.speed = 3.0
		if to.length() < 2.6:
			_threat = 3.0
			Character.say(m, Loc.t("say.mugger"), 3.0, Color(1.0, 0.5, 0.4))
	else:
		m.path = PackedVector3Array()
		m.pause = 1.0
		if to.length() > 0.2:
			m.look_at(m.global_position + to.normalized(), Vector3.UP)
		_threat -= delta
		if _threat <= 0.0:
			Brawler.attach(m, "mugger", world.melee).fight()

# ------------------------------------------------------------------ scuffle
func _start_brawl() -> void:
	_left = 30.0
	var p := _spot(16.0, 32.0)
	for k in 4:
		var side := -1.0 if k < 2 else 1.0
		var m := _thug(p + Vector3(side * 0.65, 0, (k % 2) * 1.6 - 0.8), {"shirt": Color(0.45, 0.2, 0.6) if k < 2 else Color(0.75, 0.35, 0.12), "hair_style": "beanie" if k % 2 == 0 else "cap"})
		m.rotation.y = -PI / 2 * -side

func _brawl(delta: float) -> void:
	_beat -= delta
	for k in _actors.size():
		var m: Passerby = _actors[k]
		if Brawler.busy(m):
			continue
		m.pause = 1.0
		m.path = PackedVector3Array()
		Character.pose(m.body, sin(_t * 9.0 + k) * 0.2, 0.0, 1.0 + maxf(0.0, sin(_t * 7.0 + k * 1.9)) * 0.7, 1.0 + maxf(0.0, sin(_t * 7.0 + k * 1.9 + PI)) * 0.7)
	if _beat <= 0.0:
		_beat = rng.randf_range(0.5, 1.1)
		var m: Node3D = _actors[rng.randi_range(0, 3)]
		if not Brawler.busy(m) and m.global_position.distance_to(world.player.global_position) < 40.0:
			world.melee.pop_word(m.global_position + Vector3(0, 1.8, 0), Melee.WORDS[rng.randi_range(0, 5)])
			Sfx.play_at(m, "hit", rng.randf_range(0.9, 1.3), -4.0)
	if _left <= 0.5:
		for m in _actors:
			if Brawler.of(m) != null and Brawler.busy(m):
				_left = 4.0

# ------------------------------------------------------------------ fireworks
func _fireworks(delta: float) -> void:
	_beat -= delta
	if _beat > 0.0:
		return
	_beat = rng.randf_range(0.35, 1.3)
	var p := world.player.global_position
	var c := Vector3(clampf(p.x, -40, 60) + rng.randf_range(-35, 35), rng.randf_range(44, 64), clampf(p.z, -60, 20) - rng.randf_range(55, 85))
	burst(c, Color.from_hsv(rng.randf(), 0.65, 1.0))
	Sfx.play(self, "boom", rng.randf_range(1.2, 1.9))

func burst(at: Vector3, col: Color) -> void:
	var f := CPUParticles3D.new()
	var q := QuadMesh.new()
	q.size = Vector2(0.75, 0.75)
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	m.vertex_color_use_as_albedo = true
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	m.disable_fog = true
	m.albedo_color = Color(2.2, 2.2, 2.2)
	q.material = m
	f.mesh = q
	f.amount = 170
	f.one_shot = true
	f.explosiveness = 1.0
	f.lifetime = 2.2
	f.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
	f.emission_sphere_radius = 0.4
	f.direction = Vector3.UP
	f.spread = 180.0
	f.initial_velocity_min = 17.0
	f.initial_velocity_max = 22.0
	f.damping_min = 5.0
	f.damping_max = 7.0
	f.gravity = Vector3(0, -3.0, 0)
	var g := Gradient.new()
	g.set_color(0, Color(1, 1, 1))
	g.set_color(1, Color(col.r, col.g, col.b, 0.0))
	g.add_point(0.15, col)
	g.add_point(0.7, col)
	f.color_ramp = g
	# place it first: sparks leave as soon as it is in the tree
	f.position = at
	_root.add_child(f)
	f.finished.connect(f.queue_free)

# ------------------------------------------------------------------ finds
func _place_finds() -> void:
	var s := Game.session
	for n in _finds.values():
		(n as Node).queue_free()
	_finds.clear()
	var today := s.finds.today()
	_find_day = s.clock.day()
	var ids := world.nav.sidewalk_ids
	for i in today.size():
		if s.finds.taken.has(i):
			continue
		var p := world.nav.astar.get_point_position(int(ids[int(float(today[i]["at"]) * (ids.size() - 1))]))
		var it := Interactable.new()
		it.prompt_key = "prompt.pick_up"
		it.prompt_args = {"item": s.db.item_name(String(today[i]["id"]))}
		add_child(it)
		it.setup_shape(Vector3(0.6, 0.6, 0.6))
		it.collision_layer = 2
		it.position = p + Vector3(0.5, 0.35, 0.4)
		var h := Node3D.new()
		it.add_child(h)
		ItemModels.build(h, String(today[i]["id"]))
		h.position.y = -0.15
		var idx: int = i
		it.action_cb = func(_p: Node) -> void:
			if bool(s.finds.take(idx)["ok"]):
				Sfx.play(self, "buy")
				_finds.erase(idx)
				it.queue_free()
			else:
				Sfx.play(self, "error")
		_finds[i] = it
