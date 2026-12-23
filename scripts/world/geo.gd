class_name Geo
extends RefCounted
## Helpers to build props in code: boxes and cylinders with rounded edges and
## a matching surface (see GeoMesh and Surf).

static var _mats: Dictionary = {}

static func mat(color: Color, emission: float = 0.0, rough: float = 0.85) -> StandardMaterial3D:
	var key := "%s_%s_%s" % [color.to_html(), emission, rough]
	if _mats.has(key):
		return _mats[key]
	var m := StandardMaterial3D.new()
	m.albedo_color = color
	m.roughness = rough
	if emission > 0.0:
		m.emission_enabled = true
		m.emission = color
		m.emission_energy_multiplier = emission
	_mats[key] = m
	return m

## Material for a prop. surf: a Surf kind, "" = pick one from colour and size,
## "none" = plain colour.
static func skin(size: Vector3, color: Color, emission: float = 0.0, surf: String = "") -> StandardMaterial3D:
	var kind := surf if surf != "" else Surf.guess(size, color, emission)
	if kind == "" or kind == "none":
		return mat(color, emission)
	return Surf.std(kind, color, emission, 0.62 if kind in ["metal", "plain"] else 0.85, true, 0.25 if kind == "metal" else 0.0)

static func box(parent: Node, size: Vector3, pos: Vector3, color: Color, collide: bool = true, emission: float = 0.0, surf: String = "", round_r: float = -1.0) -> Node3D:
	var mi := MeshInstance3D.new()
	mi.mesh = GeoMesh.box(size, round_r)
	mi.material_override = skin(size, color, emission, surf)
	if collide:
		var body := StaticBody3D.new()
		body.position = pos
		var cs := CollisionShape3D.new()
		var sh := BoxShape3D.new()
		sh.size = size
		cs.shape = sh
		body.add_child(cs)
		body.add_child(mi)
		parent.add_child(body)
		return body
	mi.position = pos
	parent.add_child(mi)
	return mi

static func cylinder(parent: Node, radius: float, height: float, pos: Vector3, color: Color, emission: float = 0.0, surf: String = "", top: float = -1.0) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = GeoMesh.cylinder(radius, height, top)
	mi.material_override = skin(Vector3(radius * 2.0, height, radius * 2.0), color, emission, surf)
	mi.position = pos
	parent.add_child(mi)
	return mi

static func label(parent: Node, text: String, pos: Vector3, size: int = 64, color: Color = Color.WHITE, billboard: bool = false) -> Label3D:
	var l := Label3D.new()
	l.text = text
	l.font_size = size
	l.modulate = color
	l.outline_size = 12 if color.get_luminance() > 0.3 else 0     # dark print needs no black rim
	l.position = pos
	l.pixel_size = 0.005
	if billboard:
		l.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	parent.add_child(l)
	return l

## Hollow room with a door gap in one wall. door_side: "south"|"north".
static func room(parent: Node, center: Vector3, w: float, d: float, h: float, wall: Color, floor_c: Color, door_side: String = "south", door_w: float = 1.6, wall_s: String = "plaster", floor_s: String = "tiles") -> void:
	var t := 0.2
	box(parent, Vector3(w, 0.04, d), center + Vector3(0, 0.02, 0), floor_c, true, 0.0, floor_s)
	box(parent, Vector3(w, 0.1, d), center + Vector3(0, h, 0), wall.darkened(0.3), true, 0.0, wall_s)
	box(parent, Vector3(t, h, d), center + Vector3(-w / 2, h / 2, 0), wall, true, 0.0, wall_s)
	box(parent, Vector3(t, h, d), center + Vector3(w / 2, h / 2, 0), wall, true, 0.0, wall_s)
	var zs := { "south": d / 2, "north": -d / 2 }
	for side in ["south", "north"]:
		var z: float = zs[side]
		if side == door_side:
			var seg := (w - door_w) / 2.0
			box(parent, Vector3(seg, h, t), center + Vector3(-w / 2 + seg / 2, h / 2, z), wall, true, 0.0, wall_s)
			box(parent, Vector3(seg, h, t), center + Vector3(w / 2 - seg / 2, h / 2, z), wall, true, 0.0, wall_s)
			box(parent, Vector3(door_w, h - 2.3, t), center + Vector3(0, 2.3 + (h - 2.3) / 2, z), wall, true, 0.0, wall_s)
		else:
			box(parent, Vector3(w, h, t), center + Vector3(0, h / 2, z), wall, true, 0.0, wall_s)
