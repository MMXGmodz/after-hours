class_name PoliceCar
extends Node3D
## Patrol car of the Wardens at real scale (4.3 m, front = -Z): white body
## with blue and yellow side checks, light bar and lettering. set_lights(true)
## runs the blue/red bar, set_solid(false) lets people walk through.

const HW := 0.92
const WHITE := Color(0.93, 0.94, 0.96)
const BLUE := Color(0.1, 0.24, 0.62)
const YELLOW := Color(0.95, 0.85, 0.15)
const GLASS := Color(0.09, 0.12, 0.16)
## Side outline, clockwise from the front bumper: [z, y].
const LOWER := [[-2.12, 0.32], [-2.16, 0.62], [-2.05, 0.8], [-0.95, 0.98], [1.35, 1.0], [2.05, 0.95], [2.14, 0.72], [2.1, 0.32]]
const CABIN := [[-0.95, 0.96], [-0.2, 1.46], [0.95, 1.48], [1.62, 0.98]]

var lights_on := false
var _bars: Array = []     # [mesh, OmniLight3D] red, blue
var _shape: CollisionShape3D
var _t := 0.0

func _ready() -> void:
	set_lights(lights_on)

func build() -> void:
	_mesh(extrude(LOWER, HW, HW), WHITE)
	_mesh(extrude(CABIN, HW - 0.04, 0.68), WHITE)
	_b(Vector3(HW * 2 - 0.1, 0.14, 4.0), Vector3(0, 0.27, 0), Color(0.08, 0.08, 0.1))
	_glass()
	# side checks and lettering
	for sx in [-1.0, 1.0]:
		var x: float = sx * (HW + 0.004)
		_b(Vector3(0.012, 0.3, 4.05), Vector3(x, 0.68, 0.0), BLUE)
		for k in 8:
			_b(Vector3(0.016, 0.15, 0.25), Vector3(x, 0.755 if k % 2 == 0 else 0.605, -1.88 + k * 0.25 + (1.76 if k > 3 else 0.0)), YELLOW)
		_text(Vector3(x + sx * 0.012, 0.68, 0.02), sx * PI / 2, 150)
		for z in [-0.72, 0.28, 1.1]:
			_b(Vector3(0.008, 0.56, 0.012), Vector3(x, 0.66, z), Color(0.2, 0.22, 0.28))
		for z in [0.14, 0.96]:
			_b(Vector3(0.03, 0.03, 0.14), Vector3(x, 0.9, z), Color(0.2, 0.2, 0.22))
		_b(Vector3(0.2, 0.13, 0.1), Vector3(sx * (HW + 0.08), 1.05, -0.6), WHITE)
		# wheels in dark arches
		for z in [-1.32, 1.32]:
			_wheel(Vector3(sx * (HW - 0.08), 0.34, z), 0.41, 0.17, Color(0.05, 0.05, 0.06))
			_wheel(Vector3(sx * (HW - 0.05), 0.33, z), 0.33, 0.2, Color(0.1, 0.1, 0.11))
			_wheel(Vector3(sx * (HW - 0.04), 0.33, z), 0.2, 0.2, Color(0.7, 0.72, 0.76))
			_wheel(Vector3(sx * (HW - 0.035), 0.33, z), 0.07, 0.2, Color(0.2, 0.2, 0.22))
		# head and tail lamps
		_b(Vector3(0.42, 0.13, 0.05), Vector3(sx * 0.62, 0.66, -2.14), Color(1.0, 0.96, 0.82), 2.2)
		_b(Vector3(0.36, 0.14, 0.04), Vector3(sx * 0.68, 0.78, 2.12), Color(1.0, 0.12, 0.1), 1.6)
	# grille, push bar, plates
	_b(Vector3(0.72, 0.16, 0.05), Vector3(0, 0.62, -2.14), Color(0.1, 0.1, 0.12))
	for sx in [-0.42, 0.42]:
		_b(Vector3(0.07, 0.5, 0.07), Vector3(sx, 0.52, -2.24), Color(0.12, 0.12, 0.14))
	for y in [0.42, 0.7]:
		_b(Vector3(0.95, 0.06, 0.07), Vector3(0, y, -2.25), Color(0.12, 0.12, 0.14))
	for z in [-2.29, 2.14]:
		_b(Vector3(0.46, 0.11, 0.02), Vector3(0, 0.46, z), Color(0.95, 0.95, 0.9))
	var plate := Geo.label(self, "PV-W 09", Vector3(0, 0.46, 2.155), 24, Color(0.1, 0.1, 0.12))
	plate.outline_size = 0
	plate.double_sided = false
	# lettering on the bonnet, readable from the front
	var hood := _text(Vector3(0, 0.945, -1.5), 0.0, 110)
	hood.rotation = Vector3(-PI / 2 + 0.16, PI, 0)
	hood.modulate = BLUE
	# light bar
	_b(Vector3(1.16, 0.05, 0.3), Vector3(0, 1.5, 0.3), Color(0.1, 0.1, 0.12))
	_b(Vector3(0.22, 0.1, 0.26), Vector3(0, 1.57, 0.3), Color(0.85, 0.87, 0.9))
	for k in 2:
		var col: Color = [Color(1.0, 0.12, 0.1), Color(0.15, 0.35, 1.0)][k]
		var off := _b(Vector3(0.45, 0.12, 0.26), Vector3(-0.34 + k * 0.68, 1.575, 0.3), col.darkened(0.45))
		var on := _b(Vector3(0.46, 0.125, 0.27), off.position, col, 4.0)
		on.name = ["LightR", "LightB"][k]
		var l := OmniLight3D.new()
		l.position = Vector3(-0.7 + k * 1.4, 2.0, 0.3)
		l.light_color = col
		l.light_energy = 3.0
		l.omni_range = 9.0
		add_child(l)
		_bars.append([on, l])
	var body := AnimatableBody3D.new()
	body.sync_to_physics = false
	_shape = CollisionShape3D.new()
	var sh := BoxShape3D.new()
	sh.size = Vector3(HW * 2, 1.45, 4.3)
	_shape.shape = sh
	_shape.position.y = 0.73
	body.add_child(_shape)
	add_child(body)
	set_lights(lights_on)

func set_solid(on: bool) -> void:
	if _shape.disabled == on:
		_shape.set_deferred("disabled", not on)

func set_lights(on: bool) -> void:
	lights_on = on
	set_process(on)
	for b in _bars:
		b[0].visible = false
		b[1].visible = false

func _process(delta: float) -> void:
	_t += delta
	var k := int(_t * 5.0) % 2
	for i in _bars.size():
		_bars[i][0].visible = i == k
		_bars[i][1].visible = i == k

func _mesh(m: Mesh, col: Color, rough: float = 0.35) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = m
	mi.material_override = Geo.mat(col, 0.0, rough)
	add_child(mi)
	return mi

func _b(size: Vector3, pos: Vector3, col: Color, em: float = 0.0) -> Node3D:
	return Geo.box(self, size, pos, col, false, em)

func _wheel(pos: Vector3, r: float, w: float, col: Color) -> void:
	Geo.cylinder(self, r, w, pos, col).rotation.z = PI / 2

func _text(pos: Vector3, yaw: float, size: int) -> Label3D:
	var l := Geo.label(self, Loc.t("police.word"), pos, size, Color.WHITE)
	l.pixel_size = 0.002
	l.outline_size = 0
	l.rotation.y = yaw
	l.double_sided = false
	return l

func _glass() -> void:
	# cabin half width shrinks from the belt line to the roof
	var hw := func(y: float) -> float: return lerpf(HW - 0.04, 0.68, (y - 0.96) / (1.48 - 0.96))
	for sx in [-1.0, 1.0]:
		for win in [[[-0.72, 1.03], [-0.2, 1.38], [0.2, 1.39], [0.2, 1.03]], [[0.3, 1.03], [0.3, 1.39], [0.92, 1.4], [1.36, 1.04]]]:
			var pts: Array = []
			for q in win:
				pts.append(Vector3(sx * (float(hw.call(q[1])) + 0.008), q[1], q[0]))
			_quad(pts, sx < 0)
	_quad([Vector3(-0.8, 1.02, -0.875), Vector3(-0.67, 1.42, -0.275), Vector3(0.67, 1.42, -0.275), Vector3(0.8, 1.02, -0.875)], false)
	_quad([Vector3(0.78, 1.05, 1.54), Vector3(0.67, 1.42, 1.045), Vector3(-0.67, 1.42, 1.045), Vector3(-0.78, 1.05, 1.54)], false)

func _quad(p: Array, _flip: bool) -> void:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var n := ((p[1] - p[0]) as Vector3).cross(p[2] - p[0]).normalized()
	var mid: Vector3 = (p[0] + p[2]) / 2.0 - Vector3(0, 0.9, 0.3)
	var out := n.dot(mid) > 0.0
	for i in ([0, 2, 1, 0, 3, 2] if out else [0, 1, 2, 0, 2, 3]):
		st.set_normal(n if out else -n)
		st.add_vertex(p[i] + (n if out else -n) * 0.012)
	_mesh(st.commit(), GLASS, 0.12)

## Solid from a side outline [z, y]; half width goes from w0 at the lowest
## to w1 at the highest point.
static func extrude(outline: Array, w0: float, w1: float) -> ArrayMesh:
	var ylo := INF
	var yhi := -INF
	var poly := PackedVector2Array()
	var c := Vector2.ZERO
	for q in outline:
		ylo = minf(ylo, q[1])
		yhi = maxf(yhi, q[1])
		poly.append(Vector2(q[0], q[1]))
		c += Vector2(q[0], q[1]) / outline.size()
	var at := func(i: int, s: float) -> Vector3:
		return Vector3(s * lerpf(w0, w1, (poly[i].y - ylo) / (yhi - ylo)), poly[i].y, poly[i].x)
	var tris: Array = []
	var idx := Geometry2D.triangulate_polygon(poly)
	for s in [-1.0, 1.0]:
		for k in range(0, idx.size(), 3):
			tris.append([at.call(idx[k], s), at.call(idx[k + 1], s), at.call(idx[k + 2], s)])
	for i in poly.size():
		var j := (i + 1) % poly.size()
		tris.append([at.call(i, -1.0), at.call(j, -1.0), at.call(j, 1.0)])
		tris.append([at.call(i, -1.0), at.call(j, 1.0), at.call(i, 1.0)])
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var centre := Vector3(0, c.y, c.x)
	for t in tris:
		var n := ((t[1] - t[0]) as Vector3).cross(t[2] - t[0]).normalized()
		var out := n.dot((t[0] + t[1] + t[2]) / 3.0 - centre) > 0.0
		for i in ([0, 2, 1] if out else [0, 1, 2]):  # Godot: clockwise = front
			st.set_normal(n if out else -n)
			st.add_vertex(t[i])
	return st.commit()
