class_name Character
extends RefCounted
## Stylised low-poly cartoon people built from primitives: big oval head,
## slim limbs, drawn eyes with lids, hair/cap, simple clothing. Faces -Z,
## so look_at() turns them toward where they walk. No external assets.
##
## look keys (all optional): skin, shirt, pants, shoes, hair (color),
## hair_style ("short" | "long" | "bun" | "cap" | "bald" | "mohawk"),
## cap (color), lids (0 = wide awake .. 1 = sleepy), height (meters),
## glasses (bool), vest (color), beard (bool)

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
		_mesh(root, _capsule(0.075, 0.86), Vector3(sx, 0.47, 0), pants)
		_mesh(root, _box(Vector3(0.13, 0.08, 0.24)), Vector3(sx, 0.04, -0.04), shoes)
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
		_:
			pass
	return root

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
