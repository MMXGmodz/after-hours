class_name Walker
extends RefCounted
## Shared helpers for anything that walks along NavGraph waypoints.

## Moves node along path; returns the remaining path.
static func follow(node: Node3D, path: PackedVector3Array, speed: float, delta: float) -> PackedVector3Array:
	var budget := speed * delta
	while not path.is_empty() and budget > 0.0:
		var to := path[0] - node.global_position
		to.y = 0
		var dist := to.length()
		if dist <= budget:
			node.global_position = Vector3(path[0].x, node.global_position.y, path[0].z)
			budget -= dist
			path.remove_at(0)
		else:
			node.global_position += to / dist * budget
			budget = 0.0
		if dist > 0.01:
			node.look_at(node.global_position + to.normalized(), Vector3.UP)
	return path

## Capsule body + head, low-poly person.
static func body_mesh(parent: Node3D, color: Color, height: float = 1.7) -> void:
	var body := MeshInstance3D.new()
	var cap := CapsuleMesh.new()
	cap.radius = 0.3
	cap.height = height
	body.mesh = cap
	body.position.y = height / 2.0
	body.material_override = Geo.mat(color, 0.15)
	parent.add_child(body)
	var headm := MeshInstance3D.new()
	var sm := SphereMesh.new()
	sm.radius = 0.2
	sm.height = 0.4
	headm.mesh = sm
	headm.position.y = height + 0.12
	headm.material_override = Geo.mat(Color(0.85, 0.7, 0.6))
	parent.add_child(headm)
