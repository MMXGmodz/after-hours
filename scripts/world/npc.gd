class_name CustomerNPC
extends Interactable
## Customer body. Follows its daily schedule (GameSession.customer_place)
## along the sidewalk graph. Delivering happens by interacting at the spot.

var customer_id: String = ""
var nav: NavGraph
var home_pos: Vector3
var spot_pos: Vector3
var place: String = ""
var path: PackedVector3Array = PackedVector3Array()
var speed: float = 2.4
var name_label: Label3D
var color: Color = Color(0.8, 0.6, 0.3)
var body: Node3D
var _t := 0.0

func build() -> void:
	setup_shape(Vector3(0.7, 1.8, 0.7))
	(get_child(0) as CollisionShape3D).position.y = 0.9
	body = Character.build(self, Game.db.customers[customer_id].get("look", {"shirt": color}))
	name_label = Geo.label(self, String(Game.db.customers[customer_id]["name"]), Vector3(0, 2.3, 0), 34, Color(0.9, 1, 1), true)
	place = Game.session.customer_place(customer_id)
	global_position = nav.place_pos(place) if nav.has_place(place) else home_pos

## Teleport to where the schedule says (after loading or sleeping).
func snap_to_schedule() -> void:
	place = Game.session.customer_place(customer_id)
	if nav.has_place(place):
		global_position = nav.place_pos(place)
	path = PackedVector3Array()

func _physics_process(delta: float) -> void:
	if Game.session == null:
		return
	if Brawler.busy(self):
		return
	var c: CustomerState = Game.session.customers[customer_id]
	if _bench_step(delta):
		visible = true
		collision_layer = 1 | 2
		return
	var want := Game.session.customer_place(customer_id)
	if want != place:
		place = want
		path = nav.path_to_place(global_position, place)
	path = Walker.follow(self, path, speed * maxf(1.0, Game.session.clock.minutes_per_second), delta)
	_t += delta
	Character.animate(body, not path.is_empty(), _t)
	var at_home := path.is_empty() and global_position.distance_to(home_pos) < 0.6
	visible = (c.unlocked or Game.session.approachable(customer_id)) and not at_home
	collision_layer = (1 | 2) if visible else 0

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
	path = nav.path_to_place(global_position, place) if nav.has_place(place) else PackedVector3Array()

func at_spot() -> bool:
	return global_position.distance_to(spot_pos) < 1.0

func prompt() -> String:
	if Game.session.approachable(customer_id):
		return Loc.t("prompt.sample", {"name": Game.session.contact_name(customer_id)})
	var x := _accepted_deal()
	if x != null:
		return Loc.t("prompt.deliver", {"qty": x.qty, "name": Game.session.contact_name(customer_id)})
	return Loc.t("prompt.talk", {"name": Game.session.contact_name(customer_id)})

func _accepted_deal() -> Deal:
	for x in Game.session.deals:
		if x.customer == customer_id and x.status == Deal.Status.ACCEPTED:
			return x
	return null

func interact(player: Node) -> void:
	var x := _accepted_deal()
	var s := Game.session
	if s.approachable(customer_id):
		var u := get_tree().get_first_node_in_group("ui_root") as UIRoot
		if u != null:
			u.open_stranger(self, customer_id)
		return
	if x == null:
		s.toast.emit(Loc.t("npc.%s.idle" % customer_id))
		return
	if not at_spot():
		s.toast.emit(Loc.t("err.not_at_spot"))
		return
	if s.police.deals_blocked():
		Sfx.play(self, "error")
		s.toast.emit(Loc.t("err.too_hot"))
		return
	var ui := get_tree().get_first_node_in_group("ui_root") as UIRoot
	if ui != null:
		ui.open_complete_deal(self, x)
