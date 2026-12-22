class_name BarnModels
extends RefCounted
## Models for the barn wave: mushrooms, cocaine, meth, the effect additives
## and the barn stations (small versions for icons). Primitives only, same
## 0.4 m scale as ItemModels.

const IDS := ["spore_syringe", "substrate", "fresh_shrooms", "shrooms", "coca_leaf", "lab_reagent", "coca_paste",
	"cocaine", "coke_brick", "crystal_base", "catalyst", "meth", "meth_brick", "glow_gel", "grave_moss", "eye_drops",
	"shrink_salt", "mushroom_bed", "drying_rack", "brick_press", "lab_table", "reactor", "mix_station", "barn_storage",
	"glimmer_oil", "mist_salt", "prism_powder", "press_powder", "mdma", "ketamine", "c2b", "pill_press"]

const CAP := Color(0.95, 0.62, 0.16)
const STEM := Color(0.93, 0.88, 0.76)

static func has(id: String) -> bool:
	return id in IDS

static func _m(n: Node3D, mesh: Mesh, pos: Vector3, color: Color, emission: float = 0.0, rot: Vector3 = Vector3.ZERO, scl: Vector3 = Vector3.ONE, alpha: float = 1.0) -> MeshInstance3D:
	return ItemModels._m(n, mesh, pos, color, emission, rot, scl, alpha)

## One mushroom: stem + flattened cap. h = total height.
static func mushroom(n: Node3D, pos: Vector3, h: float, cap: Color = CAP, tilt: float = 0.0) -> void:
	var holder := Node3D.new()
	holder.position = pos
	holder.rotation = Vector3(tilt, 0, tilt * 0.6)
	n.add_child(holder)
	_m(holder, ItemModels._cyl(h * 0.12, h * 0.8, h * 0.09), Vector3(0, h * 0.4, 0), STEM)
	_m(holder, ItemModels._sph(h * 0.32), Vector3(0, h * 0.82, 0), cap, 0.15, Vector3.ZERO, Vector3(1, 0.55, 1))

static func _baggie(n: Node3D, content: Color, glow: float = 0.0) -> void:
	_m(n, ItemModels._box(Vector3(0.2, 0.26, 0.04)), Vector3(0, 0.13, 0), Color(0.9, 0.95, 1.0), 0.0, Vector3.ZERO, Vector3.ONE, 0.35)
	_m(n, ItemModels._box(Vector3(0.17, 0.14, 0.03)), Vector3(0, 0.08, 0), content, glow)
	_m(n, ItemModels._box(Vector3(0.2, 0.02, 0.045)), Vector3(0, 0.24, 0), Color(0.85, 0.2, 0.25))

static func _brick(n: Node3D, wrap: Color, stamp: Color) -> void:
	_m(n, ItemModels._box(Vector3(0.32, 0.12, 0.22)), Vector3(0, 0.06, 0), wrap)
	_m(n, ItemModels._box(Vector3(0.33, 0.02, 0.05)), Vector3(0, 0.06, 0), wrap.darkened(0.35))
	_m(n, ItemModels._box(Vector3(0.1, 0.005, 0.08)), Vector3(0, 0.123, 0), stamp, 0.4)

static func _bottle(n: Node3D, body: Color, cap: Color, glow: float = 0.0) -> void:
	_m(n, ItemModels._cyl(0.07, 0.2), Vector3(0, 0.1, 0), body, glow)
	_m(n, ItemModels._cyl(0.03, 0.06), Vector3(0, 0.23, 0), body)
	_m(n, ItemModels._cyl(0.035, 0.04), Vector3(0, 0.28, 0), cap)

static func build(n: Node3D, id: String) -> void:
	match id:
		"spore_syringe":
			_m(n, ItemModels._cyl(0.03, 0.26), Vector3(0, 0.05, 0), Color(0.85, 0.95, 1.0), 0.0, Vector3(0, 0, PI / 2), Vector3.ONE, 0.4)
			_m(n, ItemModels._cyl(0.022, 0.2), Vector3(0, 0.05, 0), Color(0.45, 0.3, 0.55), 0.3, Vector3(0, 0, PI / 2))
			_m(n, ItemModels._cyl(0.004, 0.08), Vector3(0.17, 0.05, 0), Color(0.8, 0.8, 0.82), 0.0, Vector3(0, 0, PI / 2))
			_m(n, ItemModels._cyl(0.04, 0.02), Vector3(-0.14, 0.05, 0), Color(0.2, 0.2, 0.22), 0.0, Vector3(0, 0, PI / 2))
		"substrate":
			ItemModels._bag(n, Color(0.55, 0.4, 0.25), Color(0.85, 0.7, 0.3))
		"fresh_shrooms":
			_m(n, ItemModels._cyl(0.15, 0.05), Vector3(0, 0.025, 0), Color(0.35, 0.24, 0.15))
			for p in [Vector3(-0.06, 0.04, 0), Vector3(0.06, 0.04, 0.03), Vector3(0, 0.04, -0.07), Vector3(0.02, 0.04, 0.08)]:
				mushroom(n, p, 0.18, CAP)
		"shrooms":
			_m(n, ItemModels._box(Vector3(0.22, 0.24, 0.05)), Vector3(0, 0.12, 0), Color(0.9, 0.95, 1.0), 0.0, Vector3.ZERO, Vector3.ONE, 0.35)
			for p in [Vector3(-0.05, 0.03, 0), Vector3(0.04, 0.06, 0), Vector3(0, 0.12, 0)]:
				mushroom(n, p, 0.1, CAP.darkened(0.25), 0.8)
			_m(n, ItemModels._box(Vector3(0.22, 0.02, 0.055)), Vector3(0, 0.23, 0), Color(0.9, 0.55, 0.15))
		"coca_leaf":
			for i in 5:
				var a := i * 1.25
				_m(n, ItemModels._box(Vector3(0.09, 0.008, 0.2)), Vector3(cos(a) * 0.04, 0.01 + i * 0.01, sin(a) * 0.04), Color(0.25, 0.55, 0.22).lightened(0.05 * i), 0.0, Vector3(0, a, 0.1))
		"lab_reagent":
			_bottle(n, Color(0.3, 0.55, 0.95), Color(0.95, 0.95, 0.95), 0.4)
			_m(n, ItemModels._cyl(0.072, 0.07), Vector3(0, 0.1, 0), Color(0.95, 0.95, 0.9))
		"coca_paste":
			_m(n, ItemModels._box(Vector3(0.3, 0.04, 0.22)), Vector3(0, 0.02, 0), Color(0.6, 0.6, 0.62))
			_m(n, ItemModels._box(Vector3(0.26, 0.03, 0.18)), Vector3(0, 0.05, 0), Color(0.85, 0.82, 0.7))
		"cocaine":
			_baggie(n, Color(0.97, 0.97, 0.98), 0.2)
		"coke_brick":
			_brick(n, Color(0.92, 0.9, 0.84), Color(0.85, 0.2, 0.25))
		"crystal_base":
			_m(n, ItemModels._cyl(0.12, 0.2), Vector3(0, 0.1, 0), Color(0.85, 0.85, 0.88))
			_m(n, ItemModels._cyl(0.125, 0.04), Vector3(0, 0.21, 0), Color(0.25, 0.55, 0.85))
		"catalyst":
			_m(n, ItemModels._box(Vector3(0.18, 0.26, 0.12)), Vector3(0, 0.13, 0), Color(0.9, 0.75, 0.15))
			_m(n, ItemModels._cyl(0.03, 0.05), Vector3(0.04, 0.285, 0), Color(0.15, 0.15, 0.15))
			_m(n, ItemModels._box(Vector3(0.12, 0.08, 0.005)), Vector3(0, 0.14, 0.063), Color(0.15, 0.15, 0.15))
		"meth":
			_m(n, ItemModels._box(Vector3(0.2, 0.26, 0.04)), Vector3(0, 0.13, 0), Color(0.9, 0.95, 1.0), 0.0, Vector3.ZERO, Vector3.ONE, 0.35)
			for i in 6:
				var a := i * 1.1
				_m(n, ItemModels._box(Vector3(0.04, 0.07, 0.025)), Vector3(cos(a) * 0.05, 0.05 + (i % 3) * 0.03, 0), Color(0.55, 0.85, 1.0), 0.6, Vector3(0.3, a, 0.4))
			_m(n, ItemModels._box(Vector3(0.2, 0.02, 0.045)), Vector3(0, 0.24, 0), Color(0.2, 0.5, 0.9))
		"meth_brick":
			_brick(n, Color(0.45, 0.7, 0.9), Color(0.95, 0.95, 0.95))
		"glow_gel":
			_bottle(n, Color(0.5, 1.0, 0.2), Color(0.15, 0.15, 0.15), 1.6)
		"grave_moss":
			_m(n, ItemModels._cyl(0.13, 0.06, 0.15), Vector3(0, 0.03, 0), Color(0.3, 0.3, 0.32))
			for p in [Vector3(-0.04, 0.08, 0), Vector3(0.05, 0.08, 0.03), Vector3(0, 0.1, -0.05)]:
				_m(n, ItemModels._sph(0.06), p, Color(0.35, 0.45, 0.25))
		"eye_drops":
			_m(n, ItemModels._cyl(0.05, 0.16), Vector3(0, 0.08, 0), Color(0.95, 0.95, 0.98))
			_m(n, ItemModels._cyl(0.012, 0.08, 0.004), Vector3(0, 0.2, 0), Color(0.95, 0.95, 0.98))
			_m(n, ItemModels._sph(0.03), Vector3(0, 0.09, 0.045), Color(1.0, 0.85, 0.3), 0.8)
		"shrink_salt":
			_m(n, ItemModels._cyl(0.08, 0.22), Vector3(0, 0.11, 0), Color(1.0, 0.6, 0.85))
			_m(n, ItemModels._cyl(0.082, 0.05, 0.06), Vector3(0, 0.245, 0), Color(0.85, 0.85, 0.88))
		"glimmer_oil":
			_bottle(n, Color(0.95, 0.7, 0.25), Color(0.25, 0.2, 0.18), 0.7)
			_m(n, ItemModels._cyl(0.072, 0.06), Vector3(0, 0.1, 0), Color(0.98, 0.94, 0.85))
		"mist_salt":
			_m(n, ItemModels._cyl(0.12, 0.18, 0.1), Vector3(0, 0.09, 0), Color(0.75, 0.88, 0.95), 0.0, Vector3.ZERO, Vector3.ONE, 0.45)
			_m(n, ItemModels._cyl(0.1, 0.1, 0.09), Vector3(0, 0.06, 0), Color(0.92, 0.97, 1.0), 0.3)
			_m(n, ItemModels._cyl(0.105, 0.04), Vector3(0, 0.2, 0), Color(0.3, 0.45, 0.6))
		"prism_powder":
			for i in 4:
				_m(n, ItemModels._cyl(0.14 - i * 0.032, 0.05, 0.115 - i * 0.032), Vector3(0, 0.025 + i * 0.05, 0), Color.from_hsv(0.82 + i * 0.05, 0.5, 1.0), 0.5)
		"press_powder":
			ItemModels._bag(n, Color(0.93, 0.93, 0.9), Color(0.55, 0.36, 0.9))
		"mdma":
			_baggie(n, Color(0.93, 0.82, 0.68), 0.15)
			for i in 5:
				_m(n, ItemModels._box(Vector3(0.035, 0.05, 0.035)), Vector3(-0.07 + i * 0.035, 0.03, 0.06 + (i % 2) * 0.03), Color(0.95, 0.85, 0.72), 0.2, Vector3(0.6 * i, i, 0.4))
		"ketamine":
			_baggie(n, Color(0.9, 0.96, 1.0), 0.35)
			for i in 6:
				_m(n, ItemModels._box(Vector3(0.012, 0.09, 0.012)), Vector3(-0.08 + i * 0.032, 0.03, 0.06 + (i % 3) * 0.02), Color(0.88, 0.95, 1.0), 0.4, Vector3(1.2, i * 0.8, 0))
		"c2b":
			_baggie(n, Color(1.0, 0.62, 0.8), 0.4)
		"pill_press":
			_m(n, ItemModels._box(Vector3(0.26, 0.18, 0.2)), Vector3(0, 0.09, 0), Color(0.36, 0.3, 0.55))
			_m(n, ItemModels._cyl(0.1, 0.05), Vector3(0, 0.205, 0), Color(0.75, 0.77, 0.82))
			_m(n, ItemModels._cyl(0.02, 0.12, 0.07), Vector3(0, 0.31, 0), Color(1.0, 0.6, 0.8), 0.3)
			for i in 3:
				_m(n, ItemModels._cyl(0.025, 0.014), Vector3(-0.07 + i * 0.06, 0.01, 0.15), Color.from_hsv(0.9 - i * 0.25, 0.5, 1.0), 0.2)
		"mushroom_bed":
			_m(n, ItemModels._box(Vector3(0.38, 0.12, 0.28)), Vector3(0, 0.12, 0), Color(0.6, 0.62, 0.66))
			_m(n, ItemModels._box(Vector3(0.34, 0.02, 0.24)), Vector3(0, 0.18, 0), Color(0.35, 0.24, 0.15))
			for p in [Vector3(-0.1, 0.18, 0), Vector3(0.08, 0.18, 0.05), Vector3(0, 0.18, -0.07)]:
				mushroom(n, p, 0.08)
		"drying_rack":
			for x in [-0.15, 0.15]:
				_m(n, ItemModels._box(Vector3(0.015, 0.38, 0.015)), Vector3(x, 0.19, 0), Color(0.9, 0.9, 0.92))
			for i in 4:
				_m(n, ItemModels._box(Vector3(0.3, 0.008, 0.16)), Vector3(0, 0.08 + i * 0.09, 0), Color(0.85, 0.85, 0.88))
		"brick_press":
			_m(n, ItemModels._box(Vector3(0.22, 0.04, 0.2)), Vector3(0, 0.15, 0), Color(0.2, 0.2, 0.22))
			_m(n, ItemModels._box(Vector3(0.06, 0.4, 0.06)), Vector3(0.06, 0.2, -0.05), Color(0.8, 0.15, 0.1))
			_m(n, ItemModels._box(Vector3(0.1, 0.06, 0.1)), Vector3(0, 0.2, 0), Color(0.12, 0.12, 0.14))
		"lab_table":
			_m(n, ItemModels._box(Vector3(0.38, 0.03, 0.22)), Vector3(0, 0.2, 0), Color(0.85, 0.87, 0.9))
			_bottle(n, Color(0.3, 0.55, 0.95), Color.WHITE)
		"reactor":
			_m(n, ItemModels._cyl(0.12, 0.28), Vector3(0, 0.14, 0), Color(0.75, 0.77, 0.8))
			_m(n, ItemModels._cyl(0.06, 0.02), Vector3(0, 0.29, 0), Color(0.4, 0.8, 1.0), 1.2)
		"mix_station":
			_m(n, ItemModels._cyl(0.14, 0.22, 0.17), Vector3(0, 0.15, 0), Color(0.3, 0.33, 0.38))
			_m(n, ItemModels._cyl(0.03, 0.2), Vector3(0, 0.34, 0), Color(0.6, 0.62, 0.66))
		"barn_storage":
			for i in 4:
				_m(n, ItemModels._box(Vector3(0.36, 0.01, 0.16)), Vector3(0, 0.03 + i * 0.1, 0), Color(0.7, 0.45, 0.2))
			for x in [-0.17, 0.17]:
				_m(n, ItemModels._box(Vector3(0.015, 0.36, 0.16)), Vector3(x, 0.18, 0), Color(0.45, 0.47, 0.5))
