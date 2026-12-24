class_name Boulders
extends Node3D
## Boulders along the shore: hit them three times with a pickaxe and they
## break. Which ones are there each day: Finds.rocks_today.

const HITS := 3

var world: World
var spots: Array = []          # Vector2
var nodes: Dictionary = {}     # index -> Node3D
var hits: Dictionary = {}
var _day := -1

func build(p_world: World) -> void:
	world = p_world
	spots = CityPlan.shared().shore_spots()

func _process(_d: float) -> void:
	var s := Game.session
	if s != null and _day != s.clock.day():
		_day = s.clock.day()
		refresh()

func refresh() -> void:
	var there := Game.session.finds.rocks_today(spots.size())
	for i in nodes.keys():
		if not i in there:
			(nodes[i] as Node).queue_free()
			nodes.erase(i)
	hits = {}
	for i: int in there:
		if not nodes.has(i):
			nodes[i] = _rock(i)

func _rock(i: int) -> Node3D:
	var n := StaticBody3D.new()
	n.position = Vector3(spots[i].x, 0.0, spots[i].y)
	n.rotation.y = i * 1.7
	add_child(n)
	boulder(n, i)
	var cs := CollisionShape3D.new()
	var sh := SphereShape3D.new()
	sh.radius = 0.62
	cs.shape = sh
	cs.position.y = 0.35
	n.add_child(cs)
	return n

static func boulder(n: Node3D, i: int) -> void:
	var stone := Color(0.27, 0.27, 0.29)
	for e in [[Vector3(0, 0.38, 0), Vector3(1.15, 0.85, 1.0), 0.0], [Vector3(0.42, 0.22, 0.2), Vector3(0.6, 0.5, 0.55), 0.6], [Vector3(-0.38, 0.18, -0.28), Vector3(0.55, 0.42, 0.6), 1.1]]:
		var b := Geo.box(n, e[1], e[0], stone.darkened(0.06 * (i % 3)), false, 0.0, "concrete", 0.2)
		b.rotation = Vector3(0.25, e[2] + i, 0.18)
	# glittering veins tell you that there is something inside
	for k in 9:
		var a := k * 1.25 + i
		var top := k < 5
		var v := ItemModels._m(n, ItemModels._cyl(0.055, 0.2 + 0.05 * (k % 3), 0.004), Vector3(cos(a) * (0.27 if top else 0.6), 0.82 if top else 0.42, sin(a) * (0.23 if top else 0.52)), [Color(1.0, 0.75, 0.25), Color(0.7, 0.45, 1.0), Color(0.75, 0.95, 1.0)][(i + k / 4) % 3], 0.7)
		v.rotation = Vector3(sin(a), 0, -cos(a)) * (0.45 if top else 1.15)

## The pickaxe came down: true when it hit a boulder.
func strike(from: Vector3, fwd: Vector3, reach: float) -> bool:
	for i in nodes.keys():
		var n: Node3D = nodes[i]
		var to := n.global_position - from
		to.y = 0.0
		var d := to.length()
		if d > reach + 0.6 or fwd.dot(to / maxf(d, 0.01)) < 0.55:
			continue
		hits[i] = int(hits.get(i, 0)) + 1
		Sfx.play(self, "hit", 1.7)
		Sfx.play(self, "glass", 0.6)
		_chips(n.global_position + Vector3(0, 0.7, 0) - to.normalized() * 0.4)
		if hits[i] < HITS:
			n.create_tween().tween_property(n, "scale", Vector3.ONE * (1.0 - 0.1 * hits[i]), 0.08)
			return true
		crack(i)
		return true
	return false

## The rock breaks open (last blow, or a blast right beside it).
func crack(i: int) -> void:
	var n: Node3D = nodes[i]
	var r := Game.session.finds.break_rock(i, spots.size())
	if not r["ok"]:
		hits[i] = HITS - 1
		Game.session.toast.emit(Loc.t(String(r["err"])))
		return
	Sfx.play(self, "done")
	world.melee.pop_word(n.global_position + Vector3(0, 1.4, 0), "KRACK!", true)
	nodes.erase(i)
	n.queue_free()

func _chips(pos: Vector3) -> void:
	for k in 9:
		var c := Geo.box(self, Vector3.ONE * randf_range(0.04, 0.1), pos, Color(0.5, 0.48, 0.46), false)
		var d := Vector3(randf_range(-1, 1), randf_range(0.6, 1.5), randf_range(-1, 1)) * 0.7
		var tw := c.create_tween()
		tw.tween_property(c, "position", pos + d, 0.25).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_QUAD)
		tw.tween_property(c, "position:y", 0.03, 0.3).set_ease(Tween.EASE_IN).set_trans(Tween.TRANS_QUAD)
		tw.tween_callback(c.queue_free)
