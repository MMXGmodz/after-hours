class_name FurnitureModels
extends RefCounted
## Furniture for the build mode, in real metres, standing on y = 0
## and facing -Z (front).

static func build(parent: Node3D, id: String) -> Node3D:
	var n := Node3D.new()
	n.name = "Model"
	parent.add_child(n)
	match id:
		"plant":
			Geo.cylinder(n, 0.22, 0.4, Vector3(0, 0.2, 0), Color(0.75, 0.42, 0.28))
			Geo.cylinder(n, 0.2, 0.04, Vector3(0, 0.39, 0), Color(0.25, 0.17, 0.1))
			for i in 15:
				var ring := i % 3
				_leaf(n, Vector3(0, 0.4, 0), i * 2.4, 0.18 + ring * 0.28, 0.72 - ring * 0.12, 0.15, Color(0.16, 0.42 + 0.06 * ring, 0.2), 0.55 + ring * 0.2)
		"floor_lamp":
			Geo.cylinder(n, 0.2, 0.04, Vector3(0, 0.02, 0), Decor.METAL_DARK)
			Geo.cylinder(n, 0.025, 1.5, Vector3(0, 0.77, 0), Decor.METAL_DARK)
			Geo.cylinder(n, 0.22, 0.3, Vector3(0, 1.58, 0), Color(1.0, 0.85, 0.6), 1.6)
			var l := OmniLight3D.new()
			l.position = Vector3(0, 1.5, 0)
			l.light_color = Color(1.0, 0.8, 0.55)
			l.light_energy = 1.2
			l.omni_range = 4.0
			n.add_child(l)
		"armchair", "sofa":
			var w := 0.9 if id == "armchair" else 2.0
			var col := Color(0.25, 0.45, 0.5) if id == "armchair" else Color(0.5, 0.22, 0.28)
			for sx in [-1.0, 1.0]:
				for sz in [-0.33, 0.33]:
					Geo.cylinder(n, 0.025, 0.12, Vector3(sx * (w / 2 - 0.1), 0.06, sz), Color(0.3, 0.2, 0.13))
				Geo.box(n, Vector3(0.18, 0.5, 0.86), Vector3(sx * (w / 2 - 0.09), 0.37, 0), col, false, 0.0, "fabric", 0.07)
			Geo.box(n, Vector3(w - 0.1, 0.24, 0.8), Vector3(0, 0.23, 0.01), col.darkened(0.2), false, 0.0, "fabric", 0.05)
			Geo.box(n, Vector3(w - 0.06, 0.66, 0.2), Vector3(0, 0.6, 0.35), col, false, 0.0, "fabric", 0.08)
			var seats := 1 if id == "armchair" else 2
			var sw := (w - 0.36) / seats
			for i in seats:
				var x := (i - (seats - 1) / 2.0) * sw
				Geo.box(n, Vector3(sw - 0.01, 0.17, 0.66), Vector3(x, 0.42, -0.08), col.lightened(0.07), false, 0.0, "fabric", 0.065)
				Geo.box(n, Vector3(sw - 0.02, 0.42, 0.17), Vector3(x, 0.68, 0.22), col.lightened(0.05), false, 0.0, "fabric", 0.08).rotation.x = 0.14
			var pil := Geo.box(n, Vector3(0.36, 0.34, 0.13), Vector3(w / 2 - 0.36 if seats == 2 else 0.0, 0.64, 0.05), Color(0.85, 0.65, 0.3), false, 0.0, "fabric", 0.06)
			pil.rotation = Vector3(0.3, 0.2, 0.12)
		"speaker":
			Geo.box(n, Vector3(0.5, 0.9, 0.4), Vector3(0, 0.45, 0), Color(0.12, 0.12, 0.14), false)
			for y in [0.3, 0.68]:
				var r := 0.16 if y < 0.5 else 0.09
				var ring := MeshInstance3D.new()
				ring.mesh = GeoMesh.lathe([[0.0, r * 1.15], [0.02, r * 1.12], [0.022, r], [0.008, r * 0.92], [-0.02, r * 0.4], [-0.004, r * 0.36], [0.012, r * 0.18], [0.016, 0.0]], 28, 50.0)
				ring.material_override = Geo.mat(Color(0.2, 0.2, 0.23), 0.0, 0.45)
				ring.position = Vector3(0, y, -0.2)
				ring.rotation.x = -PI / 2
				n.add_child(ring)
			Geo.box(n, Vector3(0.06, 0.03, 0.02), Vector3(0.17, 0.85, -0.2), UIKit.ACCENT2, false, 2.0)
		"metal_shelf":
			for sx in [-0.78, 0.78]:
				for sz in [-0.22, 0.22]:
					Geo.box(n, Vector3(0.04, 1.9, 0.04), Vector3(sx, 0.95, sz), Decor.METAL_DARK, false)
			for i in 4:
				Geo.box(n, Vector3(1.6, 0.03, 0.48), Vector3(0, 0.2 + i * 0.52, 0), Decor.METAL, false)
			var show := Node3D.new()
			show.name = "Show"
			var spots: Array = []
			for i in 16:
				spots.append(Vector3(-0.57 + (i % 4) * 0.38, 0.216 + (i / 4) * 0.52, 0))
			show.set_meta("spots", spots)
			n.add_child(show)
		"arcade":
			Geo.box(n, Vector3(0.75, 1.75, 0.7), Vector3(0, 0.875, 0.05), Color(0.15, 0.1, 0.3), false)
			Geo.box(n, Vector3(0.6, 0.45, 0.04), Vector3(0, 1.35, -0.31), Color(0.2, 0.9, 1.0), false, 1.6).rotation.x = -0.2
			Geo.box(n, Vector3(0.7, 0.08, 0.3), Vector3(0, 1.0, -0.38), Color(0.2, 0.2, 0.25), false)
			Geo.cylinder(n, 0.035, 0.08, Vector3(-0.15, 1.08, -0.4), Color(1, 0.2, 0.3), 1.0)
			Geo.cylinder(n, 0.035, 0.03, Vector3(0.1, 1.05, -0.4), Color(1, 0.9, 0.2), 1.0)
			Geo.box(n, Vector3(0.75, 0.18, 0.05), Vector3(0, 1.66, -0.31), Color(1.0, 0.3, 0.8), false, 2.0)
		"wood_shelf":
			var wood := Color(0.62, 0.43, 0.26)
			for sx in [-0.58, 0.58]:
				Geo.box(n, Vector3(0.05, 1.5, 0.36), Vector3(sx, 0.75, 0), wood.darkened(0.12), false)
			for i in 4:
				Geo.box(n, Vector3(1.14, 0.04, 0.36), Vector3(0, 0.08 + i * 0.46, 0), wood, false)
			Geo.box(n, Vector3(1.14, 1.4, 0.02), Vector3(0, 0.75, 0.17), wood.darkened(0.3), false)
			for i in 9:
				var bh := 0.24 + 0.04 * (i % 3)
				Geo.box(n, Vector3(0.06, bh, 0.22), Vector3(-0.45 + i * 0.075, 1.02 + bh / 2, 0.02), Color.from_hsv(fmod(i * 0.17, 1.0), 0.5, 0.6), false)
			Decor.crate(n, Vector3(0.28, 0.1, 0), Vector3(0.36, 0.26, 0.28), Color(0.72, 0.52, 0.28))
		"cabinet":
			Geo.box(n, Vector3(0.55, 1.3, 0.55), Vector3(0, 0.65, 0), Color(0.45, 0.5, 0.52), false)
			for i in 4:
				Geo.box(n, Vector3(0.49, 0.28, 0.02), Vector3(0, 0.18 + i * 0.315, -0.28), Color(0.56, 0.61, 0.63), false)
				Geo.box(n, Vector3(0.16, 0.025, 0.03), Vector3(0, 0.24 + i * 0.315, -0.3), Color(0.15, 0.15, 0.17), false)
		"big_rack":
			for sx in [-1.17, 0.0, 1.17]:
				for sz in [-0.27, 0.27]:
					Geo.box(n, Vector3(0.06, 2.2, 0.06), Vector3(sx, 1.1, sz), Color(0.16, 0.3, 0.55), false)
			for i in 3:
				var y := 0.25 + i * 0.8
				for sz in [-0.27, 0.27]:
					Geo.box(n, Vector3(2.34, 0.09, 0.04), Vector3(0, y, sz), Color(0.9, 0.45, 0.12), false)
				Geo.box(n, Vector3(2.3, 0.03, 0.54), Vector3(0, y + 0.05, 0), Color(0.6, 0.5, 0.36), false)
				for k in 4:
					if (i * 3 + k) % 5 != 0:
						Decor.crate(n, Vector3(-0.85 + k * 0.57, y + 0.07, 0), Vector3(0.44, 0.3 + 0.08 * (k % 2), 0.42), Color(0.72, 0.53, 0.3).darkened(0.07 * ((i + k) % 3)))
		"fridge":
			Geo.box(n, Vector3(0.75, 1.75, 0.7), Vector3(0, 0.9, 0.03), Color(0.75, 0.85, 0.82), false)
			Geo.box(n, Vector3(0.75, 0.02, 0.72), Vector3(0, 1.22, 0.03), Color(0.3, 0.35, 0.35), false)
			for y in [0.85, 1.45]:
				Geo.box(n, Vector3(0.03, 0.34, 0.05), Vector3(-0.3, y, -0.35), Color(0.9, 0.92, 0.94), false)
			for k in 3:
				Geo.box(n, Vector3(0.07, 0.07, 0.01), Vector3(0.05 + k * 0.1, 1.42 + 0.09 * (k % 2), -0.33), [Color(1, 0.5, 0.2), Color(0.3, 0.7, 1.0), Color(1, 0.85, 0.3)][k], false)
		"folding_table", "laptop_desk":
			var dk := id == "laptop_desk"
			var tw := 1.3 if dk else 1.6
			Geo.box(n, Vector3(tw, 0.04, 0.7), Vector3(0, 0.74, 0), Color(0.45, 0.3, 0.2) if dk else Color(0.86, 0.86, 0.84), false)
			for sx in [-tw / 2 + 0.12, tw / 2 - 0.12]:
				for sz in [-0.27, 0.27]:
					Geo.box(n, Vector3(0.035, 0.73, 0.035), Vector3(sx, 0.365, sz), Decor.METAL_DARK, false)
				Geo.box(n, Vector3(0.03, 0.03, 0.54), Vector3(sx, 0.2, 0), Decor.METAL_DARK, false)
			if dk:
				laptop(n, Vector3(0, 0.76, 0.02), 0.0)
				Geo.cylinder(n, 0.035, 0.09, Vector3(0.45, 0.81, 0.1), Color(0.9, 0.35, 0.3))
				Geo.box(n, Vector3(0.22, 0.012, 0.3), Vector3(-0.46, 0.77, 0.0), Color(0.95, 0.94, 0.88), false)
		"trash_bin":
			Geo.cylinder(n, 0.2, 0.55, Vector3(0, 0.29, 0), Color(0.3, 0.34, 0.36), 0.0, "", 0.24)
			Geo.cylinder(n, 0.25, 0.04, Vector3(0, 0.57, 0), Color(0.18, 0.2, 0.22))
			Geo.cylinder(n, 0.19, 0.03, Vector3(0, 0.58, 0), Color(0.05, 0.05, 0.06))
		"office_chair":
			for i in 5:
				Geo.cylinder(n, 0.028, 0.03, Vector3(cos(i * TAU / 5) * 0.27, 0.028, sin(i * TAU / 5) * 0.27), Color(0.07, 0.07, 0.08)).rotation.x = PI / 2
				var leg := Geo.box(n, Vector3(0.28, 0.03, 0.05), Vector3(cos(i * TAU / 5) * 0.14, 0.07, sin(i * TAU / 5) * 0.14), Decor.METAL_DARK, false)
				leg.rotation.y = -i * TAU / 5
			Geo.cylinder(n, 0.03, 0.36, Vector3(0, 0.25, 0), Decor.METAL)
			Geo.box(n, Vector3(0.48, 0.08, 0.46), Vector3(0, 0.47, 0), Color(0.16, 0.18, 0.24), false, 0.0, "fabric", 0.035)
			Geo.box(n, Vector3(0.46, 0.55, 0.07), Vector3(0, 0.82, 0.22), Color(0.16, 0.18, 0.24), false, 0.0, "fabric", 0.034).rotation.x = 0.1
		"tv_stand":
			Geo.box(n, Vector3(1.4, 0.42, 0.42), Vector3(0, 0.23, 0), Color(0.35, 0.24, 0.17), false)
			for sx in [-0.35, 0.35]:
				Geo.box(n, Vector3(0.64, 0.3, 0.02), Vector3(sx, 0.23, -0.215), Color(0.44, 0.31, 0.21), false)
			Geo.box(n, Vector3(1.25, 0.72, 0.06), Vector3(0, 0.86, 0), Color(0.05, 0.05, 0.06), false)
			GearModels._screen(n, Vector3(0, 0.86, -0.034), Vector2(1.17, 0.64))
		"grow_tent":
			for sx in [-0.6, 0.6]:
				for sz in [-0.6, 0.6]:
					Geo.box(n, Vector3(0.05, 1.95, 0.05), Vector3(sx, 0.98, sz), Color(0.08, 0.08, 0.09), false)
			for e in [[Vector3(1.22, 1.9, 0.02), Vector3(0, 0.97, 0.6)], [Vector3(0.02, 1.9, 1.22), Vector3(-0.6, 0.97, 0)], [Vector3(0.02, 1.9, 1.22), Vector3(0.6, 0.97, 0)], [Vector3(1.24, 0.04, 1.24), Vector3(0, 1.94, 0)], [Vector3(1.22, 0.05, 1.22), Vector3(0, 0.03, 0)]]:
				Geo.box(n, e[0], e[1], Color(0.11, 0.12, 0.14), false)
			# rolled-up door and silver lining
			var roll := Geo.cylinder(n, 0.07, 1.16, Vector3(0, 1.82, -0.6), Color(0.16, 0.17, 0.2))
			roll.rotation.z = PI / 2
			Geo.box(n, Vector3(1.16, 1.8, 0.01), Vector3(0, 0.95, 0.58), Color(0.75, 0.76, 0.82), false)
			_uv_lamp(n, 1.6)
			# stand-in crop for icons; a tent you own shows its real plant
			var crop := Node3D.new()
			crop.name = "Crop"
			n.add_child(crop)
			for px in [-0.3, 0.3]:
				_pot(crop, Vector3(px, 0.06, 0.1))
			var live := Node3D.new()
			live.name = "Show"
			live.set_meta("spots", [Vector3(-0.27, 0.06, 0.08), Vector3(0.27, 0.06, 0.08)])
			n.add_child(live)
		"uv_frame":
			for sx in [-0.7, 0.7]:
				for sz in [-0.45, 0.45]:
					Geo.box(n, Vector3(0.045, 1.8, 0.045), Vector3(sx, 0.9, sz), Color(0.62, 0.65, 0.68), false)
				Geo.box(n, Vector3(0.045, 0.045, 0.9), Vector3(sx, 1.78, 0), Color(0.62, 0.65, 0.68), false)
			for sz in [-0.45, 0.45]:
				Geo.box(n, Vector3(1.4, 0.045, 0.045), Vector3(0, 1.78, sz), Color(0.62, 0.65, 0.68), false)
			Geo.box(n, Vector3(1.4, 0.03, 0.9), Vector3(0, 0.45, 0), Color(0.5, 0.53, 0.56), false)
			_uv_lamp(n, 1.62)
			for px in [-0.42, 0.0, 0.42]:
				_pot(n, Vector3(px, 0.47, 0))
		_:
			if not GearModels.build(n, id):
				Geo.box(n, Vector3(0.5, 0.5, 0.5), Vector3(0, 0.25, 0), Color(0.6, 0.6, 0.6), false)
	return n

const UV := Color(0.62, 0.25, 1.0)

static func _uv_lamp(n: Node3D, y: float) -> void:
	Geo.box(n, Vector3(0.9, 0.07, 0.4), Vector3(0, y, 0), Color(0.15, 0.15, 0.18), false)
	for z in [-0.12, 0.0, 0.12]:
		Geo.box(n, Vector3(0.82, 0.03, 0.05), Vector3(0, y - 0.045, z), UV, false, 4.0)
	var l := OmniLight3D.new()
	l.position = Vector3(0, y - 0.25, 0)
	l.light_color = UV
	l.light_energy = 2.2
	l.omni_range = 3.4
	l.distance_fade_enabled = true
	l.distance_fade_begin = 30.0
	n.add_child(l)

static func _pot(n: Node3D, p: Vector3) -> void:
	Geo.cylinder(n, 0.12, 0.2, p + Vector3(0, 0.1, 0), Color(0.13, 0.13, 0.14))
	for i in 12:
		_leaf(n, p + Vector3(0, 0.2 + 0.05 * (i % 4), 0), i * 2.4, 0.9 - 0.18 * (i % 4), 0.24, 0.075, Color(0.2, 0.46 + 0.05 * (i % 3), 0.24), 0.7)

static func _leaf(n: Node3D, at: Vector3, yaw: float, lean: float, l: float, w: float, col: Color, droop: float) -> void:
	var mi := MeshInstance3D.new()
	mi.mesh = GeoMesh.leaf(l, w, droop)
	mi.material_override = Geo.mat(col, 0.0, 0.55)
	mi.transform = Transform3D(Basis(Vector3.UP, yaw) * Basis(Vector3.RIGHT, lean), at)
	n.add_child(mi)

## Bed along X, pillow at -X: wooden frame, mattress, blanket, two pillows.
static func bed(n: Node3D, size: Vector2, cover: Color) -> void:
	var wood := Color(0.42, 0.28, 0.18)
	var l := size.x
	var w := size.y
	Geo.box(n, Vector3(l, 0.16, w), Vector3(0, 0.2, 0), wood, false, 0.0, "wood")
	Geo.box(n, Vector3(0.07, 0.95, w + 0.04), Vector3(-l / 2, 0.475, 0), wood.darkened(0.1), false, 0.0, "wood")
	for sz in [-1.0, 1.0]:
		Geo.box(n, Vector3(0.07, 0.24, 0.07), Vector3(l / 2 - 0.05, 0.12, sz * (w / 2 - 0.05)), wood.darkened(0.1), false)
	Geo.box(n, Vector3(l - 0.1, 0.22, w - 0.06), Vector3(0.02, 0.38, 0), Color(0.88, 0.87, 0.83), false, 0.0, "fabric", 0.07)
	Geo.box(n, Vector3(l * 0.68, 0.17, w + 0.03), Vector3(l * 0.16, 0.44, 0), cover, false, 0.0, "fabric", 0.075)
	Geo.box(n, Vector3(0.26, 0.19, w + 0.04), Vector3(-l * 0.16, 0.445, 0), cover.lightened(0.25), false, 0.0, "fabric", 0.08)
	for sz in [-0.26, 0.26]:
		var p := Geo.box(n, Vector3(0.42, 0.15, 0.5), Vector3(-l / 2 + 0.3, 0.55, sz * w / 1.2), Color(0.92, 0.91, 0.88), false, 0.0, "fabric", 0.072)
		p.rotation = Vector3(0, sz * 0.3, 0.22)

## Open laptop, screen toward -Z viewer side.
static func laptop(n: Node3D, p: Vector3, yaw: float) -> Node3D:
	var h := Node3D.new()
	h.position = p
	h.rotation.y = yaw
	n.add_child(h)
	Geo.box(h, Vector3(0.38, 0.018, 0.26), Vector3(0, 0.01, 0), Color(0.24, 0.26, 0.3), false)
	Geo.box(h, Vector3(0.33, 0.004, 0.13), Vector3(0, 0.021, 0.03), Color(0.08, 0.09, 0.1), false)
	var lid := Node3D.new()
	lid.position = Vector3(0, 0.02, 0.13)
	lid.rotation.x = 0.28
	h.add_child(lid)
	Geo.box(lid, Vector3(0.38, 0.25, 0.012), Vector3(0, 0.125, 0), Color(0.24, 0.26, 0.3), false)
	Geo.box(lid, Vector3(0.35, 0.21, 0.004), Vector3(0, 0.128, -0.008), Color(0.12, 0.3, 0.5), false, 1.2)
	for i in 6:
		Geo.box(lid, Vector3(0.035, 0.035, 0.004), Vector3(-0.12 + (i % 3) * 0.12, 0.165 - (i / 3) * 0.075, -0.011), [Color(0.3, 0.8, 0.4), Color(1, 0.6, 0.2), Color(0.9, 0.3, 0.6), Color(0.3, 0.7, 1), Color(1, 0.85, 0.3), Color(0.6, 0.4, 1)][i], false, 1.4)
	return h

## Collision box height per piece.
static func height(id: String) -> float:
	match id:
		"plant": return 1.0
		"floor_lamp": return 1.75
		"metal_shelf": return 1.9
		"arcade": return 1.75
		"speaker": return 0.9
		"wood_shelf": return 1.5
		"cabinet": return 1.3
		"big_rack": return 2.2
		"fridge": return 1.78
		"folding_table": return 0.78
		"laptop_desk": return 1.05
		"trash_bin": return 0.6
		"office_chair": return 1.1
		"tv_stand": return 1.25
		"grow_tent": return 1.96
		"uv_frame": return 1.82
	return GearModels.height(id)
