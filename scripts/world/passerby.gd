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

## Ambient people come back near the player when they are far away, so
## that the pavements around you are never empty.
var ambient := true
## 0..1: stays indoors when the weather lets fewer people out than this.
var shy := 0.0
var _far_t := 0.0

var body: Node3D
var _t := 0.0

func build(seed_value: int, _color: Color) -> void:
	rng.seed = seed_value
	shy = rng.randf()
	_far_t = rng.randf() * 2.0
	speed = rng.randf_range(1.1, 1.8)
	body = Character.build(self, Character.random_look(rng))
	global_position = nav.random_sidewalk_point(rng)
	active_from = rng.randi_range(6, 10)
	active_to = rng.randi_range(20, 26) % 24

func _physics_process(delta: float) -> void:
	if Game.session == null:
		return
	if Brawler.busy(self):
		return
	var out := GameClock.hour_in_range(Game.session.clock.hour(), active_from, active_to)
	if ambient:
		out = out and shy <= Game.session.weather.fx(Game.session.clock.total_minutes, "people")
		_far_t -= delta
		if _far_t <= 0.0:
			_far_t = 2.0
			_come_closer()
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

func _come_closer() -> void:
	var cam := get_viewport().get_camera_3d()
	if cam == null or global_position.distance_to(cam.global_position) < 75.0:
		return
	for k in 30:
		var p := nav.random_sidewalk_point(rng)
		var d := p.distance_to(cam.global_position)
		if d > 34.0 and d < 62.0:
			global_position = p
			path = PackedVector3Array()
			pause = 0.0
			return
