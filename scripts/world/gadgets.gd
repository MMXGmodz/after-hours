class_name Gadgets
extends Node3D
## Things you use straight from the hand that are not food: flashlight,
## trash bag, trash grabber, garden supplies and things that go boom.

const GRAB_REACH := 5.5
const BAG_REACH := 3.5
const THROW := 5.0

var world: World
var torch: SpotLight3D
var torch_on := false
var blasts := 0                # counted for the tests
var _shake := 0.0

func build(p_world: World) -> void:
	world = p_world
	torch = SpotLight3D.new()
	torch.light_color = Color(1.0, 0.95, 0.82)
	torch.light_energy = 20.0
	torch.spot_range = 32.0
	torch.spot_angle = 27.0
	torch.spot_angle_attenuation = 1.6
	torch.shadow_enabled = true
	torch.visible = false
	world.player.head.add_child(torch)
	torch.position = Vector3(0.22, -0.18, -0.25)

## Text key of what a left click does with this item ("" = nothing here).
static func verb(id: String) -> String:
	match id:
		"flashlight": return "use.verb_torch"
		"trash_bag": return "use.verb_bag"
		"trash_grabber": return "use.verb_grab"
	var d := Game.db.item(id)
	if d.has("blast"):
		return "use.verb_fuse"
	return "use.verb_grow" if Game.session.grow.job_of(id) != "" else ""

func _unhandled_input(event: InputEvent) -> void:
	if world == null or not world.player.input_enabled or not event.is_action_pressed("flashlight"):
		return
	if Game.session.player_inv.count("flashlight") <= 0:
		Sfx.play(self, "error")
		Game.session.toast.emit(Loc.t("toast.no_torch"))
		return
	toggle_torch()

func toggle_torch() -> void:
	torch_on = not torch_on
	Sfx.play(self, "click", 1.4)

## Left click. True when the item in the hand did something.
func trigger() -> bool:
	var s := Game.session
	var slot := world.player.hotbar_index
	var st := s.player_inv.get_slot(slot)
	if st == null or world.placement.active or world.melee._down or verb(st.id) == "":
		return false
	match st.id:
		"flashlight":
			toggle_torch()
			return true
		"trash_bag":
			return _collect(BAG_REACH, -1.0, 99) > 0
		"trash_grabber":
			return _collect(GRAB_REACH, 0.8, 1) > 0
	if s.db.item(st.id).has("blast"):
		light_fuse(slot)
		return true
	var f := world.player.focused
	var key := String(f.get_meta("place_key", "")) if f != null and is_instance_valid(f) else ""
	if s.grow.is_place(key):
		return bool(world.placement.homes.work(key, st.id)["ok"])
	s.toast.emit(Loc.t("toast.grow_where"))
	return false

# ------------------------------------------------------------------ litter
func _collect(reach: float, min_dot: float, most: int) -> int:
	var s := Game.session
	var p := world.player
	var fwd := -p.global_basis.z
	var near: Array = []
	for e in world.south.litter_items:
		var n: Node3D = e[1]
		if not n.visible:
			continue
		var to := n.global_position - p.global_position
		to.y = 0.0
		if to.length() <= reach and (to.length() < 0.6 or fwd.dot(to.normalized()) >= min_dot):
			near.append([to.length(), e])
	near.sort_custom(func(a: Array, b: Array) -> bool: return a[0] < b[0])
	var got := 0
	for x in near.slice(0, most):
		var r := s.pick_litter(String(x[1][0]))
		if not r["ok"]:
			s.toast.emit(Loc.t(String(r["err"])))
			break
		got += 1
		_fly(x[1][1])
	if got > 0:
		Sfx.play(self, "whoosh")
		s.toast.emit(Loc.t("toast.trash", {"n": got, "all": s.player_inv.count("litter")}))
	else:
		Sfx.play(self, "error")
		if near.is_empty():
			s.toast.emit(Loc.t("toast.no_trash"))
	return got

## The piece hops into your hands.
func _fly(it: Interactable) -> void:
	it.visible = false
	it.collision_layer = 0
	var m := ItemModels.build(world, "litter")
	m.global_position = it.global_position
	var tw := m.create_tween()
	tw.tween_property(m, "global_position", world.player.global_position + Vector3(0, 1.1, 0), 0.3).set_ease(Tween.EASE_IN).set_trans(Tween.TRANS_QUAD)
	tw.parallel().tween_property(m, "scale", Vector3.ONE * 0.2, 0.3)
	tw.tween_callback(m.queue_free)

# ------------------------------------------------------------------ boom
func light_fuse(slot: int) -> void:
	var r := Game.session.combat.light_fuse(slot)
	if not r["ok"]:
		return
	var p := world.player
	var from := p.head.global_position - p.camera.global_basis.z * 0.6
	var dir := -p.global_basis.z
	var q := PhysicsRayQueryParameters3D.create(from, from + dir * THROW, 1, [p.get_rid()])
	var hit := get_world_3d().direct_space_state.intersect_ray(q)
	var far := THROW if hit.is_empty() else maxf(0.3, from.distance_to(hit["position"]) - 0.4)
	var to := Vector3(from.x, p.global_position.y + 0.02, from.z) + dir * far
	var m := ItemModels.build(world, String(r["id"]))
	m.global_position = from
	var spark := OmniLight3D.new()
	spark.light_color = Color(1.0, 0.7, 0.3)
	spark.omni_range = 3.0
	spark.position.y = 0.4
	m.add_child(spark)
	Sfx.play(self, "lighter")
	var fuse := float(r["blast"]["fuse"])
	var tw := m.create_tween()
	tw.tween_method(func(k: float) -> void:
		m.global_position = from.lerp(to, k) + Vector3(0, sin(k * PI) * 0.9, 0)
		m.rotation.x = -k * TAU, 0.0, 1.0, 0.55)
	for i in int(maxf(1.0, (fuse - 0.55) / 0.4)):
		tw.tween_callback(func() -> void:
			Sfx.play(self, "click", 1.3 + i * 0.12)
			spark.light_energy = 2.5)
		tw.tween_property(spark, "light_energy", 0.3, 0.2)
		tw.parallel().tween_property(m, "scale", Vector3.ONE * (1.0 + 0.05 * (i % 2)), 0.2)
		tw.tween_interval(0.2)
	tw.tween_callback(func() -> void:
		var at := m.global_position
		m.queue_free()
		explode(String(r["id"]), r["blast"], at))

func explode(id: String, b: Dictionary, at: Vector3) -> void:
	blasts += 1
	var s := Game.session
	var radius := float(b["radius"])
	var witness := world.street_life.witness_at(at)
	Sfx.play(self, "boom", 1.1)
	Sfx.play(self, "shot", 0.5)
	_boom_look(at, radius)
	var hit: Array = []
	for e: Array in world.melee.people():
		var n: Node3D = e[0]
		var d := n.global_position.distance_to(at)
		if d <= radius:
			hit.append([e, d])
		elif d < radius * 4.0 and not String(e[1]) in ["warden", "mugger"] and not Brawler.busy(n):
			Brawler.attach(n, String(e[1]), world.melee).flee()
	s.combat.on_blast(id, witness)
	for h in hit:
		var e: Array = h[0]
		var br := Brawler.attach(e[0], String(e[1]), world.melee)
		var ko := br.take_hit(float(b["damage"]) * (1.0 - 0.6 * float(h[1]) / radius), at, 2.4)
		if ko:
			world.melee.pop_word((e[0] as Node3D).global_position + Vector3(0, 1.9, 0), "K.O.!", true)
		s.guns.on_hit(String(e[1]), ko, witness, String(e[2]))
	var me := world.player.global_position.distance_to(at)
	if me < radius:
		world.melee.player_hit(float(b["damage"]) * 0.6 * (1.0 - 0.7 * me / radius), at)
	_shake = clampf(1.6 - me / (radius * 5.0), 0.0, 1.0)
	for i in world.boulders.nodes.keys():
		if (world.boulders.nodes[i] as Node3D).global_position.distance_to(at) < radius:
			world.boulders.crack(i)

func _boom_look(at: Vector3, radius: float) -> void:
	world.melee.pop_word(at + Vector3(0, 1.6, 0), "KAWUMM!", true)
	# comic lumps of fire that fly apart, turn to smoke and rise
	for k in 34:
		var core := k < 6
		var dir := Vector3(randf_range(-1, 1), randf_range(0.05, 1.1), randf_range(-1, 1)).normalized()
		var ball := MeshInstance3D.new()
		ball.mesh = ItemModels._sph(1.0)
		var mat := StandardMaterial3D.new()
		mat.roughness = 1.0
		mat.albedo_color = [Color(1.0, 0.78, 0.25), Color(1.0, 0.5, 0.12), Color(0.95, 0.28, 0.08)][k % 3]
		mat.emission_enabled = true
		mat.emission = Color(1.0, 0.93, 0.65) if core else mat.albedo_color
		mat.emission_energy_multiplier = 2.2 if core else 0.9
		ball.material_override = mat
		ball.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		world.add_child(ball)
		ball.global_position = at + Vector3(0, 0.4, 0)
		ball.scale = Vector3.ONE * 0.05
		var far := dir * radius * (0.08 if core else randf_range(0.16, 0.42))
		var big := radius * (0.17 if core else randf_range(0.05, 0.1))
		var smoke := Color(0.2, 0.19, 0.19).lightened(randf() * 0.25)
		var t0 := randf_range(0.16, 0.28)
		var tw := ball.create_tween()
		tw.tween_property(ball, "global_position", at + Vector3(0, 0.4, 0) + far, t0).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_CUBIC)
		tw.parallel().tween_property(ball, "scale", Vector3.ONE * big, t0).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_BACK)
		tw.tween_property(mat, "emission_energy_multiplier", 0.0, randf_range(0.2, 0.45))
		tw.parallel().tween_property(mat, "albedo_color", smoke, 0.3)
		tw.tween_property(ball, "scale", Vector3.ZERO, randf_range(0.7, 1.4)).set_ease(Tween.EASE_IN)
		tw.parallel().tween_property(ball, "global_position", at + far * 1.25 + Vector3(0, radius * 0.4, 0), 1.4)
		tw.tween_callback(ball.queue_free)
	var l := OmniLight3D.new()
	l.light_color = Color(1.0, 0.65, 0.3)
	l.light_energy = 14.0
	l.omni_range = radius * 4.0
	world.add_child(l)
	l.global_position = at + Vector3(0, 1.2, 0)
	var lt := l.create_tween()
	lt.tween_property(l, "light_energy", 0.0, 0.7)
	lt.tween_callback(l.queue_free)
	for k in 6:
		var a := k * TAU / 6.0
		world.hand_use.puff_at(at + Vector3(cos(a), 0.5, sin(a)) * radius * 0.2, Vector3(cos(a), 1.2, sin(a)) * 1.4, [Color(0.25, 0.24, 0.24, 0.5), Color(0.5, 0.46, 0.42, 0.45)][k % 2], 16, 2.6)
	world.boulders._chips(at + Vector3(0, 0.3, 0))
	# scorch mark
	var q := PhysicsRayQueryParameters3D.create(at + Vector3(0, 0.3, 0), at + Vector3(0, -4, 0), 1)
	var ground := world.get_world_3d().direct_space_state.intersect_ray(q)
	var foot: Vector3 = ground.get("position", at)
	var sc := Geo.cylinder(world, radius * 0.35, 0.012, foot + Vector3(0, 0.008, 0), Color(0.05, 0.045, 0.04))
	var st := sc.create_tween()
	st.tween_interval(40.0)
	st.tween_callback(sc.queue_free)

func _process(delta: float) -> void:
	if world == null or Game.session == null:
		return
	torch.visible = torch_on and Game.session.player_inv.count("flashlight") > 0
	if _shake > 0.0:
		_shake = maxf(0.0, _shake - delta * 1.8)
		world.player.camera.h_offset = randf_range(-1, 1) * 0.12 * _shake
		world.player.camera.v_offset = randf_range(-1, 1) * 0.12 * _shake
