class_name Uniform
extends RefCounted
## Police uniforms of the Curfew Wardens, worn on top of a Character. Kinds:
## "patrol" (light blue shirt, tie, peaked cap), "traffic" (patrol with a
## high-visibility vest), "sergeant" (white shirt, gold stripes) and
## "tactical" (dark overall, armoured vest, helmet; from 4 badges on).

const NAVY := Color("18213d")
const BLACK := Color("111218")
const SILVER := Color(0.8, 0.82, 0.86)
const GOLD := Color(1.0, 0.82, 0.3)
const HIVIS := Color("e6f03a")

## Complete look for Character.build. The same rng gives the same person.
static func look(kind: String, rng: RandomNumberGenerator) -> Dictionary:
	var lk := {
		"uniform": kind,
		"skin": Character.SKINS[rng.randi_range(0, Character.SKINS.size() - 1)],
		"hair": [Color(0.12, 0.08, 0.05), Color(0.35, 0.22, 0.1), Color(0.7, 0.55, 0.3), Color(0.5, 0.5, 0.52)][rng.randi_range(0, 3)],
		"hair_style": "peaked", "cap": NAVY,
		"shirt": Color("7fa3cf"), "pants": NAVY, "shoes": Color("0c0c10"), "tie": NAVY,
		"lids": rng.randf_range(0.15, 0.5), "mood": -0.6,
		"height": rng.randf_range(1.72, 1.9),
	}
	if rng.randf() < 0.4:
		lk["beard"] = true
		lk["beard_style"] = "mustache"
	if rng.randf() < 0.3:
		lk["glasses"] = true
		lk["shades"] = true
	match kind:
		"sergeant":
			lk["shirt"] = Color("eef1f5")
			lk["wrinkles"] = true
		"tactical":
			lk["shirt"] = Color("232a3d")
			lk["pants"] = Color("1b2133")
			lk["hair_style"] = "helmet"
			lk["jacket"] = lk["shirt"]
			lk.erase("tie")
	return lk

static func _p(root: Node3D, size: Vector3, pos: Vector3, col: Color, rot: Vector3 = Vector3.ZERO, em: float = 0.0) -> MeshInstance3D:
	return Character._mesh(root, Character._box(size), pos, col, rot, Vector3.ONE, em)

static func _text(root: Node3D, pos: Vector3, yaw: float, size: int, col: Color) -> void:
	var l := Geo.label(root, Loc.t("police.word"), pos, size, col)
	l.pixel_size = 0.001
	l.outline_size = 0
	l.rotation.y = yaw
	l.double_sided = false
	l.shaded = true
	l.layers = 1 | Character.LIGHT_LAYER

## Adds belt kit, badge, shoulder boards, vest and lettering to a body.
static func dress(root: Node3D, look_d: Dictionary) -> void:
	var kind := String(look_d["uniform"])
	var vest := kind in ["traffic", "tactical"]
	# chest front and back surface, pushed out by a vest
	var front := -0.124 if vest else -0.108
	var back := 0.126 if vest else 0.108
	if vest:
		var col := HIVIS if kind == "traffic" else BLACK
		Character._cloth(root, CharMesh.coat(0.05, 0.98, 1.45, 0.018), "fabric", col)
	if kind == "traffic":
		for y in [1.08, 1.2]:
			Character._part(root, CharMesh.torso_band(y, y + 0.035, 0.028), Vector3.ZERO, SILVER)
	if kind == "tactical":
		for k in 3:
			_p(root, Vector3(0.07, 0.1, 0.035), Vector3(-0.08 + k * 0.08, 1.1, -0.125), Color("20222b"))
			_p(root, Vector3(0.07, 0.025, 0.042), Vector3(-0.08 + k * 0.08, 1.15, -0.126), Color("2c2f3a"))
		for side in [-1.0, 1.0]:
			Character._on_leg(_p(root, Vector3(0.1, 0.1, 0.03), Vector3(side * 0.076, 0.47, -0.068), Color("20222b")), side, true)
		_text(root, Vector3(0.0, 1.235, front - 0.012), PI, 40, Color.WHITE)
	_text(root, Vector3(0, 1.33, back + 0.004), 0.0, 58, Color.WHITE if kind != "traffic" else NAVY)
	# badge, name tag, radio with cord
	_p(root, Vector3(0.042, 0.05, 0.012), Vector3(-0.08, 1.335, front), GOLD, Vector3.ZERO, 0.5)
	_p(root, Vector3(0.024, 0.024, 0.012), Vector3(-0.08, 1.304, front), GOLD, Vector3(0, 0, PI / 4), 0.5)
	_p(root, Vector3(0.05, 0.014, 0.01), Vector3(0.08, 1.35, front), SILVER)
	_p(root, Vector3(0.032, 0.065, 0.026), Vector3(0.118, 1.4, -0.09), BLACK)
	_p(root, Vector3(0.007, 0.06, 0.007), Vector3(0.13, 1.45, -0.09), BLACK)
	# shoulder boards; stripes on the sergeant
	for side in [-1.0, 1.0]:
		_p(root, Vector3(0.085, 0.014, 0.06), Vector3(side * 0.128, 1.482, 0.0), NAVY if kind != "tactical" else BLACK, Vector3(0, 0, -side * 0.5))
		for k in (3 if kind == "sergeant" else 1):
			_p(root, Vector3(0.01, 0.017, 0.062), Vector3(side * (0.15 - k * 0.02), 1.473 + k * 0.011, 0.0), GOLD if kind == "sergeant" else SILVER, Vector3(0, 0, -side * 0.5))
		# sleeve patch
		Character._on_arm(_p(root, Vector3(0.012, 0.055, 0.045), Vector3(side * 0.252, 1.335, -0.002), GOLD.darkened(0.15), Vector3(0, 0, side * 0.25)), side)
	# duty belt: pouches, torch, handcuffs, baton
	for a in [[-0.105, 0.05], [0.09, 0.055]]:
		_p(root, Vector3(a[1], 0.055, 0.03), Vector3(a[0], 0.955, -0.098), BLACK)
	for k in 2:
		var ring := Character._mesh(root, _ring(), Vector3(0.05 + k * 0.03, 0.915, 0.112), SILVER)
		ring.rotation = Vector3(PI / 2, 0, 0.4 - k * 0.8)
	Character._mesh(root, Character._cyl(0.013, 0.3), Vector3(0.168, 0.86, 0.03), BLACK, Vector3(0.15, 0, 0))
	Character._mesh(root, Character._cyl(0.016, 0.12), Vector3(-0.162, 0.93, 0.02), Color("2c2f3a"))

static func _ring() -> TorusMesh:
	var t := TorusMesh.new()
	t.inner_radius = 0.017
	t.outer_radius = 0.024
	t.rings = 14
	t.ring_segments = 6
	return t

## Peaked cap or helmet on the head node.
static func headgear(head: Node3D, look_d: Dictionary, hair: Color) -> void:
	var style := String(look_d["hair_style"])
	if style == "helmet":
		Character._part(head, CharMesh.hat("helmet"), Vector3.ZERO, BLACK)
		Character._part(head, CharMesh.band(0.125, 0.15, 0.045), Vector3.ZERO, Color("2c2f3a"))
		# clear visor pushed up
		_p(head, Vector3(0.26, 0.07, 0.012), Vector3(0, 0.205, -0.2), Color(0.45, 0.6, 0.72), Vector3(-0.5, 0, 0))
		return
	Character._cloth(head, CharMesh.hair("under"), "hair", hair)
	Character._part(head, CharMesh.peaked("band"), Vector3.ZERO, BLACK)
	Character._part(head, CharMesh.peaked("trim"), Vector3.ZERO, SILVER)
	Character._cloth(head, CharMesh.peaked("crown"), "fabric", Character.c(look_d.get("cap"), NAVY))
	Character._part(head, CharMesh.visor(), Vector3.ZERO, Color("08080c"))
	_p(head, Vector3(0.05, 0.05, 0.014), Vector3(0, 0.232, -0.222), GOLD, Vector3(0.25, 0, PI / 4), 0.5)
	_p(head, Vector3(0.024, 0.024, 0.018), Vector3(0, 0.232, -0.226), Color(0.25, 0.4, 0.8), Vector3(0.25, 0, PI / 4))
