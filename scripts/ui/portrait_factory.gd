class_name PortraitFactory
extends Node
## Photographs people's real 3D heads for the phone: builds the Character in
## an off-screen SubViewport, takes a picture once and keeps it. Until a
## picture is ready (or without a renderer) portrait() draws a plain
## silhouette.

signal face_ready

const SIZE := 224
## Contacts that are not customers have no look in customers.json.
const SPECIAL := {
	"mara": {"skin": "#e2b48c", "hair": "#7a3fd0", "hair_style": "ponytail", "shirt": "#3a3440", "jacket": "#5a2f3a", "lids": 0.3, "mood": 0.5},
	"vex": {"skin": "#a27a5c", "hair": "#16161a", "hair_style": "beanie", "cap": "#4d5a35", "shirt": "#4d5a35", "jacket": "#24262b", "lids": 0.65, "beard": true, "beard_style": "goatee", "wrinkles": true, "mood": -0.6},
}
static var cache: Dictionary = {}
static var _instance: PortraitFactory

var _vp: SubViewport
var _stage: Node3D
var _back: StandardMaterial3D
var _queue: Array = []
var _busy: Array = []
var _frames := 0
var _mask: Image

static func instance() -> PortraitFactory:
	return _instance

## Look of a phone contact, or {} for senders without a face.
static func look_of(id: String) -> Dictionary:
	if SPECIAL.has(id):
		return SPECIAL[id]
	for table in [Game.db.customers, Game.db.dealers, Game.db.workers]:
		if table.has(id):
			return table[id].get("look", {})
	return {}

## Round picture of a person, or null while it is still being taken.
static func get_face(look: Dictionary) -> Texture2D:
	var key := hash(look)
	if cache.has(key):
		return cache[key]
	if _instance != null and _instance._vp != null and (_instance._busy.is_empty() or int(_instance._busy[0]) != key):
		_instance._queue = _instance._queue.filter(func(q: Array) -> bool: return int(q[0]) != key)
		_instance._queue.push_front([key, look])
	return null

## Draws the picture as a disc of radius r.
static func draw_face(ci: CanvasItem, p: Vector2, r: float, look: Dictionary) -> void:
	var t := get_face(look)
	if t != null:
		ci.draw_texture_rect(t, Rect2(p - Vector2(r, r), Vector2(r, r) * 2.0), false)
		return
	var dim := Color(0.3, 0.33, 0.4)
	ci.draw_circle(p, r, Color(0.13, 0.15, 0.2))
	ci.draw_circle(p + Vector2(0, -r * 0.16), r * 0.38, dim)
	var sh := PackedVector2Array()
	for i in 17:
		var a := lerpf(0.5, PI - 0.5, i / 16.0)
		sh.append(p + Vector2(cos(a), sin(a)) * (r - 1.0))
	ci.draw_colored_polygon(sh, dim)

## Ready-made control with a round picture; redraws itself when it is ready.
static func face_control(parent: Node, look: Dictionary, px: float) -> Control:
	var c := Control.new()
	c.custom_minimum_size = Vector2(px, px)
	c.mouse_filter = Control.MOUSE_FILTER_IGNORE
	c.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	c.draw.connect(func() -> void:
		var m := c.size / 2.0
		draw_face(c, m, px * 0.47, look)
		c.draw_arc(m, px * 0.47, 0, TAU, 48, Color(1, 1, 1, 0.25), 1.5, true))
	follow(c)
	parent.add_child(c)
	return c

## Redraw `c` whenever a new picture arrives.
static func follow(c: Control) -> void:
	if _instance != null:
		_instance.face_ready.connect(c.queue_redraw)

func _ready() -> void:
	_instance = self
	process_mode = Node.PROCESS_MODE_ALWAYS
	if DisplayServer.get_name() == "headless":
		return
	_vp = SubViewport.new()
	_vp.size = Vector2i(SIZE, SIZE)
	_vp.own_world_3d = true
	_vp.msaa_3d = Viewport.MSAA_4X
	_vp.render_target_update_mode = SubViewport.UPDATE_DISABLED
	add_child(_vp)
	light_studio(_vp)
	var cam := Camera3D.new()
	cam.fov = 21.5
	_vp.add_child(cam)
	cam.look_at_from_position(Vector3(0.5, 1.87, -2.0), Vector3(0, 1.8, 0), Vector3.UP)
	# painted backdrop, lighter in the middle
	var wall := MeshInstance3D.new()
	var q := QuadMesh.new()
	q.size = Vector2(3.4, 3.4)
	wall.mesh = q
	_back = StandardMaterial3D.new()
	_back.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	var g := GradientTexture2D.new()
	g.fill = GradientTexture2D.FILL_RADIAL
	g.fill_from = Vector2(0.5, 0.45)
	g.fill_to = Vector2(0.5, 0.78)
	g.gradient = Gradient.new()
	g.gradient.set_color(0, Color(1, 1, 1))
	g.gradient.set_color(1, Color(0.3, 0.3, 0.36))
	_back.albedo_texture = g
	wall.material_override = _back
	wall.position = Vector3(-0.45, 1.8, 1.8)
	wall.rotation.y = PI + 0.25
	_vp.add_child(wall)
	_stage = Node3D.new()
	_vp.add_child(_stage)
	_mask = Image.create(SIZE, SIZE, false, Image.FORMAT_RGBA8)
	for y in SIZE:
		for x in SIZE:
			var d := Vector2(x + 0.5 - SIZE / 2.0, y + 0.5 - SIZE / 2.0).length()
			_mask.set_pixel(x, y, Color(1, 1, 1, clampf(SIZE / 2.0 - d, 0.0, 1.0)))
	for id in SPECIAL.keys() + Game.db.customers.keys() + Game.db.dealers.keys() + Game.db.workers.keys():
		var lk := look_of(String(id))
		if not lk.is_empty() and not cache.has(hash(lk)):
			_queue.append([hash(lk), lk])

## Soft key light, cool fill and a rim from behind, for heads facing -Z.
static func light_studio(vp: Node) -> void:
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color(0.1, 0.11, 0.15)
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.72, 0.76, 0.9)
	env.ambient_light_energy = 0.42
	env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	env.tonemap_white = 2.0
	var we := WorldEnvironment.new()
	we.environment = env
	vp.add_child(we)
	for e in [[Vector3(-0.62, PI - 0.6, 0), 1.15, Color(1.0, 0.95, 0.87), true], [Vector3(-0.1, PI + 0.9, 0), 0.28, Color(0.65, 0.78, 1.0), false], [Vector3(-0.5, 0.7, 0), 0.9, Color(0.8, 0.87, 1.0), false]]:
		var l := DirectionalLight3D.new()
		l.rotation = e[0]
		l.light_energy = e[1]
		l.light_color = e[2]
		l.shadow_enabled = e[3]
		l.directional_shadow_max_distance = 5.0
		vp.add_child(l)

func _process(_d: float) -> void:
	if _vp == null:
		return
	if not _busy.is_empty():
		_frames += 1
		if _frames >= 2:
			var img := _vp.get_texture().get_image()
			img.convert(Image.FORMAT_RGBA8)
			var out := Image.create(SIZE, SIZE, false, Image.FORMAT_RGBA8)
			for y in SIZE:
				# only the edge of the disc needs its alpha per pixel
				var h := y + 0.5 - SIZE / 2.0
				var half := sqrt(maxf(0.0, SIZE * SIZE / 4.0 - h * h))
				var x0 := int(SIZE / 2.0 - half) + 2
				var x1 := SIZE - x0
				if x1 > x0:
					out.blit_rect(img, Rect2i(x0, y, x1 - x0, 1), Vector2i(x0, y))
				for x in [x0 - 3, x0 - 2, x0 - 1, x1, x1 + 1, x1 + 2]:
					if x >= 0 and x < SIZE:
						var c := img.get_pixel(x, y)
						c.a = _mask.get_pixel(x, y).a
						out.set_pixel(x, y, c)
			out.generate_mipmaps()
			cache[int(_busy[0])] = ImageTexture.create_from_image(out)
			_busy = []
			for c in _stage.get_children():
				c.queue_free()
			face_ready.emit()
		return
	if _queue.is_empty():
		return
	_busy = _queue.pop_front()
	var look: Dictionary = (_busy[1] as Dictionary).duplicate()
	look["height"] = 1.75
	look["gaze"] = 0.2
	Character.build(_stage, look)
	var shirt := Character.c(look.get("shirt"), Color(0.3, 0.4, 0.6))
	_back.albedo_color = Color.from_hsv(fposmod(shirt.h + 0.5, 1.0), 0.42, 0.62) if shirt.s > 0.15 else Color(0.36, 0.5, 0.6)
	_frames = 0
	_vp.render_target_update_mode = SubViewport.UPDATE_ONCE

func idle() -> bool:
	return _queue.is_empty() and _busy.is_empty()

func _exit_tree() -> void:
	if _instance == self:
		_instance = null
