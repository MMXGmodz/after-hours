class_name Preview3D
extends SubViewportContainer
## Small lit 3D stage for menus. Drag to turn, else it turns slowly.

var stage: Node3D
var cam: Camera3D
var auto_turn := 0.4
var _drag := false

func _init(px: Vector2 = Vector2(320, 420), cam_pos: Vector3 = Vector3(0, 1.25, 3.0), look: Vector3 = Vector3(0, 0.98, 0), fov: float = 40.0) -> void:
	custom_minimum_size = px
	stretch = true
	var vp := SubViewport.new()
	vp.own_world_3d = true
	vp.transparent_bg = true
	vp.msaa_3d = Viewport.MSAA_4X
	add_child(vp)
	var env := Environment.new()
	env.background_mode = Environment.BG_CLEAR_COLOR
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.8, 0.82, 0.9)
	env.ambient_light_energy = 0.6
	env.glow_enabled = true
	env.glow_intensity = 0.4
	var we := WorldEnvironment.new()
	we.environment = env
	vp.add_child(we)
	for e in [[Vector3(-0.7, 0.6, 0), 1.2, Color(1.0, 0.96, 0.9)], [Vector3(-0.3, 2.7, 0), 0.5, Color(0.6, 0.75, 1.0)]]:
		var l := DirectionalLight3D.new()
		l.rotation = e[0]
		l.light_energy = e[1]
		l.light_color = e[2]
		vp.add_child(l)
	cam = Camera3D.new()
	cam.fov = fov
	vp.add_child(cam)
	cam.look_at_from_position(cam_pos, look, Vector3.UP)
	stage = Node3D.new()
	vp.add_child(stage)

func reset() -> void:
	for c in stage.get_children():
		stage.remove_child(c)
		c.queue_free()

func _process(delta: float) -> void:
	if not _drag:
		stage.rotation.y += delta * auto_turn

func _gui_input(ev: InputEvent) -> void:
	if ev is InputEventMouseButton and (ev as InputEventMouseButton).button_index == MOUSE_BUTTON_LEFT:
		_drag = (ev as InputEventMouseButton).pressed
	elif ev is InputEventMouseMotion and _drag:
		stage.rotation.y += (ev as InputEventMouseMotion).relative.x * 0.012
