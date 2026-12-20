class_name Geo
extends RefCounted
## Helpers to build low-poly geometry in code (no external assets).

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

static func box(parent: Node, size: Vector3, pos: Vector3, color: Color, collide: bool = true, emission: float = 0.0) -> Node3D:
	var mi := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = size
	mi.mesh = bm
	mi.material_override = mat(color, emission)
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

static func cylinder(parent: Node, radius: float, height: float, pos: Vector3, color: Color, emission: float = 0.0) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var cm := CylinderMesh.new()
	cm.top_radius = radius
	cm.bottom_radius = radius
	cm.height = height
	mi.mesh = cm
	mi.material_override = mat(color, emission)
	mi.position = pos
	parent.add_child(mi)
	return mi

static func label(parent: Node, text: String, pos: Vector3, size: int = 64, color: Color = Color.WHITE, billboard: bool = false) -> Label3D:
	var l := Label3D.new()
	l.text = text
	l.font_size = size
	l.modulate = color
	l.outline_size = 12
	l.position = pos
	l.pixel_size = 0.005
	if billboard:
		l.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	parent.add_child(l)
	return l

## Hollow room with a door gap in one wall. door_side: "south"|"north".
static func room(parent: Node, center: Vector3, w: float, d: float, h: float, wall: Color, floor_c: Color, door_side: String = "south", door_w: float = 1.6) -> void:
	var t := 0.2
	box(parent, Vector3(w, 0.04, d), center + Vector3(0, 0.02, 0), floor_c)
	box(parent, Vector3(w, 0.1, d), center + Vector3(0, h, 0), wall.darkened(0.3))
	box(parent, Vector3(t, h, d), center + Vector3(-w / 2, h / 2, 0), wall)
	box(parent, Vector3(t, h, d), center + Vector3(w / 2, h / 2, 0), wall)
	var zs := { "south": d / 2, "north": -d / 2 }
	for side in ["south", "north"]:
		var z: float = zs[side]
		if side == door_side:
			var seg := (w - door_w) / 2.0
			box(parent, Vector3(seg, h, t), center + Vector3(-w / 2 + seg / 2, h / 2, z), wall)
			box(parent, Vector3(seg, h, t), center + Vector3(w / 2 - seg / 2, h / 2, z), wall)
			box(parent, Vector3(door_w, h - 2.3, t), center + Vector3(0, 2.3 + (h - 2.3) / 2, z), wall)
		else:
			box(parent, Vector3(w, h, t), center + Vector3(0, h / 2, z), wall)
