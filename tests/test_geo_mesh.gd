extends RefCounted
var t

## Share of triangles whose front (Godot: clockwise) agrees with their normals.
func _facing(m: Mesh) -> float:
	var a := m.surface_get_arrays(0)
	var v: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
	var n: PackedVector3Array = a[Mesh.ARRAY_NORMAL]
	var good := 0
	var all := 0
	for i in range(0, v.size(), 3):
		var f := (v[i + 2] - v[i]).cross(v[i + 1] - v[i])
		if f.length_squared() < 1e-14:
			continue
		all += 1
		if f.dot(n[i] + n[i + 1] + n[i + 2]) > 0.0:
			good += 1
	return float(good) / maxi(all, 1)

func test_meshes_face_outward() -> void:
	var side := [[-2.2, 0.32], [-2.3, 0.62], [-0.8, 0.95], [1.3, 1.0], [2.2, 0.9], [2.2, 0.34]]
	t.check(_facing(GeoMesh.box(Vector3(1, 0.5, 0.4), 0.05)) > 0.99, "rounded box")
	t.check(_facing(GeoMesh.cylinder(0.2, 1.0, 0.1)) > 0.99, "cylinder")
	t.check(_facing(GeoMesh.tyre(0.34, 0.25)) > 0.99, "tyre")
	t.check(_facing(GeoMesh.rim(0.34, 0.25)) > 0.99, "rim")
	t.check(_facing(GeoMesh.leaf(0.5, 0.1)) > 0.99, "leaf")
	t.check(_facing(GeoMesh.shell(side, 0.9, 0.87, 0.07, 0.16, 0.025)) > 0.99, "car body")
