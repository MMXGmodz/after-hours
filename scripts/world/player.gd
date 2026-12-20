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

func _ready() -> void:
	var cs := CollisionShape3D.new()
	var cap := CapsuleShape3D.new()
	cap.radius = 0.35
	cap.height = 1.75
	cs.shape = cap
	cs.position.y = 0.875
	add_child(cs)
	head = Node3D.new()
	head.position.y = 1.6
	add_child(head)
	camera = Camera3D.new()
	camera.fov = float(Game.settings.get("fov", 75.0))
	camera.current = true
	camera.near = 0.05
	head.add_child(camera)
	ray = RayCast3D.new()
	ray.target_position = Vector3(0, 0, -2.6)
	ray.collision_mask = 2
	camera.add_child(ray)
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
	if event.is_action_pressed("interact") and focused != null:
		focused.interact(self)
		get_viewport().set_input_as_handled()

func select_hotbar(i: int) -> void:
	hotbar_index = wrapi(i, 0, 9)

func _physics_process(delta: float) -> void:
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
		if Input.is_action_pressed("sprint"):
			speed = SPRINT
		if Input.is_action_pressed("crouch"):
			speed = CROUCH
		if Input.is_action_just_pressed("jump") and is_on_floor():
			velocity.y = JUMP
	head.position.y = lerpf(head.position.y, 1.05 if (input_enabled and Input.is_action_pressed("crouch")) else 1.6, 10 * delta)
	velocity.x = lerpf(velocity.x, dir.x * speed, 12 * delta)
	velocity.z = lerpf(velocity.z, dir.z * speed, 12 * delta)
	move_and_slide()
	if is_on_floor() and Vector2(velocity.x, velocity.z).length() > 1.0:
		_step_t += delta * Vector2(velocity.x, velocity.z).length()
		if _step_t > 2.2:
			_step_t = 0.0
			Sfx.play(self, "step", randf_range(0.8, 1.2))
	_update_focus()

func _update_focus() -> void:
	var t: Interactable = null
	if input_enabled and ray.is_colliding():
		var c := ray.get_collider()
		if c is Interactable:
			t = c
	if t != focused:
		focused = t
		focus_changed.emit(t)

func save_state() -> Dictionary:
	return {"pos": [global_position.x, global_position.y, global_position.z], "yaw": rotation.y}

func load_state(d: Dictionary) -> void:
	var p: Array = d.get("pos", [])
	if p.size() == 3:
		global_position = Vector3(p[0], p[1], p[2])
	rotation.y = float(d.get("yaw", rotation.y))
