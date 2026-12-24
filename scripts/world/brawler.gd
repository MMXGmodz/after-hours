class_name Brawler
extends Node
## Takes over a person while they fight, flee or lie knocked out. Attached
## to any walking person on their first hit; the owner skips its own
## movement while busy() is true. Numbers come from Combat.FOES.

enum { CALM, FLEE, FIGHT, STUN, KO }

var host: Node3D
var kind := "passer"
var melee: Node
var hp := 35.0
var state := CALM
var body: Node3D
var _path := PackedVector3Array()
var _left := 0.0          # seconds left in flee / stun / fight without contact
var _after := CALM        # what follows the stun
var _hit_cd := 0.0
var _punch := 0.0
var _repath := 0.0
var _t := 0.0
var _wake_at := 0
var _loot: Interactable
var _stars: Node3D

static func of(p_host: Node3D) -> Brawler:
	return p_host.get_meta("brawler") if p_host.has_meta("brawler") else null

static func busy(p_host: Node3D) -> bool:
	return p_host.has_meta("brawler") and (p_host.get_meta("brawler") as Brawler).state != CALM

static func attach(p_host: Node3D, p_kind: String, p_melee: Node) -> Brawler:
	var b := of(p_host)
	if b != null:
		return b
	b = Brawler.new()
	b.host = p_host
	b.kind = p_kind
	b.melee = p_melee
	b.hp = float(Combat.foe(p_kind)["hp"])
	b.body = p_host.get_node_or_null("Body") as Node3D
	p_host.set_meta("brawler", b)
	p_host.add_child(b)
	return b

func brave() -> bool:
	return bool(Combat.foe(kind)["brave"])

# ------------------------------------------------------------------ orders
func fight() -> void:
	if state == KO or state == FIGHT:
		return
	_stand_up()
	state = FIGHT
	_left = 14.0
	_hit_cd = 0.6
	Character.say(host, Loc.t("say.fight.%d" % randi_range(0, 3)), 2.0, Color(1.0, 0.6, 0.5))

func flee() -> void:
	if state == KO or state == FLEE:
		return
	_stand_up()
	state = FLEE
	_left = randf_range(9.0, 14.0)
	_path = PackedVector3Array()
	Character.say(host, Loc.t("say.flee.%d" % randi_range(0, 3)), 2.0, Color(1.0, 0.85, 0.6))

## A blow landed. Returns true when it knocked them out.
func take_hit(dmg: float, from: Vector3, push: float) -> bool:
	if state == KO:
		return false
	_stand_up()
	hp -= dmg
	var d := host.global_position - from
	d.y = 0.0
	d = d.normalized() if d.length() > 0.05 else Vector3.FORWARD
	_shove(d * push)
	if hp <= 0.0:
		_knock_out(d)
		return true
	_after = FIGHT if brave() else FLEE
	state = STUN
	_left = 0.35 if brave() and kind != "warden" else (1.1 if kind == "warden" else 0.3)
	_path = PackedVector3Array()
	return false

## Call the fight off (you got arrested or knocked out).
func calm() -> void:
	if state == KO:
		return
	state = CALM
	Character.pose(body, 0.0, 0.0)
	if "path" in host:
		host.set("path", PackedVector3Array())

# ------------------------------------------------------------------ update
func _shove(off: Vector3) -> void:
	var a := host.global_position + Vector3(0, 0.6, 0)
	var q := PhysicsRayQueryParameters3D.create(a, a + off + off.normalized() * 0.35, 1)
	if host is CollisionObject3D:
		q.exclude = [(host as CollisionObject3D).get_rid()]
	if host.get_world_3d().direct_space_state.intersect_ray(q).is_empty():
		host.global_position += off

## Get off a bench first.
func _stand_up() -> void:
	if "sit_left" in host and float(host.get("sit_left")) > 0.0:
		Character.sit(body, false)
		host.set("sit_left", 0.0)
		host.set("_seated", false)
		host.set("_bench", -1)
		(melee.get("world") as World).release_bench(host)

func _knock_out(dir: Vector3) -> void:
	state = KO
	_wake_at = Game.session.clock.total_minutes + Combat.KO_MINUTES
	host.look_at(host.global_position - dir, Vector3.UP)
	Character.pose(body, 0.12, 0.5)
	var tw := create_tween()
	tw.tween_property(body, "rotation:x", PI / 2, 0.4).set_trans(Tween.TRANS_BOUNCE).set_ease(Tween.EASE_OUT)
	tw.parallel().tween_property(body, "position", Vector3(0, 0.2, 0), 0.3)
	if host is CollisionObject3D:
		(host as CollisionObject3D).collision_layer = 0
	_stars = Node3D.new()
	_stars.position = Vector3(0, 0.75, 1.6)
	host.add_child(_stars)
	for k in 3:
		var a := TAU * k / 3.0
		Geo.label(_stars, "★", Vector3(cos(a) * 0.32, 0, sin(a) * 0.32), 40, Color(1.0, 0.85, 0.2), true)
	var got := Game.session.combat.loot(kind)
	if int(got["cash"]) > 0 or String(got["item"]) != "":
		_loot = Interactable.new()
		_loot.prompt_key = "prompt.loot"
		host.add_child(_loot)
		_loot.setup_shape(Vector3(0.9, 0.7, 1.9))
		_loot.position = Vector3(0, 0.3, 0.8)
		_loot.collision_layer = 2
		_loot.action_cb = func(_p: Node) -> void: _take_loot(got)

func _take_loot(got: Dictionary) -> void:
	var s := Game.session
	if int(got["cash"]) > 0:
		s.wallet.earn(int(got["cash"]), "found", "", s.clock.day(), s.clock.minute_of_day())
	var item := String(got["item"])
	if item != "" and s.player_inv.space_for(item) > 0:
		s.player_inv.add(item, 1)
	else:
		item = ""
	s.toast.emit(Loc.t("toast.loot", {"cash": int(got["cash"])}) + (", " + s.db.item_name(item) if item != "" else ""))
	Sfx.play(self, "cash")
	_loot.queue_free()
	_loot = null

func _wake_up() -> void:
	hp = float(Combat.foe(kind)["hp"])
	body.rotation = Vector3.ZERO
	body.position = Vector3.ZERO
	for n in [_stars, _loot]:
		if n != null and is_instance_valid(n):
			n.queue_free()
	_stars = null
	_loot = null
	if host is CollisionObject3D:
		(host as CollisionObject3D).collision_layer = 3
	state = CALM
	if kind != "warden":
		flee()

func _physics_process(delta: float) -> void:
	if state == CALM or Game.session == null or not is_instance_valid(host):
		return
	_t += delta
	match state:
		KO:
			if _stars != null:
				_stars.rotation.y += delta * 3.0
			if Game.session.clock.total_minutes >= _wake_at:
				_wake_up()
		STUN:
			_left -= delta
			body.rotation.x = 0.22 * maxf(0.0, _left)
			if _left <= 0.0:
				body.rotation.x = 0.0
				state = CALM
				if kind == "warden":
					return
				if _after == FIGHT:
					fight()
				else:
					flee()
		FLEE:
			_flee_step(delta)
		FIGHT:
			_fight_step(delta)

func _player() -> Player:
	return (melee.get("world") as World).player

func _flee_step(delta: float) -> void:
	_left -= delta
	var nav: NavGraph = host.get("nav")
	if _path.is_empty() and nav != null:
		# of a few random corners take the one furthest from the player
		var rng := RandomNumberGenerator.new()
		rng.randomize()
		var best := Vector3.ZERO
		var far := -1.0
		for k in 6:
			var p := nav.random_sidewalk_point(rng)
			var away := p.distance_to(_player().global_position) - p.distance_to(host.global_position) * 0.7
			if k == 0 or away > far:
				far = away
				best = p
		_path = nav.path_between(host.global_position, best)
	_path = Walker.follow(host, _path, 5.2, delta)
	Character.animate(body, true, _t * 1.7)
	if _left <= 0.0:
		calm()

func _fight_step(delta: float) -> void:
	var p := _player()
	var to := p.global_position - host.global_position
	to.y = 0.0
	var d := to.length()
	_hit_cd -= delta
	_left = 14.0 if d < 4.0 else _left - delta
	if _left <= 0.0 or d > 30.0 or p.ride == "car" or (melee.get("world") as World).street_life.player_hidden():
		calm()
		return
	if _punch > 0.0:
		_punch -= delta
	if d > 1.25:
		var nav: NavGraph = host.get("nav")
		_repath -= delta
		if d > 7.0 and nav != null and _repath <= 0.0:
			_repath = 1.0
			_path = nav.path_between(host.global_position, p.global_position)
		elif d <= 7.0 or _path.is_empty():
			_path = PackedVector3Array([p.global_position - to.normalized() * 1.1])
		_path = Walker.follow(host, _path, 4.4, delta)
	else:
		host.look_at(host.global_position + to.normalized(), Vector3.UP)
		if _hit_cd <= 0.0:
			var f := Combat.foe(kind)
			_hit_cd = float(f["pause"]) * randf_range(0.85, 1.2)
			_punch = 0.3
			melee.call("player_hit", float(f["damage"]) * randf_range(0.8, 1.2), host.global_position)
	# guard up, the right arm shoots forward on a punch
	var arm := 1.1 + (0.6 if _punch > 0.0 else 0.0)
	Character.animate(body, d > 1.4, _t * 1.4, arm)
