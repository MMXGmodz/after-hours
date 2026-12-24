class_name Player
extends CharacterBody3D
## First-person controller (keyboard/mouse + gamepad) with interaction raycast.

signal focus_changed(target: Interactable)

const WALK := 4.2
const SPRINT := 7.0
const CROUCH := 2.0
const JUMP := 4.6
const GRAVITY := 13.0

var camera: Camera3D
var ray: RayCast3D
var head: Node3D
var focused: Interactable
var input_enabled: bool = true
var hotbar_index: int = 0
var _step_t: float = 0.0
## "" on foot, or a vehicle id from data/vehicles.json ("car" = driving).
var ride: String = ""
var ride_speed: float = 0.0
var _ride_mesh: Node3D
var _shape: CollisionShape3D
var _capsule: CapsuleShape3D
var _car_box: BoxShape3D
var _car_v: float = 0.0
## Third-person view (V): the camera sits on a spring arm behind the head
## and the player's own body is shown.
var third_person := false
var arm: SpringArm3D
var body: Node3D
var _body_t := 0.0
var _trail: Array = []       # [MeshInstance3D, age]
var _trail_t := 0.0
const TRAIL_LIFE := 1.4

signal car_exit_requested

func _ready() -> void:
	_shape = CollisionShape3D.new()
	_capsule = CapsuleShape3D.new()
	_capsule.radius = 0.35
	_capsule.height = 1.75
	_shape.shape = _capsule
	_shape.position.y = 0.875
	add_child(_shape)
	_car_box = BoxShape3D.new()
	_car_box.size = Vector3(1.8, 1.4, 4.0)
	head = Node3D.new()
	head.position.y = 1.6
	add_child(head)
	camera = Camera3D.new()
	camera.fov = float(Game.settings.get("fov", 75.0))
	camera.current = true
	camera.near = 0.05
	arm = SpringArm3D.new()
	arm.spring_length = 0.0
	arm.margin = 0.2
	arm.collision_mask = 1
	arm.add_excluded_object(get_rid())
	head.add_child(arm)
	arm.add_child(camera)
	ray = RayCast3D.new()
	ray.target_position = Vector3(0, 0, -2.6)
	ray.collision_mask = 2
	head.add_child(ray)
	body = Node3D.new()
	add_child(body)
	Character.build(body, {"skin": "#c99a72", "shirt": "#2f3b52", "pants": "#22232a", "hair": "#2a1a10", "hair_style": "short", "jacket": "#4a2f6b", "height": 1.78, "lids": 0.15})
	body.visible = false
	Game.settings_changed.connect(func() -> void: camera.fov = float(Game.settings.get("fov", 75.0)))

func set_input_enabled(v: bool) -> void:
	input_enabled = v
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED if v else Input.MOUSE_MODE_VISIBLE

func _unhandled_input(event: InputEvent) -> void:
	if not input_enabled:
		return
	if event is InputEventMouseMotion and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
		var sens := float(Game.settings.get("mouse_sens", 0.12)) * 0.01
		var inv := -1.0 if bool(Game.settings.get("invert_y", false)) else 1.0
		if ride == "car":
			# in the car the mouse only turns your head; A/D steer
			head.rotation.y = clampf(head.rotation.y - event.relative.x * sens, -1.7, 1.7)
			head.rotation.x = clampf(head.rotation.x - event.relative.y * sens * inv, -0.6, 0.5)
		else:
			rotate_y(-event.relative.x * sens)
			head.rotate_x(-event.relative.y * sens * inv)
			head.rotation.x = clampf(head.rotation.x, -1.45, 1.45)
	elif event is InputEventMouseButton and event.pressed:
		if event.button_index == MOUSE_BUTTON_WHEEL_DOWN:
			select_hotbar(hotbar_index + 1)
		elif event.button_index == MOUSE_BUTTON_WHEEL_UP:
			select_hotbar(hotbar_index - 1)
	if event.is_action_pressed("hotbar_next"):
		select_hotbar(hotbar_index + 1)
	elif event.is_action_pressed("hotbar_prev"):
		select_hotbar(hotbar_index - 1)
	for i in 9:
		if event.is_action_pressed("hotbar_%d" % (i + 1)):
			select_hotbar(i)
	if event.is_action_pressed("camera"):
		set_third_person(not third_person)
		Game.session.toast.emit(Loc.t("toast.camera_third" if third_person else "toast.camera_first"))
		get_viewport().set_input_as_handled()
		return
	if event.is_action_pressed("vehicle"):
		get_viewport().set_input_as_handled()
		if ride == "car":
			car_exit_requested.emit()
		else:
			toggle_ride()
		return
	if event.is_action_pressed("interact") and focused != null and ride != "car":
		focused.interact(self)
		get_viewport().set_input_as_handled()

## Switch between first and third person.
func set_third_person(on: bool) -> void:
	third_person = on
	arm.spring_length = 3.6 if on else 0.0
	arm.position = Vector3(0.3, 0.7, 0) if on else Vector3.ZERO
	arm.rotation.x = -0.34 if on else 0.0
	_update_body_visible()

func _update_body_visible() -> void:
	body.visible = third_person and ride != "car"
	body.position.y = 0.12 if ride != "" else 0.0

func select_hotbar(i: int) -> void:
	hotbar_index = wrapi(i, 0, 9)

# ------------------------------------------------------------------ vehicles
## Hop on the fastest owned skateboard / e-scooter, or step off again.
func toggle_ride() -> void:
	var s := Game.session
	if ride != "":
		_set_ride("")
		return
	var vid := s.best_ride()
	if vid == "":
		s.toast.emit(Loc.t("toast.no_ride"))
		return
	_set_ride(vid)
	s.toast.emit(Loc.t("toast.ride_on", {"name": Loc.t(String(Game.db.vehicles[vid]["name_key"]))}))

func _set_ride(vid: String) -> void:
	ride = vid
	ride_speed = float(Game.db.vehicles[vid]["speed"]) if vid != "" else 0.0
	if vid == "car":
		ride_speed = Game.session.car_speed()
	if _ride_mesh != null:
		_ride_mesh.queue_free()
		_ride_mesh = null
	_car_v = 0.0
	if body != null:
		_update_body_visible()
	if vid == "":
		_shape.shape = _capsule
		_shape.position.y = 0.875
		head.position = Vector3(0, 1.6, 0)
		head.rotation.y = 0.0
		return
	_ride_mesh = Node3D.new()
	add_child(_ride_mesh)
	var m := ItemModels.build(_ride_mesh, "van" if vid == "car" and Game.session.vehicles.has("van") else vid)
	if vid == "car":
		m.scale = Vector3.ONE * 10.0
		_shape.shape = _car_box
		_shape.position.y = 0.75
		head.position = Vector3(-0.38, 1.15, 0.15)
		head.rotation.x = 0.0
	else:
		m.scale = Vector3.ONE * (2.0 if vid == "skateboard" else 3.0)
		head.position = Vector3(0, 1.75, 0)

func enter_car(pos: Vector3, yaw: float) -> void:
	global_position = pos + Vector3(0, 0.05, 0)
	rotation.y = yaw
	_set_ride("car")
	Game.session.toast.emit(Loc.t("toast.ride_on", {"name": Loc.t("vehicle.car")}))

## Leave the car; returns false when both doors are blocked.
func exit_car() -> bool:
	var car_pos := global_position
	var yaw := rotation.y
	_set_ride("")
	for side in [-1.0, 1.0]:
		var off: Vector3 = transform.basis.x * side * 1.7
		if not test_move(Transform3D(transform.basis, car_pos), off):
			global_position = car_pos + off
			return true
	_set_ride("car")
	global_position = car_pos
	rotation.y = yaw
	return false

func _drive(delta: float) -> void:
	if not is_on_floor():
		velocity.y -= GRAVITY * delta
	var throttle := 0.0
	var steer := 0.0
	if input_enabled:
		throttle = Input.get_axis("move_back", "move_forward")
		steer = Input.get_axis("move_right", "move_left")
		var look := Vector2(Input.get_axis("look_left", "look_right"), Input.get_axis("look_up", "look_down"))
		if look.length() > 0.05:
			head.rotate_x(-look.y * 2.0 * delta)
			head.rotation.x = clampf(head.rotation.x, -0.6, 0.5)
	var top := ride_speed * (1.0 if throttle >= 0.0 else 0.4)
	_car_v = move_toward(_car_v, throttle * top, (9.0 if absf(throttle) > 0.0 else 6.0) * delta)
	if absf(_car_v) > 0.3:
		rotate_y(steer * 1.7 * delta * clampf(_car_v / 6.0, -1.0, 1.0))
	var fwd := -transform.basis.z
	velocity.x = fwd.x * _car_v
	velocity.z = fwd.z * _car_v
	move_and_slide()
	if get_slide_collision_count() > 0 and absf(_car_v) > 2.0:
		_car_v *= 0.5

func _physics_process(delta: float) -> void:
	if ride == "car":
		_drive(delta)
		_update_focus()
		return
	if not is_on_floor():
		velocity.y -= GRAVITY * delta
	var dir := Vector3.ZERO
	var speed := WALK
	if input_enabled:
		var look := Vector2(Input.get_axis("look_left", "look_right"), Input.get_axis("look_up", "look_down"))
		if look.length() > 0.05:
			var ps := float(Game.settings.get("pad_sens", 2.6)) * delta
			var inv := -1.0 if bool(Game.settings.get("invert_y", false)) else 1.0
			rotate_y(-look.x * ps)
			head.rotate_x(-look.y * ps * inv)
			head.rotation.x = clampf(head.rotation.x, -1.45, 1.45)
		var mv := Input.get_vector("move_left", "move_right", "move_forward", "move_back")
		dir = (transform.basis * Vector3(mv.x, 0, mv.y))
		if dir.length() > 1.0:
			dir = dir.normalized()
		if ride != "":
			speed = ride_speed
		elif Input.is_action_pressed("sprint"):
			speed = SPRINT
		elif Input.is_action_pressed("crouch"):
			speed = CROUCH
		if Input.is_action_just_pressed("jump") and is_on_floor():
			velocity.y = JUMP
	var stand := 1.75 if ride != "" else 1.6
	head.position.y = lerpf(head.position.y, 1.05 if (input_enabled and ride == "" and Input.is_action_pressed("crouch")) else stand, 10 * delta)
	var acc := 4.0 if ride != "" else 12.0
	velocity.x = lerpf(velocity.x, dir.x * speed, acc * delta)
	velocity.z = lerpf(velocity.z, dir.z * speed, acc * delta)
	if _ride_mesh != null and Vector2(velocity.x, velocity.z).length() > 0.5:
		# board points where you roll, not where you look
		var vel_dir := Vector3(velocity.x, 0, velocity.z).normalized()
		_ride_mesh.global_rotation.y = atan2(-vel_dir.x, -vel_dir.z)
	move_and_slide()
	var flat := Vector2(velocity.x, velocity.z).length()
	if body.visible:
		_body_t += delta
		Character.animate(body.get_child(0), ride == "" and flat > 0.6, _body_t)
	_update_trail(delta, flat)
	if ride == "" and is_on_floor() and Vector2(velocity.x, velocity.z).length() > 1.0:
		_step_t += delta * Vector2(velocity.x, velocity.z).length()
		if _step_t > 2.2:
			_step_t = 0.0
			Sfx.play(self, "step", randf_range(0.8, 1.2))
	_update_focus()

## Boards and scooters leave a short glowing trail behind their wheels.
func _update_trail(delta: float, flat: float) -> void:
	for i in range(_trail.size() - 1, -1, -1):
		var e: Array = _trail[i]
		e[1] = float(e[1]) + delta
		var m: MeshInstance3D = e[0]
		var k := 1.0 - float(e[1]) / TRAIL_LIFE
		if k <= 0.0:
			m.queue_free()
			_trail.remove_at(i)
			continue
		(m.material_override as StandardMaterial3D).albedo_color.a = 0.55 * k
		m.scale = Vector3(k, 1, 1)
	if ride == "" or ride == "car" or flat < 2.0 or not is_on_floor():
		return
	_trail_t += delta
	if _trail_t < 0.04:
		return
	_trail_t = 0.0
	var dir := Vector3(velocity.x, 0, velocity.z).normalized()
	var side := Vector3(-dir.z, 0, dir.x)
	var col := Color(0.4, 0.9, 1.0) if ride == "escooter" else Color(1.0, 0.45, 0.85)
	for sx in [-0.14, 0.14]:
		var m := MeshInstance3D.new()
		var bm := BoxMesh.new()
		bm.size = Vector3(0.07, 0.01, 0.32)
		m.mesh = bm
		var mat := StandardMaterial3D.new()
		mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		mat.albedo_color = Color(col.r, col.g, col.b, 0.55)
		mat.emission_enabled = true
		mat.emission = col
		mat.emission_energy_multiplier = 1.5
		m.material_override = mat
		m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		get_parent().add_child(m)
		m.global_position = global_position + side * sx - dir * 0.5 + Vector3(0, 0.03, 0)
		m.global_rotation.y = atan2(-dir.x, -dir.z)
		_trail.append([m, 0.0])

func _update_focus() -> void:
	var t: Interactable = null
	if input_enabled and ride != "car" and ray.is_colliding():
		var c := ray.get_collider()
		if c is Interactable:
			t = c
	if t != focused:
		focused = t
		focus_changed.emit(t)

func save_state() -> Dictionary:
	return {"pos": [global_position.x, global_position.y, global_position.z], "yaw": rotation.y, "third": third_person}

func load_state(d: Dictionary) -> void:
	var p: Array = d.get("pos", [])
	if p.size() == 3:
		global_position = Vector3(p[0], p[1], p[2])
	rotation.y = float(d.get("yaw", rotation.y))
	if bool(d.get("third", false)):
		set_third_person(true)
