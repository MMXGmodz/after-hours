class_name Character
extends RefCounted
## Stylised cartoon people built from procedural meshes (CharMesh): egg-shaped
## head, big lidded eyes, slim limbs, simple clothing. Faces -Z,
## so look_at() turns them toward where they walk. No external assets.
##
## look keys (all optional): skin, shirt, pants, shoes, hair (color),
## stripe (color, striped shirt), hood (bool), long (long sleeves), chain (color),
## hair_style ("short" | "side" | "curly" | "afro" | "long" | "bun" | "ponytail" | "cap" | "flatcap" | "beanie" | "bald" | "mohawk"),
## shirt_style ("tee" | "plaid" | "polo" | "sweat"; else a stable pick), shorts (bool), build (0.92 slim .. 1.12 broad),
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
	var styles := ["short", "side", "curly", "afro", "long", "ponytail", "bun", "cap", "flatcap", "beanie", "bald"]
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
	if rng.randf() < 0.15 and not look.has("jacket"):
		look["shorts"] = true
	return look

## Small parts (seams, buttons, laces) disappear beyond this many metres.
const DETAIL_RANGE := 26.0
static var _mats: Dictionary = {}
static var _blob_mat: StandardMaterial3D

## Material of a body part. kind: "skin", "gloss" (eyes), a Surf surface
## ("fabric", "denim", "plaid", "hair", "metal") or "" for plain colour.
static func stuff(kind: String, color: Color) -> StandardMaterial3D:
	var key := kind + color.to_html()
	if _mats.has(key):
		return _mats[key]
	var m: StandardMaterial3D
	if kind == "" or kind == "gloss":
		m = Geo.mat(color, 0.0, 0.7 if kind == "" else 0.12).duplicate()
	elif kind == "skin":
		m = StandardMaterial3D.new()
		m.albedo_color = color
		m.roughness = 0.58
		m.metallic_specular = 0.35
		m.rim_enabled = true
		m.rim = 0.22
		m.rim_tint = 0.7
	else:
		m = Surf.std(kind, color, 0.0, 0.5 if kind == "metal" else 0.8, false, 0.7 if kind == "metal" else 0.0).duplicate()
		m.normal_scale = {"hair": 0.9, "metal": 0.2, "denim": 0.8}.get(kind, 0.7)
	m.vertex_color_use_as_albedo = true
	_mats[key] = m
	return m

static func _mesh(parent: Node3D, mesh: Mesh, pos: Vector3, color: Color, rot: Vector3 = Vector3.ZERO, scl: Vector3 = Vector3.ONE, emission: float = 0.0) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	mi.position = pos
	mi.rotation = rot
	mi.scale = scl
	mi.material_override = Geo.mat(color, emission, 0.7) if emission > 0.0 else stuff("", color)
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
		if part == "skin":
			mi.material_override = stuff("skin", color)
		elif part == "eye" or part == "pupil":
			mi.material_override = stuff("gloss", color)
	return mi

## Body part made of a certain material (see stuff()).
static func _cloth(parent: Node3D, mesh: Mesh, kind: String, color: Color, pos: Vector3 = Vector3.ZERO) -> MeshInstance3D:
	var mi := _mesh(parent, mesh, pos, color)
	mi.material_override = stuff(kind, color)
	mi.set_meta("stuff", kind)
	return mi

## Seams, buttons and the like: no shadow, gone in the distance.
static func _detail(mi: MeshInstance3D) -> MeshInstance3D:
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.visibility_range_end = DETAIL_RANGE
	return mi

## Hang a part on an arm (side -1 / 1) or a leg; low = below elbow or knee.
static func _on_arm(mi: Node3D, side: float, low: bool = false) -> Node3D:
	mi.set_meta("arm", side)
	mi.set_meta("low", low)
	return mi

static func _on_leg(mi: Node3D, side: float, low: bool = false) -> Node3D:
	mi.set_meta("leg", side * 0.076)
	mi.set_meta("low", low)
	return mi

static func _pick(look: Dictionary, salt: String, n: int) -> int:
	return absi(hash(str(look.get("hair")) + str(look.get("shirt")) + str(look.get("pants")) + salt)) % n

## What the top is: look.shirt_style, else a stable pick per person.
static func shirt_style(look: Dictionary) -> String:
	if look.has("tie") or look.has("uniform"):
		return "shirt"
	if bool(look.get("hood", false)):
		return "sweat"
	if look.has("shirt_style"):
		return String(look["shirt_style"])
	if look.has("stripe"):
		return "tee"
	return ["tee", "plaid", "tee", "polo", "sweat"][_pick(look, "top", 5)]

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
## Soft dark patch under the feet: keeps people planted on the ground in the
## shade and at night, where no light throws a real shadow.
static func _ground_shadow(parent: Node3D) -> void:
	if _blob_mat == null:
		var g := Gradient.new()
		g.set_color(0, Color(0, 0, 0, 0.55))
		g.set_color(1, Color(0, 0, 0, 0.0))
		var t := GradientTexture2D.new()
		t.gradient = g
		t.fill = GradientTexture2D.FILL_RADIAL
		t.fill_from = Vector2(0.5, 0.5)
		t.fill_to = Vector2(0.5, 0.0)
		_blob_mat = StandardMaterial3D.new()
		_blob_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		_blob_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		_blob_mat.albedo_texture = t
		_blob_mat.render_priority = -1
	var q := PlaneMesh.new()
	q.size = Vector2(0.78, 0.62)
	var mi := MeshInstance3D.new()
	mi.name = "GroundShadow"
	mi.mesh = q
	mi.material_override = _blob_mat
	mi.position.y = 0.022
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.visibility_range_end = DETAIL_RANGE
	parent.add_child(mi)

static func build(parent: Node3D, look: Dictionary) -> Node3D:
	var root := Node3D.new()
	root.name = "Body"
	parent.add_child(root)
	var wide := float(look.get("build", 0.95 + _pick(look, "build", 5) * 0.035))
	root.scale = Vector3(wide, float(look.get("height", 1.75)) / 1.75, wide)
	var skin := c(look.get("skin"), SKINS[0])
	var shirt := c(look.get("shirt"), Color(0.3, 0.5, 0.7))
	_ground_shadow(parent)
	_build_legs(root, look, skin)
	var style := shirt_style(look)
	var cloth := "plaid" if style == "plaid" else "fabric"
	var dark := shirt.darkened(0.22)
	# top, with a ribbed neck or a real collar
	_cloth(root, CharMesh.torso(), cloth, shirt)
	match style:
		"tee", "sweat":
			_cloth(root, CharMesh.tube([[1.478, 0.092, 0.078], [1.481, 0.103, 0.0895], [1.492, 0.0985, 0.0885], [1.503, 0.089, 0.083], [1.504, 0.07, 0.068]], 28), "fabric", shirt.darkened(0.12))
			if style == "sweat":
				_cloth(root, CharMesh.torso_band(0.95, 1.0, 0.009), "fabric", shirt.darkened(0.16))
		_:
			_cloth(root, CharMesh.collar(0.34 if style != "shirt" else 0.12, 0.03, 0.024), cloth, shirt.lightened(0.06))
			var low := 1.24 if style == "polo" else 0.95
			_detail(_cloth(root, CharMesh.patch(CharMesh.TORSO, -0.1, 0.1, low, 1.475, 0.0045), cloth, shirt.lightened(0.05)))
			for k in (2 if style == "polo" else 5):
				var by := 1.43 - k * 0.095
				_detail(_part(root, _ball(0.0065), CharMesh._on(CharMesh.TORSO, 0.0, by, 0.005), Color(0.93, 0.92, 0.88))).scale.z = 0.5
	if style in ["plaid", "shirt"] and not look.has("uniform"):
		# breast pocket
		_detail(_cloth(root, CharMesh.patch(CharMesh.TORSO, -0.72, -0.34, 1.23, 1.325, 0.005), cloth, shirt.darkened(0.08)))
	elif style == "tee" and not look.has("stripe") and _pick(look, "print", 3) == 0:
		# two rings of colour across the chest
		var tint := Color.from_hsv(shirt.h, shirt.s * 0.5, 0.95) if shirt.v < 0.75 else Color(0.96, 0.95, 0.92)
		_detail(_cloth(root, CharMesh.torso_band(1.2, 1.255, 0.0035), "fabric", tint))
		_detail(_cloth(root, CharMesh.torso_band(1.27, 1.282, 0.0035), "fabric", tint))
	if look.has("stripe"):
		for k in 4:
			_cloth(root, CharMesh.torso_band(1.03 + k * 0.1, 1.07 + k * 0.1, 0.0045), "fabric", c(look["stripe"], Color.NAVY_BLUE))
	if bool(look.get("hood", false)):
		# rolled hood behind the neck, pouch and cords in front
		_cloth(root, CharMesh.sweep([[Vector3(-0.085, 1.475, -0.055), 0.02, 0.022], [Vector3(-0.118, 1.495, 0.0), 0.034, 0.036], [Vector3(-0.085, 1.505, 0.075), 0.045, 0.05], [Vector3(0, 1.5, 0.11), 0.052, 0.062],
			[Vector3(0.085, 1.505, 0.075), 0.045, 0.05], [Vector3(0.118, 1.495, 0.0), 0.034, 0.036], [Vector3(0.085, 1.475, -0.055), 0.02, 0.022]], 14, true, true, Vector3.UP), "fabric", shirt.darkened(0.08))
		_detail(_cloth(root, CharMesh.patch(CharMesh.TORSO, -0.75, 0.75, 1.02, 1.13, 0.009), "fabric", shirt.darkened(0.08)))
		for sx in [-0.032, 0.032]:
			_detail(_part(root, CharMesh.sweep([[Vector3(sx, 1.34, -0.118), 0.004, 0.004], [Vector3(sx * 1.1, 1.42, -0.112), 0.004, 0.004], [Vector3(sx * 1.4, 1.48, -0.088), 0.004, 0.004]], 6), Vector3.ZERO, Color(0.92, 0.92, 0.9)))
	if look.has("chain"):
		var gold := c(look["chain"], Color.GOLD)
		for k in 15:
			var a := lerpf(-1.25, 1.25, k / 14.0)
			var link := _detail(_part(root, _ball(0.0095), Vector3(sin(a) * 0.09, 1.455 - cos(a) * 0.115, -0.09 - cos(a) * 0.03), gold))
			link.material_override = Geo.mat(gold, 0.12, 0.25)
		var medal := _part(root, _cyl(0.03, 0.01), Vector3(0, 1.312, -0.126), gold)
		medal.rotation.x = PI / 2
		medal.material_override = Geo.mat(gold, 0.15, 0.25)
	var sleeve := shirt
	if look.has("jacket"):
		sleeve = c(look["jacket"], Color(0.1, 0.08, 0.06))
		cloth = "fabric"
		_cloth(root, CharMesh.coat(0.42, 0.925, 1.5, 0.018), "fabric", sleeve)
		_cloth(root, CharMesh.collar(0.5, 0.055, 0.028, 0.016), "fabric", sleeve.lightened(0.05))
		for side in [-1.0, 1.0]:
			# zip along the opening, hem and slanted pocket
			var a0: float = side * 0.43
			_detail(_cloth(root, CharMesh.patch(CharMesh.TORSO, minf(a0, a0 + side * 0.035), maxf(a0, a0 + side * 0.035), 0.95, 1.46, 0.004, 0.021), "metal", Color(0.7, 0.7, 0.72)))
			_detail(_cloth(root, CharMesh.patch(CharMesh.TORSO, minf(a0, side * 3.1), maxf(a0, side * 3.1), 0.925, 0.968, 0.0045, 0.025), "fabric", sleeve.darkened(0.18)))
			_detail(_cloth(root, CharMesh.patch(CharMesh.TORSO, minf(side * 0.72, side * 0.8), maxf(side * 0.72, side * 0.8), 1.02, 1.13, 0.004, 0.022), "fabric", sleeve.darkened(0.35)))
	if look.has("vest"):
		var vc := c(look["vest"], Color.ORANGE)
		_cloth(root, CharMesh.coat(0.16, 0.95, 1.45, 0.014), "fabric", vc)
		for side in [-1.0, 1.0]:
			_detail(_cloth(root, CharMesh.patch(CharMesh.TORSO, minf(side * 0.42, side * 0.85), maxf(side * 0.42, side * 0.85), 1.05, 1.14, 0.005, 0.018), "fabric", vc.darkened(0.14)))
	if look.has("tie"):
		var tc := c(look["tie"], Color.RED)
		_cloth(root, CharMesh.sweep([[Vector3(0, 1.462, -0.103), 0.013, 0.01], [Vector3(0, 1.49, -0.09), 0.021, 0.014]], 10), "fabric", tc)
		_cloth(root, CharMesh.sweep([[Vector3(0, 1.0, -0.106), 0.004, 0.004], [Vector3(0, 1.045, -0.108), 0.031, 0.005], [Vector3(0, 1.25, -0.119), 0.023, 0.005], [Vector3(0, 1.45, -0.106), 0.013, 0.006]], 10), "fabric", tc)
	if look.has("uniform"):
		Uniform.dress(root, look)
	_build_arms(root, look, skin, sleeve, cloth, style)
	_part(root, CharMesh.neck(), Vector3.ZERO, skin, "skin")
	_build_head(root, look, skin)
	(root.get_node("Head") as Node3D).scale = Vector3(1.0 / wide, 1.0, 1.0 / wide)
	return root

static func _build_legs(root: Node3D, look: Dictionary, skin: Color) -> void:
	var pants := c(look.get("pants"), Color(0.2, 0.22, 0.3))
	var shoes := c(look.get("shoes"), Color(0.2, 0.13, 0.085))
	var suit := look.has("uniform") or look.has("tie")
	var cloth := "fabric" if suit else "denim"
	var shorts := bool(look.get("shorts", false)) and not suit
	var seam := pants.lightened(0.16) if not suit else pants.darkened(0.2)
	for side in [-1.0, 1.0]:
		_on_leg(_cloth(root, CharMesh.leg(side, "thigh", 0.008 if shorts else 0.0), cloth, pants), side)
		if shorts:
			_on_leg(_part(root, CharMesh.bare_shin(side), Vector3.ZERO, skin, "skin"), side, true)
			_on_leg(_cloth(root, CharMesh.tube([[0.06, 0.034, 0.038, side * 0.076, 0.012], [0.07, 0.038, 0.042, side * 0.076, 0.012], [0.17, 0.038, 0.043, side * 0.076, 0.012], [0.175, 0.03, 0.034, side * 0.076, 0.012]], 14), "fabric", Color(0.88, 0.88, 0.86)), side, true)
		else:
			_on_leg(_cloth(root, CharMesh.leg(side, "shin"), cloth, pants), side, true)
			if not suit:
				_on_leg(_detail(_cloth(root, CharMesh.tube([[0.066, 0.046, 0.053, side * 0.076, 0.008], [0.068, 0.056, 0.063, side * 0.076, 0.008], [0.098, 0.054, 0.061, side * 0.076, 0.008], [0.1, 0.046, 0.053, side * 0.076, 0.008]], 18), cloth, seam)), side, true)
		var at := Vector3(side * 0.074, 0.04, -0.012)
		var sneaker := shoes.v > 0.35
		_on_leg(_cloth(root, CharMesh.shoe("upper"), "fabric" if sneaker else "plain", shoes, at), side, true)
		_on_leg(_cloth(root, CharMesh.shoe("sole"), "", Color(0.9, 0.89, 0.85) if sneaker else shoes.darkened(0.55), at), side, true)
		_on_leg(_detail(_cloth(root, CharMesh.shoe("laces"), "", Color(0.95, 0.95, 0.93) if sneaker else shoes.lightened(0.25), at)), side, true)
	_cloth(root, CharMesh.hips(), cloth, pants)
	var leather := Color(0.12, 0.085, 0.065)
	_cloth(root, CharMesh.belt(), "plain", leather)
	var buckle := _cloth(root, CharMesh.rim(0.024, 0.019, 5.0, 0.0045), "metal", Color(0.85, 0.84, 0.78), Vector3(0, 0.96, -0.113))
	buckle.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_detail(_cloth(root, CharMesh.rim(0.001, 0.012, 2.0, 0.003), "metal", Color(0.85, 0.84, 0.78), Vector3(-0.004, 0.96, -0.114)))
	if not suit:
		# belt loops, fly, front and back pockets
		for a in [-0.75, 0.75, 2.2, -2.2, PI]:
			_detail(_cloth(root, CharMesh.patch(CharMesh.HIPS, a - 0.045, a + 0.045, 0.93, 0.99, 0.004, 0.007), cloth, seam))
		_detail(_cloth(root, CharMesh.patch(CharMesh.HIPS, 0.03, 0.055, 0.85, 0.94, 0.0025), cloth, seam))
		for side in [-1.0, 1.0]:
			_detail(_cloth(root, CharMesh.patch(CharMesh.HIPS, minf(side * 0.62, side * 1.35), maxf(side * 0.62, side * 1.35), 0.893, 0.901, 0.0025), cloth, seam))
			_detail(_cloth(root, CharMesh.patch(CharMesh.HIPS, minf(side * 2.25, side * 2.85), maxf(side * 2.25, side * 2.85), 0.835, 0.91, 0.0045), cloth, pants.lightened(0.07)))

static func _build_arms(root: Node3D, look: Dictionary, skin: Color, sleeve: Color, cloth: String, style: String) -> void:
	var full := look.has("jacket") or look.has("tie") or bool(look.get("long", false)) or style == "sweat" or (style == "plaid" and _pick(look, "roll", 2) == 0)
	var grow := 0.013 if look.has("jacket") else 0.008
	var e := CharMesh.ELBOW
	for side in [-1.0, 1.0]:
		if full:
			_on_arm(_cloth(root, CharMesh.arm(side, e - 0.03, 1.0, grow), cloth, sleeve), side)
			_on_arm(_cloth(root, CharMesh.arm(side, 0.03, e + 0.03, grow), cloth, sleeve), side, true)
			_on_arm(_detail(_cloth(root, CharMesh.arm(side, 0.0, 0.085, grow + 0.003, false), cloth, sleeve.darkened(0.16))), side, true)
		else:
			_on_arm(_part(root, CharMesh.arm(side, e - 0.03, 0.8, 0.0), Vector3.ZERO, skin, "skin"), side)
			_on_arm(_part(root, CharMesh.arm(side, 0.0, e + 0.03, 0.0), Vector3.ZERO, skin, "skin"), side, true)
			var end := 0.5 if style != "plaid" else 0.4
			_on_arm(_cloth(root, CharMesh.arm(side, end, 1.0, 0.0105, false), cloth, sleeve), side)
			_on_arm(_detail(_cloth(root, CharMesh.arm(side, end - 0.004, end + 0.045, 0.013, false), cloth, sleeve.darkened(0.14))), side)
			if _pick(look, "watch", 4) == 0 and side < 0.0:
				_on_arm(_detail(_cloth(root, CharMesh.arm(side, 0.05, 0.1, 0.004, false), "plain", Color(0.1, 0.09, 0.09))), side, true)
				_on_arm(_detail(_cloth(root, _ball(0.017), "metal", Color(0.85, 0.75, 0.45), Vector3(side * 0.293, 0.906, -0.032))), side, true).scale = Vector3(0.4, 1, 1)
		_on_arm(_part(root, CharMesh.hand(side), Vector3.ZERO, skin, "skin"), side, true)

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
	var pupils: Array = []
	var uppers: Array = []
	for side in [-1.0, 1.0]:
		var shade := MeshInstance3D.new()
		shade.mesh = CharMesh.eye_shade(side)
		shade.material_override = _shade_mat(skin)
		shade.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		shade.layers = 1 | LIGHT_LAYER
		head.add_child(shade)
		_eye_area(shade)
		var e := Vector3(side * CharMesh.EYE_X, CharMesh.EYE_Y, CharMesh.EYE_Z)
		_part(head, _ball(CharMesh.EYE_R), e, Color(0.97, 0.97, 0.95), "eye")
		var pupil := _part(head, _ball(0.0165), e, Color(0.03, 0.028, 0.03), "pupil")
		pupils.append([pupil, e])
		var up := _part(head, CharMesh.lid(lerpf(40.0, 9.0, lids), 172.0), e, skin, "skin")
		var low := _part(head, CharMesh.lid(-115.0, lerpf(-42.0, -21.0, lids)), e, skin, "skin")
		uppers.append(up)
		var brow := _cloth(head, CharMesh.brow(side), "", c(look.get("brows"), hair))
		for n in [up, low, brow]:
			_eye_area(n)
		if bool(look.get("wrinkles", false)):
			for w in CharMesh.wrinkles(side):
				_eye_area(_detail(_part(head, w, Vector3.ZERO, skin.darkened(0.3))))
	head.set_meta("pupils", pupils)
	head.set_meta("lids", uppers)
	head.set_meta("gaze", gaze)
	_aim_eyes(head, Vector2(gaze, -0.06))
	if bool(look.get("beard", false)):
		_cloth(head, CharMesh.beard(beard_style(look)), "hair", c(look.get("beard_color"), hair))
	_part(head, CharMesh.mouth(float(look.get("mood", (absi(hash(str(look.get("hair")) + str(look.get("pants")))) % 5 - 2) * 0.5))), Vector3.ZERO, Color(0.08, 0.05, 0.05))
	if bool(look.get("glasses", false)):
		var frame := Color(0.07, 0.07, 0.09)
		var dark := bool(look.get("shades", false))
		var pw := [2.0, 4.5, 3.0][_pick(look, "rim", 3)] as float
		for side in [-1.0, 1.0]:
			var at := Vector3(side * 0.077, 0.043, -0.212)
			_eye_area(_cloth(head, CharMesh.rim(0.061, 0.049, pw, 0.0058), "gloss", frame, at))
			if dark:
				_eye_area(_cloth(head, CharMesh.lens(0.06, 0.048, pw), "gloss", Color(0.02, 0.02, 0.028), at))
			var temple := _cloth(head, CharMesh.sweep([[Vector3(side * 0.138, 0.062, -0.21), 0.006, 0.007], [Vector3(side * 0.168, 0.062, -0.17), 0.006, 0.007], [Vector3(side * 0.186, 0.058, -0.03), 0.005, 0.007], [Vector3(side * 0.183, 0.035, 0.03), 0.004, 0.006]], 8, true, true, Vector3.UP), "gloss", frame)
			_eye_area(temple)
		_eye_area(_cloth(head, CharMesh.sweep([[Vector3(-0.018, 0.055, -0.212), 0.005, 0.005], [Vector3(0, 0.063, -0.216), 0.005, 0.005], [Vector3(0.018, 0.055, -0.212), 0.005, 0.005]], 8, true, true, Vector3.UP), "gloss", frame))
	if look.has("bandana"):
		_cloth(head, CharMesh.band(-0.25, -0.04, 0.013), "fabric", c(look["bandana"], Color.PURPLE))
	_build_hair(head, look, hair)
	if look.has("headband"):
		_cloth(head, CharMesh.band(0.145, 0.185, 0.034), "fabric", c(look["headband"], Color.RED))

static func _build_hair(head: Node3D, look: Dictionary, hair: Color) -> void:
	var hs := String(look.get("hair_style", "short"))
	match hs:
		"short", "long", "curly", "side", "afro":
			_cloth(head, CharMesh.hair(hs), "hair", hair)
		"bun":
			_cloth(head, CharMesh.hair("short"), "hair", hair)
			_cloth(head, _ball(0.078), "hair", hair, Vector3(0, 0.25, 0.12))
			_detail(_cloth(head, CharMesh.tube([[-0.01, 0.045, 0.045], [-0.008, 0.054, 0.054], [0.008, 0.054, 0.054], [0.01, 0.045, 0.045]], 18), "fabric", c(look.get("shirt"), Color.RED), Vector3(0, 0.205, 0.098))).rotation.x = 0.45
		"ponytail":
			_cloth(head, CharMesh.hair("short"), "hair", hair)
			_cloth(head, CharMesh.hair("tail"), "hair", hair)
		"mohawk":
			_cloth(head, CharMesh.hair("mohawk"), "hair", hair)
		"cap", "beanie", "flatcap":
			var col := c(look.get("cap"), Color(0.2, 0.6, 0.3))
			_cloth(head, CharMesh.hair("under"), "hair", hair)
			_cloth(head, CharMesh.hat(hs), "fabric", col)
			if hs == "cap":
				_cloth(head, CharMesh.visor(), "fabric", col.darkened(0.12))
				_detail(_cloth(head, _ball(0.013), "fabric", col.darkened(0.12), Vector3(0, 0.302, 0))).scale.y = 0.6
			elif hs == "flatcap":
				_detail(_cloth(head, _ball(0.014), "fabric", col.darkened(0.12), Vector3(0, 0.294, 0.018))).scale.y = 0.6
		"fedora", "cowboy":
			var wide := hs == "cowboy"
			var hc := c(look.get("cap"), Color(0.3, 0.2, 0.15))
			_cloth(head, CharMesh.hair("under"), "hair", hair)
			var br := 0.36 if wide else 0.29
			_cloth(head, CharMesh.tube([[0.135, 0.17, 0.18], [0.13, br, br + 0.02], [0.145, br, br + 0.02], [0.15, 0.17, 0.18]], 36), "fabric", hc)
			_cloth(head, CharMesh.tube([[0.13, 0.19, 0.2], [0.25, 0.175, 0.19], [0.33 if wide else 0.3, 0.15, 0.175], [0.3 if wide else 0.275, 0.07, 0.13], [0.295 if wide else 0.27, 0.01, 0.02]], 36), "fabric", hc)
			_cloth(head, CharMesh.tube([[0.15, 0.185, 0.195], [0.152, 0.196, 0.206], [0.185, 0.193, 0.203], [0.187, 0.18, 0.19]], 36), "fabric", hc.darkened(0.5))
			if wide:
				for sx in [-1.0, 1.0]:
					var curl := _cloth(head, _capsule(0.03, 0.42), "fabric", hc.lightened(0.06), Vector3(sx * 0.33, 0.16, 0))
					curl.rotation.x = PI / 2
		"crown":
			_cloth(head, CharMesh.hair("short"), "hair", hair)
			var gc := c(look.get("cap"), Color.GOLD)
			var cr := _part(head, CharMesh.tube([[0.18, 0.17, 0.18], [0.182, 0.196, 0.206], [0.25, 0.2, 0.21], [0.252, 0.175, 0.185]], 36), Vector3.ZERO, gc)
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
		"beerhat":
			# yellow hard hat, a can on each side and two straws to the mouth
			var yc := c(look.get("cap"), Color(0.95, 0.72, 0.1))
			_cloth(head, CharMesh.hair("under"), "hair", hair)
			_cloth(head, CharMesh.hat("cap"), "gloss", yc)
			_cloth(head, CharMesh.tube([[0.13, 0.19, 0.2], [0.125, 0.235, 0.255], [0.14, 0.235, 0.255], [0.145, 0.19, 0.2]], 36), "gloss", yc.darkened(0.08))
			for sx in [-1.0, 1.0]:
				var at := Vector3(sx * 0.262, 0.2, -0.01)
				_cloth(head, CharMesh.tube([[-0.09, 0.01, 0.01], [-0.088, 0.048, 0.048], [-0.075, 0.056, 0.056], [0.065, 0.056, 0.056], [0.082, 0.046, 0.046], [0.083, 0.01, 0.01]], 24), "gloss", Color(0.72, 0.1, 0.12) if sx < 0.0 else Color(0.1, 0.35, 0.7), at)
				_detail(_cloth(head, CharMesh.tube([[-0.02, 0.05, 0.05], [-0.018, 0.0585, 0.0585], [0.018, 0.0585, 0.0585], [0.02, 0.05, 0.05]], 24), "gloss", Color(0.93, 0.93, 0.9), at))
				_cloth(head, CharMesh.tube([[-0.1, 0.05, 0.05], [-0.098, 0.066, 0.066], [-0.06, 0.066, 0.066], [-0.058, 0.05, 0.05]], 24), "gloss", yc.darkened(0.35), at)
				_cloth(head, CharMesh.sweep([[at + Vector3(0, 0.08, -0.01), 0.007, 0.007], [at + Vector3(-sx * 0.01, 0.13, -0.06), 0.007, 0.007], [at + Vector3(-sx * 0.015, 0.06, -0.14), 0.007, 0.007], [Vector3(sx * 0.19, 0.05, -0.2), 0.007, 0.007], [Vector3(sx * 0.1, -0.08, -0.255), 0.007, 0.007], [Vector3(sx * 0.02, -0.098, -0.222), 0.006, 0.006]], 8, true, true, Vector3.UP), "gloss", Color(0.95, 0.95, 0.95))
		"mushroom":
			var mc := c(look.get("cap"), Color(0.78, 0.09, 0.08))
			_cloth(head, CharMesh.hair("under"), "hair", hair)
			_cloth(head, CharMesh.tube([[0.16, 0.17, 0.18], [0.125, 0.3, 0.31], [0.13, 0.335, 0.345], [0.17, 0.345, 0.355], [0.24, 0.31, 0.32], [0.31, 0.235, 0.245], [0.36, 0.13, 0.135], [0.378, 0.01, 0.01]], 40), "fabric", mc)
			_cloth(head, CharMesh.tube([[0.155, 0.17, 0.18], [0.12, 0.29, 0.3], [0.118, 0.17, 0.18]], 40), "fabric", Color(0.93, 0.88, 0.76))
			for k in 11:
				var a := k * 2.4
				var up := 0.2 + 0.016 * k
				var rr := sqrt(maxf(0.0, 1.0 - pow((up - 0.14) / 0.24, 2.0))) * 0.345
				var dot := _detail(_cloth(head, _ball(0.036 - 0.0012 * k), "fabric", Color(0.96, 0.94, 0.88), Vector3(cos(a) * rr, up, sin(a) * rr)))
				dot.scale = Vector3(1, 0.75, 1)
		"peaked", "helmet":
			Uniform.headgear(head, look, hair)

static func _ball(r: float) -> SphereMesh:
	var m := _sphere(r)
	m.radial_segments = 24
	m.rings = 14
	return m

const KNEE := Vector3(0.076, 0.46, -0.008)
const ELBOW_AT := Vector3(0.229, 1.15, -0.002)

## Everything that swings while walking: [node, pivot, side, is_leg,
## rest transform, joint]. joint = elbow or knee for lower parts, else null.
static func _limbs(body: Node3D) -> Array:
	if body.has_meta("limbs"):
		return body.get_meta("limbs")
	var out: Array = []
	for n in body.get_children():
		if n.has_meta("arm"):
			var s := float(n.get_meta("arm"))
			var j: Variant = Vector3(ELBOW_AT.x * s, ELBOW_AT.y, ELBOW_AT.z) if bool(n.get_meta("low", false)) else null
			out.append([n, Vector3(s * 0.15, 1.42, 0), s, false, (n as Node3D).transform, j])
		elif n.has_meta("leg"):
			var sx := float(n.get_meta("leg"))
			var j: Variant = Vector3(KNEE.x * signf(sx), KNEE.y, KNEE.z) if bool(n.get_meta("low", false)) else null
			out.append([n, Vector3(sx, 0.9, 0), signf(sx), true, (n as Node3D).transform, j])
	body.set_meta("limbs", out)
	return out

static func _bend(l: Array, a: float, joint: float) -> void:
	var piv: Vector3 = l[1]
	var turn := Transform3D(Basis(Vector3.RIGHT, a), piv) * Transform3D(Basis(), -piv)
	if l[5] != null and joint != 0.0:
		var j: Vector3 = l[5]
		turn = turn * Transform3D(Basis(Vector3.RIGHT, joint), j) * Transform3D(Basis(), -j)
	(l[0] as Node3D).transform = turn * (l[4] as Transform3D)

## Swing arms and legs: legs / arms are angles in radians for the left side,
## the right side mirrors them. arm_r lifts the right arm on its own.
## stride (-1..1) is how fast the left leg comes forward; that knee bends.
static func pose(body: Node3D, legs: float, arms: float, arm_r: float = 0.0, arm_l: float = 0.0, stride: float = 0.0) -> void:
	for l in _limbs(body):
		if not is_instance_valid(l[0]):
			continue
		var s: float = l[2]
		if l[3]:
			var a := legs * -s
			_bend(l, a, -clampf(maxf(0.0, stride * -s) * 0.95 + maxf(0.0, -a) * 0.35, 0.0, 1.4))
		else:
			var lift := arm_r if s > 0.0 else arm_l
			var a := arms * s + lift
			_bend(l, a, 0.0 if lift != 0.0 else clampf(absf(arms) * 0.5 + maxf(0.0, a) * 0.6, 0.0, 1.2))
	body.set_meta("posed", legs != 0.0 or arms != 0.0 or arm_r != 0.0 or arm_l != 0.0)

## Turn the pupils: x = sideways, y = up, in radians.
static func _aim_eyes(head: Node3D, at: Vector2) -> void:
	for p in head.get_meta("pupils", []):
		if not is_instance_valid(p[0]):
			continue
		var d := Vector3(sin(at.x) * cos(at.y), sin(at.y), -cos(at.x) * cos(at.y))
		(p[0] as Node3D).transform = Transform3D(Basis.looking_at(d, Vector3.UP).scaled_local(Vector3(1, 1, 0.2)), (p[1] as Vector3) + d * (CharMesh.EYE_R - 0.0008))

## Blinking, and eyes and head that follow whoever stands close by.
static func alive(body: Node3D, t: float, turn_head: bool = true) -> void:
	var head := body.get_node_or_null("Head") as Node3D
	if head == null or not head.has_meta("pupils") or not body.is_inside_tree():
		return
	var cam := body.get_viewport().get_camera_3d()
	var to := Vector3.INF
	if cam != null:
		to = body.to_local(cam.global_position) - head.position
		if to.length() > 24.0:
			return
	var gaze := float(head.get_meta("gaze", 0.0))
	var off := float(body.get_instance_id() % 97) * 0.37
	var look := Vector2(gaze + sin(floor(t * 0.4 + off) * 2.3) * 0.12, -0.05)
	var yaw := sin(t * 0.7) * 0.15
	var pitch := 0.0
	if to.length() < 6.0 and to.z < 0.0:
		var az := atan2(to.x, -to.z)
		if absf(az) < 1.25:
			yaw = -clampf(az * 0.7, -0.7, 0.7)
			var el := atan2(to.y, Vector2(to.x, to.z).length())
			pitch = clampf(el * 0.6, -0.35, 0.35)
			look = Vector2(clampf(az + yaw, -0.45, 0.45), clampf(el - pitch, -0.3, 0.3))
	if turn_head:
		head.rotation.y = lerp_angle(head.rotation.y, yaw, 0.07)
		head.rotation.x = lerp_angle(head.rotation.x, pitch, 0.07)
	var now: Vector2 = head.get_meta("eyes_at", look)
	now = now.lerp(look, 0.25)
	head.set_meta("eyes_at", now)
	_aim_eyes(head, now)
	var ph := fmod(t + off, 3.1 + fmod(off, 1.7))
	var shut := sin(clampf(ph / 0.17, 0.0, 1.0) * PI)
	for l in head.get_meta("lids", []):
		if is_instance_valid(l):
			(l as Node3D).rotation.x = -shut * 1.05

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
	h.set_meta("low", true)
	h.position = Vector3(0.27, 0.79, -0.045)
	h.rotation = Vector3(-1.35, 0, 0)
	body.add_child(h)
	if GunModels.has(item_id):
		h.rotation = Vector3(-PI / 2, 0, 0)
		GunModels.build(h, item_id).rotation.x = 0.0
		return
	WeaponModels.build(h, item_id)

## Walk cycle: legs and arms swing, knees and elbows bend, the body bobs a
## little. Standing people breathe and look around. arm_r keeps the right arm
## raised (weapon ready).
static func animate(body: Node3D, moving: bool, t: float, arm_r: float = 0.0) -> void:
	if body == null:
		return
	if bool(body.get_meta("sitting", false)):
		alive(body, t)
		return
	if moving:
		var k := t * 8.0
		pose(body, sin(k) * 0.5, sin(k) * 0.42, arm_r, 0.0, cos(k))
		body.rotation.z = sin(k) * 0.018
		body.position.y = absf(cos(k)) * 0.025
		alive(body, t, false)
	else:
		if bool(body.get_meta("posed", false)) or arm_r != 0.0:
			pose(body, 0.0, 0.0, arm_r)
		body.rotation.z = lerpf(body.rotation.z, 0.0, 0.1)
		body.position.y = 0.0
		alive(body, t)

## Sitting pose (bench): hips drop to seat height, thighs point forward,
## shins hang down, hands on the lap. Call again with false to stand up.
static func sit(body: Node3D, on: bool) -> void:
	if body == null or bool(body.get_meta("sitting", false)) == on:
		return
	body.set_meta("sitting", on)
	body.position.y = -0.4 if on else 0.0
	body.rotation.z = 0.0
	if not on:
		pose(body, 0.0, 0.0)
		return
	for l in _limbs(body):
		if is_instance_valid(l[0]):
			if l[3]:
				_bend(l, PI / 2 - 0.06, -PI / 2 + 0.02)
			else:
				_bend(l, 0.42, 0.85)
	body.set_meta("posed", true)

## Dance on the spot (parties): bounce and sway with a per-person offset.
static func dance(body: Node3D, t: float, offset: float) -> void:
	if body == null:
		return
	var k := t * 7.0 + offset
	body.position.y = absf(sin(k)) * 0.12
	body.rotation.z = sin(k * 0.5) * 0.12
	body.rotation.y = sin(k * 0.25) * 0.5
	pose(body, 0.0, sin(k) * 0.5, 0.5 + sin(k) * 0.4, 0.5 - sin(k) * 0.4)
	alive(body, t)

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
## glow, zombie, flame, smoke, sparks, cyclops, tiny, rainbow, cosmic, gas,
## popcorn, pale, red, black, fro, and everything in EffectRig.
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
			n.set_meta("orig_mat", (n as MeshInstance3D).material_override)
	var tw := fx.create_tween()
	# tags with ":" or without a case below live in EffectRig
	EffectRig.start(fx, parent, body, visuals)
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
			"gas":
				_particles(fx, Vector3(0, 0.85, 0.25), Color(0.62, 0.78, 0.25, 0.4), 0.16, Vector3(0, 0.35, 0.5), 0.12, 24, false, 1.8)
			"popcorn":
				_particles(fx, Vector3(0, 1.75, 0), Color(1.0, 0.95, 0.75), 0.045, Vector3(0, 1.5, 0), 0.22, 26, false, 1.0)
			"pale", "red", "black":
				var tint: Color = {"pale": Color(0.95, 0.96, 1.0), "red": Color(0.9, 0.16, 0.12), "black": Color(0.07, 0.065, 0.07)}[v]
				for n in skins:
					var m := ((n as MeshInstance3D).material_override as StandardMaterial3D).duplicate() as StandardMaterial3D
					(n as MeshInstance3D).material_override = m
					m.albedo_color = tint
					if v == "black":
						m.roughness = 0.12
						m.clearcoat_enabled = true
			"fro":
				var hd := body.get_node_or_null("Head") as Node3D
				if hd != null:
					for k in 26:
						var up := 1.0 - 0.95 * (k + 0.5) / 26.0
						var ring := sqrt(1.0 - up * up)
						var a2 := k * 2.4
						var dir := Vector3(cos(a2) * ring, up, sin(a2) * ring)
						if dir.z < -0.45 and dir.y < 0.45:
							continue
						_mesh(hd, _sphere(0.115), Vector3(0, 0.13, 0.03) + dir * 0.17, Color(0.2, 0.11, 0.06)).set_meta("fx_added", true)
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
		var rig := fx.get_node_or_null("Rig") as EffectRig
		if rig != null:
			rig.undo()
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
		if n.has_meta("orig_mat"):
			(n as MeshInstance3D).material_override = n.get_meta("orig_mat")
			n.remove_meta("orig_mat")

## Your own fist and forearm in first person, closed round a grip that runs
## along Y through the origin. The arm leaves toward the camera.
static func fist(parent: Node3D, look: Dictionary) -> void:
	var n := Node3D.new()
	n.name = "Fist"
	parent.add_child(n)
	var skin := c(look.get("skin"), SKINS[0])
	var sleeve := c(look.get("jacket", look.get("shirt")), Color(0.3, 0.5, 0.7))
	var put := func(mesh: Mesh, pos: Vector3, rot: Vector3, kind: String, col: Color) -> void:
		var mi := MeshInstance3D.new()
		mi.mesh = mesh
		mi.position = pos
		mi.rotation = rot
		mi.material_override = stuff(kind, col)
		n.add_child(mi)
	# palm behind the grip, four fingers round the front, thumb on top
	put.call(GeoMesh.box(Vector3(0.062, 0.094, 0.05), 0.022), Vector3(0.014, -0.025, 0.03), Vector3(0.1, 0, 0), "skin", skin)
	for i in 4:
		var y := 0.008 - i * 0.0215
		put.call(GeoMesh.box(Vector3(0.05, 0.0205, 0.022), 0.0095), Vector3(-0.004, y, -0.028), Vector3.ZERO, "skin", skin)
		put.call(GeoMesh.box(Vector3(0.021, 0.0205, 0.05), 0.0095), Vector3(0.03, y, -0.008), Vector3(0, 0.12, 0), "skin", skin)
		put.call(GeoMesh.box(Vector3(0.02, 0.0195, 0.034), 0.009), Vector3(-0.03, y, -0.014), Vector3(0, -0.25, 0), "skin", skin)
	put.call(GeoMesh.box(Vector3(0.022, 0.022, 0.06), 0.0105), Vector3(-0.028, 0.026, -0.002), Vector3(0.12, 0.25, 0), "skin", skin)
	# wrist, cuff and sleeve
	var dir := Vector3(0.05, -0.42, 1.0).normalized()
	var turn := Basis(Quaternion(Vector3.UP, dir)).get_euler()
	var root := Vector3(0.012, -0.036, 0.04)
	put.call(GeoMesh.cylinder(0.029, 0.09, 0.032, 24), root + dir * 0.045, turn, "skin", skin)
	put.call(GeoMesh.cylinder(0.041, 0.03, 0.043, 24), root + dir * 0.1, turn, "fabric", sleeve.darkened(0.12))
	put.call(GeoMesh.cylinder(0.04, 0.42, 0.062, 24), root + dir * 0.32, turn, "fabric", sleeve)
