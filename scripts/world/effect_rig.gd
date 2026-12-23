class_name EffectRig
extends Node3D
## Visible product effects described by short texts in data/effects.json
## ("visuals"): "kind:colour:more", for example "hat:crown:#ffcc33" or
## "orbit:star:#ffe680:7". One rig sits next to a body while effects last and
## puts everything back in undo(). Hats and things overhead stack.

const TOP := 2.12  # head top of a 1.75 m person

var body: Node3D
var head: Node3D
var _t := 0.0
var _undo: Array[Callable] = []
var _ticks: Array[Callable] = []
var _parts: Array = []      # the person's own meshes
var _skins: Array = []
var _hat_y := 0.0
var _over_y := 0.0
var _neck := 0.0
# movement of the whole body, added up every frame
var dy := 0.0
var dx := 0.0
var rx := 0.0
var ry := 0.0
var rz := 0.0
var _moves := false
var _base_y := 0.0
var _last_y := INF
var _start: Transform3D

static func start(fx: Node3D, parent: Node3D, p_body: Node3D, visuals: Array) -> void:
	var specs: Array = []
	for v: String in visuals:
		if handles(v):
			specs.append(v.split(":"))
	if specs.is_empty():
		return
	var r := EffectRig.new()
	r.name = "Rig"
	r.process_priority = 100  # after the walk cycle
	fx.add_child(r)
	r._setup(p_body, specs)

const KINDS := ["size", "head", "neck", "invisible", "skin", "tin", "metal", "glass", "lava", "outline", "makeover", "hair", "eyes", "nose", "ears", "hat", "bowl", "spikes",
	"tail", "wings", "cape", "shell", "fan", "orbit", "rise", "fall", "trail", "storm", "above", "float", "hop", "shiver", "sway", "nod", "spin", "flip", "twist", "groove", "glitch", "clones"]

static func handles(v: String) -> bool:
	return v.get_slice(":", 0) in KINDS

## Shape first, then surfaces, then things that are put on top.
func _setup(p_body: Node3D, specs: Array) -> void:
	body = p_body
	head = body.get_node_or_null("Head") as Node3D
	_start = body.transform
	_base_y = body.position.y
	if head == null:
		return
	for n in body.find_children("*", "MeshInstance3D", true, false):
		_parts.append(n)
		if String(n.get_meta("part", "")) == "skin":
			_skins.append(n)
	specs.sort_custom(func(a: PackedStringArray, b: PackedStringArray) -> bool:
		return KINDS.find(a[0]) < KINDS.find(b[0]))
	for s: PackedStringArray in specs:
		call("_fx_" + s[0], s)

func undo() -> void:
	for i in range(_undo.size() - 1, -1, -1):
		_undo[i].call()
	_undo.clear()
	_ticks.clear()
	if is_instance_valid(body) and _moves:
		body.rotation = _start.basis.get_euler()
		body.position = Vector3(_start.origin.x, _base_y if not bool(body.get_meta("sitting", false)) else -0.4, _start.origin.z)

func _process(delta: float) -> void:
	if not is_instance_valid(body):
		return
	_t += delta
	dy = 0.0
	dx = 0.0
	rx = 0.0
	ry = 0.0
	rz = 0.0
	for c in _ticks:
		c.call(_t)
	if not _moves:
		return
	# the walk cycle sets the height itself: only add to what it wrote
	if not is_equal_approx(body.position.y, _last_y):
		_base_y = body.position.y
	_last_y = _base_y + dy
	body.position.y = _last_y
	body.position.x = _start.origin.x + dx
	body.rotation = _start.basis.get_euler() + Vector3(rx, ry, rz)
	position.y = dy

# ------------------------------------------------------------------ helpers
static func _col(s: PackedStringArray, i: int, fallback: Color = Color.WHITE) -> Color:
	return Color(s[i]) if s.size() > i and s[i].begins_with("#") else fallback

static func _num(s: PackedStringArray, i: int, fallback: float) -> float:
	return float(s[i]) if s.size() > i else fallback

## A holder that disappears with the effect.
func _on(where: Node3D, pos: Vector3 = Vector3.ZERO) -> Node3D:
	var n := Node3D.new()
	n.position = pos
	where.add_child(n)
	if where != self:
		_undo.append(func() -> void:
			if is_instance_valid(n):
				n.free())
	return n

func _paint(meshes: Array, m: Material) -> void:
	for mi: MeshInstance3D in meshes:
		var old := mi.material_override
		mi.material_override = m
		_undo.append(func() -> void:
			if is_instance_valid(mi):
				mi.material_override = old)

func _eyes_off(n: Node) -> bool:
	return String(n.get_meta("part", "")) in ["eye", "pupil"]

func _add(parent: Node3D, mesh: Mesh, pos: Vector3, color: Color, glow: float = 0.0, scl: Vector3 = Vector3.ONE, rot: Vector3 = Vector3.ZERO) -> MeshInstance3D:
	return EffectShapes.add(parent, mesh, pos, color, glow, scl, rot)

func _top() -> float:
	return (TOP + _neck) * body.scale.y

func _light(parent: Node3D, pos: Vector3, color: Color, energy: float, reach: float) -> OmniLight3D:
	var l := OmniLight3D.new()
	l.light_color = color
	l.light_energy = energy
	l.omni_range = reach
	l.position = pos
	parent.add_child(l)
	return l

func _particles(parent: Node3D, kind: String, color: Color, pos: Vector3, box: Vector3, vel: Vector3, amount: int, life: float, px: float) -> CPUParticles3D:
	var p := CPUParticles3D.new()
	p.position = pos
	p.amount = amount
	p.lifetime = life
	p.preprocess = life
	p.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	p.emission_box_extents = box
	p.direction = vel.normalized()
	p.spread = 14.0
	p.initial_velocity_min = vel.length() * 0.75
	p.initial_velocity_max = vel.length() * 1.2
	p.gravity = Vector3.ZERO
	p.scale_amount_min = 0.65
	p.scale_amount_max = 1.2
	var m := EffectShapes.mat(color, 0.5).duplicate() as StandardMaterial3D
	match kind:
		"ball", "bubble":
			p.mesh = EffectShapes.ball(px)
			if kind == "bubble":
				m.albedo_color.a = 0.38
				m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
				m.roughness = 0.05
				m.rim_enabled = true
		"drop":
			p.mesh = EffectShapes.cone(px * 0.4, px * 4.0, px * 0.2)
		"cube", "confetti":
			var b := BoxMesh.new()
			b.size = Vector3.ONE * px if kind == "cube" else Vector3(px, px * 0.6, px * 0.12)
			p.mesh = b
		_:
			p.mesh = EffectShapes.cut(kind, px)
	if kind in ["heart", "star", "note", "zed"]:
		m.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
		m.billboard_keep_scale = true
	elif kind in ["leaf", "bill", "confetti"]:
		p.particle_flag_rotate_y = true
		p.angle_min = -180.0
		p.angle_max = 180.0
		p.angular_velocity_min = -160.0
		p.angular_velocity_max = 160.0
	if kind == "confetti":
		m.vertex_color_use_as_albedo = true
		m.emission_enabled = false
		var g := Gradient.new()
		g.interpolation_mode = Gradient.GRADIENT_INTERPOLATE_CONSTANT
		g.offsets = PackedFloat32Array([0.0, 0.2, 0.4, 0.6, 0.8])
		g.colors = PackedColorArray([Color("ff4a7a"), Color("ffd23a"), Color("4ad8ff"), Color("7aff6a"), Color("b07aff")])
		p.color_initial_ramp = g
	p.material_override = m
	var curve := Curve.new()
	curve.add_point(Vector2(0, 0.2))
	curve.add_point(Vector2(0.15, 1))
	curve.add_point(Vector2(0.8, 1))
	curve.add_point(Vector2(1, 0))
	p.scale_amount_curve = curve
	parent.add_child(p)
	return p

# -------------------------------------------------------------------- shape
func _fx_size(s: PackedStringArray) -> void:
	var old := body.scale
	body.scale = old * Vector3(_num(s, 1, 1.0), _num(s, 2, 1.0), _num(s, 3, 1.0))
	_undo.append(func() -> void:
		if is_instance_valid(body):
			body.scale = old)

func _fx_head(s: PackedStringArray) -> void:
	var old := head.scale
	var k := _num(s, 1, 1.4)
	head.scale = old * k
	head.position.y += (k - 1.0) * 0.2
	_undo.append(func() -> void:
		if is_instance_valid(head):
			head.scale = old
			head.position.y -= (k - 1.0) * 0.2)
	_neck += (k - 1.0) * 0.45

func _fx_neck(s: PackedStringArray) -> void:
	var k := _num(s, 1, 0.4)
	head.position.y += k
	_neck += k
	_undo.append(func() -> void:
		if is_instance_valid(head):
			head.position.y -= k)
	var c := _col(s, 2)
	var n := _on(body, Vector3(0, 1.49, 0.0))
	_add(n, EffectShapes.cone(0.068, k + 0.2, 0.06), Vector3(0, (k + 0.2) * 0.5, 0), c)
	for i in 14:
		var a := i * 2.4
		_add(n, EffectShapes.ball(0.026), Vector3(cos(a) * 0.052, 0.08 + (k + 0.02) * i / 14.0, sin(a) * 0.052), c.darkened(0.55), 0.0, Vector3(1, 1.2, 1))

func _fx_invisible(_s: PackedStringArray) -> void:
	for n: MeshInstance3D in _parts:
		if head.is_ancestor_of(n) or n in _skins:
			n.visible = false

# ----------------------------------------------------------------- surfaces
func _fx_skin(s: PackedStringArray) -> void:
	var m := Character.stuff("skin", _col(s, 1)).duplicate() as StandardMaterial3D
	_paint(_skins, m)

static func _metal(c: Color) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = c
	m.metallic = 0.75
	m.roughness = 0.2
	m.emission_enabled = true
	m.emission = c
	m.emission_energy_multiplier = 0.12
	m.rim_enabled = true
	m.rim = 0.6
	return m

func _fx_tin(s: PackedStringArray) -> void:
	_paint(_skins, _metal(_col(s, 1)))
	var n := _on(head)
	for i in 4:
		_add(n, EffectShapes.ball(0.017), Vector3([-0.17, 0.17][i % 2], [-0.07, 0.12][i / 2], -0.09), Color(0.35, 0.38, 0.42))

func _fx_metal(s: PackedStringArray) -> void:
	var m := _metal(_col(s, 1))
	_paint(_parts.filter(func(n: Node) -> bool: return not _eyes_off(n) and (n as MeshInstance3D).transparency == 0.0), m)

func _fx_glass(s: PackedStringArray) -> void:
	var m := StandardMaterial3D.new()
	m.albedo_color = Color(_col(s, 1), 0.32)
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.roughness = 0.04
	m.metallic_specular = 0.9
	m.rim_enabled = true
	m.rim = 1.0
	_paint(_skins, m)

static var _crust: NoiseTexture2D

func _fx_lava(s: PackedStringArray) -> void:
	if _crust == null:
		_crust = NoiseTexture2D.new()
		var f := FastNoiseLite.new()
		f.noise_type = FastNoiseLite.TYPE_CELLULAR
		f.cellular_return_type = FastNoiseLite.RETURN_DISTANCE2_SUB
		f.frequency = 0.035
		_crust.noise = f
		_crust.seamless = true
		var g := Gradient.new()
		g.offsets = PackedFloat32Array([0.0, 0.18, 0.4])
		g.colors = PackedColorArray([Color(1.0, 0.85, 0.35), Color(1.0, 0.3, 0.05), Color(0.0, 0.0, 0.0)])
		_crust.color_ramp = g
	var m := StandardMaterial3D.new()
	m.albedo_color = Color(0.16, 0.08, 0.07)
	m.roughness = 0.9
	m.emission_enabled = true
	m.emission = Color.BLACK
	m.emission_texture = _crust
	m.emission_operator = BaseMaterial3D.EMISSION_OP_ADD
	m.emission_energy_multiplier = 1.8
	m.uv1_triplanar = true
	m.uv1_scale = Vector3.ONE * 2.6
	_paint(_skins, m)
	var l := _light(self, Vector3(0, 1.4, -0.4), _col(s, 1), 0.8, 2.6)
	_ticks.append(func(t: float) -> void:
		l.light_energy = 0.7 + sin(t * 3.0) * 0.25
		m.emission_energy_multiplier = 1.7 + sin(t * 3.0) * 0.5)

func _fx_outline(s: PackedStringArray) -> void:
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.albedo_color = _col(s, 1)
	m.cull_mode = BaseMaterial3D.CULL_FRONT
	m.grow = true
	m.grow_amount = 0.02
	for n: MeshInstance3D in _parts:
		if _eyes_off(n) or bool(n.get_meta("eye_area", false)):
			continue
		n.material_overlay = m
		_undo.append(func() -> void:
			if is_instance_valid(n):
				n.material_overlay = null)

## Clothes that change colour every two seconds.
func _fx_makeover(_s: PackedStringArray) -> void:
	var mats: Array = []
	for n: MeshInstance3D in _parts:
		var m := n.material_override as StandardMaterial3D
		if m != null and String(n.get_meta("stuff", "")) in ["fabric", "denim", "plaid", "hair"]:
			var c := m.duplicate() as StandardMaterial3D
			_paint([n], c)
			mats.append([c, m.albedo_color])
	var puff := _particles(self, "star", Color(1.0, 0.75, 0.95), Vector3(0, 1.0, 0), Vector3(0.35, 0.7, 0.3), Vector3(0, 0.3, 0), 14, 0.9, 0.035)
	var state := {"n": -1}
	_ticks.append(func(t: float) -> void:
		puff.emitting = fmod(t, 2.0) < 0.5
		var step := int(t / 2.0)
		if step == state["n"]:
			return
		state["n"] = step
		for i in mats.size():
			var c: Color = mats[i][1]
			# parts that had the same colour keep matching each other
			var h := fposmod(float(hash(c.to_html())) * 0.000731 + step * 0.37, 1.0)
			(mats[i][0] as StandardMaterial3D).albedo_color = Color.from_hsv(h, 0.72, 0.95))

# --------------------------------------------------------------------- head
func _fx_hair(s: PackedStringArray) -> void:
	var c := _col(s, 1)
	var k := _num(s, 2, 1.0)
	var hairy := _parts.filter(func(n: Node) -> bool: return String(n.get_meta("stuff", "")) == "hair")
	_paint(hairy, Character.stuff("hair", c))
	var n := _on(head)
	var mat := Character.stuff("hair", c)
	var count := 34
	for i in count:
		var up := 1.0 - 0.98 * (i + 0.5) / count
		var ring := sqrt(1.0 - up * up)
		var dir := Vector3(cos(i * 2.4) * ring, up, sin(i * 2.4) * ring)
		if dir.z < -0.4 and dir.y < 0.62:
			continue
		var b := _add(n, EffectShapes.ball(0.062 * k), Vector3(0, 0.1, 0.02) + dir * (0.155 + 0.05 * k), c)
		b.material_override = mat

func _fx_eyes(s: PackedStringArray) -> void:
	var c := _col(s, 1)
	var m := EffectShapes.mat(c, 3.0)
	_paint(_parts.filter(func(n: Node) -> bool: return _eyes_off(n)), m)
	var n := _on(head)
	var beam := StandardMaterial3D.new()
	beam.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	beam.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	beam.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	beam.cull_mode = BaseMaterial3D.CULL_DISABLED
	beam.albedo_color = Color(c, 0.08)
	for sx: float in [-1.0, 1.0]:
		var b := _add(n, EffectShapes.cone(0.075, 0.6, 0.03), Vector3(sx * (CharMesh.EYE_X + 0.03), CharMesh.EYE_Y - 0.035, CharMesh.EYE_Z - 0.33), c, 0.0, Vector3.ONE, Vector3(PI / 2 - 0.12, 0, sx * 0.1))
		b.material_override = beam
		b.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var l := SpotLight3D.new()
	l.light_color = c
	l.light_energy = 3.0
	l.spot_range = 9.0
	l.spot_angle = 26.0
	l.position = Vector3(0, CharMesh.EYE_Y, -0.24)
	n.add_child(l)

func _fx_nose(s: PackedStringArray) -> void:
	var n := _on(head, Vector3(0, -0.012, -0.205))
	var c := _col(s, 2)
	if s[1] == "ball":
		_add(n, EffectShapes.ball(0.046), Vector3(0, 0, -0.02), c, 0.15)
		return
	var skin := c
	if not _skins.is_empty():
		var m := (_skins[0] as MeshInstance3D).material_override as StandardMaterial3D
		if m != null:
			skin = m.albedo_color
	var stick := Node3D.new()
	n.add_child(stick)
	_add(stick, EffectShapes.cone(0.03, 0.42, 0.017), Vector3(0, 0, -0.2), skin, 0.0, Vector3.ONE, Vector3(-PI / 2, 0, 0))
	_add(stick, EffectShapes.ball(0.022), Vector3(0, 0, -0.41), skin.lerp(Color(0.95, 0.4, 0.35), 0.5))
	_ticks.append(func(t: float) -> void:
		stick.scale.z = clampf(0.25 + t * 0.35, 0.25, 1.0) + sin(t * 2.0) * 0.04)

func _fx_ears(s: PackedStringArray) -> void:
	var k := _num(s, 1, 2.0)
	var skin := (_skins[0] as MeshInstance3D).material_override if not _skins.is_empty() else null
	for sx: float in [-1.0, 1.0]:
		var n := _on(head, Vector3(sx * 0.165, 0.02, 0.02))
		var e := _add(n, EffectShapes.ball(0.085 * k * 0.8), Vector3(sx * 0.105, 0.02, 0), Color.WHITE, 0.0, Vector3(1.0, 1.25, 0.22))
		e.material_override = skin
		_add(n, EffectShapes.ball(0.055 * k * 0.8), Vector3(sx * 0.112, 0.015, -0.022), Color(0.93, 0.55, 0.5), 0.0, Vector3(1.0, 1.3, 0.2))
		_ticks.append(func(t: float) -> void: n.rotation.y = sx * (0.25 + sin(t * 5.0) * 0.3))

func _fx_bowl(_s: PackedStringArray) -> void:
	var n := _on(head, Vector3(0, 0.05, -0.01))
	var glass := _add(n, EffectShapes.ball(0.36), Vector3.ZERO, Color(0.75, 0.93, 1.0, 0.16))
	var m := StandardMaterial3D.new()
	m.albedo_color = Color(0.75, 0.93, 1.0, 0.16)
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.roughness = 0.03
	m.rim_enabled = true
	m.rim = 1.0
	glass.material_override = m
	glass.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_add(n, EffectShapes.ring(0.17, 0.205), Vector3(0, -0.3, 0), Color(0.55, 0.75, 0.85))
	for i in 3:
		var f := Node3D.new()
		n.add_child(f)
		var c: Color = [Color(1.0, 0.5, 0.1), Color(1.0, 0.75, 0.15), Color(0.95, 0.3, 0.2)][i]
		var fish := Node3D.new()
		fish.position = Vector3(0.275, [-0.08, 0.1, 0.02][i], 0)
		f.add_child(fish)
		_add(fish, EffectShapes.ball(0.036), Vector3.ZERO, c, 0.25, Vector3(0.45, 0.75, 1.2))
		var tail := _add(fish, EffectShapes.cone(0.028, 0.045), Vector3(0, 0, 0.055), c, 0.25, Vector3(0.3, 1, 1), Vector3(-PI / 2, 0, 0))
		_add(fish, EffectShapes.ball(0.007), Vector3(0.014, 0.01, -0.03), Color.BLACK)
		_ticks.append(func(t: float) -> void:
			f.rotation.y = t * (0.7 + i * 0.25) + i * 2.1
			fish.position.y = [-0.08, 0.1, 0.02][i] + sin(t * 1.6 + i) * 0.03
			tail.rotation.y = sin(t * 12.0 + i) * 0.4)
	_particles(n, "bubble", Color(0.85, 0.97, 1.0), Vector3(0, -0.2, -0.2), Vector3(0.12, 0.02, 0.03), Vector3(0, 0.3, 0), 8, 1.3, 0.012)

## Hats stack: each one starts where the last one ended.
func _fx_hat(s: PackedStringArray) -> void:
	var c := _col(s, 2)
	var n := _on(head, Vector3(0, 0.27 + _hat_y, 0.0))
	var up := 0.0
	match s[1]:
		"antennas":
			for sx: float in [-1.0, 1.0]:
				_add(n, EffectShapes.cone(0.012, 0.24, 0.008), Vector3(sx * 0.09, 0.09, 0), c.darkened(0.35), 0.0, Vector3.ONE, Vector3(0, 0, -sx * 0.3))
				_add(n, EffectShapes.ball(0.036), Vector3(sx * 0.13, 0.22, 0), c, 1.2)
			up = 0.05
		"antenna":
			_add(n, EffectShapes.cone(0.06, 0.05, 0.035), Vector3(0, 0.02, 0), Color(0.5, 0.55, 0.6))
			_add(n, EffectShapes.cone(0.01, 0.2, 0.008), Vector3(0, 0.12, 0), Color(0.6, 0.65, 0.7))
			var lamp := _add(n, EffectShapes.ball(0.034), Vector3(0, 0.23, 0), c, 2.0)
			_ticks.append(func(t: float) -> void: lamp.scale = Vector3.ONE * (1.25 if fmod(t, 1.0) < 0.25 else 0.85))
			up = 0.22
		"halo":
			var h := _add(n, EffectShapes.ring(0.135, 0.17), Vector3(0, 0.13, 0), c, 2.2)
			_ticks.append(func(t: float) -> void: h.position.y = 0.13 + sin(t * 2.0) * 0.015)
			_light(n, Vector3(0, 0.15, 0), c, 0.5, 1.6)
			up = 0.12
		"horns":
			for sx: float in [-1.0, 1.0]:
				for i in 5:
					var k := i / 4.0
					_add(n, EffectShapes.ball(lerpf(0.036, 0.008, k)), Vector3(sx * (0.1 + sin(k * 1.9) * 0.05), -0.02 + k * 0.16, -0.03), c, 0.15, Vector3(1, 1.35, 1))
			up = 0.03
		"crown":
			_add(n, EffectShapes.cone(0.165, 0.09, 0.18), Vector3(0, -0.01, 0), c, 0.2)
			for i in 8:
				var a := TAU * i / 8.0
				_add(n, EffectShapes.cone(0.042, 0.11), Vector3(cos(a) * 0.165, 0.08, sin(a) * 0.165), c, 0.2)
				_add(n, EffectShapes.ball(0.02), Vector3(cos(a) * 0.178, -0.005, sin(a) * 0.178), [Color(0.9, 0.12, 0.25), Color(0.2, 0.5, 1.0)][i % 2], 0.4)
			up = 0.12
		"horn":
			for i in 9:
				var k := i / 8.0
				_add(n, EffectShapes.ball(lerpf(0.042, 0.008, k)), Vector3(0, -0.05 + k * 0.26, -0.14 - k * 0.12), c if i % 2 == 0 else c.lerp(Color(1.0, 0.8, 0.35), 0.6), 0.3, Vector3(1, 0.8, 1))
		"bunny":
			for sx: float in [-1.0, 1.0]:
				var ear := Node3D.new()
				ear.position = Vector3(sx * 0.075, -0.02, 0.01)
				n.add_child(ear)
				_add(ear, EffectShapes.ball(0.055), Vector3(0, 0.17, 0), c, 0.0, Vector3(0.85, 3.4, 0.45))
				_add(ear, EffectShapes.ball(0.034), Vector3(0, 0.17, -0.016), Color(1.0, 0.68, 0.74), 0.0, Vector3(0.85, 4.0, 0.4))
				_ticks.append(func(t: float) -> void: ear.rotation.z = -sx * (0.14 + absf(sin(t * 3.0 + sx)) * 0.14))
			up = 0.04
		"cat":
			for sx: float in [-1.0, 1.0]:
				_add(n, EffectShapes.cone(0.095, 0.22), Vector3(sx * 0.115, 0.05, 0), c, 0.0, Vector3(1, 1, 0.5), Vector3(0, 0, -sx * 0.25))
				_add(n, EffectShapes.cone(0.06, 0.15), Vector3(sx * 0.114, 0.035, -0.03), Color(0.95, 0.6, 0.65), 0.0, Vector3(1, 1, 0.4), Vector3(0, 0, -sx * 0.25))
			up = 0.06
		"antlers":
			for sx: float in [-1.0, 1.0]:
				var at := Vector3(sx * 0.08, -0.02, 0)
				for step: Vector3 in [Vector3(0.09, 0.11, 0.02), Vector3(0.07, 0.14, -0.02), Vector3(0.02, 0.14, -0.04)]:
					var to := at + Vector3(step.x * sx, step.y, step.z)
					_rod(n, at, to, 0.017, c)
					_rod(n, to, to + Vector3(-sx * 0.035, 0.1, -0.05), 0.012, c.lightened(0.15))
					at = to
			up = 0.05
		"propeller":
			_add(n, EffectShapes.ball(0.17), Vector3(0, -0.07, 0), c, 0.0, Vector3(1.05, 0.75, 1.1))
			for i in 3:
				_add(n, EffectShapes.ball(0.171), Vector3(0, -0.069, 0), [Color(1.0, 0.8, 0.2), Color(0.25, 0.55, 1.0), Color(0.3, 0.8, 0.4)][i], 0.0, Vector3(0.18, 0.755, 1.105), Vector3(0, PI * i / 3.0, 0))
			_add(n, EffectShapes.cone(0.012, 0.1, 0.012), Vector3(0, 0.09, 0), Color(0.6, 0.62, 0.65))
			var blades := Node3D.new()
			blades.position.y = 0.14
			n.add_child(blades)
			for sx: float in [-1.0, 1.0]:
				_add(blades, EffectShapes.ball(0.07), Vector3(sx * 0.13, 0, 0), Color(1.0, 0.8, 0.2), 0.2, Vector3(1.9, 0.12, 0.6), Vector3(sx * 0.35, 0, 0))
			_ticks.append(func(t: float) -> void: blades.rotation.y = t * 22.0)
			up = 0.16
		"wizard":
			_add(n, EffectShapes.cone(0.33, 0.02, 0.33), Vector3(0, -0.08, 0), c)
			_add(n, EffectShapes.cone(0.185, 0.24, 0.1), Vector3(0, 0.04, 0), c)
			_add(n, EffectShapes.cone(0.1, 0.24, 0.0), Vector3(0.028, 0.265, 0.01), c, 0.0, Vector3.ONE, Vector3(0, 0, -0.25))
			_add(n, EffectShapes.cone(0.188, 0.04, 0.176), Vector3(0, -0.05, 0), Color(1.0, 0.82, 0.3), 0.2)
			for i in 7:
				var a := i * 2.4
				var hy := 0.0 + i * 0.022
				var rr := lerpf(0.17, 0.105, (hy + 0.08) / 0.24)
				var star := _add(n, EffectShapes.cut("star", 0.026), Vector3(cos(a) * rr, hy, sin(a) * rr), Color(1.0, 0.85, 0.35), 0.8)
				star.rotation.y = -a + PI / 2
			up = 0.34
		"party":
			for i in 5:
				var k := i / 5.0
				_add(n, EffectShapes.cone(lerpf(0.12, 0.0, k), 0.056, lerpf(0.12, 0.0, k + 0.2)), Vector3(0, -0.01 + i * 0.056, 0), c if i % 2 == 0 else Color(1.0, 0.85, 0.25), 0.15)
			_add(n, EffectShapes.ball(0.036), Vector3(0, 0.26, 0), Color(0.35, 0.8, 1.0), 0.3)
			up = 0.26
		"flowers":
			for i in 11:
				var a := TAU * i / 11.0
				var f := Node3D.new()
				f.position = Vector3(cos(a) * 0.2, -0.1, sin(a) * 0.21)
				f.rotation.y = -a - PI / 2
				n.add_child(f)
				EffectShapes.flower(f, 0.05, [c, Color(1.0, 1.0, 0.95), Color(0.65, 0.5, 1.0)][i % 3])
		"mushroom":
			_add(n, EffectShapes.ball(0.36), Vector3(0, -0.08, 0), c, 0.05, Vector3(1, 0.62, 1))
			_add(n, EffectShapes.cone(0.33, 0.03, 0.355), Vector3(0, -0.115, 0), Color(0.96, 0.92, 0.84))
			for i in 13:
				var uph := 0.95 - i * 0.065
				var ring := sqrt(1.0 - uph * uph)
				_add(n, EffectShapes.ball(0.045), Vector3(cos(i * 2.4) * ring * 0.35, -0.08 + uph * 0.217, sin(i * 2.4) * ring * 0.35), Color(1, 1, 0.96), 0.05, Vector3(1, 0.5, 1))
			up = 0.12
		"petals":
			n.position = Vector3(0, 0.03, 0.05)
			for layer in 2:
				for i in 14:
					var a := TAU * (i + layer * 0.5) / 14.0
					_add(n, EffectShapes.ball(0.075), Vector3(cos(a), sin(a), 0) * (0.31 + layer * 0.03) + Vector3(0, 0, layer * 0.025), c.darkened(layer * 0.12), 0.12, Vector3(1.9, 0.62, 0.22), Vector3(0, 0, a))
	_hat_y += up

func _rod(parent: Node3D, a: Vector3, b: Vector3, r: float, c: Color) -> void:
	var mi := _add(parent, Character._capsule(r, a.distance_to(b) + r * 2.0), (a + b) * 0.5, c)
	mi.quaternion = Quaternion(Vector3.UP, (b - a).normalized())

# --------------------------------------------------------------------- body
func _fx_spikes(s: PackedStringArray) -> void:
	var c := _col(s, 1)
	var n := _on(head, Vector3(0, 0.05, 0))
	for i in 46:
		var up := 1.0 - 1.5 * (i + 0.5) / 46.0
		var ring := sqrt(1.0 - up * up)
		var dir := Vector3(cos(i * 2.4) * ring, up, sin(i * 2.4) * ring)
		if dir.z < -0.55 and absf(dir.x) < 0.65 and dir.y < 0.6:
			continue
		var mi := _add(n, EffectShapes.cone(0.008, 0.09), dir * Vector3(0.2, 0.24, 0.215), c, 0.1)
		mi.quaternion = Quaternion(Vector3.UP, dir)
	EffectShapes.flower(_on(head, Vector3(0.07, 0.3, -0.05)), 0.06, Color(1.0, 0.45, 0.7))

func _fx_tail(s: PackedStringArray) -> void:
	var c := _col(s, 1)
	var link: Node3D = _on(body, Vector3(0, 0.95, 0.1))
	for i in 9:
		var next := Node3D.new()
		next.position = Vector3(0, 0, 0.075) if i > 0 else Vector3.ZERO
		link.add_child(next)
		_add(next, Character._capsule(0.02, 0.105), Vector3(0, 0, 0.037), c, 0.0, Vector3.ONE, Vector3(PI / 2, 0, 0))
		if i == 8 and s[1] == "#c01818":
			_add(next, EffectShapes.cone(0.05, 0.1), Vector3(0, 0, 0.12), c, 0.1, Vector3(1, 1, 0.4), Vector3(PI / 2, 0, 0))
		link = next
		_ticks.append(func(t: float) -> void:
			next.rotation.y = sin(t * 3.0 - i * 0.5) * 0.22
			next.rotation.x = (0.35 if i < 3 else -0.34))

func _fx_wings(s: PackedStringArray) -> void:
	var kind := s[2] if s.size() > 2 else "wing"
	for sx: float in [-1.0, 1.0]:
		var n := _on(body, Vector3(sx * 0.05, 1.28, 0.13))
		_add(n, EffectShapes.cut(kind, 0.55, 0.045), Vector3.ZERO, _col(s, 1), 0.2 if kind == "wing" else 0.02, Vector3(sx, 1, 1))
		if kind == "wing":
			_add(n, EffectShapes.cut(kind, 0.36, 0.05), Vector3(sx * 0.02, 0.02, -0.02), _col(s, 1).darkened(0.1), 0.15, Vector3(sx, 1, 1))
		_ticks.append(func(t: float) -> void: n.rotation.y = -sx * (0.35 + sin(t * 6.0) * 0.38))

func _fx_cape(s: PackedStringArray) -> void:
	var c := _col(s, 1)
	var link: Node3D = _on(body, Vector3(0, 1.47, 0.125))
	for i in 7:
		var next := Node3D.new()
		next.position.y = -0.15 if i > 0 else 0.0
		link.add_child(next)
		_add(next, GeoMesh.box(Vector3(0.46, 0.165, 0.014), 0.006), Vector3(0, -0.075, 0), c, 0.06)
		link = next
		_ticks.append(func(t: float) -> void: next.rotation.x = -(0.22 if i == 0 else 0.07) + sin(t * 4.0 - i * 0.8) * 0.09)
	var knot := _on(body, Vector3(0, 1.47, 0))
	for sx: float in [-1.0, 1.0]:
		_add(knot, EffectShapes.ball(0.032), Vector3(sx * 0.1, 0.0, -0.095), Color(1.0, 0.82, 0.25), 0.3)
	# a badge on the chest
	_add(knot, EffectShapes.cut("star", 0.075), Vector3(0, -0.17, -0.135), Color(1.0, 0.82, 0.25), 0.4)

func _fx_shell(s: PackedStringArray) -> void:
	var c := _col(s, 1)
	var n := _on(body, Vector3(0, 1.2, 0.11))
	_add(n, EffectShapes.ball(0.3), Vector3.ZERO, c, 0.0, Vector3(0.92, 1.12, 0.6))
	_add(n, EffectShapes.ring(0.25, 0.315), Vector3(0, 0, -0.005), Color(0.85, 0.75, 0.45), 0.0, Vector3(0.95, 1.0, 1.15), Vector3(PI / 2, 0, 0))
	for i in 9:
		var a := TAU * i / 8.0
		var d := Vector3.BACK if i == 8 else Vector3(cos(a) * 0.68, sin(a) * 0.68, 0.73)
		_add(n, EffectShapes.ball(0.085), d * Vector3(0.262, 0.32, 0.165), c.darkened(0.3), 0.0, Vector3(1, 1, 0.42))

func _fx_fan(s: PackedStringArray) -> void:
	var c := _col(s, 1)
	var n := _on(body, Vector3(0, 0.95, 0.16))
	for i in 13:
		var a := lerpf(-1.35, 1.35, i / 12.0)
		var f := Node3D.new()
		f.position.z = (i % 2) * 0.02
		n.add_child(f)
		_add(f, EffectShapes.cone(0.01, 0.95, 0.008), Vector3(0, 0.47, 0), c.darkened(0.3))
		_add(f, EffectShapes.ball(0.1), Vector3(0, 0.88, 0), c, 0.15, Vector3(1.0, 2.6, 0.12))
		_add(f, EffectShapes.ball(0.066), Vector3(0, 0.98, -0.008), Color(1.0, 0.75, 0.2), 0.25, Vector3(1, 1.2, 0.12))
		_add(f, EffectShapes.ball(0.04), Vector3(0, 0.98, -0.015), Color(0.12, 0.2, 0.85), 0.35, Vector3(1, 1.2, 0.12))
		_ticks.append(func(t: float) -> void: f.rotation.z = -a * clampf(t * 1.2, 0.05, 1.0) + sin(t * 9.0 + i) * 0.012)

# --------------------------------------------------------------- around you
func _fx_orbit(s: PackedStringArray) -> void:
	var kind := s[1]
	var count := int(_num(s, 3, 5))
	var ring := _on(self, Vector3(0, _top() - 0.2 * body.scale.y, 0))
	var wild := kind in ["bee", "fly", "butterfly"]
	for i in count:
		var m := EffectShapes.model(ring, kind, _col(s, 2), i)
		var wings := m.get_children().filter(func(w: Node) -> bool: return w.has_meta("flap"))
		_ticks.append(func(t: float) -> void:
			var a := t * (1.8 if wild else 1.0) * (0.8 + (0.12 * (i % 4) if wild or kind == "planet" else 0.0)) + TAU * i / count
			var r := 0.43 + (0.06 * (i % 3) if wild or kind == "planet" else 0.0)
			var y := sin(a * 2.0 + i) * 0.035
			if wild:
				y = sin(t * 2.3 + i * 1.7) * 0.2
				r += sin(t * 3.1 + i * 2.2) * 0.07
			m.position = Vector3(cos(a) * r, y, sin(a) * r)
			m.rotation.y = -a if wild else t * 2.0 + i
			for w: Node3D in wings:
				w.rotation.z = float(w.get_meta("flap")) * (0.25 + absf(sin(t * 11.0 + i)) * 0.95))
		if not wild and kind != "planet":
			# signs always face you
			_ticks.append(func(_t2: float) -> void: _face(m))

func _face(n: Node3D) -> void:
	var cam := get_viewport().get_camera_3d()
	if cam == null:
		return
	var d := cam.global_position - n.global_position
	n.global_rotation = Vector3(0, atan2(d.x, d.z), 0)

func _fx_rise(s: PackedStringArray) -> void:
	var px := {"ball": 0.03, "bubble": 0.05, "zed": 0.065, "star": 0.045}.get(s[1], 0.06) as float
	_particles(self, s[1], _col(s, 2), Vector3(0, _top() - 0.45, 0), Vector3(0.34, 0.25, 0.25), Vector3(0, 0.42, 0), 12, 2.0, px)

func _fx_fall(s: PackedStringArray) -> void:
	var px := {"ball": 0.018, "confetti": 0.05, "bill": 0.062, "leaf": 0.06}.get(s[1], 0.05) as float
	var many := s[1] in ["ball", "confetti"]
	_particles(self, s[1], _col(s, 2), Vector3(0, _top() + 0.45, 0), Vector3(0.5, 0.08, 0.5), Vector3(0, -0.8, 0), 60 if many else 24, 2.9, px)

func _fx_trail(s: PackedStringArray) -> void:
	var p := _particles(self, "drop", _col(s, 1), Vector3(0, 1.0 * body.scale.y, 0.3), Vector3(0.3, 0.75, 0.05), Vector3(0, 0, 2.4), 26, 0.45, 0.035)
	p.spread = 2.0
	p.particle_flag_align_y = true

func _next_above(h: float) -> float:
	var y := _top() + 0.2 + _hat_y + _over_y
	_over_y += h
	return y

func _fx_storm(s: PackedStringArray) -> void:
	var c := _col(s, 1)
	var n := _on(self, Vector3(0, _next_above(0.5) + 0.12, 0))
	for i in 11:
		var a := i * 2.4
		var r := 0.32 * sqrt(i / 11.0)
		_add(n, EffectShapes.ball(0.19 - 0.007 * i), Vector3(cos(a) * r * 1.25, 0.05 * sin(i * 1.9), sin(a) * r), c.lightened(0.1 * (i % 3)), 0.05)
	var snow := s[3] == "snow"
	if snow:
		_particles(n, "ball", _col(s, 2), Vector3(0, -0.12, 0), Vector3(0.36, 0.02, 0.3), Vector3(0, -0.7, 0), 70, 3.0, 0.017)
		return
	_particles(n, "drop", _col(s, 2), Vector3(0, -0.15, 0), Vector3(0.36, 0.02, 0.3), Vector3(0, -3.2, 0), 60, 0.7, 0.02)
	var bolt := Node3D.new()
	n.add_child(bolt)
	var at := Vector3(0.12, -0.12, -0.2)
	for step: Vector3 in [Vector3(-0.1, -0.16, 0), Vector3(0.09, -0.04, 0), Vector3(-0.12, -0.24, 0)]:
		var b := _add(bolt, Character._capsule(0.014, step.length() + 0.02), at + step * 0.5, Color(1.0, 0.95, 0.45), 3.0)
		b.quaternion = Quaternion(Vector3.UP, step.normalized())
		at += step
	var l := _light(n, Vector3(0, -0.2, -0.2), Color(0.8, 0.9, 1.0), 0.0, 4.0)
	_ticks.append(func(t: float) -> void:
		var on := fmod(t, 1.7) < 0.35 and fmod(t, 0.14) < 0.09
		bolt.visible = on or fmod(t, 1.7) < 0.2
		l.light_energy = 3.0 if on else 0.0)

func _fx_above(s: PackedStringArray) -> void:
	var c := _col(s, 2)
	match s[1]:
		"sun":
			var n := _on(self, Vector3(0, _next_above(0.55) + 0.22, 0))
			_add(n, EffectShapes.ball(0.15), Vector3.ZERO, c, 2.0)
			var rays := Node3D.new()
			n.add_child(rays)
			for i in 10:
				var a := TAU * i / 10.0
				_add(rays, EffectShapes.cone(0.03, 0.11), Vector3(cos(a), sin(a), 0) * 0.24, Color(1.0, 0.62, 0.12), 1.4, Vector3.ONE, Vector3(0, 0, a - PI / 2))
			_light(n, Vector3.ZERO, Color(1.0, 0.85, 0.5), 1.8, 3.5)
			_ticks.append(func(t: float) -> void:
				_face(n)
				rays.rotation.z = t * 0.6)
		"ufo":
			var n := _on(self, Vector3(0, _next_above(0.6) + 0.45, 0))
			_add(n, EffectShapes.ball(0.42), Vector3.ZERO, Color(0.62, 0.66, 0.74), 0.0, Vector3(1, 0.24, 1))
			_add(n, EffectShapes.ball(0.2), Vector3(0, 0.07, 0), Color(0.6, 1.0, 0.85, 0.55), 0.3)
			var rim := Node3D.new()
			n.add_child(rim)
			for i in 10:
				var a := TAU * i / 10.0
				_add(rim, EffectShapes.ball(0.03), Vector3(cos(a) * 0.4, -0.015, sin(a) * 0.4), [c, Color(1.0, 0.8, 0.3)][i % 2], 2.0)
			_beam(n, c, 0.16, 0.62, n.position.y + 0.35)  # down to the ground while they float
			_light(n, Vector3(0, -0.5, 0), c, 1.4, 3.0)
			_ticks.append(func(t: float) -> void: rim.rotation.y = t * 1.6)
		"spot":
			var n := _on(self, Vector3(0, _next_above(0.4) + 0.75, 0))
			_add(n, EffectShapes.cone(0.15, 0.2, 0.08), Vector3(0, 0.08, 0), Color(0.12, 0.12, 0.14))
			_add(n, EffectShapes.cone(0.135, 0.02, 0.135), Vector3(0, -0.02, 0), c, 3.0)
			_beam(n, c, 0.14, 0.75, n.position.y)
			var l := SpotLight3D.new()
			l.light_color = c
			l.light_energy = 6.0
			l.spot_range = 5.0
			l.spot_angle = 24.0
			l.rotation.x = -PI / 2
			n.add_child(l)
		"disco":
			var n := _on(self, Vector3(0, _next_above(0.6) + 0.3, 0))
			var b := _add(n, EffectShapes.ball(0.17), Vector3.ZERO, Color(0.6, 0.62, 0.7), 0.0)
			b.material_override = _metal(Color(0.5, 0.52, 0.6))
			for i in 110:
				var up := 1.0 - 2.0 * (i + 0.5) / 110.0
				var rr := sqrt(1.0 - up * up)
				var dir := Vector3(cos(i * 2.4) * rr, up, sin(i * 2.4) * rr)
				var tile := _add(b, GeoMesh.box(Vector3(0.024, 0.024, 0.006), 0.001), dir * 0.17, [Color(0.95, 0.97, 1.0), c, Color(0.4, 0.8, 1.0), Color(1.0, 0.9, 0.4)][i % 4], 0.7)
				tile.quaternion = Quaternion(Vector3.BACK, dir)
			_add(n, EffectShapes.cone(0.006, 0.3, 0.006), Vector3(0, 0.3, 0), Color(0.5, 0.5, 0.55))
			var lights: Array = []
			for i in 3:
				lights.append(_light(n, Vector3.ZERO, [Color(1.0, 0.3, 0.8), Color(0.3, 0.7, 1.0), Color(1.0, 0.85, 0.3)][i], 1.6, 3.2))
			_ticks.append(func(t: float) -> void:
				b.rotation.y = t * 1.4
				for i in 3:
					var a := t * 2.0 + TAU * i / 3.0
					(lights[i] as Node3D).position = Vector3(cos(a) * 0.7, -0.6, sin(a) * 0.7))
		"rainbow":
			var n := _on(self, Vector3(0, _next_above(0.6) + 0.02, 0))
			var cols := ["e83a3a", "ff9a2a", "ffe03a", "4ac84a", "3a8aff", "8a4ae0"]
			for i in 6:
				var r := 0.56 - i * 0.036
				for k in 25:
					var a := PI * k / 24.0
					_add(n, Character._capsule(0.0185, 0.095), Vector3(cos(a) * r, sin(a) * r, 0), Color(cols[i]), 0.45, Vector3.ONE, Vector3(0, 0, a))
			for sx: float in [-1.0, 1.0]:
				for i in 4:
					_add(n, EffectShapes.ball(0.095), Vector3(sx * (0.36 + i * 0.075), -0.01 + 0.03 * (i % 2), 0.02 * (i % 3)), Color(1, 1, 1), 0.15)
			_ticks.append(func(_t2: float) -> void: _face(n))
		"hole":
			var n := _on(self, Vector3(0, _next_above(0.6) + 0.25, 0))
			var core := _add(n, EffectShapes.ball(0.17), Vector3.ZERO, Color.BLACK)
			var black := StandardMaterial3D.new()
			black.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
			black.albedo_color = Color(0.0, 0.0, 0.01)
			core.material_override = black
			var disc := Node3D.new()
			disc.rotation = Vector3(0.35, 0, 0.2)
			n.add_child(disc)
			for i in 5:
				_add(disc, EffectShapes.ring(0.2 + i * 0.045, 0.232 + i * 0.045), Vector3.ZERO, [Color(1.0, 0.95, 0.8), Color(1.0, 0.65, 0.3), Color(0.95, 0.35, 0.5), c, c.darkened(0.4)][i], 1.8 - i * 0.25, Vector3(1, 0.25, 1))
			var dust := _particles(n, "ball", c.lightened(0.4), Vector3(0, -0.8, 0), Vector3(0.45, 0.2, 0.45), Vector3(0, 0.8, 0), 40, 1.1, 0.012)
			dust.radial_accel_min = -1.2
			dust.radial_accel_max = -0.8
			_light(n, Vector3.ZERO, c, 1.2, 2.6)
			_ticks.append(func(t: float) -> void: disc.rotation.y = t * 2.0)

func _beam(parent: Node3D, c: Color, top: float, bottom: float, h: float) -> void:
	var b := _add(parent, EffectShapes.cone(bottom, h, top), Vector3(0, -h * 0.5, 0), c)
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	m.albedo_color = Color(c, 0.05)
	b.material_override = m
	b.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

# ----------------------------------------------------------------- movement
func _move(c: Callable) -> void:
	_moves = true
	_ticks.append(c)

func _fx_float(s: PackedStringArray) -> void:
	var h := _num(s, 1, 0.4)
	_move(func(t: float) -> void:
		dy += h * smoothstep(0.0, 1.5, t) + sin(t * 1.7) * 0.06 * minf(t, 1.0)
		rz += sin(t * 1.1) * 0.06)

func _fx_hop(s: PackedStringArray) -> void:
	var h := _num(s, 1, 0.4)
	_move(func(t: float) -> void: dy += absf(sin(t * 4.0)) * h)

func _fx_shiver(s: PackedStringArray) -> void:
	var k := _num(s, 1, 0.5)
	_move(func(t: float) -> void:
		dx += sin(t * 61.0) * 0.012 * k
		rz += sin(t * 47.0) * 0.012 * k)

func _fx_sway(s: PackedStringArray) -> void:
	var k := _num(s, 1, 0.2)
	_move(func(t: float) -> void:
		rz += sin(t * 1.8) * k
		rx += sin(t * 1.3 + 1.0) * k * 0.4)

func _fx_nod(_s: PackedStringArray) -> void:
	_ticks.append(func(t: float) -> void: head.rotation.z = sin(t * 6.0) * 0.24)
	_undo.append(func() -> void:
		if is_instance_valid(head):
			head.rotation.z = 0.0)

func _fx_spin(s: PackedStringArray) -> void:
	var k := _num(s, 1, 5.0)
	_move(func(t: float) -> void: ry += t * k)

func _fx_groove(_s: PackedStringArray) -> void:
	_move(func(t: float) -> void:
		dy += absf(sin(t * 5.0)) * 0.07
		rz += sin(t * 2.5) * 0.12
		ry += sin(t * 1.25) * 0.5)

func _fx_flip(_s: PackedStringArray) -> void:
	var h := _top()
	_move(func(t: float) -> void:
		var k := smoothstep(0.0, 1.0, t)
		rz += PI * k
		dy += (h + 0.12 + sin(t * 2.0) * 0.04) * k)

## The head looks backwards.
func _fx_twist(_s: PackedStringArray) -> void:
	var old := head.scale
	head.scale = old * Vector3(-1, 1, -1)
	_undo.append(func() -> void:
		if is_instance_valid(head):
			head.scale = Vector3(absf(head.scale.x), head.scale.y, absf(head.scale.z)))
	_fx_nod(_s)

func _fx_glitch(s: PackedStringArray) -> void:
	_particles(self, "cube", _col(s, 1), Vector3(0, 1.0, 0), Vector3(0.34, 0.85, 0.3), Vector3(0, 0.25, 0), 26, 0.7, 0.055)
	_particles(self, "cube", Color(1.0, 0.25, 0.7), Vector3(0, 1.0, 0), Vector3(0.36, 0.85, 0.3), Vector3(0, -0.2, 0), 20, 0.6, 0.04)
	var ghosts: Array = [_ghost(Color(0.0, 0.85, 0.9, 0.22)), _ghost(Color(0.95, 0.05, 0.5, 0.22))]
	_move(func(t: float) -> void:
		var jump := sin(floor(t * 14.0) * 12.9898) * 0.5
		var on := fmod(t, 0.9) < 0.45
		dx += jump * 0.09 if on else 0.0
		for i in 2:
			_follow(ghosts[i], Vector3((0.05 + absf(jump) * 0.08) * (1.0 if i == 0 else -1.0), jump * 0.03, 0.02)))

func _fx_clones(_s: PackedStringArray) -> void:
	var ghosts: Array = [_ghost(Color(0.45, 0.55, 0.95, 0.3)), _ghost(Color(0.45, 0.55, 0.95, 0.3))]
	_ticks.append(func(t: float) -> void:
		for i in 2:
			var sx := 1.0 if i == 0 else -1.0
			_follow(ghosts[i], Vector3(sx * (0.62 + sin(t * 1.3) * 0.06) * clampf(t, 0.0, 1.0), 0, 0.18)))

## A see-through copy of the body: [copy, own children, copied children].
func _ghost(c: Color) -> Array:
	var g := body.duplicate(0) as Node3D
	g.name = "Ghost"
	var m := StandardMaterial3D.new()
	m.albedo_color = c
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.roughness = 1.0
	m.metallic_specular = 0.0
	for n in g.find_children("*", "MeshInstance3D", true, false):
		(n as MeshInstance3D).material_override = m
		(n as MeshInstance3D).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	for n in g.find_children("*", "Light3D", true, false):
		(n as Light3D).visible = false
	add_child(g)
	var pairs: Array = []
	for i in mini(body.get_child_count(), g.get_child_count()):
		if body.get_child(i) is Node3D:
			pairs.append([body.get_child(i), g.get_child(i)])
	return [g, pairs]

func _follow(ghost: Array, off: Vector3) -> void:
	var g := ghost[0] as Node3D
	g.transform = body.transform
	g.position += off - position
	for p: Array in ghost[1]:
		if is_instance_valid(p[0]):
			(p[1] as Node3D).transform = (p[0] as Node3D).transform
