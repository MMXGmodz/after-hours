class_name HeadView
extends SubViewportContainer
## Live 3D head of a person in a menu: it blinks, looks at you, sways a
## little and can be turned with the mouse.

var _stage: Node3D
var _body: Node3D
var _t := randf() * 5.0
var _drag := false
var _turn := 0.0

func _init(look: Dictionary, px: Vector2) -> void:
	custom_minimum_size = px
	stretch = true
	var vp := SubViewport.new()
	vp.own_world_3d = true
	vp.msaa_3d = Viewport.MSAA_4X
	add_child(vp)
	PortraitFactory.light_studio(vp)
	var cam := Camera3D.new()
	cam.fov = 29.0
	vp.add_child(cam)
	cam.look_at_from_position(Vector3(0.18, 1.83, -2.0), Vector3(0, 1.79, 0), Vector3.UP)
	_stage = Node3D.new()
	vp.add_child(_stage)
	var lk := look.duplicate()
	lk["height"] = 1.75
	_body = Character.build(_stage, lk)

func _process(delta: float) -> void:
	_t += delta
	if not _drag:
		_turn = lerpf(_turn, 0.0, minf(1.0, delta * 1.5))
	_stage.rotation.y = _turn + sin(_t * 0.6) * 0.16
	_body.position.y = sin(_t * 1.6) * 0.004
	Character.alive(_body, _t)

func _gui_input(ev: InputEvent) -> void:
	if ev is InputEventMouseButton and (ev as InputEventMouseButton).button_index == MOUSE_BUTTON_LEFT:
		_drag = (ev as InputEventMouseButton).pressed
	elif ev is InputEventMouseMotion and _drag:
		_turn += (ev as InputEventMouseMotion).relative.x * 0.012
