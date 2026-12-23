class_name Melee
extends Node3D
## Close combat in the world: shows the weapon in your hand, swings it,
## finds who is hit, lets people flee, join in or call the Wardens, and
## handles your own knock-out. Rules and numbers: Combat.

const WORDS := ["BONK!", "ZACK!", "WUMM!", "KLONK!", "PAFF!", "BÄM!"]
const WORDS_BY := {"w_bottle": "KLIRR!", "w_tennis": "PLOPP!", "w_knuckles": "PUNCH!", "w_golf": "FORE!"}

var world: World
var hand: Node3D            # weapon in first person
var weapon_id := ""
var _cd := 0.0
var _swing := 0.0           # seconds left of the running swing
var _len := 0.3
var _landed := true
var _side := 1.0
var _look_t := 0.0
var _fade: ColorRect
var _hurt: ColorRect
var _down := false

func build(p_world: World) -> void:
	world = p_world
	hand = Node3D.new()
	world.player.camera.add_child(hand)
	var layer := CanvasLayer.new()
	layer.layer = 5
	add_child(layer)
	_hurt = ColorRect.new()
	_hurt.color = Color(0.8, 0.05, 0.05, 0.0)
	_fade = ColorRect.new()
	_fade.color = Color(0, 0, 0, 0.0)
	for r in [_hurt, _fade]:
		(r as ColorRect).set_anchors_preset(Control.PRESET_FULL_RECT)
		(r as ColorRect).mouse_filter = Control.MOUSE_FILTER_IGNORE
		layer.add_child(r)
	Game.session.combat.knocked_out.connect(_on_knocked_out)

## Everyone who can be hit: [node, kind, customer id].
func people() -> Array:
	var out: Array = []
	var sl := world.street_life
	for g in sl.groups:
		out.append([g, (g as GroupNPC).gid, ""])
	for pid in sl.parties:
		for g in sl.parties[pid]["guests"]:
			out.append([g, (g as GroupNPC).gid, ""])
	for p in world.passersby:
		out.append([p, "passer", ""])
	for cid in world.npcs:
		out.append([world.npcs[cid], "customer", cid])
	for o in sl.officers:
		out.append([o, "warden", ""])
	for m in get_tree().get_nodes_in_group("muggers"):
		out.append([m, "mugger", ""])
	return out.filter(func(e: Array) -> bool: return (e[0] as Node3D).is_visible_in_tree())

# ------------------------------------------------------------------ your side
func ready_to_swing() -> bool:
	var p := world.player
	return weapon_id != "" and _cd <= 0.0 and not _down and p.input_enabled and p.ride == "" and not world.placement.active

func swing() -> bool:
	if not ready_to_swing():
		return false
	var w := Game.session.combat.weapon(weapon_id)
	_cd = float(w["cooldown"])
	_len = minf(0.34, _cd * 0.7)
	_swing = _len
	_landed = false
	_side = -_side
	Sfx.play(self, "whoosh", 1.35 - 0.25 * float(w["reach"]))
	return true

func _process(delta: float) -> void:
	var s := Game.session
	if s == null:
		return
	_cd = maxf(0.0, _cd - delta)
	_hurt.color.a = move_toward(_hurt.color.a, 0.0, delta * 0.9)
	var p := world.player
	var st := s.player_inv.get_slot(p.hotbar_index)
	var id := st.id if st != null and not s.combat.weapon(st.id).is_empty() and p.ride == "" else ""
	var gun := st != null and GunModels.has(st.id)
	if id != weapon_id:
		weapon_id = id
		for c in hand.get_children():
			hand.remove_child(c)
			c.queue_free()
		if id != "":
			WeaponModels.build(hand, id)
			Character.fist(hand, Game.session.wardrobe.look())
			for m in hand.find_children("*", "MeshInstance3D", true, false):
				(m as MeshInstance3D).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		if p.body.get_child_count() > 0 and not gun:
			Character.hold(p.body.get_child(0), id)
	hand.visible = not p.third_person and p.input_enabled
	_swing = maxf(0.0, _swing - delta)
	var k := 1.0 - _swing / _len if _swing > 0.0 else 0.0
	_pose_hand(k)
	if not _landed and k > 0.38 or not _landed and _swing <= 0.0:
		_landed = true
		_strike()
	if not gun:
		p.arm_pose = 0.0 if weapon_id == "" else (0.55 if _swing <= 0.0 else lerpf(2.5, 0.3, smoothstep(0.1, 0.7, k)))
	_look_t -= delta
	if _look_t <= 0.0:
		_look_t = 0.4
		_check_grudge()

## Wind up a little, sweep across, ease back.
func _pose_hand(k: float) -> void:
	var rest := Transform3D(Basis.from_euler(Vector3(-0.55, 0.25, -0.22)), Vector3(0.34, -0.34, -0.62))
	if k <= 0.0:
		var bob := sin(Time.get_ticks_msec() * 0.002) * 0.006
		hand.transform = hand.transform.interpolate_with(rest.translated(Vector3(0, bob, 0)), 0.25)
		return
	var stab := weapon_id in ["w_knife", "w_bottle", "w_knuckles", "scissors"]
	var a := smoothstep(0.12, 0.6, k)
	if stab:
		var reach := sin(k * PI) * 0.42
		hand.transform = Transform3D(Basis.from_euler(Vector3(-1.25, 0.15, 0)), Vector3(0.2 * _side + 0.06, -0.22, -0.5 - reach))
	else:
		hand.transform = Transform3D(Basis.from_euler(Vector3(lerpf(0.35, -1.5, a), 0, lerpf(-0.9, 1.0, a) * _side)), Vector3(lerpf(0.42, -0.3, a) * _side, lerpf(-0.12, -0.36, a), -0.66))

func _strike() -> void:
	if weapon_id == "":
		return
	var s := Game.session
	var p := world.player
	var w := s.combat.weapon(weapon_id)
	var reach := float(w["reach"]) + 0.45
	var fwd := -p.global_transform.basis.z
	if weapon_id == "pickaxe" and world.boulders.strike(p.global_position, fwd, reach):
		return
	var hits: Array = []
	for e in people():
		var n: Node3D = e[0]
		var b := Brawler.of(n)
		if b != null and b.state == Brawler.KO:
			continue
		var to := n.global_position - p.global_position
		if absf(to.y) > 1.4:
			continue
		to.y = 0.0
		var d := to.length()
		if d > reach or (d > 0.4 and fwd.dot(to / d) < 0.6) or not _clear(n):
			continue
		hits.append([d, e])
	if hits.is_empty():
		return
	hits.sort_custom(func(a: Array, b: Array) -> bool: return a[0] < b[0])
	# long weapons sweep through two people
	for h in hits.slice(0, 2 if float(w["reach"]) >= 1.6 else 1):
		_hit(h[1])
	if s.combat.wear_out(p.hotbar_index):
		Sfx.play(self, "glass")

func _clear(n: Node3D) -> bool:
	var p := world.player
	var q := PhysicsRayQueryParameters3D.create(p.global_position + Vector3(0, 1.2, 0), n.global_position + Vector3(0, 1.2, 0), 1)
	q.exclude = [p.get_rid()]
	var r := get_world_3d().direct_space_state.intersect_ray(q)
	return r.is_empty() or r["collider"] == n or r["collider"] is CustomerNPC or r["collider"] is GroupNPC

func _hit(e: Array) -> void:
	var s := Game.session
	var n: Node3D = e[0]
	var kind := String(e[1])
	var witness := world.street_life.witness_at(n.global_position)
	var b := Brawler.attach(n, kind, self)
	var dmg := s.combat.roll_damage(weapon_id)
	var ko := b.take_hit(dmg, world.player.global_position, float(s.combat.weapon(weapon_id)["push"]) * (1.6 if b.hp <= 0.0 else 0.8))
	Sfx.play(self, "hit", randf_range(0.85, 1.15))
	var word: String = "K.O.!" if ko else String(WORDS_BY.get(weapon_id, "")) if WORDS_BY.has(weapon_id) and randf() < 0.5 else String(WORDS[randi_range(0, WORDS.size() - 1)])
	pop_word(n.global_position + Vector3(randf_range(-0.2, 0.2), 1.9, 0), word, ko)
	s.combat.on_attack(kind, ko, witness, String(e[2]))
	_bystanders(n, kind)

## Friends join in, everybody else runs.
func _bystanders(victim: Node3D, kind: String) -> void:
	for e in people():
		var n: Node3D = e[0]
		if n == victim or n.global_position.distance_to(victim.global_position) > 11.0 or String(e[1]) == "warden":
			continue
		var brave := bool(Combat.foe(String(e[1]))["brave"])
		if brave and String(e[1]) == kind:
			Brawler.attach(n, String(e[1]), self).fight()
		elif not brave:
			Brawler.attach(n, String(e[1]), self).flee()

func _check_grudge() -> void:
	var s := Game.session
	if not s.combat.gang_angry() or _down or world.player.ride == "car" or not world.player.input_enabled:
		return
	for g in world.street_life.groups:
		var n: GroupNPC = g
		if n.gid == "gang" and n.visible and n.global_position.distance_to(world.player.global_position) < 8.0 and not Brawler.busy(n):
			Brawler.attach(n, "gang", self).fight()

## Comic word that jumps out of the hit.
func pop_word(pos: Vector3, text: String, big: bool = false) -> void:
	var l := Geo.label(world, text, pos, 110 if big else 80, [Color(1.0, 0.85, 0.15), Color(1.0, 0.4, 0.2), Color(0.3, 0.95, 1.0)][randi_range(0, 2)], true)
	l.no_depth_test = true
	l.outline_size = 26
	l.outline_modulate = Color(0.08, 0.02, 0.1)
	l.scale = Vector3.ONE * 0.3
	l.rotation.z = randf_range(-0.3, 0.3)
	var tw := l.create_tween()
	tw.tween_property(l, "scale", Vector3.ONE, 0.12).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.tween_property(l, "position:y", pos.y + 0.6, 0.6)
	tw.parallel().tween_property(l, "modulate:a", 0.0, 0.6)
	tw.parallel().tween_property(l, "outline_modulate:a", 0.0, 0.6)
	tw.tween_callback(l.queue_free)

# ------------------------------------------------------------------ their side
func player_hit(dmg: float, from: Vector3) -> void:
	if _down:
		return
	var p := world.player
	_hurt.color.a = 0.4
	Sfx.play(self, "hit", 0.7)
	var d := p.global_position - from
	d.y = 0.0
	p.velocity += d.normalized() * 3.5
	Game.session.combat.hurt(dmg)

func calm_all() -> void:
	for e in people():
		var b := Brawler.of(e[0])
		if b != null:
			b.calm()

## Lights out: you wake up at home a few hours later.
func _on_knocked_out(lost: int) -> void:
	if _down:
		return
	_down = true
	if world.ui.is_open():
		world.ui.current.close()
	var p := world.player
	p.set_input_enabled(false)
	pop_word(p.global_position - p.global_transform.basis.z * 1.5 + Vector3(0, 1.6, 0), "K.O.!", true)
	var tw := create_tween()
	tw.tween_property(p.head, "position:y", 0.35, 0.5).set_trans(Tween.TRANS_BOUNCE).set_ease(Tween.EASE_OUT)
	tw.parallel().tween_property(_fade, "color:a", 1.0, 1.1)
	tw.tween_callback(func() -> void:
		calm_all()
		Game.session.advance_minutes(180)
		p.velocity = Vector3.ZERO
		p.global_position = World.ROOM + Vector3(0, 0.1, 1.5)
		p.head.position.y = 1.6
		for n in world.npcs.values():
			(n as CustomerNPC).snap_to_schedule()
		world.skies.snap())
	tw.tween_interval(0.5)
	tw.tween_property(_fade, "color:a", 0.0, 1.0)
	tw.tween_callback(func() -> void:
		_down = false
		p.set_input_enabled(not world.ui.is_open())
		Game.session.toast.emit(Loc.t("toast.knocked_out", {"lost": lost})))
