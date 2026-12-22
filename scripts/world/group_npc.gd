class_name GroupNPC
extends Interactable
## A member of a street group (business people, Static Choir, bikers,
## hippies). Hangs around its zone during its hours, or dances at a party.
## Talk to them (E) to open the offer window.

var gid: String = ""
var party: String = ""          # set for party guests: they dance at `home`
var nav: NavGraph
var rng := RandomNumberGenerator.new()
var home: Vector3
var radius: float = 3.0
var street: bool = false
var speed: float = 1.2
var body: Node3D
var path: PackedVector3Array = PackedVector3Array()
var pause: float = 0.0
var cooldown_until: int = -1    # game minute until which they won't buy again
var _t := 0.0
var _offset := 0.0

func build(p_gid: String, seed_value: int, p_home: Vector3, p_radius: float) -> void:
	gid = p_gid
	rng.seed = seed_value
	home = p_home
	radius = p_radius
	var g: Dictionary = Game.db.groups[gid]
	street = bool(g.get("street", false))
	var sp: Array = g.get("speed", [1.0, 1.4])
	speed = rng.randf_range(float(sp[0]), float(sp[1]))
	_offset = rng.randf() * TAU
	setup_shape(Vector3(0.7, 1.9, 0.7))
	(get_child(0) as CollisionShape3D).position.y = 0.95
	body = Character.build(self, look_for(gid, rng))
	prompt_key = "prompt.talk_group"
	prompt_args = {"group": Loc.t(String(g["name_key"]))}
	global_position = _random_point()

## A look from the group's palette (data/groups.json "looks").
static func look_for(p_gid: String, r: RandomNumberGenerator) -> Dictionary:
	var g: Dictionary = Game.db.groups[p_gid]
	var lk: Dictionary = Character.random_look(r)
	var pal: Dictionary = g.get("looks", {})
	for k in pal:
		var v: Variant = pal[k]
		if v is Array:
			var arr: Array = v
			if k == "height":
				lk[k] = r.randf_range(float(arr[0]), float(arr[1]))
			else:
				lk[k] = arr[r.randi_range(0, arr.size() - 1)]
		elif v is float or v is int:
			if r.randf() < float(v):
				lk[k] = true
		else:
			lk[k] = v
	return lk

func _random_point() -> Vector3:
	if street and nav != null:
		return nav.random_sidewalk_point(rng)
	var a := rng.randf() * TAU
	var d := sqrt(rng.randf()) * radius
	return home + Vector3(cos(a) * d, 0, sin(a) * d)

func is_out() -> bool:
	if party != "":
		return party in Game.session.street.active_parties()
	return Game.session.street.group_out(gid)

func _physics_process(delta: float) -> void:
	if Game.session == null:
		return
	if Brawler.busy(self):
		return
	var out := is_out()
	if visible != out:
		visible = out
		collision_layer = (1 | 2) if out else 0
	if not out:
		return
	_t += delta
	if _bench_step(delta):
		return
	if party != "":
		Character.dance(body, _t, _offset)
		return
	if path.is_empty():
		pause -= delta
		Character.animate(body, false, _t)
		if pause <= 0.0:
			var to := _random_point()
			if street and nav != null:
				path = nav.path_between(global_position, to)
			else:
				path = PackedVector3Array([to])
			pause = rng.randf_range(2.0, 7.0)
		return
	path = Walker.follow(self, path, speed, delta)
	Character.animate(body, not path.is_empty(), _t)

# ------------------------------------------------------------------ bench
## After a strong mix: walk to the nearest free bench and sit a while.
var sit_left := 0.0
var _bench := -1
var _seated := false
var _bench_path := PackedVector3Array()

func go_sit(seconds: float = 35.0) -> void:
	var w := get_tree().get_first_node_in_group("world") as World
	if w == null:
		return
	var b := w.claim_bench(self, global_position)
	if b < 0:
		return
	_bench = b
	_seated = false
	sit_left = seconds
	var target: Vector3 = World.BENCHES[b] + Vector3(0, 0, 0.05)
	_bench_path = PackedVector3Array()
	if nav != null and Vector2(target.x - global_position.x, target.z - global_position.z).length() > 4.0:
		_bench_path = nav.path_between(global_position, target)
	_bench_path.append(target)

## Returns true while the bench takes over movement.
func _bench_step(delta: float) -> bool:
	if sit_left <= 0.0:
		return false
	var w := get_tree().get_first_node_in_group("world") as World
	var target: Vector3 = World.BENCHES[_bench] + Vector3(0, 0, 0.05)
	if not _seated:
		_bench_path = Walker.follow(self, _bench_path, 1.6, delta)
		Character.animate(body, true, sit_left)
		sit_left -= delta * 0.2
		if _bench_path.is_empty():
			global_position = target
			_seated = true
			rotation = Vector3.ZERO
			Character.sit(body, true)
	else:
		sit_left -= delta
	if sit_left <= 0.0:
		Character.sit(body, false)
		_seated = false
		if w != null:
			w.release_bench(self)
		_bench = -1
		_after_bench()
	return true

func _after_bench() -> void:
	path = PackedVector3Array()
	pause = 1.0

func prompt() -> String:
	if Game.session.clock.total_minutes < cooldown_until:
		return Loc.t("prompt.group_busy", prompt_args)
	return super()

func interact(_player: Node) -> void:
	if Game.session.clock.total_minutes < cooldown_until:
		Character.say(self, Loc.t("say.busy"))
		return
	var ui := get_tree().get_first_node_in_group("ui_root") as UIRoot
	if ui != null:
		ui.open_offer(self)

## Called by the offer window after it closes with a result.
func react(sold: bool, item_id: String) -> void:
	var s := Game.session
	path = PackedVector3Array()
	pause = 4.0
	if sold:
		Character.say(self, Loc.t("say.thanks.%d" % rng.randi_range(0, 4)))
		if item_id != "":
			Character.consume(self, item_id)
		cooldown_until = s.clock.total_minutes + 6 * 60
	else:
		Character.say(self, Loc.t("say.no.%d" % rng.randi_range(0, 3)), 3.0, Color(1.0, 0.7, 0.6))
		cooldown_until = s.clock.total_minutes + 2 * 60
