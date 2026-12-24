class_name Garage
extends Node3D
## Rentable workshop at the east end of Lantern Row. Holds the hash line
## (sifting table, freezer box, press) and a big rack. Before it is rented a
## roller gate blocks the door and a sign offers it.

const CENTER := Vector3(49.5, 0, -13)
const W := 9.0
const D := 9.0

var world: Node
var gate: Node3D
var sign_it: Interactable
var slots: Dictionary = {}  # slot -> Interactable (station place)

func build(p_world: Node) -> void:
	world = p_world
	Geo.room(self, CENTER, W, D, 3.6, Color(0.3, 0.32, 0.34), Color(0.36, 0.36, 0.38), "south", 2.6)
	Geo.label(self, "WERKHALLE", CENTER + Vector3(0, 4.1, D / 2 + 0.12), 100, UIKit.ACCENT)
	for lx in [-2.5, 2.5]:
		Decor.hanging_lamp(self, CENTER + Vector3(lx, 3.1, -0.5), 3.6, Color(0.85, 0.95, 1.0), 2.2, 9.0, lx < 0)
	# floor markings and some clutter
	Geo.box(self, Vector3(W - 1.0, 0.01, 0.12), CENTER + Vector3(0, 0.05, 0.4), Color(0.9, 0.75, 0.2), false, 0.3)
	Decor.crate(self, CENTER + Vector3(-3.8, 0, 3.4), Vector3(0.8, 0.6, 0.8), Color(0.55, 0.42, 0.25), true)
	Decor.crate(self, CENTER + Vector3(-3.8, 0.6, 3.4), Vector3(0.6, 0.4, 0.6), Color(0.62, 0.48, 0.28))
	(world as World).map_rects.append([Rect2(CENTER.x - W / 2, CENTER.z - D / 2, W, D), Color(0.35, 0.6, 0.55)])
	gate = Geo.box(self, Vector3(2.6, 2.3, 0.12), CENTER + Vector3(0, 1.15, D / 2 + 0.05), Color(0.45, 0.47, 0.5))
	for i in 7:
		Geo.box(gate, Vector3(2.6, 0.03, 0.02), Vector3(0, -1.0 + i * 0.32, 0.07), Color(0.35, 0.36, 0.4), false)
	sign_it = Interactable.new()
	sign_it.position = CENTER + Vector3(2.1, 0, D / 2 + 0.6)
	sign_it.prompt_key = "prompt.rent"
	var pd: Dictionary = Game.db.properties["garage"]
	sign_it.prompt_args = {"name": Loc.t("property.garage"), "deposit": int(pd["deposit"])}
	add_child(sign_it)
	sign_it.setup_shape(Vector3(0.9, 1.6, 0.3))
	(sign_it.get_child(0) as CollisionShape3D).position.y = 0.8
	Geo.box(sign_it, Vector3(0.08, 1.2, 0.08), Vector3(0, 0.6, 0), Decor.METAL_DARK, false)
	Geo.box(sign_it, Vector3(0.9, 0.55, 0.05), Vector3(0, 1.35, 0), Color(0.95, 0.85, 0.2), false, 0.5)
	Geo.label(sign_it, Loc.t("world.for_rent"), Vector3(0, 1.35, 0.04), 40, Color(0.1, 0.1, 0.1))
	sign_it.action_cb = func(_p: Node) -> void:
		var r := Game.session.rent_property("garage")
		if r["ok"]:
			Sfx.play(self, "done")
		else:
			Sfx.play(self, "error")
			Game.session.toast.emit(Loc.t(String(r["err"])))
	_place("sieve", CENTER + Vector3(-3.0, 0, -3.0), Vector3(1.8, 1.1, 1.0))
	_place("freezer", CENTER + Vector3(0, 0, -3.3), Vector3(1.4, 1.0, 0.9))
	_place("press", CENTER + Vector3(3.0, 0, -3.0), Vector3(1.2, 1.8, 0.9))
	var rack := _it(CENTER + Vector3(3.9, 0, 1.4), Vector3(0.8, 2.2, 2.4), "prompt.open", {"name": Loc.t("station.garage_rack")})
	for sy in [-1.1, 1.1]:
		Geo.box(rack, Vector3(0.06, 2.2, 0.06), Vector3(0, 1.1, sy), Decor.METAL_DARK, false)
	for i in 4:
		Geo.box(rack, Vector3(0.7, 0.04, 2.3), Vector3(0, 0.3 + i * 0.55, 0), Decor.METAL, false)
		for j in 3:
			Decor.crate(rack, Vector3(0, 0.32 + i * 0.55, -0.7 + j * 0.7), Vector3(0.45, 0.2, 0.5), Color(0.5, 0.55, 0.6).darkened(0.1 * ((i + j) % 3)))
	rack.action_cb = func(_p: Node) -> void:
		var st: Dictionary = Game.session.storages.get("garage_rack", {})
		if not st.is_empty():
			(world as World).ui.open_container(st["inv"], Loc.t("station.garage_rack"))
	rack.set_meta("needs_property", true)
	slots["rack"] = rack
	Game.session.equipment_changed.connect(func(_s: String) -> void: refresh())
	refresh()

func _it(pos: Vector3, size: Vector3, key: String, args: Dictionary) -> Interactable:
	var it := Interactable.new()
	it.position = pos
	it.prompt_key = key
	it.prompt_args = args
	add_child(it)
	it.setup_shape(size)
	(it.get_child(0) as CollisionShape3D).position.y = size.y / 2.0
	return it

func _place(slot: String, pos: Vector3, size: Vector3) -> void:
	var it := _it(pos, size, "prompt.use_station", {"name": ""})
	var mesh := Node3D.new()
	mesh.name = "Mesh"
	it.add_child(mesh)
	it.action_cb = func(_p: Node) -> void:
		var uid := Game.session.station_uid_for_slot(slot)
		if Game.session.stations.has(uid):
			(world as World).ui.open_station(Game.session.stations[uid])
	slots[slot] = it

func refresh() -> void:
	var s := Game.session
	var rented := s.properties.has("garage")
	gate.visible = not rented
	(gate as StaticBody3D).collision_layer = 0 if rented else 1
	sign_it.visible = not rented
	sign_it.collision_layer = 0 if rented else (1 | 2)
	_toggle(slots["rack"], rented)
	for slot in ["sieve", "freezer", "press"]:
		var it: Interactable = slots[slot]
		var type := String(s.equipment.get(slot, ""))
		var has := rented and type != ""
		_toggle(it, has)
		var mesh := it.get_node("Mesh") as Node3D
		UIKit.clear(mesh)
		if has:
			it.prompt_args = {"name": Loc.t("station." + type)}
			ItemModels.build(mesh, type).scale = Vector3.ONE * 2.6

func _toggle(it: Interactable, on: bool) -> void:
	it.visible = on
	it.collision_layer = (1 | 2) if on else 0
