class_name PoliceOfficer
extends Node3D
## A Curfew Warden on foot. Patrols the sidewalks; with a wanted level they
## head for where they last saw you and run once they see you. No
## collision body: they follow the waypoint graph and close the last metres
## in a straight line.

var nav: NavGraph
var rng := RandomNumberGenerator.new()
var body: Node3D
var path: PackedVector3Array = PackedVector3Array()
var pause := 0.0
var chasing := false
var last_seen := Vector3.INF
var _repath := 0.0
var _t := 0.0

const LOOK := {"skin": "", "shirt": "#24365c", "pants": "#1a2238", "shoes": "#0d0d10", "hair_style": "cap", "cap": "#1a2238", "badge": true, "lids": 0.25}

func build(seed_value: int, start: Vector3) -> void:
	rng.seed = seed_value
	var lk := LOOK.duplicate()
	lk["skin"] = Character.SKINS[rng.randi_range(0, Character.SKINS.size() - 1)]
	lk["height"] = rng.randf_range(1.72, 1.9)
	body = Character.build(self, lk)
	global_position = start

func can_see(target: Vector3, sight: float) -> bool:
	var head := global_position + Vector3(0, 1.6, 0)
	var to := target + Vector3(0, 1.4, 0)
	if head.distance_to(to) > sight:
		return false
	var q := PhysicsRayQueryParameters3D.create(head, to, 1)
	var hit := get_world_3d().direct_space_state.intersect_ray(q)
	if hit.is_empty():
		return true
	# hitting the player's own collider (or something right next to it) counts as seen
	return (hit["position"] as Vector3).distance_to(to) < 1.2

## world calls this each frame: target = player position, sees = can_see().
func step(delta: float, target: Vector3, sees: bool, wanted: bool, speed_chase: float, hidden: bool) -> void:
	_t += delta
	if wanted and sees and not hidden:
		last_seen = target
		chasing = true
	elif not wanted:
		chasing = false
		last_seen = Vector3.INF
	var spd := 1.4
	if chasing and last_seen != Vector3.INF:
		spd = speed_chase
		_repath -= delta
		var d := global_position.distance_to(last_seen)
		if d < 7.0 and sees:
			path = PackedVector3Array([last_seen])
		elif _repath <= 0.0 or path.is_empty():
			_repath = 1.0
			path = nav.path_between(global_position, last_seen)
		if path.is_empty() and d < 1.0:
			# reached the last known spot without seeing you: look around
			chasing = sees
			last_seen = Vector3.INF if not sees else last_seen
	elif path.is_empty():
		pause -= delta
		if pause <= 0.0:
			path = nav.path_between(global_position, nav.random_sidewalk_point(rng))
			pause = rng.randf_range(1.0, 5.0)
	path = Walker.follow(self, path, spd, delta)
	Character.animate(body, not path.is_empty(), _t * (spd / 1.4))
