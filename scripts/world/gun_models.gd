class_name GunModels
extends RefCounted
## Eight invented guns in real size: grip at the origin, barrel toward -Z.
## Each remembers its muzzle as meta "muzzle".

const STEEL := Color(0.42, 0.45, 0.5)
const DARK := Color(0.13, 0.14, 0.16)
const WOOD := Color(0.48, 0.29, 0.17)

static func has(id: String) -> bool:
	return id.begins_with("g_")

static func _bx(n: Node3D, s: Vector3, p: Vector3, c: Color, rx: float = 0.0, em: float = 0.0) -> void:
	ItemModels._m(n, ItemModels._box(s), p, c, em, Vector3(rx, 0, 0))

static func _tube(n: Node3D, r: float, l: float, p: Vector3, c: Color) -> void:
	ItemModels._m(n, ItemModels._cyl(r, l), p, c, 0.0, Vector3(PI / 2, 0, 0))

static func build(parent: Node3D, id: String) -> Node3D:
	var n := Node3D.new()
	parent.add_child(n)
	var mz := Vector3(0, 0.07, -0.25)
	match id:
		"g_heron":
			_bx(n, Vector3(0.032, 0.11, 0.045), Vector3(0, -0.02, 0.01), WOOD, 0.3)
			_bx(n, Vector3(0.026, 0.05, 0.12), Vector3(0, 0.055, -0.05), STEEL)
			ItemModels._m(n, ItemModels._cyl(0.028, 0.055), Vector3(0, 0.055, -0.06), Color(0.55, 0.58, 0.63), 0.0, Vector3(PI / 2, 0, 0))
			_tube(n, 0.012, 0.2, Vector3(0, 0.07, -0.19), STEEL)
			_bx(n, Vector3(0.006, 0.014, 0.02), Vector3(0, 0.088, -0.28), DARK)
			_bx(n, Vector3(0.01, 0.03, 0.012), Vector3(0, 0.09, 0.015), DARK, -0.5)
			mz = Vector3(0, 0.07, -0.3)
		"g_pelican", "g_stub", "g_hush":
			var k := 0.72 if id == "g_stub" else 1.0
			var top := {"g_pelican": Color(0.62, 0.65, 0.7), "g_stub": Color(0.35, 0.26, 0.2), "g_hush": Color(0.12, 0.13, 0.17)}[id] as Color
			_bx(n, Vector3(0.03, 0.12 * k, 0.048 * k), Vector3(0, -0.015, 0.012), DARK, 0.2)
			_bx(n, Vector3(0.032, 0.036, 0.2 * k), Vector3(0, 0.068, -0.055 * k), top)
			_bx(n, Vector3(0.028, 0.02, 0.15 * k), Vector3(0, 0.045, -0.05 * k), DARK)
			_bx(n, Vector3(0.008, 0.03, 0.045), Vector3(0, 0.022, -0.045), DARK)
			_bx(n, Vector3(0.006, 0.01, 0.01), Vector3(0, 0.09, -0.14 * k), Color(1.0, 0.5, 0.2), 0.0, 1.0)
			mz = Vector3(0, 0.068, -0.17 * k)
			if id == "g_hush":
				_tube(n, 0.021, 0.17, Vector3(0, 0.068, -0.24), Color(0.2, 0.21, 0.24))
				mz = Vector3(0, 0.068, -0.34)
		"g_marsh", "g_sawney":
			var bl := 0.62 if id == "g_marsh" else 0.26
			for sx in [-0.014, 0.014]:
				_tube(n, 0.013, bl, Vector3(sx, 0.07, -0.1 - bl / 2), STEEL)
			_bx(n, Vector3(0.042, 0.055, 0.13), Vector3(0, 0.055, -0.045), Color(0.6, 0.5, 0.32))
			_bx(n, Vector3(0.044, 0.035, minf(0.24, bl * 0.75)), Vector3(0, 0.043, -0.12 - minf(0.24, bl * 0.75) / 2), WOOD)
			_bx(n, Vector3(0.034, 0.06, 0.12), Vector3(0, 0.02, 0.04), WOOD, 0.45)
			if id == "g_marsh":
				_bx(n, Vector3(0.036, 0.1, 0.24), Vector3(0, -0.02, 0.2), WOOD, 0.14)
			mz = Vector3(0, 0.07, -0.12 - bl)
		"g_kite":
			_tube(n, 0.012, 0.62, Vector3(0, 0.07, -0.42), STEEL)
			_bx(n, Vector3(0.036, 0.05, 0.42), Vector3(0, 0.045, -0.16), WOOD)
			_bx(n, Vector3(0.034, 0.06, 0.12), Vector3(0, 0.02, 0.05), WOOD, 0.45)
			_bx(n, Vector3(0.036, 0.11, 0.24), Vector3(0, -0.01, 0.21), WOOD, 0.12)
			_tube(n, 0.02, 0.24, Vector3(0, 0.125, -0.05), DARK)
			_tube(n, 0.027, 0.05, Vector3(0, 0.125, -0.18), DARK)
			_tube(n, 0.024, 0.04, Vector3(0, 0.125, 0.08), DARK)
			_tube(n, 0.02, 0.005, Vector3(0, 0.125, -0.206), Color(0.4, 0.7, 1.0))
			_bx(n, Vector3(0.05, 0.012, 0.012), Vector3(0.03, 0.075, 0.03), STEEL)
			mz = Vector3(0, 0.07, -0.74)
		"g_wasp":
			_bx(n, Vector3(0.045, 0.075, 0.24), Vector3(0, 0.065, -0.05), Color(0.16, 0.17, 0.19))
			_bx(n, Vector3(0.046, 0.012, 0.2), Vector3(0, 0.05, -0.05), Color(0.95, 0.75, 0.15))
			_bx(n, Vector3(0.03, 0.12, 0.045), Vector3(0, -0.02, 0.0), DARK, 0.15)
			_bx(n, Vector3(0.026, 0.19, 0.036), Vector3(0, -0.05, -0.1), DARK, -0.08)
			_tube(n, 0.014, 0.1, Vector3(0, 0.07, -0.21), STEEL)
			_bx(n, Vector3(0.012, 0.012, 0.16), Vector3(0, 0.075, 0.14), STEEL)
			_bx(n, Vector3(0.012, 0.09, 0.02), Vector3(0, 0.045, 0.22), STEEL)
			mz = Vector3(0, 0.07, -0.27)
	n.set_meta("muzzle", mz)
	return n
