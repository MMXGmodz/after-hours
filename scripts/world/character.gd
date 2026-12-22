class_name Character
extends RefCounted
## Stylised low-poly cartoon people built from primitives: big oval head,
## slim limbs, drawn eyes with lids, hair/cap, simple clothing. Faces -Z,
## so look_at() turns them toward where they walk. No external assets.
##
## look keys (all optional): skin, shirt, pants, shoes, hair (color),
## hair_style ("short" | "long" | "bun" | "cap" | "bald" | "mohawk"),
## cap (color), lids (0 = wide awake .. 1 = sleepy), height (meters),
## glasses (bool), vest (color), beard (bool), tie (color), jacket (color,
## open long jacket), bandana (color, over mouth and nose), headband (color),
## badge (bool, gold badge on chest and cap: Curfew Warden uniform)

const SKINS := [Color(0.96, 0.78, 0.6), Color(0.86, 0.63, 0.43), Color(0.66, 0.45, 0.3), Color(0.45, 0.3, 0.2), Color(0.98, 0.85, 0.7)]

static func c(v: Variant, fallback: Color) -> Color:
	if v is Color:
		return v
	if v is String and String(v) != "":
		return Color.html(String(v))
	return fallback

static func random_look(rng: RandomNumberGenerator) -> Dictionary:
	var shirts := [Color(0.25, 0.45, 0.7), Color(0.7, 0.3, 0.3), Color(0.35, 0.55, 0.35), Color(0.8, 0.65, 0.25), Color(0.45, 0.35, 0.6), Color(0.3, 0.3, 0.33)]
	var pants := [Color(0.2, 0.22, 0.35), Color(0.25, 0.25, 0.25), Color(0.35, 0.3, 0.25), Color(0.15, 0.15, 0.18)]
	var hairs := [Color(0.12, 0.08, 0.05), Color(0.35, 0.22, 0.1), Color(0.75, 0.6, 0.3), Color(0.5, 0.5, 0.52), Color(0.6, 0.25, 0.15)]
	var styles := ["short", "short", "long", "bun", "cap", "bald"]
	return {
		"skin": SKINS[rng.randi_range(0, SKINS.size() - 1)],
		"shirt": shirts[rng.randi_range(0, shirts.size() - 1)],
		"pants": pants[rng.randi_range(0, pants.size() - 1)],
		"hair": hairs[rng.randi_range(0, hairs.size() - 1)],
		"hair_style": styles[rng.randi_range(0, styles.size() - 1)],
		"cap": shirts[rng.randi_range(0, shirts.size() - 1)].darkened(0.2),
		"lids": rng.randf_range(0.0, 0.6),
		"height": rng.randf_range(1.62, 1.85),
	}

static func _mesh(parent: Node3D, mesh: Mesh, pos: Vector3, color: Color, rot: Vector3 = Vector3.ZERO, scl: Vector3 = Vector3.ONE, emission: float = 0.0) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	mi.position = pos
	mi.rotation = rot
	mi.scale = scl
	mi.material_override = Geo.mat(color, emission, 0.7)
	parent.add_child(mi)
	return mi

static func _capsule(r: float, h: float) -> CapsuleMesh:
	var m := CapsuleMesh.new()
	m.radius = r
	m.height = maxf(h, r * 2.0)
	m.radial_segments = 10
	m.rings = 4
	return m

static func _sphere(r: float, h: float = -1.0, hemi: bool = false) -> SphereMesh:
	var m := SphereMesh.new()
	m.radius = r
	m.height = h if h > 0 else r * 2.0
	m.is_hemisphere = hemi
	m.radial_segments = 16
	m.rings = 8
	return m

static func _cyl(r: float, h: float) -> CylinderMesh:
	var m := CylinderMesh.new()
	m.top_radius = r
	m.bottom_radius = r
	m.height = h
	m.radial_segments = 16
	return m

static func _box(s: Vector3) -> BoxMesh:
	var m := BoxMesh.new()
	m.size = s
	return m

## Builds the body under a new child node "Body" and returns it.
static func build(parent: Node3D, look: Dictionary) -> Node3D:
	var root := Node3D.new()
	root.name = "Body"
	parent.add_child(root)
	var hgt := float(look.get("height", 1.75))
	var k := hgt / 1.75
	root.scale = Vector3(1, k, 1)
	var skin := c(look.get("skin"), SKINS[0])
	var shirt := c(look.get("shirt"), Color(0.3, 0.5, 0.7))
	var pants := c(look.get("pants"), Color(0.2, 0.22, 0.3))
	var shoes := c(look.get("shoes"), Color(0.12, 0.1, 0.1))
	var hair := c(look.get("hair"), Color(0.15, 0.1, 0.06))
	# legs + shoes
	for sx in [-0.1, 0.1]:
		_mesh(root, _capsule(0.075, 0.86), Vector3(sx, 0.47, 0), pants).set_meta("leg", sx)
		_mesh(root, _box(Vector3(0.13, 0.08, 0.24)), Vector3(sx, 0.04, -0.04), shoes).set_meta("shoe", sx)
	# hips + torso (slightly tapered)
	_mesh(root, _box(Vector3(0.32, 0.16, 0.2)), Vector3(0, 0.88, 0), pants)
	var torso := CylinderMesh.new()
	torso.top_radius = 0.2
	torso.bottom_radius = 0.16
	torso.height = 0.56
	torso.radial_segments = 10
	_mesh(root, torso, Vector3(0, 1.2, 0), shirt, Vector3.ZERO, Vector3(1, 1, 0.7))
	if look.has("vest"):
		_mesh(root, _box(Vector3(0.38, 0.42, 0.3)), Vector3(0, 1.2, 0), c(look["vest"], Color.ORANGE))
	if look.has("jacket"):
		var jc := c(look["jacket"], Color(0.1, 0.08, 0.06))
		for side in [-1.0, 1.0]:
			_mesh(root, _box(Vector3(0.17, 0.62, 0.3)), Vector3(side * 0.12, 1.15, 0.01), jc)
	if look.has("tie"):
		_mesh(root, _box(Vector3(0.1, 0.05, 0.02)), Vector3(0, 1.43, -0.15), Color(0.95, 0.95, 0.95))
		_mesh(root, _box(Vector3(0.05, 0.36, 0.02)), Vector3(0, 1.24, -0.15), c(look["tie"], Color.RED), Vector3(-0.1, 0, 0))
	if bool(look.get("badge", false)):
		_mesh(root, _box(Vector3(0.06, 0.07, 0.02)), Vector3(-0.09, 1.33, -0.145), Color(1.0, 0.82, 0.3), Vector3.ZERO, Vector3.ONE, 0.6)
	# shoulders/sleeves, arms, hands
	for side in [-1.0, 1.0]:
		_mesh(root, _sphere(0.085), Vector3(side * 0.22, 1.42, 0), shirt)
		_mesh(root, _capsule(0.055, 0.62), Vector3(side * 0.26, 1.12, 0), skin, Vector3(0, 0, side * 0.12))
		_mesh(root, _sphere(0.06), Vector3(side * 0.3, 0.8, 0), skin)
	# neck + head: long oval head, slightly forward
	_mesh(root, CylinderMesh.new(), Vector3(0, 1.52, 0), skin, Vector3.ZERO, Vector3(0.12, 0.12, 0.12))
	var head := Node3D.new()
	head.name = "Head"
	head.position = Vector3(0, 1.8, -0.02)
	root.add_child(head)
	_mesh(head, _sphere(0.2, 0.52), Vector3.ZERO, skin)
	# eyes: white, pupil, lid
	var lids := clampf(float(look.get("lids", 0.2)), 0.0, 1.0)
	for side in [-1.0, 1.0]:
		var e := Vector3(side * 0.075, 0.05, -0.17)
		_mesh(head, _sphere(0.048), e, Color(0.97, 0.97, 0.95))
		_mesh(head, _sphere(0.02), e + Vector3(0, -0.004, -0.04), Color(0.06, 0.05, 0.05))
		# lid: flattened skin-colored sphere sliding down over the eye
		_mesh(head, _sphere(0.053), e + Vector3(0, 0.05 - lids * 0.032, -0.004), skin.darkened(0.1), Vector3.ZERO, Vector3(1.04, 0.5, 1.04))
		# brow
		_mesh(head, _box(Vector3(0.07, 0.012, 0.02)), e + Vector3(0, 0.07, -0.03), hair.darkened(0.2), Vector3(0, 0, side * -0.15))
	# nose + mouth
	_mesh(head, _capsule(0.022, 0.1), Vector3(0, -0.04, -0.2), skin.darkened(0.05), Vector3(0.5, 0, 0))
	_mesh(head, _box(Vector3(0.07, 0.01, 0.01)), Vector3(0, -0.12, -0.175), Color(0.3, 0.12, 0.1), Vector3(-0.2, 0, 0))
	if bool(look.get("glasses", false)):
		_mesh(head, _box(Vector3(0.26, 0.06, 0.02)), Vector3(0, 0.05, -0.21), Color(0.08, 0.08, 0.1), Vector3.ZERO, Vector3.ONE, 0.0)
	if look.has("bandana"):
		_mesh(head, _sphere(0.205, 0.3, true), Vector3(0, -0.09, -0.03), c(look["bandana"], Color.PURPLE), Vector3(PI, 0, 0), Vector3(1.02, 1.0, 1.05))
	if look.has("headband"):
		_mesh(head, _cyl(0.205, 0.035), Vector3(0, 0.1, 0.0), c(look["headband"], Color.RED))
	if bool(look.get("beard", false)):
		_mesh(head, _sphere(0.12, 0.16, true), Vector3(0, -0.13, -0.09), hair, Vector3(PI, 0, 0))
	# hair styles
	match String(look.get("hair_style", "short")):
		"short":
			_mesh(head, _sphere(0.205, 0.36, true), Vector3(0, 0.11, 0.015), hair, Vector3(-0.3, 0, 0))
		"long":
			_mesh(head, _sphere(0.21, 0.38, true), Vector3(0, 0.11, 0.015), hair, Vector3(-0.25, 0, 0))
			_mesh(head, _box(Vector3(0.4, 0.42, 0.14)), Vector3(0, -0.06, 0.12), hair)
			for side in [-1.0, 1.0]:
				_mesh(head, _box(Vector3(0.05, 0.38, 0.2)), Vector3(side * 0.19, -0.04, 0.0), hair)
		"bun":
			_mesh(head, _sphere(0.205, 0.36, true), Vector3(0, 0.11, 0.015), hair, Vector3(-0.3, 0, 0))
			_mesh(head, _sphere(0.09), Vector3(0, 0.22, 0.14), hair)
		"mohawk":
			_mesh(head, _box(Vector3(0.05, 0.12, 0.34)), Vector3(0, 0.25, 0.03), hair, Vector3(-0.2, 0, 0))
		"cap":
			var cap := c(look.get("cap"), Color(0.2, 0.6, 0.3))
			_mesh(head, _sphere(0.21, 0.36, true), Vector3(0, 0.12, 0.0), cap)
			_mesh(head, _box(Vector3(0.3, 0.025, 0.2)), Vector3(0, 0.13, -0.24), cap, Vector3(0.12, 0, 0))
			if bool(look.get("badge", false)):
				_mesh(head, _box(Vector3(0.07, 0.06, 0.02)), Vector3(0, 0.22, -0.2), Color(1.0, 0.82, 0.3), Vector3(-0.3, 0, 0), Vector3.ONE, 0.6)
		_:
			pass
	_tag_parts(root, skin)
	return root

## Marks skin and eye meshes so effects can recolour or hide them later.
static func _tag_parts(root: Node3D, skin: Color) -> void:
	for n in root.find_children("*", "MeshInstance3D", true, false):
		var mi := n as MeshInstance3D
		var m := mi.material_override as StandardMaterial3D
		if m == null:
			continue
		var col := m.albedo_color
		if col.is_equal_approx(skin) or col.is_equal_approx(skin.darkened(0.1)) or col.is_equal_approx(skin.darkened(0.05)):
			mi.set_meta("part", "skin")
		elif col.is_equal_approx(Color(0.97, 0.97, 0.95)):
			mi.set_meta("part", "eye")
		elif col.is_equal_approx(Color(0.06, 0.05, 0.05)):
			mi.set_meta("part", "pupil")

## Tiny procedural idle/walk animation: bob + arm/leg swing is too costly
## for primitives, so we sway the whole body slightly while moving.
static func animate(body: Node3D, moving: bool, t: float) -> void:
	if body == null:
		return
	if moving:
		body.rotation.z = sin(t * 9.0) * 0.04
		body.position.y = absf(sin(t * 9.0)) * 0.03
	else:
		body.rotation.z = lerpf(body.rotation.z, 0.0, 0.1)
		body.position.y = 0.0
		var head := body.get_node_or_null("Head") as Node3D
		if head != null:
			head.rotation.y = sin(t * 0.7) * 0.15

## Sitting pose (bench): hips drop to seat height, thighs point forward,
## shins hang down. Call again with false to stand up. Skip animate()
## while seated, it resets the body height.
static func sit(body: Node3D, on: bool) -> void:
	if body == null or bool(body.get_meta("sitting", false)) == on:
		return
	body.set_meta("sitting", on)
	body.position.y = -0.4 if on else 0.0
	body.rotation.z = 0.0
	for c in body.get_children():
		if c.has_meta("shin"):
			if not on:
				c.queue_free()
			continue
		if c.has_meta("leg"):
			var sx := float(c.get_meta("leg"))
			var m := c as MeshInstance3D
			if on:
				m.position = Vector3(sx, 0.86, -0.22)
				m.rotation = Vector3(PI / 2, 0, 0)
				m.scale = Vector3(1, 0.55, 1)
				var shin := MeshInstance3D.new()
				shin.mesh = _capsule(0.07, 0.46)
				shin.material_override = m.material_override
				shin.position = Vector3(sx, 0.63, -0.46)
				shin.set_meta("shin", true)
				body.add_child(shin)
			else:
				m.position = Vector3(sx, 0.47, 0)
				m.rotation = Vector3.ZERO
				m.scale = Vector3.ONE
		elif c.has_meta("shoe"):
			var sx2 := float(c.get_meta("shoe"))
			(c as Node3D).position = Vector3(sx2, 0.42, -0.52) if on else Vector3(sx2, 0.04, -0.04)

## Dance on the spot (parties): bounce and sway with a per-person offset.
static func dance(body: Node3D, t: float, offset: float) -> void:
	if body == null:
		return
	var k := t * 7.0 + offset
	body.position.y = absf(sin(k)) * 0.12
	body.rotation.z = sin(k * 0.5) * 0.12
	body.rotation.y = sin(k * 0.25) * 0.5

## Speech bubble over a person's head for a few seconds.
static func say(parent: Node3D, text: String, seconds: float = 3.0, color: Color = Color.WHITE) -> void:
	var old := parent.get_node_or_null("SayBubble")
	if old != null:
		old.free()
	var l := Label3D.new()
	l.name = "SayBubble"
	l.text = text
	l.font_size = 40
	l.outline_size = 10
	l.modulate = color
	l.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	l.no_depth_test = true
	l.position = Vector3(0, 2.35, 0)
	parent.add_child(l)
	var tw := l.create_tween()
	tw.tween_interval(seconds)
	tw.tween_property(l, "modulate:a", 0.0, 0.4)
	tw.tween_callback(l.queue_free)

## Brief "takes a hit" moment after a sale: the item at the mouth, then a
## small cloud. Purely visual.
static func consume(parent: Node3D, item_id: String) -> void:
	var holder := Node3D.new()
	holder.position = Vector3(0.12, 1.62, -0.28)
	parent.add_child(holder)
	var m := ItemModels.build(holder, item_id)
	m.scale = Vector3.ONE * 0.7
	m.rotation.x = -0.8
	var tw := holder.create_tween()
	tw.tween_interval(1.2)
	tw.tween_callback(func() -> void:
		for i in 6:
			var puff := MeshInstance3D.new()
			var sm := SphereMesh.new()
			sm.radius = 0.06
			sm.height = 0.12
			puff.mesh = sm
			var mat := StandardMaterial3D.new()
			mat.albedo_color = Color(0.92, 0.92, 0.95, 0.7)
			mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
			mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
			puff.material_override = mat
			puff.position = Vector3(0.0, 1.72, -0.3)
			parent.add_child(puff)
			var pt := puff.create_tween().set_parallel(true)
			var dir := Vector3(randf_range(-0.25, 0.25), randf_range(0.3, 0.7), randf_range(-0.4, -0.1))
			pt.tween_property(puff, "position", puff.position + dir, 1.6)
			pt.tween_property(puff, "scale", Vector3.ONE * 3.0, 1.6)
			pt.tween_property(mat, "albedo_color:a", 0.0, 1.6)
			pt.chain().tween_callback(puff.queue_free))
	tw.tween_interval(0.4)
	tw.tween_callback(holder.queue_free)

# ------------------------------------------------------------------ effects
## Visible product effects on a person who just consumed something. The
## variant's effect tags map to visuals in data/effects.json ("visuals"):
## glow, zombie, flame, smoke, sparks, cyclops, tiny, rainbow, cosmic.
## Everything reverts after `seconds`.
static func show_effects(parent: Node3D, variant: String, seconds: float = 40.0) -> void:
	var body := parent.get_node_or_null("Body") as Node3D
	if body == null or variant == "":
		return
	var visuals: Array = []
	for e in Effects.tags(variant):
		for v in Game.db.effects.get(e, {}).get("visuals", []):
			if not (v in visuals):
				visuals.append(String(v))
	if visuals.is_empty():
		return
	clear_effects(parent)
	var fx := Node3D.new()
	fx.name = "EffectFX"
	parent.add_child(fx)
	var skins: Array = []
	for n in body.find_children("*", "MeshInstance3D", true, false):
		if String(n.get_meta("part", "")) == "skin":
			skins.append(n)
			var m := ((n as MeshInstance3D).material_override as StandardMaterial3D)
			n.set_meta("orig_color", m.albedo_color)
	var tw := fx.create_tween()
	for v in visuals:
		match v:
			"glow":
				for n in skins:
					var m := ((n as MeshInstance3D).material_override as StandardMaterial3D).duplicate() as StandardMaterial3D
					(n as MeshInstance3D).material_override = m
					m.emission_enabled = true
					m.emission = Color(0.45, 1.0, 0.15)
					m.albedo_color = Color(0.5, 1.0, 0.2)
					m.emission_energy_multiplier = 1.4
				var l := OmniLight3D.new()
				l.light_color = Color(0.5, 1.0, 0.3)
				l.light_energy = 1.2
				l.omni_range = 3.0
				l.position = Vector3(0, 1.3, 0)
				fx.add_child(l)
			"zombie":
				for n in skins:
					var m := ((n as MeshInstance3D).material_override as StandardMaterial3D).duplicate() as StandardMaterial3D
					(n as MeshInstance3D).material_override = m
					m.albedo_color = Color(0.48, 0.58, 0.38)
				for n in body.find_children("*", "MeshInstance3D", true, false):
					if String(n.get_meta("part", "")) == "pupil":
						n.visible = false
				body.rotation.x = 0.12
			"flame":
				_particles(fx, Vector3(0, 2.1, 0), Color(1.0, 0.55, 0.1), 0.09, Vector3(0, 1.6, 0), 0.25, 40, true)
				var l := OmniLight3D.new()
				l.light_color = Color(1.0, 0.6, 0.2)
				l.light_energy = 1.5
				l.omni_range = 3.5
				l.position = Vector3(0, 2.3, 0)
				fx.add_child(l)
			"smoke":
				_particles(fx, Vector3(0, 1.0, 0), Color(0.85, 0.86, 0.88, 0.45), 0.35, Vector3(0, 0.25, 0), 0.6, 30, false)
			"sparks":
				_particles(fx, Vector3(0, 1.1, 0), Color(0.6, 0.95, 1.0), 0.03, Vector3(0, 0.2, 0), 0.7, 60, true, 3.0)
				var l := OmniLight3D.new()
				l.light_color = Color(0.6, 0.9, 1.0)
				l.light_energy = 1.0
				l.omni_range = 3.0
				l.position = Vector3(0, 1.2, 0)
				fx.add_child(l)
				tw.parallel().tween_property(l, "light_energy", 0.2, 0.15).set_trans(Tween.TRANS_BOUNCE)
			"cyclops":
				var head := body.get_node_or_null("Head") as Node3D
				if head != null:
					for n in head.find_children("*", "MeshInstance3D", true, false):
						var part := String(n.get_meta("part", ""))
						if part == "eye" or part == "pupil" or (n as MeshInstance3D).position.y > 0.02 and (n as MeshInstance3D).position.y < 0.13 and absf((n as MeshInstance3D).position.x) > 0.04 and (n as MeshInstance3D).position.z < -0.15:
							n.visible = false
					var e := _mesh(head, _sphere(0.075), Vector3(0, 0.06, -0.16), Color(0.97, 0.97, 0.95))
					e.set_meta("fx_added", true)
					var pu := _mesh(head, _sphere(0.032), Vector3(0, 0.055, -0.225), Color(0.06, 0.05, 0.05))
					pu.set_meta("fx_added", true)
			"tiny":
				parent.set_meta("orig_scale", parent.scale)
				parent.create_tween().tween_property(parent, "scale", Vector3.ONE * 0.55, 1.2)
			"rainbow", "cosmic":
				# gradual whole-body colour shift through fantasy colours
				var cols := [Color(0.3, 0.55, 1.0), Color(0.6, 0.3, 1.0), Color(1.0, 0.35, 0.8), Color(0.3, 1.0, 0.8)] if v == "rainbow" else [Color(0.25, 0.3, 0.9), Color(0.45, 0.2, 0.75)]
				for n in skins:
					var m := ((n as MeshInstance3D).material_override as StandardMaterial3D).duplicate() as StandardMaterial3D
					(n as MeshInstance3D).material_override = m
					var st := fx.create_tween().set_loops(4 if v == "rainbow" else 1)
					for c in cols:
						st.tween_property(m, "albedo_color", c, 2.5)
	tw.tween_interval(seconds)
	tw.tween_callback(func() -> void: clear_effects(parent))

static func _particles(parent: Node3D, pos: Vector3, color: Color, size: float, vel: Vector3, spread: float, amount: int, glow: bool, life: float = 1.2) -> void:
	var p := CPUParticles3D.new()
	p.position = pos
	p.amount = amount
	p.lifetime = life
	p.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
	p.emission_sphere_radius = spread
	p.direction = vel.normalized() if vel.length() > 0 else Vector3.UP
	p.spread = 25.0
	p.initial_velocity_min = vel.length() * 0.6
	p.initial_velocity_max = vel.length() * 1.2
	p.gravity = Vector3.ZERO
	p.scale_amount_min = 0.6
	p.scale_amount_max = 1.4
	var sm := SphereMesh.new()
	sm.radius = size
	sm.height = size * 2.0
	sm.radial_segments = 6
	sm.rings = 3
	var m := StandardMaterial3D.new()
	m.albedo_color = color
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	if color.a < 1.0:
		m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	if glow:
		m.emission_enabled = true
		m.emission = color
		m.emission_energy_multiplier = 2.0
	m.vertex_color_use_as_albedo = false
	sm.material = m
	p.mesh = sm
	var curve := Curve.new()
	curve.add_point(Vector2(0, 1))
	curve.add_point(Vector2(1, 0.1))
	p.scale_amount_curve = curve
	parent.add_child(p)

static func clear_effects(parent: Node3D) -> void:
	var fx := parent.get_node_or_null("EffectFX")
	if fx != null:
		fx.free()
	if parent.has_meta("orig_scale"):
		parent.scale = parent.get_meta("orig_scale")
		parent.remove_meta("orig_scale")
	var body := parent.get_node_or_null("Body") as Node3D
	if body == null:
		return
	body.rotation.x = 0.0
	for n in body.find_children("*", "MeshInstance3D", true, false):
		if n.has_meta("fx_added"):
			n.queue_free()
			continue
		n.visible = true
		if n.has_meta("orig_color"):
			var m := ((n as MeshInstance3D).material_override as StandardMaterial3D).duplicate() as StandardMaterial3D
			m.albedo_color = n.get_meta("orig_color")
			m.emission_enabled = false
			(n as MeshInstance3D).material_override = m
