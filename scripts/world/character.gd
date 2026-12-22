class_name Character
extends RefCounted
## Stylised cartoon people built from procedural meshes (CharMesh): egg-shaped
## head, big lidded eyes, slim limbs, simple clothing. Faces -Z,
## so look_at() turns them toward where they walk. No external assets.
##
## look keys (all optional): skin, shirt, pants, shoes, hair (color),
## stripe (color, striped shirt), hood (bool), long (long sleeves), chain (color),
## hair_style ("short" | "curly" | "long" | "bun" | "cap" | "beanie" | "bald" | "mohawk"),
## cap (color), lids (0 = wide awake .. 1 = sleepy), height (meters),
## glasses (bool), shades (bool, dark lenses), wrinkles (bool), mood (-1..1 mouth), brows (color),
## beard_style ("goatee" | "full" | "mustache"), vest (color), beard (bool), tie (color), jacket (color,
## open long jacket), bandana (color, over mouth and nose), headband (color),
## uniform ("patrol" | "traffic" | "sergeant" | "tactical": see Uniform, sets hair_style "peaked" / "helmet")

## Render layer of all character meshes (bit 11), lit by World.face_light.
const LIGHT_LAYER := 1 << 10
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
	var styles := ["short", "short", "curly", "long", "bun", "cap", "beanie", "bald"]
	var look := {
		"skin": SKINS[rng.randi_range(0, SKINS.size() - 1)],
		"shirt": shirts[rng.randi_range(0, shirts.size() - 1)],
		"pants": pants[rng.randi_range(0, pants.size() - 1)],
		"hair": hairs[rng.randi_range(0, hairs.size() - 1)],
		"hair_style": styles[rng.randi_range(0, styles.size() - 1)],
		"cap": shirts[rng.randi_range(0, shirts.size() - 1)].darkened(0.2),
		"lids": rng.randf_range(0.0, 0.6),
		"height": rng.randf_range(1.62, 1.85),
	}
	if rng.randf() < 0.3:
		look["jacket"] = [Color(0.55, 0.35, 0.12), Color(0.2, 0.22, 0.28), Color(0.35, 0.15, 0.12), Color(0.3, 0.35, 0.25)][rng.randi_range(0, 3)]
	if rng.randf() < 0.3:
		look["beard"] = true
	if rng.randf() < 0.25:
		look["wrinkles"] = true
	return look

static func _mesh(parent: Node3D, mesh: Mesh, pos: Vector3, color: Color, rot: Vector3 = Vector3.ZERO, scl: Vector3 = Vector3.ONE, emission: float = 0.0) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	mi.position = pos
	mi.rotation = rot
	mi.scale = scl
	mi.material_override = Geo.mat(color, emission, 0.7)
	mi.layers = 1 | LIGHT_LAYER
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

static func _part(parent: Node3D, mesh: Mesh, pos: Vector3, color: Color, part: String = "") -> MeshInstance3D:
	var mi := _mesh(parent, mesh, pos, color)
	if part != "":
		mi.set_meta("part", part)
	return mi

## Marks lids, brows, shadows and glasses so the cyclops effect can hide them.
static func _eye_area(mi: MeshInstance3D) -> void:
	mi.set_meta("eye_area", true)

static var _shade_mats: Dictionary = {}

## Unlit-looking soft shadow tone for the rings around the eyes.
static func _shade_mat(skin: Color) -> StandardMaterial3D:
	var key := skin.to_html()
	if not _shade_mats.has(key):
		var m := StandardMaterial3D.new()
		m.albedo_color = skin.darkened(0.68)
		m.vertex_color_use_as_albedo = true
		m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		m.roughness = 1.0
		_shade_mats[key] = m
	return _shade_mats[key]

## Which beard a person wears: look.beard_style, else a stable pick.
static func beard_style(look: Dictionary) -> String:
	if look.has("beard_style"):
		return String(look["beard_style"])
	return ["goatee", "full", "mustache"][absi(hash(str(look.get("hair")) + str(look.get("shirt")))) % 3]

## Builds the body under a new child node "Body" and returns it.
static func build(parent: Node3D, look: Dictionary) -> Node3D:
	var root := Node3D.new()
	root.name = "Body"
	parent.add_child(root)
	root.scale = Vector3(1, float(look.get("height", 1.75)) / 1.75, 1)
	var skin := c(look.get("skin"), SKINS[0])
	var shirt := c(look.get("shirt"), Color(0.3, 0.5, 0.7))
	var pants := c(look.get("pants"), Color(0.2, 0.22, 0.3))
	var shoes := c(look.get("shoes"), Color(0.16, 0.11, 0.08))
	# legs, shoes, hips, belt
	for sx in [-0.072, 0.072]:
		_part(root, CharMesh.leg(), Vector3(sx, 0.47, 0), pants).set_meta("leg", sx)
		_part(root, CharMesh.shoe(), Vector3(sx, 0.04, -0.01), shoes).set_meta("shoe", sx)
	_part(root, CharMesh.hips(), Vector3.ZERO, pants)
	_part(root, CharMesh.belt(), Vector3.ZERO, Color(0.1, 0.08, 0.07))
	_part(root, _box(Vector3(0.05, 0.036, 0.012)), Vector3(0, 0.965, -0.104), Color(0.78, 0.78, 0.74))
	# torso and outer clothing
	_part(root, CharMesh.torso(), Vector3.ZERO, shirt)
	if look.has("stripe"):
		for k in 4:
			_part(root, CharMesh.torso_band(1.03 + k * 0.1, 1.07 + k * 0.1, 0.004), Vector3.ZERO, c(look["stripe"], Color.NAVY_BLUE))
	if bool(look.get("hood", false)):
		# rolled hood behind the neck, pouch and cords in front
		_part(root, CharMesh.tube([[1.4, 0.12, 0.05, 0, 0.09], [1.44, 0.15, 0.075, 0, 0.085], [1.5, 0.15, 0.08, 0, 0.075], [1.55, 0.11, 0.05, 0, 0.07]], 14), Vector3.ZERO, shirt.darkened(0.12))
		_part(root, _box(Vector3(0.18, 0.1, 0.016)), Vector3(0, 1.06, -0.104), shirt.darkened(0.12))
		for sx in [-0.03, 0.03]:
			_part(root, _box(Vector3(0.008, 0.13, 0.008)), Vector3(sx, 1.37, -0.102), Color(0.92, 0.92, 0.9))
	if look.has("chain"):
		var gold := c(look["chain"], Color.GOLD)
		for k in 13:
			var a := lerpf(-1.25, 1.25, k / 12.0)
			var link := _part(root, _ball(0.0105), Vector3(sin(a) * 0.085, 1.44 - cos(a) * 0.115, -0.088 - cos(a) * 0.03), gold)
			link.material_override = Geo.mat(gold, 0.12, 0.25)
		var medal := _part(root, _cyl(0.03, 0.01), Vector3(0, 1.3, -0.124), gold)
		medal.rotation.x = PI / 2
		medal.material_override = Geo.mat(gold, 0.15, 0.25)
	var sleeve := shirt
	if look.has("jacket"):
		sleeve = c(look["jacket"], Color(0.1, 0.08, 0.06))
		_part(root, CharMesh.coat(0.42, 0.91, 1.49, 0.016), Vector3.ZERO, sleeve)
	if look.has("vest"):
		_part(root, CharMesh.coat(0.05, 0.98, 1.44, 0.014), Vector3.ZERO, c(look["vest"], Color.ORANGE))
	if look.has("tie"):
		_part(root, _box(Vector3(0.1, 0.045, 0.03)), Vector3(0, 1.485, -0.068), Color(0.95, 0.95, 0.95))
		_part(root, _box(Vector3(0.036, 0.4, 0.012)), Vector3(0, 1.26, -0.104), c(look["tie"], Color.RED))
	if look.has("uniform"):
		Uniform.dress(root, look)
	var first_arm := root.get_child_count()
	# arms: long sleeves under a jacket, else a T-shirt sleeve and bare arm
	for side in [-1.0, 1.0]:
		if look.has("jacket") or look.has("tie") or bool(look.get("long", false)):
			_part(root, CharMesh.arm(side, 0.0, 1.0, 0.008), Vector3.ZERO, sleeve)
		else:
			_part(root, CharMesh.arm(side, 0.01, 0.97, 0.0), Vector3.ZERO, skin, "skin")
			_part(root, CharMesh.arm(side, 0.58, 1.001, 0.009), Vector3.ZERO, sleeve)
		_part(root, CharMesh.hand(side), Vector3.ZERO, skin, "skin")
		_part(root, CharMesh.thumb(side), Vector3.ZERO, skin, "skin")
	# everything built since then hangs on an arm: remember the side for animate()
	var per := (root.get_child_count() - first_arm) / 2
	for i in range(first_arm, root.get_child_count()):
		root.get_child(i).set_meta("arm", -1.0 if i - first_arm < per else 1.0)
	_part(root, CharMesh.neck(), Vector3.ZERO, skin, "skin")
	_build_head(root, look, skin)
	return root

## Egg-shaped head with big bulging eyes, heavy lids, dark rings, blocky
## brows, a plain line mouth and flat beards that follow the face.
static func _build_head(root: Node3D, look: Dictionary, skin: Color) -> void:
	var hair := c(look.get("hair"), Color(0.15, 0.1, 0.06))
	var head := Node3D.new()
	head.name = "Head"
	head.position = Vector3(0, 1.8, -0.02)
	root.add_child(head)
	_part(head, CharMesh.head(), Vector3.ZERO, skin, "skin")
	var lids := clampf(float(look.get("lids", 0.2)), 0.0, 1.0)
	var gaze := float(look.get("gaze", (absi(hash(str(look.get("shirt")))) % 5 - 2) * 0.09))
	for side in [-1.0, 1.0]:
		var shade := MeshInstance3D.new()
		shade.mesh = CharMesh.eye_shade(side)
		shade.material_override = _shade_mat(skin)
		shade.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		head.add_child(shade)
		_eye_area(shade)
		var e := Vector3(side * CharMesh.EYE_X, CharMesh.EYE_Y, CharMesh.EYE_Z)
		_part(head, _ball(CharMesh.EYE_R), e, Color(0.97, 0.97, 0.95), "eye")
		var look_dir := Vector3(sin(gaze), -0.06, -cos(gaze)).normalized()
		var pupil := _part(head, _ball(0.0155), e + look_dir * (CharMesh.EYE_R - 0.0005), Color(0.05, 0.045, 0.045), "pupil")
		pupil.scale = Vector3(1, 1, 0.16)
		pupil.rotation.y = -gaze
		var up := _part(head, CharMesh.lid(lerpf(44.0, 12.0, lids), 115.0), e, skin, "skin")
		var low := _part(head, CharMesh.lid(-115.0, lerpf(-46.0, -24.0, lids)), e, skin, "skin")
		var brow := _part(head, CharMesh.brow(side), Vector3.ZERO, c(look.get("brows"), hair))
		for n in [up, low, brow]:
			_eye_area(n)
		if bool(look.get("wrinkles", false)):
			for w in CharMesh.wrinkles(side):
				_eye_area(_part(head, w, Vector3.ZERO, skin.darkened(0.28)))
	if bool(look.get("beard", false)):
		_part(head, CharMesh.beard(beard_style(look)), Vector3.ZERO, c(look.get("beard_color"), hair))
	_part(head, CharMesh.mouth(float(look.get("mood", (absi(hash(str(look.get("hair")) + str(look.get("pants")))) % 5 - 2) * 0.5))), Vector3.ZERO, Color(0.08, 0.05, 0.05))
	if bool(look.get("glasses", false)):
		var frame := Color(0.07, 0.07, 0.09)
		for side in [-1.0, 1.0]:
			if bool(look.get("shades", false)):
				_eye_area(_part(head, _box(Vector3(0.118, 0.078, 0.012)), Vector3(side * 0.073, 0.045, -0.208), frame))
			else:
				for y in [-0.045, 0.045]:
					_eye_area(_part(head, _box(Vector3(0.12, 0.011, 0.012)), Vector3(side * 0.075, 0.045 + y, -0.208), frame))
				for x in [-0.057, 0.057]:
					_eye_area(_part(head, _box(Vector3(0.011, 0.1, 0.012)), Vector3(side * 0.075 + x, 0.045, -0.208), frame))
			var temple := _part(head, _box(Vector3(0.01, 0.014, 0.22)), Vector3(side * 0.158, 0.06, -0.1), frame)
			temple.rotation.y = side * 0.12
			_eye_area(temple)
		_eye_area(_part(head, _box(Vector3(0.05, 0.014, 0.012)), Vector3(0, 0.06, -0.208), frame))
	if look.has("bandana"):
		_part(head, CharMesh.band(-0.25, -0.04, 0.013), Vector3.ZERO, c(look["bandana"], Color.PURPLE))
	_build_hair(head, look, hair)
	if look.has("headband"):
		_part(head, CharMesh.band(0.145, 0.185, 0.034), Vector3.ZERO, c(look["headband"], Color.RED))

static func _build_hair(head: Node3D, look: Dictionary, hair: Color) -> void:
	match String(look.get("hair_style", "short")):
		"short", "long", "curly":
			_part(head, CharMesh.hair(String(look.get("hair_style", "short"))), Vector3.ZERO, hair)
		"bun":
			_part(head, CharMesh.hair("short"), Vector3.ZERO, hair)
			_part(head, _ball(0.075), Vector3(0, 0.24, 0.13), hair)
		"mohawk":
			for i in 7:
				var a := lerpf(-0.95, 1.5, i / 6.0)
				var spike := _part(head, _box(Vector3(0.036, 0.12, 0.075)), Vector3(0, 0.07 + cos(a) * 0.225, sin(a) * 0.215), hair)
				spike.rotation.x = a
		"cap", "beanie":
			var style := String(look["hair_style"])
			var col := c(look.get("cap"), Color(0.2, 0.6, 0.3))
			_part(head, CharMesh.hair("under"), Vector3.ZERO, hair)
			_part(head, CharMesh.hat(style), Vector3.ZERO, col)
			if style == "cap":
				_part(head, CharMesh.visor(), Vector3.ZERO, col.darkened(0.15))
		"fedora", "cowboy":
			var wide := String(look["hair_style"]) == "cowboy"
			var hc := c(look.get("cap"), Color(0.3, 0.2, 0.15))
			_part(head, CharMesh.hair("under"), Vector3.ZERO, hair)
			var br := 0.36 if wide else 0.29
			_part(head, CharMesh.tube([[0.135, 0.17, 0.18], [0.13, br, br + 0.02], [0.145, br, br + 0.02], [0.15, 0.17, 0.18]], 26), Vector3.ZERO, hc)
			_part(head, CharMesh.tube([[0.13, 0.19, 0.2], [0.25, 0.175, 0.19], [0.33 if wide else 0.3, 0.15, 0.175], [0.3 if wide else 0.275, 0.07, 0.13], [0.295 if wide else 0.27, 0.01, 0.02]], 26), Vector3.ZERO, hc)
			_part(head, CharMesh.tube([[0.15, 0.185, 0.195], [0.152, 0.196, 0.206], [0.185, 0.193, 0.203], [0.187, 0.18, 0.19]], 26), Vector3.ZERO, hc.darkened(0.5))
			if wide:
				for sx in [-1.0, 1.0]:
					var curl := _part(head, _capsule(0.03, 0.42), Vector3(sx * 0.33, 0.16, 0), hc.lightened(0.06))
					curl.rotation.x = PI / 2
		"crown":
			_part(head, CharMesh.hair("short"), Vector3.ZERO, hair)
			var gc := c(look.get("cap"), Color.GOLD)
			var cr := _part(head, CharMesh.tube([[0.18, 0.17, 0.18], [0.182, 0.196, 0.206], [0.25, 0.2, 0.21], [0.252, 0.175, 0.185]], 26), Vector3.ZERO, gc)
			cr.material_override = Geo.mat(gc, 0.2, 0.25)
			for k in 8:
				var a := TAU * k / 8.0
				var pk := CylinderMesh.new()
				pk.top_radius = 0.0
				pk.bottom_radius = 0.04
				pk.height = 0.09
				var pm := _part(head, pk, Vector3(cos(a) * 0.19, 0.29, sin(a) * 0.2), gc)
				pm.material_override = cr.material_override
				_part(head, _ball(0.014), Vector3(cos(a) * 0.2, 0.215, sin(a) * 0.21), [Color(0.9, 0.15, 0.25), Color(0.2, 0.5, 0.95)][k % 2])
		"peaked", "helmet":
			Uniform.headgear(head, look, hair)

static func _ball(r: float) -> SphereMesh:
	var m := _sphere(r)
	m.radial_segments = 24
	m.rings = 14
	return m

## [node, pivot, side, is_leg] of everything that swings while walking.
static func _limbs(body: Node3D) -> Array:
	if body.has_meta("limbs"):
		return body.get_meta("limbs")
	var out: Array = []
	for n in body.get_children():
		if n.has_meta("arm"):
			var s := float(n.get_meta("arm"))
			out.append([n, Vector3(s * 0.15, 1.42, 0), s, false, (n as Node3D).transform])
		elif n.has_meta("leg") or n.has_meta("shoe"):
			var sx := float(n.get_meta("leg") if n.has_meta("leg") else n.get_meta("shoe"))
			out.append([n, Vector3(sx, 0.9, 0), signf(sx), true, (n as Node3D).transform])
	body.set_meta("limbs", out)
	return out

## Swing arms and legs: legs / arms are angles in radians for the left side,
## the right side mirrors them. arm_r lifts the right arm on its own.
static func pose(body: Node3D, legs: float, arms: float, arm_r: float = 0.0, arm_l: float = 0.0) -> void:
	for l in _limbs(body):
		if not is_instance_valid(l[0]):
			continue
		var s: float = l[2]
		var a: float = legs * -s if l[3] else arms * s + (arm_r if s > 0.0 else arm_l)
		var piv: Vector3 = l[1]
		var turn := Transform3D(Basis(Vector3.RIGHT, a), piv) * Transform3D(Basis(), -piv)
		(l[0] as Node3D).transform = turn * (l[4] as Transform3D)
	body.set_meta("posed", legs != 0.0 or arms != 0.0 or arm_r != 0.0 or arm_l != 0.0)

## Put a weapon (or anything held) into the right hand.
static func hold(body: Node3D, item_id: String) -> void:
	var old := body.get_node_or_null("Held")
	if old != null:
		body.remove_child(old)
		old.queue_free()
	body.remove_meta("limbs")
	if item_id == "":
		return
	var h := Node3D.new()
	h.name = "Held"
	h.set_meta("arm", 1.0)
	h.position = Vector3(0.27, 0.79, -0.045)
	h.rotation = Vector3(-1.35, 0, 0)
	body.add_child(h)
	if GunModels.has(item_id):
		h.rotation = Vector3(-PI / 2, 0, 0)
		GunModels.build(h, item_id).rotation.x = 0.0
		return
	WeaponModels.build(h, item_id)

## Walk cycle: legs and arms swing, the body bobs a little. Standing people
## look around. arm_r keeps the right arm raised (weapon ready).
static func animate(body: Node3D, moving: bool, t: float, arm_r: float = 0.0) -> void:
	if body == null or bool(body.get_meta("sitting", false)):
		return
	if moving:
		var k := t * 8.0
		pose(body, sin(k) * 0.52, sin(k) * 0.42, arm_r)
		body.rotation.z = sin(k) * 0.018
		body.position.y = absf(cos(k)) * 0.025
	else:
		if bool(body.get_meta("posed", false)) or arm_r != 0.0:
			pose(body, 0.0, 0.0, arm_r)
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
	pose(body, 0.0, 0.0)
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
				shin.mesh = _capsule(0.055, 0.46)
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
			(c as Node3D).position = Vector3(sx2, 0.42, -0.52) if on else Vector3(sx2, 0.04, -0.01)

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
		for i in (0 if PillDesign.is_pill(item_id) else 6):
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
						if part == "eye" or part == "pupil" or bool(n.get_meta("eye_area", false)):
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
