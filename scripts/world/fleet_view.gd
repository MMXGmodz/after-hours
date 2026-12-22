class_name FleetView
extends Node3D
## Your bought and leased cars in the world: parked bodies you can enter,
## each with its own trunk.

var world: World
var nodes: Dictionary = {}     # car id -> Interactable

func build(p_world: World) -> void:
	world = p_world
	Game.session.fleet.changed.connect(refresh)
	refresh()

func refresh() -> void:
	var fl := Game.session.fleet
	for id in nodes.keys():
		if fl.get_car(id).is_empty() or driving() == id:
			(nodes[id] as Node).queue_free()
			nodes.erase(id)
	for c in fl.cars:
		var id := int(c["id"])
		if driving() == id:
			continue
		if not nodes.has(id):
			nodes[id] = _make(c)
		var n: Interactable = nodes[id]
		n.position = Vector3(float(c["pos"][0]), 0.03, float(c["pos"][1]))
		n.rotation.y = float(c["yaw"])

func driving() -> int:
	return world.player.drive_id if world.player != null and world.player.ride == "car" else 0

func _make(c: Dictionary) -> Interactable:
	var id := int(c["id"])
	var m := String(c["model"])
	var nm := String(Game.db.cars[m]["name"])
	var size := CarModels.size_of(m)
	var it := Interactable.new()
	it.prompt_key = "prompt.fleet_car"
	it.prompt_args = {"car": nm}
	add_child(it)
	it.setup_shape(Vector3(size.x, size.y, size.z - 0.1))
	(it.get_child(0) as CollisionShape3D).position.y = size.y / 2
	CarModels.build(it, m, int(c["color"]))
	it.action_cb = func(_p: Node) -> void: enter(id)
	var tr := Interactable.new()
	tr.prompt_key = "prompt.trunk"
	tr.position = Vector3(0, 0, size.z / 2 + 0.05)
	it.add_child(tr)
	tr.setup_shape(Vector3(size.x * 0.85, 1.2, 0.3))
	(tr.get_child(0) as CollisionShape3D).position.y = 0.8
	tr.action_cb = func(_p: Node) -> void:
		world.ui.open_container(Game.session.fleet.trunks[id], Loc.t("station.car_trunk") + " · " + nm)
	return it

func enter(id: int) -> void:
	var c := Game.session.fleet.get_car(id)
	if c.is_empty():
		return
	if world.player.ride != "":
		world.player._set_ride("")
	Game.session.fleet.active = id
	var pos := Vector3(float(c["pos"][0]), 0.05, float(c["pos"][1]))
	world.player.drive_id = id
	(nodes[id] as Node).queue_free()
	nodes.erase(id)
	world.player.enter_car(pos, float(c["yaw"]))
	Sfx.play(self, "door")
