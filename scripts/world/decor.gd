class_name Decor
extends RefCounted
## Set dressing built from primitives: plank floors and walls, windows,
## hanging lamps, cluttered work surfaces and shelves. Purely visual
## (no collision unless noted), so it cannot block gameplay.

const WOOD_DARK := Color(0.19, 0.13, 0.11)
const WOOD_MID := Color(0.25, 0.17, 0.13)
const FLOOR_A := Color(0.4, 0.3, 0.23)
const FLOOR_B := Color(0.34, 0.25, 0.19)
const METAL := Color(0.55, 0.57, 0.6)
const METAL_DARK := Color(0.22, 0.23, 0.26)

static func planks_floor(parent: Node, center: Vector3, w: float, d: float, _plank: float = 0.32) -> void:
	Geo.box(parent, Vector3(w - 0.25, 0.02, d - 0.1), center + Vector3(0, 0.05, 0), FLOOR_A, false, 0.0, "planks", 0.0)

## Panelled inner walls: boards below, a rail, plaster above, posts in the
## corners. door_w > 0 leaves a gap in the south wall around center.x.
static func planks_walls(parent: Node, center: Vector3, w: float, d: float, h: float, door_w: float = 1.6) -> void:
	var t := 0.12
	var rail := 1.15
	var up := h - rail - 0.05
	var tone := Color(0.5, 0.43, 0.34)
	var side := func(len: float, at: Vector3, along_x: bool, from_y: float) -> void:
		for part in [[from_y, rail, WOOD_MID.lightened(0.06), "planks"], [maxf(rail, from_y), h - 0.05, tone, "plaster"]]:
			if part[1] - part[0] < 0.05:
				continue
			var hh: float = part[1] - part[0]
			Geo.box(parent, Vector3(len, hh, 0.02) if along_x else Vector3(0.02, hh, len), at + Vector3(0, part[0] + hh / 2.0, 0), part[2], false, 0.0, part[3], 0.0)
		if from_y < rail:
			Geo.box(parent, Vector3(len, 0.09, 0.05) if along_x else Vector3(0.05, 0.09, len), at + Vector3(0, rail, 0), WOOD_DARK.lightened(0.05), false, 0.0, "wood")
			Geo.box(parent, Vector3(len, 0.14, 0.05) if along_x else Vector3(0.05, 0.14, len), at + Vector3(0, 0.12, 0), WOOD_DARK, false, 0.0, "wood")
	side.call(w - 0.24, center + Vector3(0, 0, -d / 2 + t), true, 0.05)
	for sx in [-1.0, 1.0]:
		side.call(d - 0.24, center + Vector3(sx * (w / 2 - t), 0, 0), false, 0.05)
		var seg := (w - 0.24 - door_w) / 2.0 - 0.02
		side.call(seg, center + Vector3(sx * (door_w / 2 + seg / 2 + 0.02), 0, d / 2 - t), true, 0.05)
		for sz in [-1.0, 1.0]:
			Geo.box(parent, Vector3(0.12, h - 0.05, 0.12), center + Vector3(sx * (w / 2 - 0.16), h / 2, sz * (d / 2 - 0.16)), WOOD_DARK, false, 0.0, "wood")
		if door_w > 0.0:
			Geo.box(parent, Vector3(0.12, 2.36, 0.3), center + Vector3(sx * (door_w / 2 + 0.03), 1.18, d / 2 - 0.03), WOOD_DARK.lightened(0.08), false, 0.0, "wood")
	if door_w > 0.0:
		side.call(door_w, center + Vector3(0, 0, d / 2 - t), true, 2.34)
		Geo.box(parent, Vector3(door_w + 0.3, 0.14, 0.3), center + Vector3(0, 2.36, d / 2 - 0.03), WOOD_DARK.lightened(0.08), false, 0.0, "wood")
	# skirting + ceiling beams
	Geo.box(parent, Vector3(w - 0.24, 0.02, d - 0.24), center + Vector3(0, h - 0.06, 0), Color(0.42, 0.36, 0.29), false, 0.0, "plaster")
	var bx := center.x - w / 2 + 1.2
	while bx < center.x + w / 2:
		Geo.box(parent, Vector3(0.18, 0.22, d - 0.2), Vector3(bx, h - 0.15, center.z), WOOD_DARK.darkened(0.2), false)
		bx += 2.4

## Window on an inner wall: frame, cross bars, dark glass that faintly glows.
static func window(parent: Node, pos: Vector3, facing_x: bool, size: Vector2 = Vector2(1.3, 1.0)) -> void:
	var frame := Color(0.85, 0.83, 0.78)
	var glass := Color(0.12, 0.2, 0.35)
	var s := Vector3(0.04, size.y, size.x) if facing_x else Vector3(size.x, size.y, 0.04)
	Geo.box(parent, s, pos, glass, false, 0.35)
	var thick := 0.07
	if facing_x:
		for dz in [-size.x / 2, 0.0, size.x / 2]:
			Geo.box(parent, Vector3(0.07, size.y + thick, thick), pos + Vector3(0, 0, dz), frame, false)
		for dy in [-size.y / 2, 0.0, size.y / 2]:
			Geo.box(parent, Vector3(0.07, thick, size.x + thick), pos + Vector3(0, dy, 0), frame, false)
	else:
		for dx in [-size.x / 2, 0.0, size.x / 2]:
			Geo.box(parent, Vector3(thick, size.y + thick, 0.07), pos + Vector3(dx, 0, 0), frame, false)
		for dy in [-size.y / 2, 0.0, size.y / 2]:
			Geo.box(parent, Vector3(size.x + thick, thick, 0.07), pos + Vector3(0, dy, 0), frame, false)

## Hanging lamp with cord, cone shade, glowing bulb and a shadowed warm light.
static func hanging_lamp(parent: Node, pos: Vector3, ceiling_y: float, color: Color = Color(1.0, 0.78, 0.5), energy: float = 2.2, rng: float = 8.0, shadows: bool = true) -> OmniLight3D:
	var cord := ceiling_y - pos.y
	Geo.cylinder(parent, 0.012, cord, pos + Vector3(0, cord / 2, 0), Color(0.05, 0.05, 0.05))
	var shade := MeshInstance3D.new()
	var cm := CylinderMesh.new()
	cm.top_radius = 0.07
	cm.bottom_radius = 0.32
	cm.height = 0.26
	cm.radial_segments = 14
	shade.mesh = cm
	shade.position = pos
	shade.material_override = Geo.mat(Color(0.12, 0.2, 0.16), 0.0, 0.5)
	parent.add_child(shade)
	Geo.cylinder(parent, 0.09, 0.08, pos + Vector3(0, -0.13, 0), color, 4.0)
	var l := OmniLight3D.new()
	l.position = pos + Vector3(0, -0.25, 0)
	l.light_color = color
	l.light_energy = energy
	l.omni_range = rng
	l.omni_attenuation = 1.2
	l.shadow_enabled = shadows
	parent.add_child(l)
	return l

## A jar: glass-like cylinder with a lid; glow > 0 makes the content shine.
static func jar(parent: Node, pos: Vector3, content: Color, glow: float = 0.0, h: float = 0.2) -> void:
	Geo.cylinder(parent, 0.07, h, pos + Vector3(0, h / 2, 0), content, glow)
	Geo.cylinder(parent, 0.075, 0.03, pos + Vector3(0, h + 0.015, 0), Color(0.85, 0.25, 0.2))

static func crate(parent: Node, pos: Vector3, s: Vector3, color: Color = Color(0.62, 0.45, 0.25), collide: bool = false) -> void:
	Geo.box(parent, s, pos + Vector3(0, s.y / 2, 0), color, collide)
	Geo.box(parent, Vector3(s.x + 0.01, 0.04, s.z + 0.01), pos + Vector3(0, s.y * 0.75, 0), color.darkened(0.25), false)

## Metal shelf with boxes and jars on each board (visual, with one collider).
static func filled_shelf(parent: Node, pos: Vector3, w: float, h: float, depth: float, rot_y: float, seed_value: int) -> void:
	var root := Node3D.new()
	root.position = pos
	root.rotation.y = rot_y
	parent.add_child(root)
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_value
	for sx in [-w / 2, w / 2]:
		for sz in [-depth / 2, depth / 2]:
			Geo.box(root, Vector3(0.04, h, 0.04), Vector3(sx, h / 2, sz), METAL_DARK, false)
	var boards := int(h / 0.5)
	for b in boards:
		var y := 0.15 + b * 0.5
		Geo.box(root, Vector3(w, 0.03, depth), Vector3(0, y, 0), Color(0.6, 0.45, 0.3), false)
		var x := -w / 2 + 0.12
		while x < w / 2 - 0.1:
			var kind := rng.randi_range(0, 3)
			if kind == 0:
				crate(root, Vector3(x + 0.1, y + 0.015, 0), Vector3(0.26, rng.randf_range(0.16, 0.3), depth * 0.8), Color(0.75, 0.55, 0.25).darkened(rng.randf_range(0, 0.25)))
				x += 0.32
			elif kind == 1:
				jar(root, Vector3(x, y + 0.015, rng.randf_range(-0.05, 0.05)), Color(0.85, 0.85, 0.8), 0.0, rng.randf_range(0.14, 0.24))
				x += 0.17
			elif kind == 2:
				Geo.box(root, Vector3(0.12, 0.2, 0.12), Vector3(x, y + 0.115, 0), [Color(0.8, 0.2, 0.15), Color(0.2, 0.4, 0.8), Color(0.9, 0.8, 0.3)][rng.randi_range(0, 2)], false)
				x += 0.16
			else:
				x += 0.14
	var body := StaticBody3D.new()
	var cs := CollisionShape3D.new()
	var sh := BoxShape3D.new()
	sh.size = Vector3(w, h, depth)
	cs.shape = sh
	cs.position = Vector3(0, h / 2, 0)
	body.add_child(cs)
	root.add_child(body)

static func rug(parent: Node, pos: Vector3, s: Vector2, color: Color) -> void:
	Geo.box(parent, Vector3(s.x, 0.015, s.y), pos + Vector3(0, 0.07, 0), color, false)
	Geo.box(parent, Vector3(s.x - 0.3, 0.016, s.y - 0.3), pos + Vector3(0, 0.072, 0), color.lightened(0.15), false)

static func poster(parent: Node, pos: Vector3, rot_y: float, color: Color, text: String) -> void:
	var n := Node3D.new()
	n.position = pos
	n.rotation.y = rot_y
	parent.add_child(n)
	Geo.box(n, Vector3(0.7, 0.95, 0.01), Vector3.ZERO, color, false, 0.25)
	Geo.box(n, Vector3(0.5, 0.35, 0.012), Vector3(0, 0.12, 0), color.lightened(0.4), false, 0.4)
	var l := Geo.label(n, text, Vector3(0, -0.28, 0.01), 26, Color(1, 1, 1))
	l.outline_size = 4

## Front door, foot of it at pos, looking toward +Z before yaw: frame, leaf
## with panels, glass, handle, step and a lamp. neon > 0 lights the frame.
static func door(parent: Node, pos: Vector3, yaw: float, color: Color, s: Vector2 = Vector2(1.3, 2.3), neon: float = 0.0) -> Node3D:
	var n := Node3D.new()
	n.position = pos
	n.rotation.y = yaw
	parent.add_child(n)
	var leaf := color.darkened(0.25)
	leaf.s = minf(leaf.s, 0.75)
	Geo.box(n, Vector3(s.x, s.y, 0.06), Vector3(0, s.y / 2, 0.0), leaf, false, 0.0, "wood")
	var trim := color if neon > 0.0 else Color(0.82, 0.8, 0.75)
	for sx in [-1.0, 1.0]:
		Geo.box(n, Vector3(0.1, s.y + 0.1, 0.14), Vector3(sx * (s.x / 2 + 0.05), s.y / 2 + 0.05, 0.02), trim, false, neon)
		Geo.box(n, Vector3(s.x * 0.34, s.y * 0.3, 0.035), Vector3(sx * s.x * 0.22, s.y * 0.23, 0.035), leaf.lightened(0.08), false, 0.0, "wood")
		Geo.box(n, Vector3(s.x * 0.34, s.y * 0.36, 0.02), Vector3(sx * s.x * 0.22, s.y * 0.66, 0.035), Color(1.0, 0.84, 0.58), false, 0.55)
		Geo.box(n, Vector3(0.025, s.y * 0.36, 0.03), Vector3(sx * s.x * 0.22, s.y * 0.66, 0.042), leaf.darkened(0.2), false)
	Geo.box(n, Vector3(s.x + 0.2, 0.1, 0.14), Vector3(0, s.y + 0.05, 0.02), trim, false, neon)
	Geo.cylinder(n, 0.025, 0.05, Vector3(s.x * 0.42, s.y * 0.44, 0.05), Color(0.85, 0.7, 0.35)).rotation.x = PI / 2
	Geo.cylinder(n, 0.02, 0.16, Vector3(s.x * 0.42, s.y * 0.44, 0.09), Color(0.85, 0.7, 0.35)).rotation.z = PI / 2
	Geo.box(n, Vector3(s.x + 0.4, 0.05, 0.5), Vector3(0, 0.025, 0.25), Color(0.5, 0.5, 0.5), false, 0.0, "concrete")
	Geo.box(n, Vector3(s.x + 0.3, 0.06, 0.55), Vector3(0, s.y + 0.32, 0.26), color.darkened(0.4), false, 0.0, "metal")
	Geo.cylinder(n, 0.07, 0.1, Vector3(0, s.y + 0.24, 0.3), Color(1.0, 0.82, 0.55), 2.4)
	return n
