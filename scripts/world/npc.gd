class_name CustomerNPC
extends Interactable
## Customer body. Walks between its home door and its meeting spot depending
## on its active hours. Delivering happens by interacting at the spot.

var customer_id: String = ""
var home_pos: Vector3
var spot_pos: Vector3
var target: Vector3
var speed: float = 1.6
var name_label: Label3D
var color: Color = Color(0.8, 0.6, 0.3)

func build() -> void:
	setup_shape(Vector3(0.7, 1.8, 0.7))
	(get_child(0) as CollisionShape3D).position.y = 0.9
	var body := MeshInstance3D.new()
	var cap := CapsuleMesh.new()
	cap.radius = 0.3
	cap.height = 1.7
	body.mesh = cap
	body.position.y = 0.85
	body.material_override = Geo.mat(color, 0.15)
	add_child(body)
	var headm := MeshInstance3D.new()
	var sm := SphereMesh.new()
	sm.radius = 0.2
	sm.height = 0.4
	headm.mesh = sm
	headm.position.y = 1.82
	headm.material_override = Geo.mat(Color(0.85, 0.7, 0.6))
	add_child(headm)
	name_label = Geo.label(self, String(Game.db.customers[customer_id]["name"]), Vector3(0, 2.25, 0), 48, Color(0.9, 1, 1), true)
	global_position = home_pos
	target = home_pos

func should_be_out() -> bool:
	var s := Game.session
	var d: Dictionary = Game.db.customers[customer_id]
	var c: CustomerState = s.customers[customer_id]
	if not c.unlocked:
		return false
	# Show up for an accepted deal even outside normal hours.
	for x in s.deals:
		if x.customer == customer_id and x.status == Deal.Status.ACCEPTED:
			return true
	return GameClock.hour_in_range(s.clock.hour(), int(d["active_from"]), int(d["active_to"]))

func _physics_process(delta: float) -> void:
	if Game.session == null:
		return
	target = spot_pos if should_be_out() else home_pos
	var to := target - global_position
	to.y = 0
	if to.length() > 0.15:
		var step := to.normalized() * speed * delta
		if step.length() > to.length():
			step = to
		global_position += step
		look_at(global_position + to.normalized(), Vector3.UP)
	visible = global_position.distance_to(home_pos) > 0.5 or target != home_pos
	collision_layer = (1 | 2) if visible else 0

func at_spot() -> bool:
	return global_position.distance_to(spot_pos) < 1.0

func prompt() -> String:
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
	if x == null:
		s.toast.emit(Loc.t("npc.%s.idle" % customer_id))
		return
	if not at_spot():
		s.toast.emit(Loc.t("err.not_at_spot"))
		return
	var r := s.deliver(x.id)
	if r["ok"]:
		Sfx.play(self, "cash")
		s.toast.emit(Loc.t("toast.sold", {"money": r["paid"]}))
	else:
		Sfx.play(self, "error")
		s.toast.emit(Loc.t(String(r["err"]), {"qty": x.qty, "grade": Loc.t(DataDB.quality_grade(x.min_quality))}))
