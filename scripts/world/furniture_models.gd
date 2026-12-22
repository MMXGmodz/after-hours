class_name FurnitureModels
extends RefCounted
## Low-poly furniture for the build mode, in real metres, standing on y = 0
## and facing -Z (front).

static func build(parent: Node3D, id: String) -> Node3D:
	var n := Node3D.new()
	n.name = "Model"
	parent.add_child(n)
	match id:
		"plant":
			Geo.cylinder(n, 0.22, 0.4, Vector3(0, 0.2, 0), Color(0.75, 0.42, 0.28))
			Geo.cylinder(n, 0.2, 0.04, Vector3(0, 0.39, 0), Color(0.25, 0.17, 0.1))
			for i in 7:
				var a := i * TAU / 7.0
				var leaf := Geo.box(n, Vector3(0.1, 0.55, 0.03), Vector3(cos(a) * 0.12, 0.7, sin(a) * 0.12), Color(0.2, 0.55 + 0.05 * (i % 3), 0.25), false)
				leaf.rotation = Vector3(sin(a) * 0.45, -a, -cos(a) * 0.45)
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
			Geo.box(n, Vector3(w, 0.42, 0.85), Vector3(0, 0.21, 0), col.darkened(0.15), false)
			Geo.box(n, Vector3(w - 0.3, 0.14, 0.62), Vector3(0, 0.49, -0.06), col.lightened(0.1), false)
			Geo.box(n, Vector3(w, 0.55, 0.2), Vector3(0, 0.7, 0.33), col, false)
			for sx in [-1.0, 1.0]:
				Geo.box(n, Vector3(0.15, 0.3, 0.85), Vector3(sx * (w / 2 - 0.075), 0.55, 0), col, false)
		"speaker":
			Geo.box(n, Vector3(0.5, 0.9, 0.4), Vector3(0, 0.45, 0), Color(0.12, 0.12, 0.14), false)
			for y in [0.3, 0.68]:
				Geo.cylinder(n, 0.14 if y < 0.5 else 0.08, 0.03, Vector3(0, y, -0.2), Color(0.25, 0.25, 0.3)).rotation.x = PI / 2
			Geo.box(n, Vector3(0.06, 0.03, 0.02), Vector3(0.17, 0.85, -0.2), UIKit.ACCENT2, false, 2.0)
		"metal_shelf":
			for sx in [-0.78, 0.78]:
				for sz in [-0.22, 0.22]:
					Geo.box(n, Vector3(0.04, 1.9, 0.04), Vector3(sx, 0.95, sz), Decor.METAL_DARK, false)
			for i in 4:
				Geo.box(n, Vector3(1.6, 0.03, 0.48), Vector3(0, 0.2 + i * 0.52, 0), Decor.METAL, false)
			var show := Node3D.new()
			show.name = "Show"
			n.add_child(show)
		"arcade":
			Geo.box(n, Vector3(0.75, 1.75, 0.7), Vector3(0, 0.875, 0.05), Color(0.15, 0.1, 0.3), false)
			Geo.box(n, Vector3(0.6, 0.45, 0.04), Vector3(0, 1.35, -0.31), Color(0.2, 0.9, 1.0), false, 1.6).rotation.x = -0.2
			Geo.box(n, Vector3(0.7, 0.08, 0.3), Vector3(0, 1.0, -0.38), Color(0.2, 0.2, 0.25), false)
			Geo.cylinder(n, 0.035, 0.08, Vector3(-0.15, 1.08, -0.4), Color(1, 0.2, 0.3), 1.0)
			Geo.cylinder(n, 0.035, 0.03, Vector3(0.1, 1.05, -0.4), Color(1, 0.9, 0.2), 1.0)
			Geo.box(n, Vector3(0.75, 0.18, 0.05), Vector3(0, 1.66, -0.31), Color(1.0, 0.3, 0.8), false, 2.0)
		_:
			Geo.box(n, Vector3(0.5, 0.5, 0.5), Vector3(0, 0.25, 0), Color(0.6, 0.6, 0.6), false)
	return n

## Collision box height per piece.
static func height(id: String) -> float:
	match id:
		"plant": return 1.0
		"floor_lamp": return 1.75
		"metal_shelf": return 1.9
		"arcade": return 1.75
		"speaker": return 0.9
	return 0.9
