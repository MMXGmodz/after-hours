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
