class_name Gunplay
extends Node3D
## Guns in the world: shows the gun in your hand, fires, reloads, zooms,
## works out who a shot hits and how the street reacts. No blood: people
## stumble and go down with comic words, like in Melee. Rules: Guns.

const WORDS := ["PENG!", "PIFF!", "PAFF!", "ZISCH!", "RUMMS!"]

var world: World
var hand: Node3D
var gun_id := ""
var _model: Node3D
var _cd := 0.0
var _kick := 0.0
var _reload := 0.0          # seconds left
var _flash: OmniLight3D
var _flash_t := 0.0
var _ammo: Label
var _box: PanelContainer
var _scope: Control
var _zoom := 0.0
var _carry_t := 0.0
var rng := RandomNumberGenerator.new()
var targets: Array = []     # Node3D discs of the shooting range
var hits_on_targets := 0

func build(p_world: World) -> void:
	world = p_world
	rng.randomize()
	hand = Node3D.new()
	world.player.camera.add_child(hand)
	_flash = OmniLight3D.new()
	_flash.light_color = Color(1.0, 0.8, 0.45)
	_flash.omni_range = 7.0
	_flash.visible = false
	add_child(_flash)
	var layer := CanvasLayer.new()
	layer.layer = 4
	add_child(layer)
	_scope = Control.new()
	_scope.set_anchors_preset(Control.PRESET_FULL_RECT)
	_scope.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_scope.visible = false
	_scope.draw.connect(_draw_scope)
	layer.add_child(_scope)
	_box = UIKit.panel(layer)
	_ammo = UIKit.label(_box, "", 24, UIKit.TEXT)
	_box.visible = false

func _can_use() -> bool:
	var p := world.player
	return gun_id != "" and p.input_enabled and p.ride == "" and not world.placement.active and not world.melee._down

func _unhandled_input(event: InputEvent) -> void:
	if world != null and event.is_action_pressed("reload") and _can_use():
		start_reload()
		get_viewport().set_input_as_handled()

func start_reload() -> void:
	var g := Game.session.guns
	if _reload > 0.0 or g.rounds(gun_id) >= int(g.gun(gun_id)["mag"]):
		return
	if g.spare(gun_id) <= 0:
		Sfx.play(self, "error")
		Game.session.toast.emit(Loc.t("gun.no_ammo", {"ammo": Game.db.item_name(String(g.gun(gun_id)["ammo"]))}))
		return
	_reload = 1.1
	Sfx.play(self, "click", 0.7)

func _process(delta: float) -> void:
	var s := Game.session
	if s == null or world == null or world.placement == null:
		return
	var p := world.player
	_cd = maxf(0.0, _cd - delta)
	_kick = move_toward(_kick, 0.0, delta * 6.0)
	_flash_t -= delta
	_flash.visible = _flash_t > 0.0
	var st := s.player_inv.get_slot(p.hotbar_index)
	var id := st.id if st != null and GunModels.has(st.id) and p.ride == "" else ""
	if id != gun_id:
		_take(id)
	hand.visible = not p.third_person and p.input_enabled and _zoom < 0.6
	if gun_id == "":
		_set_zoom(0.0, delta)
		_box.visible = false
		return
	p.arm_pose = 1.45
	var use := _can_use()
	if _reload > 0.0:
		_reload -= delta
		if _reload <= 0.0:
			s.guns.reload(gun_id)
			Sfx.play(self, "click", 1.2)
	elif use and Input.is_action_pressed("attack") and bool(s.guns.gun(gun_id).get("auto", false)) and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
		fire()
	_set_zoom(1.0 if use and _reload <= 0.0 and Input.is_action_pressed("aim") else 0.0, delta)
	_pose(delta)
	_box.visible = use
	_ammo.text = "%s   %d / %d" % [Game.db.item_name(gun_id), s.guns.rounds(gun_id), s.guns.spare(gun_id)] if _reload <= 0.0 else Loc.t("gun.reloading")
	var vp := get_viewport().get_visible_rect().size
	_box.reset_size()
	_box.position = Vector2(vp.x - _box.size.x - 18, vp.y - _box.size.y - 24)
	_carry_t -= delta
	if _carry_t <= 0.0:
		_carry_t = 1.0
		_carry_check()

## Walking around with an unlicensed gun in your hand gets you noticed.
func _carry_check() -> void:
	var s := Game.session
	if s.guns.contraband(gun_id) and s.police.level() < 2 and world.player.input_enabled and world.street_life.witness_at(world.player.global_position) == "police" and not world.street_life.player_hidden():
		s.police.at_least(2)
		s.toast.emit(Loc.t("gun.seen"))

func _take(id: String) -> void:
	gun_id = id
	_reload = 0.0
	_model = null
	for c in hand.get_children():
		hand.remove_child(c)
		c.queue_free()
	if id != "":
		_model = GunModels.build(hand, id)
		Character.fist(hand, Game.session.wardrobe.look())
		for m in hand.find_children("*", "MeshInstance3D", true, false):
			(m as MeshInstance3D).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var body := world.player.body
	if body.get_child_count() > 0 and (id != "" or world.melee.weapon_id == ""):
		Character.hold(body.get_child(0), id)
	if id == "" and world.melee.weapon_id == "":
		world.player.arm_pose = 0.0

func _pose(delta: float) -> void:
	var long := gun_id in ["g_marsh", "g_kite"]
	var at := Vector3(0.24, -0.22, -0.42 if not long else -0.34).lerp(Vector3(0, -0.13, -0.4), _zoom)
	at.z += _kick * 0.09
	at.y += sin(Time.get_ticks_msec() * 0.002) * 0.003
	var rot := Vector3(_kick * 0.3, 0.05 * (1.0 - _zoom), 0)
	if _reload > 0.0:
		at.y -= 0.14 * sin(PI * clampf(_reload / 1.1, 0.0, 1.0))
		rot.x = 0.7 * sin(PI * clampf(_reload / 1.1, 0.0, 1.0))
	hand.transform = hand.transform.interpolate_with(Transform3D(Basis.from_euler(rot), at), clampf(18.0 * delta, 0.0, 1.0))

func _set_zoom(want: float, delta: float) -> void:
	if want == 0.0 and _zoom == 0.0:
		return
	_zoom = move_toward(_zoom, want, delta * 6.0)
	var base := float(Game.settings.get("fov", 75.0))
	var far := float(Game.session.guns.gun(gun_id).get("zoom", 55.0)) if gun_id != "" else base
	world.player.camera.fov = lerpf(base, far, _zoom)
	_scope.visible = _zoom >= 0.6 and gun_id == "g_kite"
	if _scope.visible:
		_scope.queue_redraw()

func _draw_scope() -> void:
	var c := _scope.size / 2.0
	var r := c.y * 0.86
	_scope.draw_arc(c, r + 600.0, 0, TAU, 96, Color.BLACK, 1200.0)
	_scope.draw_arc(c, r, 0, TAU, 96, Color(0.1, 0.1, 0.12), 6.0, true)
	_scope.draw_line(c - Vector2(r, 0), c + Vector2(r, 0), Color(0, 0, 0, 0.8), 1.5)
	_scope.draw_line(c - Vector2(0, r), c + Vector2(0, r), Color(0, 0, 0, 0.8), 1.5)
	_scope.draw_circle(c, 2.5, Color(1, 0.2, 0.2))

# ------------------------------------------------------------------ shooting
func trigger() -> void:
	if gun_id != "":
		fire()

func fire() -> bool:
	if not _can_use() or _cd > 0.0 or _reload > 0.0:
		return false
	var s := Game.session
	var g := s.guns.gun(gun_id)
	if not s.guns.fire(gun_id):
		_cd = 0.35
		Sfx.play(self, "click", 1.6)
		start_reload()
		return false
	_cd = float(g["cooldown"])
	_kick = 1.0
	var p := world.player
	p.head.rotation.x = clampf(p.head.rotation.x + 0.012 + float(g["damage"]) * 0.0003, -1.45, 1.45)
	var quiet := bool(g.get("quiet", false))
	Sfx.play(self, "shot_quiet" if quiet else "shot", {"g_pelican": 1.1, "g_stub": 1.25, "g_marsh": 0.7, "g_sawney": 0.75, "g_kite": 0.85, "g_wasp": 1.3}.get(gun_id, 1.0))
	var from := p.head.global_position
	var b := p.camera.global_basis
	var muzzle: Vector3 = from - b.z * 0.7 + b.x * 0.16 - b.y * 0.12
	if _model != null and hand.visible:
		muzzle = _model.to_global(_model.get_meta("muzzle"))
	_flash.global_position = muzzle
	_flash.light_energy = 1.0 if quiet else 4.0
	_flash_t = 0.05
	if not quiet:
		_muzzle_star(muzzle)
	# witnesses are asked before anybody runs
	var pos := p.global_position
	var witness := world.street_life.witness_at(pos)
	var on_range := in_range_hall(pos)
	var dmg: Dictionary = {}
	var spread := float(g["spread"]) * lerpf(1.0, 0.35, _zoom)
	for k in int(g["pellets"]):
		var dir := (-b.z + b.x * rng.randfn(0.0, spread) + b.y * rng.randfn(0.0, spread)).normalized()
		var h := _trace(from, dir, float(g["range"]))
		_tracer(muzzle, h["pos"])
		if h.has("who"):
			var e: Array = h["who"]
			dmg[e[0]] = [float(dmg.get(e[0], [0.0])[0]) + float(g["damage"]), e]
		elif h.has("target"):
			_target_hit(h["target"], h["pos"])
	var near := 0
	for e: Array in world.melee.people():
		var d := (e[0] as Node3D).global_position.distance_to(pos)
		if d < 35.0:
			near += 1
		if on_range or d > (6.0 if quiet else 18.0) or String(e[1]) in ["warden", "mugger"] or dmg.has(e[0]):
			continue
		if not Brawler.busy(e[0]):
			Brawler.attach(e[0], String(e[1]), world.melee).flee()
	s.guns.on_shot(gun_id, witness, near, on_range)
	for n in dmg:
		_hit(n, dmg[n][0], dmg[n][1], witness)
	return true

## First thing on the line: a person, a range target or a wall.
func _trace(from: Vector3, dir: Vector3, reach: float) -> Dictionary:
	var wall := reach
	var q := PhysicsRayQueryParameters3D.create(from, from + dir * reach, 1)
	var ex: Array[RID] = [world.player.get_rid()]
	for e: Array in world.melee.people():
		if e[0] is CollisionObject3D:
			ex.append((e[0] as CollisionObject3D).get_rid())
	q.exclude = ex
	var r := get_world_3d().direct_space_state.intersect_ray(q)
	if not r.is_empty():
		wall = from.distance_to(r["position"])
	var out := {"pos": from + dir * wall}
	var best := wall + 0.05
	for e: Array in world.melee.people():
		var b := Brawler.of(e[0])
		if b != null and b.state == Brawler.KO:
			continue
		var d := ray_body(from, dir, (e[0] as Node3D).global_position)
		if d > 0.0 and d < best:
			best = d
			out = {"pos": from + dir * d, "who": e}
	for t: Node3D in targets:
		var c := t.global_position
		var d := dir.dot(c - from)
		if d > 0.0 and d < best + 0.2 and (from + dir * d).distance_to(c) < 0.42:
			best = d
			out = {"pos": from + dir * d, "target": t}
	return out

## Distance along the ray to a standing person at `foot` (-1 = miss).
static func ray_body(from: Vector3, dir: Vector3, foot: Vector3) -> float:
	var flat := Vector2(dir.x, dir.z)
	if flat.length() < 0.05:
		return -1.0
	var to := Vector2(foot.x - from.x, foot.z - from.z)
	var d := to.dot(flat) / flat.length_squared()
	if d <= 0.0:
		return -1.0
	var p := from + dir * d
	if Vector2(p.x - foot.x, p.z - foot.z).length() > 0.34 or p.y < foot.y or p.y > foot.y + 1.9:
		return -1.0
	return d

func _hit(n: Node3D, amount: float, e: Array, witness: String) -> void:
	var kind := String(e[1])
	var b := Brawler.attach(n, kind, world.melee)
	var ko := b.take_hit(amount, world.player.global_position, 1.6 if b.hp - amount <= 0.0 else 0.6)
	Sfx.play(self, "hit", 0.9)
	world.melee.pop_word(n.global_position + Vector3(rng.randf_range(-0.2, 0.2), 1.9, 0), "K.O.!" if ko else String(WORDS[rng.randi_range(0, WORDS.size() - 1)]), ko)
	Game.session.guns.on_hit(kind, ko, witness, String(e[2]))

func in_range_hall(pos: Vector3) -> bool:
	return Rect2(CityPlan.shared().venues["guns"]["rect"]).has_point(Vector2(pos.x, pos.z))

func _target_hit(t: Node3D, at: Vector3) -> void:
	var off := at.distance_to(t.global_position)
	var pts := 10 if off < 0.08 else (8 if off < 0.18 else (5 if off < 0.3 else 2))
	hits_on_targets += 1
	world.melee.pop_word(at + Vector3(0, 0.3, 0.2), str(pts), pts == 10)
	Sfx.play(self, "hit", 1.6)
	var tw := t.create_tween()
	tw.tween_property(t, "rotation:x", -0.5, 0.06)
	tw.tween_property(t, "rotation:x", 0.0, 0.5).set_trans(Tween.TRANS_ELASTIC).set_ease(Tween.EASE_OUT)

static var _tr_mat: StandardMaterial3D

func _fx_mat() -> StandardMaterial3D:
	if _tr_mat == null:
		_tr_mat = StandardMaterial3D.new()
		_tr_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		_tr_mat.albedo_color = Color(1.0, 0.88, 0.5)
		_tr_mat.emission_enabled = true
		_tr_mat.emission = Color(1.0, 0.75, 0.3)
		_tr_mat.emission_energy_multiplier = 2.5
	return _tr_mat

func _tracer(a: Vector3, b: Vector3) -> void:
	var l := a.distance_to(b)
	if l < 0.5:
		return
	var m := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = Vector3(0.012, 0.012, l)
	m.mesh = bm
	m.material_override = _fx_mat()
	m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	world.add_child(m)
	m.global_position = (a + b) / 2.0
	if absf((b - a).normalized().y) < 0.99:
		m.look_at(b, Vector3.UP)
	var tw := m.create_tween()
	tw.tween_property(m, "scale", Vector3(0.1, 0.1, 1.0), 0.09)
	tw.tween_callback(m.queue_free)

func _muzzle_star(at: Vector3) -> void:
	var h := Node3D.new()
	world.add_child(h)
	h.global_position = at
	h.global_basis = world.player.camera.global_basis
	for i in 4:
		var m := MeshInstance3D.new()
		var bm := BoxMesh.new()
		bm.size = Vector3(0.2, 0.03, 0.03)
		m.mesh = bm
		m.material_override = _fx_mat()
		m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		m.rotation.z = i * PI / 4.0 + rng.randf() * 0.4
		h.add_child(m)
	var tw := h.create_tween()
	tw.tween_property(h, "scale", Vector3.ONE * 0.2, 0.07)
	tw.tween_callback(h.queue_free)
