class_name Passerby
extends Node3D
## Ambient pedestrian. Wanders between sidewalk nodes, more of them in the
## evening, almost none deep at night. Purely visual: no collision, no logic.

var nav: NavGraph
var rng := RandomNumberGenerator.new()
var path: PackedVector3Array = PackedVector3Array()
var speed := 1.4
var pause := 0.0
var active_from := 7
var active_to := 23

var body: Node3D
var _t := 0.0

func build(seed_value: int, _color: Color) -> void:
	rng.seed = seed_value
	speed = rng.randf_range(1.1, 1.8)
	body = Character.build(self, Character.random_look(rng))
	global_position = nav.random_sidewalk_point(rng)
	active_from = rng.randi_range(6, 10)
	active_to = rng.randi_range(20, 26) % 24

func _physics_process(delta: float) -> void:
	if Game.session == null:
		return
	var out := GameClock.hour_in_range(Game.session.clock.hour(), active_from, active_to)
	visible = out
	if not out:
		return
	if path.is_empty():
		pause -= delta
		_t += delta
		Character.animate(body, false, _t)
		if pause <= 0.0:
			path = nav.path_between(global_position, nav.random_sidewalk_point(rng))
			pause = rng.randf_range(0.5, 4.0)
		return
	path = Walker.follow(self, path, speed, delta)
	_t += delta
	Character.animate(body, not path.is_empty(), _t)
