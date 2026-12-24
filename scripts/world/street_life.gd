class_name StreetLife
extends Node3D
## World side of street life: group members, party crowds, the Curfew
## Wardens on foot and in a patrol car. Tells the session whether you are
## seen or hidden, who witnessed a sale, and runs the bust.

var world: World
var nav: NavGraph
var groups: Array = []          # GroupNPC (regular hangouts)
var parties: Dictionary = {}    # party id -> {"root": Node3D, "lights": [OmniLight3D], "guests": [GroupNPC]}
var officers: Array = []        # PoliceOfficer
var patrol_car: Node3D
var _car_x := -50.0
var _car_dir := 1.0
var _t := 0.0
var _sight_t := 0.0
var _seen := false
var _spawned := 0
var checkpoint: Node3D
var cp_officer: Node3D
var _cp_state := ""        # "" | "stopping"
var _cp_t := 0.0
var _cp_cool := 0.0

func build(p_world: World) -> void:
	world = p_world
	nav = world.nav
	var i := 0
	for gid in Game.db.groups:
		var g: Dictionary = Game.db.groups[gid]
		var z: Array = g.get("zone", [0, 0])
		for k in int(g.get("count", 3)):
			var n := GroupNPC.new()
			n.nav = nav
			add_child(n)
			n.build(gid, 5000 + i * 31, Vector3(float(z[0]), 0, float(z[1])), float(g.get("radius", 3.0)))
			groups.append(n)
			i += 1
	_build_props()
	_build_checkpoint()
	for pid in Game.db.parties:
		_build_party(pid)
	patrol_car = Node3D.new()
	add_child(patrol_car)
	ItemModels.build(patrol_car, "police_car").scale = Vector3.ONE * 10.0
	patrol_car.visible = false
	# the precinct: a lit sign on the middle north block
	var pc: Array = Game.db.police.get("precinct", [-1, -6.2])
	Geo.label(world, Loc.t("police.precinct_sign"), Vector3(float(pc[0]), 3.3, -7.9), 64, Color(0.5, 0.7, 1.0))

## Hangout props so each group's spot reads at a glance.
func _build_props() -> void:
	# bikers: motorbikes on the pier
	for k in 3:
		var b := Node3D.new()
		b.position = Vector3(24.5 + k * 1.3, 0, 8.6)
		b.rotation.y = 0.4
		add_child(b)
		Geo.box(b, Vector3(0.25, 0.35, 1.6), Vector3(0, 0.55, 0), Color(0.08, 0.08, 0.09), false)
		Geo.box(b, Vector3(0.3, 0.22, 0.6), Vector3(0, 0.82, 0.1), [Color(0.7, 0.15, 0.1), Color(0.15, 0.15, 0.18), Color(0.8, 0.55, 0.1)][k], false)
		for zz in [-0.65, 0.65]:
			Geo.cylinder(b, 0.3, 0.12, Vector3(0, 0.3, zz), Color(0.05, 0.05, 0.05)).rotation.z = PI / 2
		Geo.box(b, Vector3(0.7, 0.04, 0.04), Vector3(0, 1.05, -0.6), Color(0.6, 0.6, 0.62), false)
	Geo.label(world, "IRON GULLS MC", Vector3(25.8, 2.6, 7.2), 56, Color(1.0, 0.55, 0.2)).rotation.y = PI
	# Static Choir corner: a tagged wall closing the gap between the blocks, a boombox
	Geo.box(world, Vector3(13.6, 3.0, 0.4), Vector3(-14.0, 1.5, 12.2), Color(0.22, 0.2, 0.24))
	for k in 5:
		Geo.box(world, Vector3(1.6, 0.9, 0.02), Vector3(-19.0 + k * 2.4, 1.2 + (k % 2) * 0.5, 11.99), [Color(0.6, 0.3, 0.9), Color(0.9, 0.3, 0.6), Color(0.3, 0.8, 0.9), Color(0.9, 0.8, 0.3), Color(0.5, 0.9, 0.4)][k], false, 0.25)
	Geo.label(world, "STATIC CHOIR", Vector3(-14.0, 2.4, 11.95), 90, Color(0.8, 0.5, 1.0)).rotation.y = PI
	var gl := OmniLight3D.new()
	gl.position = Vector3(-14.0, 3.2, 10.6)
	gl.light_color = Color(0.75, 0.5, 1.0)
	gl.light_energy = 2.2
	gl.omni_range = 8.0
	world.add_child(gl)
	Geo.box(world, Vector3(0.5, 0.3, 0.2), Vector3(-13.2, 0.15, 10.2), Color(0.12, 0.12, 0.14), false)
	# hippies: blankets and a small drum in the park
	for k in 2:
		Geo.box(world, Vector3(1.6, 0.03, 1.2), Vector3(-50.0 + k * 3.0, 0.06, 15.5 - k), [Color(0.85, 0.4, 0.2), Color(0.3, 0.6, 0.7)][k], false)
	Geo.cylinder(world, 0.18, 0.4, Vector3(-48.0, 0.25, 15.0), Color(0.6, 0.4, 0.25))

## Warden checkpoint on the main road: barriers, cones, tape, an officer.
func _build_checkpoint() -> void:
	var cp: Array = Game.db.police.get("checkpoint", [-32, 0])
	checkpoint = Node3D.new()
	checkpoint.position = Vector3(float(cp[0]), 0, float(cp[1]))
	add_child(checkpoint)
	for sz in [-1.0, 1.0]:
		var bar := Geo.box(checkpoint, Vector3(2.4, 0.9, 0.35), Vector3(0, 0.45, sz * 4.4), Color(0.92, 0.92, 0.92), false)
		for k in 3:
			Geo.box(bar, Vector3(0.4, 0.25, 0.37), Vector3(-0.8 + k * 0.8, 0.12, 0), Color(0.9, 0.15, 0.15), false)
		for k in 3:
			var cone := MeshInstance3D.new()
			var cm := CylinderMesh.new()
			cm.top_radius = 0.03
			cm.bottom_radius = 0.2
			cm.height = 0.6
			cone.mesh = cm
			cone.material_override = Geo.mat(Color(1.0, 0.45, 0.1), 0.3)
			cone.position = Vector3(-3.0 + k * 3.0, 0.3, sz * 3.2)
			checkpoint.add_child(cone)
	# tape across the median line with a sign
	for side in [-1.0, 1.0]:
		Geo.box(checkpoint, Vector3(0.1, 1.0, 0.1), Vector3(side * 3.4, 0.5, 0), Color(0.2, 0.2, 0.22), false)
	Geo.box(checkpoint, Vector3(6.8, 0.12, 0.03), Vector3(0, 0.95, 0), Color(1.0, 0.85, 0.1), false, 0.4)
	Geo.label(checkpoint, Loc.t("world.tape"), Vector3(0, 0.95, -0.03), 22, Color(0.1, 0.1, 0.1)).rotation.y = PI
	Geo.label(checkpoint, Loc.t("world.checkpoint"), Vector3(0, 2.6, 0), 56, Color(0.5, 0.7, 1.0), true)
	for sz in [-1.0, 1.0]:
		var l := OmniLight3D.new()
		l.position = Vector3(0, 1.6, sz * 4.4)
		l.light_color = Color(0.4, 0.6, 1.0)
		l.light_energy = 1.4
		l.omni_range = 6.0
		checkpoint.add_child(l)
	cp_officer = Node3D.new()
	cp_officer.position = Vector3(2.0, 0, -3.6)
	checkpoint.add_child(cp_officer)
	Character.build(cp_officer, {"skin": "#b07a54", "shirt": "#1e2a4a", "pants": "#141a2e", "cap": "#1e2a4a", "hair_style": "cap", "badge": true, "height": 1.85})
	cp_officer.rotation.y = -PI / 2
	checkpoint.visible = false

func _update_checkpoint(delta: float) -> void:
	var pol := Game.session.police
	var on := pol.checkpoint_active()
	checkpoint.visible = on
	_cp_cool = maxf(0.0, _cp_cool - delta)
	var player := world.player
	if _cp_state == "stopping":
		_cp_t -= delta
		player.velocity = Vector3.ZERO
		player._car_v = 0.0
		if _cp_t <= 0.0:
			_cp_state = ""
			_cp_cool = 40.0
			player.set_input_enabled(not world.ui.is_open())
			var r := pol.search_vehicle()
			if bool(r.get("found", false)):
				Character.say(cp_officer, Loc.t("say.checkpoint_arrest"), 3.0)
				var p := player.global_position
				Game.session.park_car(p.x, p.z, player.rotation.y)
				player._set_ride("")
				world._refresh_car()
				_after_bust(r)
			else:
				Game.session.toast.emit(Loc.t("toast.checkpoint_clean"))
		return
	if not on or _cp_cool > 0.0 or player.ride != "car":
		return
	if Vector2(player.global_position.x - checkpoint.position.x, player.global_position.z - checkpoint.position.z).length() < 6.0:
		_cp_state = "stopping"
		_cp_t = 3.0
		player.input_enabled = false
		Game.session.toast.emit(Loc.t("toast.checkpoint_stop"))
		Sfx.play(self, "error")

func _build_party(pid: String) -> void:
	var p: Dictionary = Game.db.parties[pid]
	var c: Array = p["center"]
	var root := Node3D.new()
	root.position = Vector3(float(c[0]), 0, float(c[1]))
	add_child(root)
	var lights: Array = []
	var cols: Array = p.get("lights", ["#ffffff"])
	for k in cols.size():
		var l := OmniLight3D.new()
		var a := TAU * k / cols.size()
		l.position = Vector3(cos(a) * 2.5, 3.2, sin(a) * 2.5)
		l.light_color = Color(String(cols[k]))
		l.light_energy = 3.0
		l.omni_range = 9.0
		root.add_child(l)
		lights.append(l)
	for side in [-1.0, 1.0]:
		var spk := Geo.box(root, Vector3(0.7, 1.3, 0.6), Vector3(side * 3.8, 0.65, -2.2), Color(0.08, 0.08, 0.1), false)
		Geo.cylinder(spk, 0.22, 0.04, Vector3(0, 0.25, 0.31), Color(0.25, 0.25, 0.28)).rotation.x = PI / 2
	var banner := Geo.label(root, Loc.t(String(p["name_key"])).to_upper(), Vector3(0, 3.6, -2.4), 80, Color(String(cols[0])))
	banner.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	var guests: Array = []
	var gl: Array = p.get("groups", [])
	for k in int(p.get("crowd", 12)):
		var n := GroupNPC.new()
		n.nav = nav
		n.party = pid
		add_child(n)
		var a := TAU * k / float(p["crowd"]) + randf() * 0.3
		var r := 1.2 + (k % 3) * 0.9
		n.build(String(gl[k % gl.size()]), 9000 + k * 13 + pid.length() * 101, root.position + Vector3(cos(a) * r, 0, sin(a) * r), 0.0)
		n.look_at(root.position, Vector3.UP)
		guests.append(n)
	parties[pid] = {"root": root, "lights": lights, "guests": guests}

# ------------------------------------------------------------------ queries
func active_party_at(pos: Vector3) -> String:
	for pid in Game.session.street.active_parties():
		var root: Node3D = parties[pid]["root"]
		if root.global_position.distance_to(pos) < 9.0:
			return pid
	return ""

func in_gang_turf(pos: Vector3) -> bool:
	var g: Dictionary = Game.db.groups.get("gang", {})
	var z: Array = g.get("zone", [0, 0])
	return Game.session.street.group_out("gang") and pos.distance_to(Vector3(float(z[0]), 0, float(z[1]))) < float(g.get("turf", 9.0))

## Who saw a sale at pos: "police" (an officer with line of sight),
## "civil" (business people or passers-by close by) or "".
func witness_at(pos: Vector3) -> String:
	var pol: Dictionary = Game.db.police
	var wr := float(pol.get("witness_radius", 12.0))
	for o in officers:
		if (o as PoliceOfficer).can_see(pos, wr):
			return "police"
	if patrol_car.visible and patrol_car.global_position.distance_to(pos) < wr:
		return "police"
	for n in groups:
		var g: GroupNPC = n
		if g.visible and g.gid == "business" and g.global_position.distance_to(pos) < 6.0:
			return "civil"
	for p in world.passersby:
		if (p as Node3D).visible and (p as Node3D).global_position.distance_to(pos) < 5.0:
			return "civil"
	return ""

func player_hidden() -> bool:
	var p := world.player.global_position
	var r := World.ROOM
	if absf(p.x - r.x) < 4.4 and absf(p.z - r.z) < 3.4:
		return true
	if Game.session.properties.has("garage"):
		var g := Garage.CENTER
		if absf(p.x - g.x) < Garage.W / 2.0 - 0.1 and absf(p.z - g.z) < Garage.D / 2.0 - 0.1:
			return true
	if Game.session.properties.has("barn"):
		var b := Barn.CENTER
		if absf(p.x - b.x) < Barn.W / 2.0 - 0.1 and absf(p.z - b.z) < Barn.D / 2.0 - 0.1:
			return true
	return false

# ------------------------------------------------------------------ update
func _process(delta: float) -> void:
	var s := Game.session
	if s == null or get_tree().paused:
		return
	_t += delta
	var pol := s.police
	var lv := pol.level()
	var player := world.player
	var hidden := player_hidden()
	pol.hidden = hidden
	_sync_officers(pol.officers_wanted() + (1 if not s.street.active_parties().is_empty() else 0))
	_sight_t -= delta
	if _sight_t <= 0.0:
		_sight_t = 0.25
		_seen = false
		if not hidden:
			var sight := float(Game.db.police.get("sight_radius", 16.0))
			for o in officers:
				if (o as PoliceOfficer).can_see(player.global_position, sight):
					_seen = true
					break
			if patrol_car.visible and patrol_car.global_position.distance_to(player.global_position) < sight:
				_seen = true
	pol.seen = _seen and (lv > 0 or pol.curfew_active())
	var speed := pol.chase_speed()
	var catch_r := float(Game.db.police.get("catch_radius", 1.6))
	for o in officers:
		var po: PoliceOfficer = o
		po.step(delta, player.global_position, _seen, lv > 0, speed, hidden)
		if lv > 0 and not hidden and player.ride != "car" and po.global_position.distance_to(player.global_position) < catch_r:
			_bust()
			break
	_update_patrol_car(delta, lv)
	_update_parties()
	_update_checkpoint(delta)

func _sync_officers(want: int) -> void:
	var pc: Array = Game.db.police.get("precinct", [-1, -6.2])
	while officers.size() < want:
		var o := PoliceOfficer.new()
		o.nav = nav
		add_child(o)
		_spawned += 1
		o.build(7000 + _spawned * 17, Vector3(float(pc[0]) + randf_range(-1, 1), 0, float(pc[1])))
		officers.append(o)
	while officers.size() > want:
		# the one furthest from the player goes off duty
		var far: PoliceOfficer = officers[0]
		for o in officers:
			if (o as Node3D).global_position.distance_to(world.player.global_position) > far.global_position.distance_to(world.player.global_position):
				far = o
		officers.erase(far)
		far.queue_free()

func _update_patrol_car(delta: float, lv: int) -> void:
	var on := lv >= int(Game.db.police.get("patrol_car_from", 3))
	patrol_car.visible = on
	if not on:
		return
	_car_x += _car_dir * 9.0 * delta
	if absf(_car_x) > 50.0:
		_car_dir = -_car_dir
		_car_x = clampf(_car_x, -50.0, 50.0)
	patrol_car.position = Vector3(_car_x, 0, 2.2 * _car_dir)
	patrol_car.rotation.y = -PI / 2 if _car_dir > 0 else PI / 2
	var blink := int(_t * 6.0) % 2 == 0
	var m := patrol_car.get_child(0)
	var lr := m.get_node_or_null("LightR") as Node3D
	var lb := m.get_node_or_null("LightB") as Node3D
	if lr != null:
		lr.visible = blink
	if lb != null:
		lb.visible = not blink

func _update_parties() -> void:
	var act: Array = Game.session.street.active_parties()
	for pid in parties:
		var on: bool = pid in act
		var pr: Dictionary = parties[pid]
		(pr["root"] as Node3D).visible = on
		if on:
			var lights: Array = pr["lights"]
			for k in lights.size():
				(lights[k] as OmniLight3D).light_energy = 2.0 + 2.0 * absf(sin(_t * 3.0 + k * 1.7))

func _bust() -> void:
	var s := Game.session
	if world.ui.is_open():
		world.ui.current.close()
	_after_bust(s.police.bust())

func _after_bust(r: Dictionary) -> void:
	var s := Game.session
	var pc: Array = Game.db.police.get("precinct", [-1, -6.2])
	world.player.global_position = Vector3(float(pc[0]), 0.1, float(pc[1]))
	world.player.rotation.y = PI
	for o in officers:
		(o as PoliceOfficer).chasing = false
		(o as PoliceOfficer).last_seen = Vector3.INF
	Sfx.play(self, "error")
	s.toast.emit(Loc.t("toast.busted", {"taken": r["taken"], "fine": r["fine"]}))
