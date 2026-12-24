class_name Traffic
extends Node3D
## Cars driving around town. They keep right on the roads of CityPlan, turn
## at junctions, U-turn at dead ends and at an active checkpoint, brake for
## people and other cars and honk when you stand in the way. Cars far from
## the player are moved to a road nearer by, so the streets stay busy.

const COUNT := 11
const FAR := 135.0
const NEAR := 55.0

class Car:
	var node: AnimatableBody3D
	var half := 2.2
	var road: Dictionary
	var pts: PackedVector2Array
	var s := 0.0          # metres along the road's centre line
	var dir := 1.0
	var len := 0.0
	var v := 0.0
	var top := 9.0
	var next: Dictionary = {}   # chosen turn {"at", "road", "s", "dir"}
	var last_junction := -1.0
	var stuck := 0.0
	var honk := 0.0

var world: World
var plan: CityPlan
var cars: Array = []
var rng := RandomNumberGenerator.new()
var _joints: Dictionary = {}    # road id -> [{"at", "road", "s"}]
var _slow := 0.0

func build(p_world: World) -> void:
	world = p_world
	plan = world.city.plan
	rng.seed = 515
	_find_joints()
	var models := ["pebble", "harrow", "tern", "bandit", "zephyr", "ridge", "mule", "docker", "pebble", "harrow", "ridge"]
	for i in COUNT:
		var c := Car.new()
		var id: String = models[i % models.size()]
		c.node = AnimatableBody3D.new()
		c.node.sync_to_physics = false
		add_child(c.node)
		CarModels.build(c.node, id, rng.randi_range(0, 3))
		var size := CarModels.size_of(id)
		c.half = size.z / 2.0
		var cs := CollisionShape3D.new()
		var sh := BoxShape3D.new()
		sh.size = size - Vector3(0.1, 0.3, 0.1)
		cs.shape = sh
		cs.position.y = size.y / 2.0 + 0.15
		c.node.add_child(cs)
		c.top = rng.randf_range(7.5, 11.0)
		cars.append(c)
		_place(c, 10.0)

func set_active(on: bool) -> void:
	set_physics_process(on)
	for c in cars:
		(c as Car).node.visible = on
		(c as Car).node.collision_layer = 1 if on else 0

## Where roads meet: an end of one lying on another.
func _find_joints() -> void:
	for r in plan.roads:
		_joints[r["id"]] = []
	for r in plan.roads:
		for e in 2:
			var p: Vector2 = r["pts"][0] if e == 0 else r["pts"][r["pts"].size() - 1]
			for o in plan.roads:
				if is_same(o, r):
					continue
				var at := project(o["pts"], p)
				if point_at(o["pts"], at).distance_to(p) > 9.0:
					continue
				var own := 0.0 if e == 0 else length_of(r["pts"])
				_joints[r["id"]].append({"at": own, "road": o, "s": at})
				_joints[o["id"]].append({"at": at, "road": r, "s": own})

static func length_of(pts: PackedVector2Array) -> float:
	var n := 0.0
	for i in pts.size() - 1:
		n += pts[i].distance_to(pts[i + 1])
	return n

static func point_at(pts: PackedVector2Array, s: float) -> Vector2:
	for i in pts.size() - 1:
		var d := pts[i].distance_to(pts[i + 1])
		if s <= d or i == pts.size() - 2:
			return pts[i] + (pts[i + 1] - pts[i]) / d * s
		s -= d
	return pts[0]

static func dir_at(pts: PackedVector2Array, s: float) -> Vector2:
	for i in pts.size() - 1:
		var d := pts[i].distance_to(pts[i + 1])
		if s <= d or i == pts.size() - 2:
			return (pts[i + 1] - pts[i]) / d
		s -= d
	return Vector2.RIGHT

static func project(pts: PackedVector2Array, p: Vector2) -> float:
	var best := INF
	var out := 0.0
	var run := 0.0
	for i in pts.size() - 1:
		var q := Geometry2D.get_closest_point_to_segment(p, pts[i], pts[i + 1])
		if q.distance_to(p) < best:
			best = q.distance_to(p)
			out = run + pts[i].distance_to(q)
		run += pts[i].distance_to(pts[i + 1])
	return out

func _lane(c: Car, s: float) -> Vector2:
	var d := dir_at(c.pts, clampf(s, 0.0, c.len)) * c.dir
	return point_at(c.pts, s) + Vector2(-d.y, d.x) * float(c.road["w"]) * 0.25

func _set_road(c: Car, r: Dictionary, s: float, dir: float) -> void:
	c.road = r
	c.pts = r["pts"]
	c.len = length_of(c.pts)
	c.s = s
	c.dir = dir
	c.next = {}

## Put a car somewhere on the network, not in plain sight.
func _place(c: Car, min_d: float = NEAR) -> void:
	var eye := Vector2(0, 0)
	if world.player != null:
		eye = Vector2(world.player.global_position.x, world.player.global_position.z)
	for k in 40:
		var r: Dictionary = plan.roads[rng.randi_range(0, plan.roads.size() - 1)]
		if float(r["w"]) < 4.6:
			continue
		var s := rng.randf_range(4.0, maxf(5.0, length_of(r["pts"]) - 4.0))
		var p := point_at(r["pts"], s)
		var d := p.distance_to(eye)
		if d < min_d or d > FAR - 15.0:
			continue
		var free := true
		for o in cars:
			if not is_same(o, c) and Vector2((o as Car).node.position.x, (o as Car).node.position.z).distance_to(p) < 14.0:
				free = false
		if not free:
			continue
		_set_road(c, r, s, 1.0 if rng.randf() < 0.5 else -1.0)
		var q := _lane(c, s)
		var h := dir_at(c.pts, s) * c.dir
		c.node.position = Vector3(q.x, 0.02, q.y)
		c.node.rotation.y = atan2(-h.x, -h.y)
		c.v = 4.0
		c.stuck = 0.0
		return

## At a junction: go on, or turn into the other road.
func _choose(c: Car) -> void:
	var best := INF
	var pick: Dictionary = {}
	for j in _joints[c.road["id"]]:
		var ahead := (float(j["at"]) - c.s) * c.dir
		if ahead > 1.0 and ahead < 16.0 and ahead < best and absf(float(j["at"]) - c.last_junction) > 0.5:
			best = ahead
			pick = j
	if pick.is_empty():
		return
	c.last_junction = float(pick["at"])
	var at_end := (c.len if c.dir > 0.0 else 0.0) == float(pick["at"])
	if not at_end and rng.randf() < 0.55 or float(pick["road"]["w"]) < 4.6:
		return
	var l := length_of(pick["road"]["pts"])
	var s2 := float(pick["s"])
	var d2 := 1.0 if rng.randf() < 0.5 else -1.0
	if s2 < 6.0:
		d2 = 1.0
	elif s2 > l - 6.0:
		d2 = -1.0
	c.next = {"at": pick["at"], "road": pick["road"], "s": s2, "dir": d2}

func _physics_process(delta: float) -> void:
	if Game.session == null or world.player == null:
		return
	var eye := world.player.global_position
	var busy := 1.0 if Game.session.clock.hour() in range(6, 23) else 0.4
	_slow -= delta
	var check := _slow <= 0.0
	if check:
		_slow = 0.5
	for i in cars.size():
		var c: Car = cars[i]
		var on := i < int(ceil(COUNT * busy))
		if c.node.visible != on:
			c.node.visible = on
			c.node.collision_layer = 1 if on else 0
		if not on:
			continue
		if check and c.node.position.distance_to(eye) > FAR or c.stuck > 14.0 and c.node.position.distance_to(eye) > 40.0:
			_place(c)
		_drive(c, delta)

func _drive(c: Car, delta: float) -> void:
	var pos := Vector2(c.node.position.x, c.node.position.z)
	c.s = project(c.pts, pos)
	if c.next.is_empty():
		_choose(c)
	var want := c.top * (0.8 if Game.session.weather.fx(Game.session.clock.total_minutes, "grip") < 1.0 else 1.0)
	if not c.next.is_empty():
		var ahead := (float(c.next["at"]) - c.s) * c.dir
		want = minf(want, 4.5 + maxf(0.0, ahead - 4.0) * 0.5)
		if ahead < 3.6:
			var nx := c.next
			_set_road(c, nx["road"], float(nx["s"]), float(nx["dir"]))
			c.last_junction = float(nx["s"])
			c.s = clampf(c.s + c.dir * 3.0, 0.0, c.len)
	elif (c.len - c.s if c.dir > 0.0 else c.s) < 5.0:
		c.dir = -c.dir          # dead end
		c.last_junction = -1.0
	var pol := Game.session.police
	if pol.checkpoint_active():
		var cp := world.street_life.checkpoint.global_position
		var to_cp := Vector2(cp.x, cp.z) - pos
		if to_cp.length() < 17.0 and to_cp.dot(dir_at(c.pts, c.s) * c.dir) > 0.0:
			c.dir = -c.dir
			c.next = {}
	var goal := _lane(c, c.s + c.dir * 5.5)
	var to := goal - pos
	var yaw := atan2(-to.x, -to.y)
	var off := absf(angle_difference(c.node.rotation.y, yaw))
	want = minf(want, lerpf(want, 3.2, clampf(off / 0.9, 0.0, 1.0)))
	var gap := _gap(c, pos)
	if gap < 8.0:
		want = minf(want, maxf(0.0, (gap - 1.6) * 1.3))
	c.v = move_toward(c.v, want, delta * (4.0 if want > c.v else 14.0))
	c.stuck = c.stuck + delta if c.v < 0.4 else 0.0
	c.node.rotation.y = rotate_toward(c.node.rotation.y, yaw, delta * (0.5 + c.v * 0.34))
	var h := Vector2(-sin(c.node.rotation.y), -cos(c.node.rotation.y))
	pos += h * c.v * delta
	c.node.position = Vector3(pos.x, 0.02, pos.y)

## Free metres in front of the bumper.
func _gap(c: Car, pos: Vector2) -> float:
	var h := Vector2(-sin(c.node.rotation.y), -cos(c.node.rotation.y))
	var side := Vector2(-h.y, h.x)
	var best := INF
	var look := func(p3: Vector3, r: float, wide: float) -> float:
		var d := Vector2(p3.x, p3.z) - pos
		var a := d.dot(h)
		if a <= 0.0 or a > c.half + r + 9.0 or absf(d.dot(side)) > wide:
			return INF
		return a - c.half - r
	var pl := world.player
	var me: float = look.call(pl.global_position, 2.2 if pl.ride == "car" else 0.4, 1.9 if pl.ride == "car" else 1.45)
	best = minf(best, me)
	c.honk = maxf(0.0, c.honk - 0.016)
	if me < 3.0 and c.honk <= 0.0:
		c.honk = 4.0
		Sfx.play(self, "honk", rng.randf_range(0.85, 1.15))
	for o in cars:
		var oc: Car = o
		if is_same(oc, c) or not oc.node.visible:
			continue
		# two cars nose to nose: the one with the smaller id waits
		var facing := h.dot(Vector2(-sin(oc.node.rotation.y), -cos(oc.node.rotation.y)))
		if facing < -0.3 and c.stuck > 2.0:
			continue
		best = minf(best, look.call(oc.node.position, oc.half, 1.7 if facing > 0.0 else 1.2))
	if world.street_life.patrol_car.visible:
		best = minf(best, look.call(world.street_life.patrol_car.global_position, 2.3, 1.6))
	for p in world.passersby:
		if (p as Node3D).visible:
			best = minf(best, look.call((p as Node3D).global_position, 0.4, 1.3))
	return best
