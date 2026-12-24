class_name Placement
extends Node3D
## Build mode (key B): move stations, storages and furniture inside your own
## places (room, rented workshop, barn), and buy furniture. Rules live in
## Layout (pure, tested); this node does the aiming, the ghost marker and the
## little catalog.

signal moved(key: String)

var world: Node
var items: Dictionary = {}   # key -> {node, area, size: Vector2, def_pos, def_yaw, name_key}
var fixed: Array = []        # [area, Rect2] things that never move
var furn_nodes: Dictionary = {}  # furniture key -> Interactable
var active := false
var area := ""
var aim_key := ""
var held_key := ""
var held_new := false        # bought just now: putting it back means refund
var _orig_pos := Vector3.ZERO
var _orig_yaw := 0.0
var _quarter := 0
var _valid := false
var marker: MeshInstance3D
var arrow: Node3D
const BLUE := Color(0.15, 0.5, 1.0)
var _tiles: ShaderMaterial
var _ghost_mat: StandardMaterial3D
var _ghosted: Array = []     # [mesh, its own material]
var held_stored := false     # came out of the store room, not bought
var layer: CanvasLayer
var panel: PanelContainer
var title_label: Label
var hint_label: Label
var info_label: Label
var catalog: PanelContainer
var cat := "furniture"
var homes: HomeItems
const FLAT_LAYER := 128       # mats and rugs: build mode finds them, the E prompt does not
const HANG := 2.15            # lamps hang this high above the floor

func setup(p_world: Node) -> void:
	world = p_world
	marker = MeshInstance3D.new()
	var pm := PlaneMesh.new()
	pm.size = Vector2.ONE
	marker.mesh = pm
	# quarter-metre tiles under the piece
	var sh := Shader.new()
	sh.code = """shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled;
uniform vec4 col : source_color = vec4(1.0);
varying vec3 wp;
void vertex() { wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; }
void fragment() {
	vec2 g = abs(fract(wp.xz * 4.0) - 0.5);
	float gap = step(0.44, max(g.x, g.y));
	ALBEDO = col.rgb;
	ALPHA = mix(0.62, 0.08, gap);
}"""
	_tiles = ShaderMaterial.new()
	_tiles.shader = sh
	marker.material_override = _tiles
	marker.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	marker.visible = false
	add_child(marker)
	arrow = Node3D.new()
	add_child(arrow)
	Geo.box(arrow, Vector3(0.09, 0.03, 0.34), Vector3(0, 0, -0.17), BLUE, false, 1.2)
	var tip := MeshInstance3D.new()
	var pr := PrismMesh.new()
	pr.size = Vector3(0.3, 0.26, 0.03)
	tip.mesh = pr
	tip.material_override = Geo.mat(BLUE, 1.2)
	tip.rotation.x = -PI / 2
	tip.position = Vector3(0, 0, -0.46)
	arrow.add_child(tip)
	arrow.visible = false
	_ghost_mat = StandardMaterial3D.new()
	_ghost_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_ghost_mat.albedo_color = Color(0.95, 0.97, 1.0, 0.42)
	_ghost_mat.emission_enabled = true
	_ghost_mat.emission = Color(0.7, 0.75, 0.85)
	_ghost_mat.emission_energy_multiplier = 0.25
	layer = CanvasLayer.new()
	layer.layer = 5
	add_child(layer)
	panel = UIKit.panel(layer)
	panel.position = Vector2(16, 150)
	var v := UIKit.vbox(panel, 4)
	title_label = UIKit.label(v, "", 20, UIKit.ACCENT)
	hint_label = UIKit.label(v, "", 15, UIKit.TEXT, 520)
	info_label = UIKit.label(v, "", 15, UIKit.ACCENT2, 520)
	panel.visible = false
	homes = HomeItems.new()
	add_child(homes)
	homes.build(world as World)
	Game.session.furniture_changed.connect(sync_furniture)
	sync_furniture()

# ------------------------------------------------------------------ registry
## Make a node movable. `size` is its floor footprint (x by z) at yaw 0.
func register(key: String, node: Node3D, p_area: String, size: Vector2, name_key: String = "") -> void:
	items[key] = {"node": node, "area": p_area, "size": size, "def_pos": node.global_position, "def_yaw": node.rotation.y, "name_key": name_key}
	node.set_meta("place_key", key)
	var pl: Dictionary = Game.session.placements.get(key, {})
	if not pl.is_empty():
		node.global_position = Vector3(float(pl["x"]), node.global_position.y, float(pl["z"]))
		node.rotation.y = float(pl["yaw"])

func add_fixed(p_area: String, rect: Rect2) -> void:
	fixed.append([p_area, rect])

## How far a registered node was turned/moved from where it was built.
func offset_of(key: String) -> Array:
	if not items.has(key):
		return [Vector3.ZERO, 0.0, Vector3.ZERO]
	var it: Dictionary = items[key]
	var n: Node3D = it["node"]
	return [it["def_pos"], n.rotation.y - float(it["def_yaw"]), n.global_position]

## A point given in "as built" world coordinates, following the node.
func follow(key: String, p: Vector3) -> Vector3:
	if not items.has(key):
		return p
	var o := offset_of(key)
	var rel: Vector3 = p - (o[0] as Vector3)
	return (o[2] as Vector3) + rel.rotated(Vector3.UP, float(o[1]))

func node_of(key: String) -> Node3D:
	return items[key]["node"] if items.has(key) else null

## Spawn/remove furniture nodes to match the session.
func sync_furniture() -> void:
	var s := Game.session
	for key in furn_nodes.keys():
		if not s.furniture.has(key):
			(furn_nodes[key] as Node).queue_free()
			furn_nodes.erase(key)
			items.erase(key)
			homes.forget(key)
	for key in s.furniture:
		if furn_nodes.has(key):
			continue
		var f: Dictionary = s.furniture[key]
		var fid := String(f["id"])
		var fd: Dictionary = Game.db.furniture.get(fid, {})
		var sz: Array = fd.get("size", [0.6, 0.6])
		var it := Interactable.new()
		it.prompt_key = "prompt.furniture"
		it.prompt_args = {"name": Loc.t(String(fd.get("name_key", fid))), "key": InputSetup.key_name("build")}
		add_child(it)
		var ly := String(fd.get("layer", "floor"))
		it.global_position = Vector3(float(f["x"]), height_of(fd, f), float(f["z"]))
		it.rotation.y = float(f["yaw"])
		var h := FurnitureModels.height(fid)
		it.setup_shape(Vector3(float(sz[0]), h, float(sz[1])))
		(it.get_child(0) as CollisionShape3D).position.y = h / 2.0
		FurnitureModels.build(it, fid)
		it.set_meta("mask", {"flat": FLAT_LAYER, "wall": 2, "ceiling": 2}.get(ly, 1 | 2))
		_set_collide(it, true)
		homes.hook(it, String(key), fid, fd)
		furn_nodes[key] = it
		items[key] = {"node": it, "area": String(f["area"]), "size": Vector2(float(sz[0]), float(sz[1])), "def_pos": it.global_position, "def_yaw": it.rotation.y, "name_key": String(fd.get("name_key", fid)), "furniture": true, "layer": ly, "h": h}
		it.set_meta("place_key", key)

## Height a piece of furniture sits at: floor, wall or below the ceiling.
func height_of(fd: Dictionary, f: Dictionary) -> float:
	var y := Layout.floor_y(String(f["area"]))
	match String(fd.get("layer", "floor")):
		"wall": return y + float(f.get("y", fd.get("mount", 1.2)))
		"ceiling": return y + HANG
	return y

## Footprints of everything else in an area (only visible, i.e. present
## things) that `except_key` could bump into.
func others(p_area: String, except_key: String) -> Array:
	var me: Dictionary = items.get(except_key, {})
	var ly := String(me.get("layer", "floor"))
	var out: Array = []
	for key in items:
		if key == except_key:
			continue
		var it: Dictionary = items[key]
		var n: Node3D = it["node"]
		if String(it["area"]) != p_area or not n.visible or not n.is_inside_tree() or String(it.get("layer", "floor")) != ly:
			continue
		if ly == "wall":
			var a: float = (me["node"] as Node3D).global_position.y
			if a + float(me["h"]) <= n.global_position.y + 0.01 or n.global_position.y + float(it["h"]) <= a + 0.01:
				continue
		out.append(Layout.footprint(n.global_position.x, n.global_position.z, it["size"], Layout.quarter_of(n.rotation.y)))
	for f in fixed if ly == "floor" else []:
		if String(f[0]) == p_area:
			out.append(f[1])
	return out

# ------------------------------------------------------------------ mode
func toggle() -> void:
	if active:
		stop()
		return
	var p: Node3D = (world as World).player
	var a := Layout.area_at(p.global_position.x, p.global_position.z)
	if a == "" or not Game.session.area_owned(a) or (world as World).player.ride != "":
		Game.session.toast.emit(Loc.t("build.not_here"))
		Sfx.play(self, "error")
		return
	active = true
	area = a
	panel.visible = true
	Game.session.toast.emit(Loc.t("build.on"))

func stop() -> void:
	if held_key != "":
		_put_back()
	_close_catalog()
	active = false
	panel.visible = false
	marker.visible = false
	Game.session.toast.emit(Loc.t("build.off"))

func _input(event: InputEvent) -> void:
	if world == null or (world as World).player == null:
		return
	var p: Player = (world as World).player
	if catalog != null:
		if event.is_action_pressed("pause") or event.is_action_pressed("build"):
			_close_catalog()
			get_viewport().set_input_as_handled()
		return
	if not p.input_enabled:
		return
	if event.is_action_pressed("build"):
		toggle()
		get_viewport().set_input_as_handled()
		return
	if not active:
		return
	if event.is_action_pressed("pause"):
		if held_key != "":
			_put_back()
		else:
			stop()
		get_viewport().set_input_as_handled()
	elif event.is_action_pressed("interact"):
		get_viewport().set_input_as_handled()
		if held_key != "":
			_place()
		elif aim_key != "":
			_pick(aim_key)
	elif event is InputEventKey and event.pressed and not event.echo:
		var k := (event as InputEventKey).physical_keycode
		if k == KEY_R and held_key != "":
			_quarter = posmod(_quarter + 1, 4)
			get_viewport().set_input_as_handled()
		elif k == KEY_Q and held_key != "" and bool(items[held_key].get("furniture", false)):
			_sell_held()
			get_viewport().set_input_as_handled()
		elif k == KEY_X and held_key != "" and bool(items[held_key].get("furniture", false)):
			_store_held()
			get_viewport().set_input_as_handled()
		elif k == KEY_T and held_key == "":
			_open_catalog()
			get_viewport().set_input_as_handled()

func _process(_d: float) -> void:
	if not active:
		return
	var w := world as World
	var a := Layout.area_at(w.player.global_position.x, w.player.global_position.z)
	if a != area and held_key == "":
		if a == "" or not Game.session.area_owned(a):
			stop()
			return
		area = a
	title_label.text = Loc.t("build.title", {"area": Loc.t("area." + area)})
	if held_key == "":
		marker.visible = false
		aim_key = _aimed_key()
		hint_label.text = Loc.t("build.hint_idle").replace("[B]", "[%s]" % InputSetup.key_name("build"))
		info_label.text = Loc.t("build.target", {"name": _name(aim_key)}) if aim_key != "" else ""
		return
	hint_label.text = Loc.t("build.hint_hold").replace("[B]", "[%s]" % InputSetup.key_name("build"))
	var it: Dictionary = items[held_key]
	var n: Node3D = it["node"]
	var hit: Variant = _floor_point()
	var ly := String(it.get("layer", "floor"))
	if ly == "wall":
		var wp := _wall_point()
		var ws := Layout.wall_spot(area, wp.x, wp.z, it["size"])
		_quarter = int(ws[2])
		var y := Layout.floor_y(area) + clampf(snappedf(wp.y - float(it["h"]) / 2.0, 0.1), 0.2, Layout.ceiling(area) - float(it["h"]) - 0.2)
		n.global_position = Vector3(ws[0], y, ws[1])
	elif hit != null:
		var hp: Vector3 = hit
		n.global_position = Vector3(Layout.snap(hp.x), n.global_position.y, Layout.snap(hp.z))
	n.rotation.y = _quarter * PI / 2.0
	var fp := Layout.footprint(n.global_position.x, n.global_position.z, it["size"], _quarter)
	_valid = Layout.fits(area, fp, others(area, held_key), ly)
	marker.visible = true
	marker.global_position = Vector3(fp.get_center().x, Layout.floor_y(area) + 0.03, fp.get_center().y)
	marker.scale = Vector3(fp.size.x, 1, fp.size.y)
	_tiles.set_shader_parameter("col", Color.WHITE if _valid else Color(1.0, 0.25, 0.2))
	_ghost_mat.albedo_color = Color(0.95, 0.97, 1.0, 0.42) if _valid else Color(1.0, 0.4, 0.35, 0.42)
	arrow.visible = true
	var fwd := -n.global_basis.z
	fwd.y = 0.0
	fwd = fwd.normalized()
	arrow.global_position = marker.global_position + fwd * (absf(fwd.x) * fp.size.x + absf(fwd.z) * fp.size.y) * 0.5 + Vector3(0, 0.02, 0) + fwd * 0.08
	arrow.rotation.y = atan2(-fwd.x, -fwd.z)
	info_label.text = _name(held_key) + ("" if _valid else "  —  " + Loc.t("build.blocked"))

func _name(key: String) -> String:
	if not items.has(key):
		return ""
	var nk := String(items[key]["name_key"])
	if nk != "":
		return Loc.t(nk)
	var n: Node = items[key]["node"]
	if n is Interactable and (n as Interactable).prompt_args.has("name"):
		return String((n as Interactable).prompt_args["name"])
	return key

func _ray() -> Array:
	var cam := get_viewport().get_camera_3d()
	var c := get_viewport().get_visible_rect().size / 2.0
	return [cam.project_ray_origin(c), cam.project_ray_normal(c)]

func _aimed_key() -> String:
	var r := _ray()
	var q := PhysicsRayQueryParameters3D.create(r[0], (r[0] as Vector3) + (r[1] as Vector3) * 9.0, 2 | FLAT_LAYER)
	var hit := get_world_3d().direct_space_state.intersect_ray(q)
	if hit.is_empty():
		return ""
	var o: Node = hit["collider"]
	while o != null and not o.has_meta("place_key"):
		o = o.get_parent()
	if o == null:
		return ""
	var key := String(o.get_meta("place_key"))
	return key if items.has(key) and String(items[key]["area"]) == area else ""

func _floor_point() -> Variant:
	var r := _ray()
	var o: Vector3 = r[0]
	var d: Vector3 = r[1]
	if d.y > -0.05:
		d.y = -0.05
	var t := -o.y / d.y
	var p := o + d * t
	var pp: Vector3 = (world as World).player.global_position
	var flat := Vector2(p.x - pp.x, p.z - pp.z)
	if flat.length() > 5.0:
		flat = flat.normalized() * 5.0
	return Vector3(pp.x + flat.x, 0, pp.z + flat.y)

## Where the view meets the wall of the area you are in.
func _wall_point() -> Vector3:
	var r := _ray()
	var o: Vector3 = r[0]
	var d: Vector3 = r[1]
	var box: Rect2 = Layout.AREAS[area]["rect"]
	var t := 30.0
	if absf(d.x) > 0.001:
		t = minf(t, maxf(0.0, ((box.end.x if d.x > 0.0 else box.position.x) - o.x) / d.x))
	if absf(d.z) > 0.001:
		t = minf(t, maxf(0.0, ((box.end.y if d.z > 0.0 else box.position.y) - o.z) / d.z))
	return o + d * t

func _set_collide(n: Node3D, on: bool) -> void:
	if n is CollisionObject3D:
		(n as CollisionObject3D).collision_layer = int(n.get_meta("mask", 1 | 2)) if on else 0

## See-through white while you carry it.
func _ghost(n: Node3D, on: bool) -> void:
	for e in _ghosted:
		if is_instance_valid(e[0]):
			(e[0] as MeshInstance3D).material_override = e[1]
	_ghosted.clear()
	arrow.visible = on
	if on:
		for m in n.find_children("*", "MeshInstance3D", true, false):
			_ghosted.append([m, (m as MeshInstance3D).material_override])
			(m as MeshInstance3D).material_override = _ghost_mat

func _store_held() -> void:
	var k := held_key
	var nm := _name(k)
	_ghost(null, false)
	var r: Dictionary = Game.session.store_furniture(k)
	if not r["ok"]:
		_ghost(items[k]["node"], true)
		Sfx.play(self, "error")
		Game.session.toast.emit(Loc.t(String(r["err"])))
		return
	held_key = ""
	held_new = false
	marker.visible = false
	Game.session.toast.emit(Loc.t("build.stored", {"name": nm}))
	Sfx.play(self, "click")

func _pick(key: String) -> void:
	held_stored = false
	held_key = key
	held_new = false
	var n: Node3D = items[key]["node"]
	_orig_pos = n.global_position
	_orig_yaw = n.rotation.y
	_quarter = Layout.quarter_of(n.rotation.y)
	_set_collide(n, false)
	_ghost(n, true)
	Sfx.play(self, "click")

func _place() -> void:
	if not _valid:
		Sfx.play(self, "error")
		Game.session.toast.emit(Loc.t("build.blocked"))
		return
	var n: Node3D = items[held_key]["node"]
	_set_collide(n, true)
	_ghost(n, false)
	Game.session.set_placement(held_key, n.global_position.x, n.global_position.z, n.rotation.y)
	if String(items[held_key].get("layer", "")) == "wall":
		Game.session.furniture[held_key]["y"] = snappedf(n.global_position.y - Layout.floor_y(area), 0.01)
	Game.session.toast.emit(Loc.t("build.placed", {"name": _name(held_key)}))
	Sfx.play(self, "done")
	var k := held_key
	held_key = ""
	held_new = false
	marker.visible = false
	moved.emit(k)

func _put_back() -> void:
	var k := held_key
	held_key = ""
	marker.visible = false
	_ghost(null, false)
	if held_stored:
		Game.session.store_furniture(k)
		held_new = false
		held_stored = false
		return
	if held_new:
		Game.session.sell_furniture(k, true)
		held_new = false
		return
	var n: Node3D = items[k]["node"]
	n.global_position = _orig_pos
	n.rotation.y = _orig_yaw
	_set_collide(n, true)

func _sell_held() -> void:
	var k := held_key
	var nm := _name(k)
	var r := Game.session.sell_furniture(k, held_new and not held_stored)
	if not r["ok"]:
		Sfx.play(self, "error")
		Game.session.toast.emit(Loc.t(String(r["err"])))
		return
	_ghost(null, false)
	held_key = ""
	held_new = false
	marker.visible = false
	Game.session.toast.emit(Loc.t("build.sold", {"name": nm, "money": int(r["refund"])}))
	Sfx.play(self, "cash")

# ------------------------------------------------------------------ catalog
func _open_catalog() -> void:
	var s := Game.session
	(world as World).player.set_input_enabled(false)
	catalog = UIKit.panel(layer, Vector2(620, 0))
	var vp := get_viewport().get_visible_rect().size
	catalog.position = Vector2(vp.x / 2.0 - 310, 90)
	var v := UIKit.vbox(catalog, 8)
	UIKit.title(v, Loc.t("build.catalog"))
	UIKit.label(v, Loc.t("build.catalog_help"), 14, UIKit.DIM, 520)
	var tabs := HFlowContainer.new()
	v.add_child(tabs)
	for c: String in MailOrder.FURN_CATS:
		var b := UIKit.button(tabs, Loc.t("cat." + c), func() -> void:
			cat = c
			_close_catalog()
			_open_catalog())
		if c == cat:
			b.add_theme_color_override("font_color", UIKit.ACCENT2)
	var sc := ScrollContainer.new()
	sc.custom_minimum_size = Vector2(600, 440)
	sc.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	v.add_child(sc)
	var lst := UIKit.vbox(sc, 5)
	lst.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	if not s.mail.store.is_empty():
		UIKit.label(lst, Loc.t("build.store"), 17, UIKit.ACCENT2)
		for f: String in s.mail.store:
			var sr := UIKit.hbox(lst, 10)
			ItemIcon.make(sr, f, 40)
			UIKit.label(sr, "%d × %s" % [int(s.mail.store[f]), Loc.t(String(Game.db.furniture[f]["name_key"]))], 17).size_flags_horizontal = Control.SIZE_EXPAND_FILL
			UIKit.button(sr, Loc.t("build.set_up"), func() -> void: buy_and_hold(f, true), 120)
		UIKit.label(lst, Loc.t("build.buy"), 17, UIKit.ACCENT2)
	for fid in Game.db.furniture:
		var fd: Dictionary = Game.db.furniture[fid]
		if String(fd["cat"]) != cat:
			continue
		var row := UIKit.hbox(lst, 10)
		ItemIcon.make(row, String(fid), 40)
		var tx := UIKit.vbox(row, 0)
		UIKit.label(tx, Loc.t(String(fd["name_key"])), 17)
		var nt := note(fd)
		if nt != "":
			UIKit.label(tx, nt, 13, UIKit.DIM, 400)
		tx.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		var id := String(fid)
		if s.rank < int(fd.get("min_rank", 0)):
			UIKit.label(row, Loc.t("ui.rank_needed", {"rank": Loc.t(String(Game.db.ranks[int(fd["min_rank"])]["name_key"]))}), 14, UIKit.DIM)
		else:
			UIKit.button(row, "%d $" % int(fd["price"]), func() -> void: buy_and_hold(id), 110)
	UIKit.button(v, Loc.t("ui.close"), _close_catalog, 160)
	UIKit.focus_first(catalog)

func _close_catalog() -> void:
	if catalog == null:
		return
	catalog.queue_free()
	catalog = null
	(world as World).player.set_input_enabled(true)

## One line on what a piece is good for ("" = just looks nice).
static func note(fd: Dictionary) -> String:
	if fd.has("storage"):
		return Loc.t("build.storage_note", {"n": int(Game.db.stations[String(fd["storage"])]["slots"])})
	if fd.has("grow"):
		return Loc.t("note.grow", {"n": roundi(float(fd["grow"]) * 100.0)})
	if fd.has("glow"):
		return Loc.t("note.glow", {"n": roundi((float(fd["glow"]) - 1.0) * 100.0)})
	for k in ["ac", "water", "pour", "safe"]:
		if fd.has(k):
			return Loc.t("note." + k)
	if fd.has("station"):
		return Loc.t("note.station")
	return Loc.t("gull.uv") if bool(fd.get("uv", false)) else ""

## Buy a piece and pick it up straight away (used by the catalog and tests).
func buy_and_hold(fid: String, stored: bool = false) -> Dictionary:
	var p: Node3D = (world as World).player
	var front := p.global_position - p.global_transform.basis.z * 1.5
	var r := Game.session.buy_furniture(fid, area, front.x, front.z, 0.0, stored)
	if not r["ok"]:
		Sfx.play(self, "error")
		Game.session.toast.emit(Loc.t(String(r["err"])))
		return r
	_close_catalog()
	_pick(String(r["key"]))
	# new pieces show you their front
	_quarter = Layout.quarter_of(p.rotation.y + PI)
	held_new = true
	held_stored = stored
	return r
