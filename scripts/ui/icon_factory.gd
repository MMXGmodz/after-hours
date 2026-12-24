class_name IconFactory
extends Node
## Renders ItemModels into small textures once, in an off-screen SubViewport,
## and caches them. While an icon is pending (or when running headless) the
## UI draws a coloured fallback tile instead, so nothing ever waits on it.

signal icon_ready(id: String)

const SIZE := 128
static var cache: Dictionary = {}
static var _instance: IconFactory

var _vp: SubViewport
var _stage: Node3D
var _queue: Array = []
var _busy := ""
var _frames := 0

static func get_icon(id: String) -> Texture2D:
	if cache.has(id):
		return cache[id]
	# something is about to show this one: it goes ahead of the warm-up
	if _instance != null and _instance._busy != id:
		_instance._queue.erase(id)
		_instance._queue.push_front(id)
	return null

static func instance() -> IconFactory:
	return _instance

func _ready() -> void:
	_instance = self
	process_mode = Node.PROCESS_MODE_ALWAYS
	if DisplayServer.get_name() == "headless":
		return
	_vp = SubViewport.new()
	_vp.size = Vector2i(SIZE, SIZE)
	_vp.transparent_bg = true
	_vp.own_world_3d = true
	_vp.render_target_update_mode = SubViewport.UPDATE_DISABLED
	add_child(_vp)
	var env := Environment.new()
	env.background_mode = Environment.BG_CLEAR_COLOR
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.75, 0.75, 0.8)
	env.ambient_light_energy = 0.7
	env.glow_enabled = true
	env.glow_intensity = 0.6
	var we := WorldEnvironment.new()
	we.environment = env
	_vp.add_child(we)
	var sun := DirectionalLight3D.new()
	sun.rotation = Vector3(-0.9, 0.6, 0)
	sun.light_energy = 1.3
	_vp.add_child(sun)
	var cam := Camera3D.new()
	cam.projection = Camera3D.PROJECTION_ORTHOGONAL
	cam.size = 0.5
	cam.position = Vector3(0.42, 0.42, 0.42)
	_vp.add_child(cam)
	cam.look_at(Vector3(0, 0.13, 0), Vector3.UP)
	_stage = Node3D.new()
	_vp.add_child(_stage)

func _process(_d: float) -> void:
	if _vp == null:
		return
	if _busy != "":
		_frames += 1
		if _frames >= 2:
			var img := _vp.get_texture().get_image()
			cache[_busy] = ImageTexture.create_from_image(img)
			var done := _busy
			_busy = ""
			for c in _stage.get_children():
				c.queue_free()
			icon_ready.emit(done)
		return
	if _queue.is_empty():
		return
	_busy = String(_queue.pop_front())
	ItemModels.build(_stage, _busy)
	_frames = 0
	_vp.render_target_update_mode = SubViewport.UPDATE_ONCE

## Pre-render every item and station so menus open with icons in place.
func warm_up(ids: Array) -> void:
	for id in ids:
		if not cache.has(String(id)) and not (String(id) in _queue):
			_queue.append(String(id))

func _exit_tree() -> void:
	if _instance == self:
		_instance = null
