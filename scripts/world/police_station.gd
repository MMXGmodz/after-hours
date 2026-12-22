class_name PoliceStation
extends Node3D
## Precinct 9 on Lantern Row, walkable: lobby with a front desk (pay your
## fine while the wanted level is still low), an office and two cells. After
## an arrest you wake up in the first cell and the door opens a moment later.

const C := Vector3(-1, 0, -14)
const W := 12.0      # along x
const D := 12.0      # along z
const H := 3.4
const TOP := 9.0
const DOOR_W := 2.0
const CELL := Vector3(-5.2, 0, -18.3)
const CELL_TIME := 6.0
const WALL := Color(0.72, 0.76, 0.8)
const BLUE := Color(0.13, 0.23, 0.45)
const SHELL := Color(0.3, 0.35, 0.42)
const STEEL := Color(0.5, 0.53, 0.58)
const BARS_Z := -16.4

var world: World
var desk: Interactable
var staff: Array = []
var parked: Array = []        # PoliceCar in front of the building
var _door: Node3D
var _door_shape: CollisionShape3D
var _door_x := 0.0
var _locked := 0.0
var _t := 0.0

static func contains(p: Vector3) -> bool:
	return absf(p.x - C.x) < W / 2.0 and absf(p.z - C.z) < D / 2.0 and p.y < H

func build(w: World) -> void:
	world = w
	_shell()
	_front()
	_lobby()
	_office()
	_cells()
	_people()
	for x in [-5.6, 4.0]:
		var car := PoliceCar.new()
		car.position = Vector3(x, 0, -4.0)
		car.rotation.y = PI / 2
		add_child(car)
		car.build()
		parked.append(car)
	w.map_rects.append([Rect2(C.x - W / 2, C.z - D / 2, W, D), BLUE])

func _b(size: Vector3, pos: Vector3, col: Color, collide: bool = false, em: float = 0.0) -> Node3D:
	return Geo.box(self, size, pos, col, collide, em)

func _light(pos: Vector3, col: Color, energy: float, reach: float) -> void:
	var l := OmniLight3D.new()
	l.position = pos
	l.light_color = col
	l.light_energy = energy
	l.omni_range = reach
	add_child(l)

# ----------------------------------------------------------------- building
func _shell() -> void:
	var x0 := C.x - W / 2
	var x1 := C.x + W / 2
	var z0 := C.z - D / 2
	var z1 := C.z + D / 2
	_b(Vector3(W, 0.06, D), C + Vector3(0, 0.03, 0), Color(0.34, 0.37, 0.4), true)
	for i in 6:
		for k in 6:
			if (i + k) % 2 == 0:
				_b(Vector3(1.96, 0.01, 1.96), Vector3(x0 + 1 + i * 2, 0.063, z0 + 1 + k * 2), Color(0.42, 0.45, 0.48))
	_b(Vector3(0.25, H, D), Vector3(x0 + 0.12, H / 2, C.z), WALL, true)
	_b(Vector3(0.25, H, D), Vector3(x1 - 0.12, H / 2, C.z), WALL, true)
	_b(Vector3(W, H, 0.25), Vector3(C.x, H / 2, z0 + 0.12), WALL, true)
	var seg := (W - DOOR_W) / 2.0
	for s in [-1.0, 1.0]:
		var cx: float = C.x + s * (DOOR_W + seg) / 2.0
		_b(Vector3(seg, H, 0.25), Vector3(cx, H / 2, z1 - 0.12), WALL, true)
	_b(Vector3(DOOR_W, H - 2.5, 0.25), Vector3(C.x, 2.5 + (H - 2.5) / 2, z1 - 0.12), WALL, true)
	# upper floors
	_b(Vector3(W, TOP - H, D), Vector3(C.x, H + (TOP - H) / 2, C.z), SHELL, true)
	# blue dado inside
	for x in [x0 + 0.27, x1 - 0.27]:
		_b(Vector3(0.03, 1.0, D - 0.5), Vector3(x, 0.55, C.z), BLUE)
	_b(Vector3(W - 0.5, 1.0, 0.03), Vector3(C.x, 0.55, z0 + 0.27), BLUE)
	# ceiling lamps
	for p in [Vector3(-1, 0, -10.2), Vector3(-4.4, 0, -14.4), Vector3(2.6, 0, -16.2), Vector3(-3.4, 0, -18.2)]:
		_b(Vector3(1.5, 0.06, 0.35), p + Vector3(0, H - 0.04, 0), Color(0.92, 0.97, 1.0), false, 1.8)
		_light(p + Vector3(0, H - 0.7, 0), Color(0.9, 0.95, 1.0), 1.1, 6.5)

func _front() -> void:
	var z := C.z + D / 2
	# painted ground floor, lit windows with bars, blue sign band
	for s in [-1.0, 1.0]:
		var cx: float = C.x + s * 3.5
		_b(Vector3(5.0, 2.9, 0.06), Vector3(cx, 1.45, z + 0.03), Color(0.82, 0.85, 0.9))
		_b(Vector3(5.0, 0.6, 0.08), Vector3(cx, 0.3, z + 0.04), BLUE)
		var wx: float = C.x + s * 2.55
		_b(Vector3(1.9, 1.2, 0.04), Vector3(wx, 1.75, z + 0.07), Color(0.75, 0.88, 1.0), false, 0.8)
		_b(Vector3(2.1, 0.1, 0.16), Vector3(wx, 1.1, z + 0.1), Color(0.6, 0.63, 0.68))
		for k in 6:
			_b(Vector3(0.035, 1.2, 0.035), Vector3(wx - 0.8 + k * 0.32, 1.75, z + 0.12), STEEL.darkened(0.4))
		# blue globe lamps beside the door
		var lp := Vector3(C.x + s * 1.25, 2.25, z + 0.35)
		_b(Vector3(0.06, 0.06, 0.35), lp + Vector3(0, -0.2, -0.17), Color(0.15, 0.16, 0.2))
		var ball := MeshInstance3D.new()
		ball.mesh = Character._ball(0.17)
		ball.material_override = Geo.mat(Color(0.25, 0.5, 1.0), 2.4)
		ball.position = lp
		add_child(ball)
		_b(Vector3(0.07, 2.5, 0.1), Vector3(C.x + s * 1.02, 1.25, z + 0.05), BLUE)
	_light(Vector3(C.x, 2.5, z + 1.0), Color(0.4, 0.6, 1.0), 2.0, 7.0)
	_b(Vector3(W + 0.1, 1.15, 0.2), Vector3(C.x, 3.5, z + 0.08), BLUE)
	for y in [2.94, 4.06]:
		_b(Vector3(W + 0.14, 0.06, 0.24), Vector3(C.x, y, z + 0.09), Color(0.9, 0.92, 0.95))
	Geo.label(self, Loc.t("police.word"), Vector3(C.x, 3.62, z + 0.2), 150, Color(1, 1, 1))
	Geo.label(self, Loc.t("police.precinct_sign"), Vector3(C.x, 3.14, z + 0.2), 44, Color(0.75, 0.87, 1.0))
	for s in [-1.0, 1.0]:
		_shield(Vector3(C.x + s * 3.0, 3.5, z + 0.2), 0.42)
	# upper windows
	for r in 2:
		for k in 5:
			var lit := (k * 3 + r * 2) % 4 == 0
			_b(Vector3(1.1, 1.3, 0.04), Vector3(C.x - 4.6 + k * 2.3, 5.4 + r * 2.1, z + 0.03), Color(0.7, 0.85, 1.0) if lit else Color(0.08, 0.09, 0.12), false, 1.1 if lit else 0.0)
			_b(Vector3(1.3, 0.08, 0.14), Vector3(C.x - 4.6 + k * 2.3, 4.7 + r * 2.1, z + 0.04), world.color_sill())
	# antenna on the roof
	Geo.cylinder(self, 0.05, 3.0, Vector3(C.x + 4.6, TOP + 1.5, C.z), STEEL)
	for k in 3:
		_b(Vector3(1.2 - k * 0.3, 0.04, 0.04), Vector3(C.x + 4.6, TOP + 1.8 + k * 0.45, C.z), STEEL)

## The Wardens' own emblem: shield with a lantern.
func _shield(p: Vector3, r: float) -> void:
	for lay in [[1.0, Color(0.95, 0.8, 0.35), 0.0], [0.84, Color(0.16, 0.3, 0.62), 0.02]]:
		var k: float = r * float(lay[0])
		var st := SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		var pts := [Vector2(-0.8, 0.85), Vector2(0, 1.0), Vector2(0.8, 0.85), Vector2(0.78, -0.1), Vector2(0.45, -0.7), Vector2(0, -1.05), Vector2(-0.45, -0.7), Vector2(-0.78, -0.1)]
		for i in pts.size():
			for q in [Vector2.ZERO, pts[i], pts[(i + 1) % pts.size()]]:
				st.set_normal(Vector3.BACK)
				st.add_vertex(Vector3(q.x * k, q.y * k, lay[2]))
		var mi := MeshInstance3D.new()
		mi.mesh = st.commit()
		mi.material_override = Geo.mat(lay[1], 0.25)
		mi.position = p
		add_child(mi)
	_b(Vector3(r * 0.4, r * 0.55, 0.03), p + Vector3(0, -0.05, 0.03), Color(1.0, 0.85, 0.45), false, 1.2)
	_b(Vector3(r * 0.56, r * 0.1, 0.04), p + Vector3(0, r * 0.25, 0.03), Color(0.95, 0.8, 0.35))
	_b(Vector3(r * 0.56, r * 0.1, 0.04), p + Vector3(0, -r * 0.45, 0.03), Color(0.95, 0.8, 0.35))

# ------------------------------------------------------------------ inside
func _lobby() -> void:
	# counter from the west wall, passage to the back on the east side
	desk = Interactable.new()
	desk.position = Vector3(-2.7, 0, -12.2)
	desk.prompt_key = "prompt.police_desk"
	add_child(desk)
	desk.setup_shape(Vector3(8.0, 1.15, 0.7))
	(desk.get_child(0) as CollisionShape3D).position.y = 0.58
	Geo.box(desk, Vector3(8.0, 1.05, 0.6), Vector3(0, 0.53, 0), BLUE, false)
	Geo.box(desk, Vector3(8.1, 0.07, 0.75), Vector3(0, 1.09, 0), Color(0.62, 0.48, 0.34), false)
	for k in 7:
		Geo.box(desk, Vector3(0.04, 0.9, 0.02), Vector3(-3.4 + k * 1.13, 0.52, 0.31), Color(0.85, 0.88, 0.92), false)
	Geo.box(desk, Vector3(0.5, 0.34, 0.04), Vector3(0.9, 1.35, -0.1), Color(0.1, 0.1, 0.12), false)
	Geo.box(desk, Vector3(0.45, 0.28, 0.02), Vector3(0.9, 1.35, -0.13), Color(0.4, 0.75, 1.0), false, 1.0)
	Geo.box(desk, Vector3(0.3, 0.02, 0.22), Vector3(2.4, 1.14, 0.1), Color(0.95, 0.95, 0.9), false)
	Geo.cylinder(desk, 0.05, 0.05, Vector3(1.75, 1.15, 0.2), Color(0.95, 0.8, 0.35), 0.3)
	desk.action_cb = func(_p: Node) -> void: _use_desk()
	Geo.label(self, Loc.t("police.desk_sign"), Vector3(-1.2, 2.75, -12.2), 70, Color(0.75, 0.88, 1.0))
	_b(Vector3(3.2, 0.42, 0.04), Vector3(-1.2, 2.75, -12.24), BLUE)
	for x in [-2.6, 0.2]:
		_b(Vector3(0.03, 0.5, 0.03), Vector3(x, 3.15, -12.24), STEEL)
	# waiting bench and plant
	_b(Vector3(0.5, 0.1, 2.4), Vector3(-6.4, 0.46, -10.0), Color(0.2, 0.35, 0.65), true)
	_b(Vector3(0.08, 0.5, 2.4), Vector3(-6.66, 0.78, -10.0), Color(0.2, 0.35, 0.65))
	for z in [-11.0, -9.0]:
		_b(Vector3(0.4, 0.42, 0.06), Vector3(-6.4, 0.24, z), STEEL)
	Geo.cylinder(self, 0.24, 0.45, Vector3(4.4, 0.28, -8.7), Color(0.5, 0.3, 0.2))
	for k in 5:
		var leaf := _b(Vector3(0.12, 0.85, 0.04), Vector3(4.4 + sin(k * 1.26) * 0.15, 0.88, -8.7 + cos(k * 1.26) * 0.15), Color(0.2, 0.5, 0.25))
		leaf.rotation = Vector3(cos(k * 1.26) * 0.4, k * 1.26, -sin(k * 1.26) * 0.4)
	# notice board on the east wall: wanted posters and a town plan
	_b(Vector3(0.05, 1.4, 2.6), Vector3(4.72, 1.75, -10.6), Color(0.55, 0.4, 0.26))
	for k in 3:
		_b(Vector3(0.02, 0.62, 0.48), Vector3(4.68, 1.85, -11.45 + k * 0.75), Color(0.93, 0.9, 0.8))
		_b(Vector3(0.02, 0.22, 0.2), Vector3(4.67, 1.9, -11.45 + k * 0.75), [Color(0.35, 0.3, 0.3), Color(0.25, 0.35, 0.4), Color(0.4, 0.3, 0.4)][k])
		var lb := Geo.label(self, Loc.t("police.wanted"), Vector3(4.66, 2.09, -11.45 + k * 0.75), 14, Color(0.7, 0.12, 0.1))
		lb.outline_size = 0
		lb.rotation.y = -PI / 2
	_shield(Vector3(-1.0, 2.5, -19.7), 0.45)

func _office() -> void:
	# partition between cells and office, two desks, evidence shelves
	_b(Vector3(0.15, H, 3.6), Vector3(0.75, H / 2, -18.2), WALL, true)
	for z in [-15.6, -18.2]:
		_b(Vector3(0.8, 0.07, 1.7), Vector3(3.6, 0.78, z), Color(0.62, 0.48, 0.34), true)
		for dz in [-0.75, 0.75]:
			_b(Vector3(0.7, 0.75, 0.08), Vector3(3.6, 0.38, z + dz), STEEL)
		_b(Vector3(0.05, 0.36, 0.55), Vector3(3.72, 1.08, z), Color(0.1, 0.1, 0.12))
		_b(Vector3(0.02, 0.3, 0.48), Vector3(3.69, 1.08, z), Color(0.4, 0.75, 1.0), false, 1.0)
		_b(Vector3(0.2, 0.03, 0.42), Vector3(3.4, 0.83, z), Color(0.18, 0.18, 0.2))
		_b(Vector3(0.26, 0.12, 0.2), Vector3(3.5, 0.87, z + 0.55), Color(0.93, 0.92, 0.86))
		Geo.cylinder(self, 0.045, 0.1, Vector3(3.4, 0.86, z - 0.5), Color(0.8, 0.25, 0.2))
	for y in [0.4, 1.0, 1.6, 2.2]:
		_b(Vector3(2.4, 0.05, 0.4), Vector3(2.4, y, -19.55), STEEL)
		for k in 5:
			_b(Vector3(0.36, 0.3, 0.3), Vector3(1.5 + k * 0.45, y + 0.18, -19.55), [Color(0.7, 0.55, 0.36), Color(0.62, 0.48, 0.3), Color(0.35, 0.42, 0.55)][(k + int(y * 5)) % 3])
	Geo.label(self, Loc.t("police.evidence"), Vector3(2.4, 2.75, -19.7), 50, Color(0.2, 0.3, 0.5))

func _cells() -> void:
	# two cells side by side; the first one has the sliding door
	for x in [-3.1]:
		_b(Vector3(0.15, H, 3.6), Vector3(x, H / 2, -18.2), WALL, true)
	_bars(-6.9, -4.7)
	_bars(-3.5, -3.1)
	_bars(-3.1, 0.7)
	for x0 in [-6.85, -3.0]:
		_b(Vector3(0.8, 0.12, 2.0), Vector3(x0 + 0.42, 0.46, -18.75), STEEL, true)
		_b(Vector3(0.76, 0.12, 1.9), Vector3(x0 + 0.42, 0.57, -18.75), Color(0.45, 0.5, 0.42))
		_b(Vector3(0.6, 0.12, 0.36), Vector3(x0 + 0.42, 0.68, -19.45), Color(0.88, 0.88, 0.85))
		Geo.cylinder(self, 0.2, 0.42, Vector3(x0 + 3.2, 0.25, -19.4), Color(0.8, 0.83, 0.86))
	for k in 9:
		_b(Vector3(0.015, 0.22, 0.02), Vector3(-5.0 + (k % 5) * 0.07 + int(k / 5.0) * 0.5, 1.7, -19.73), Color(0.3, 0.32, 0.36))
	_door = Node3D.new()
	_door.position = Vector3(-4.1, 0, BARS_Z + 0.1)
	add_child(_door)
	for k in 9:
		Geo.cylinder(_door, 0.022, 2.35, Vector3(-0.6 + k * 0.15, 1.2, 0), STEEL)
	for y in [0.1, 1.15, 2.35]:
		Geo.box(_door, Vector3(1.25, 0.07, 0.06), Vector3(0, y, 0), STEEL, false)
	Geo.box(_door, Vector3(0.14, 0.2, 0.1), Vector3(0.52, 1.1, 0), Color(0.85, 0.7, 0.3), false)
	var body := StaticBody3D.new()
	_door_shape = CollisionShape3D.new()
	var sh := BoxShape3D.new()
	sh.size = Vector3(1.25, 2.4, 0.12)
	_door_shape.shape = sh
	_door_shape.position.y = 1.2
	_door_shape.disabled = true
	body.add_child(_door_shape)
	_door.add_child(body)
	_door_x = -1.15
	_door.position.x = -4.1 + _door_x
	Geo.label(self, "1", Vector3(-5.6, 2.75, BARS_Z + 0.1), 90, BLUE)
	Geo.label(self, "2", Vector3(-1.2, 2.75, BARS_Z + 0.1), 90, BLUE)
	_b(Vector3(7.6, H - 2.45, 0.12), Vector3(-3.1, 2.45 + (H - 2.45) / 2, BARS_Z), WALL, true)

## Row of steel bars along x with one thin collider.
func _bars(x0: float, x1: float) -> void:
	var n := maxi(2, int((x1 - x0) / 0.15))
	for k in n + 1:
		Geo.cylinder(self, 0.022, 2.4, Vector3(lerpf(x0, x1, k / float(n)), 1.22, BARS_Z), STEEL)
	for y in [0.1, 1.15]:
		_b(Vector3(x1 - x0, 0.06, 0.05), Vector3((x0 + x1) / 2, y, BARS_Z), STEEL)
	var body := StaticBody3D.new()
	var cs := CollisionShape3D.new()
	var sh := BoxShape3D.new()
	sh.size = Vector3(x1 - x0, 2.4, 0.1)
	cs.shape = sh
	body.position = Vector3((x0 + x1) / 2, 1.2, BARS_Z)
	body.add_child(cs)
	add_child(body)

func _people() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 909
	var chief := Uniform.look("sergeant", rng)
	chief["skin"] = "#8a5a3c"
	chief["beard"] = true
	chief["beard_style"] = "mustache"
	_person(Vector3(-1.2, 0, -13.1), PI, chief)
	_person(Vector3(2.75, 0, -15.6), -PI / 2, Uniform.look("patrol", rng))
	_person(Vector3(-2.2, 0, -14.9), 0.15, Uniform.look("patrol", rng))
	# tonight's guest in cell 2
	var guest := Character.random_look(rng)
	guest["lids"] = 0.95
	guest["beard"] = true
	var n := _person(Vector3(-2.35, 0.17, -18.2), -PI / 2, guest)
	Character.sit(n, true)
	staff.pop_back()

func _person(pos: Vector3, yaw: float, look: Dictionary) -> Node3D:
	var n := Node3D.new()
	n.position = pos
	n.rotation.y = yaw
	add_child(n)
	var b := Character.build(n, look)
	staff.append(b)
	return b

# ------------------------------------------------------------------- logic
## Front desk: settle a low wanted level, or hear why not.
## Counter talk: settle a fine, apply for a gun licence.
func _use_desk() -> void:
	var s := Game.session
	var opts: Array = []
	if s.police.level() > 0:
		opts.append([Loc.t("desk.fine", {"fine": s.police.fine_amount()}), _pay_desk])
	if not s.guns.licensed():
		opts.append([Loc.t("desk.licence", {"p": Guns.LICENCE_COST}), _licence])
	opts.append([Loc.t("desk.bye"), func() -> void: pass])
	world.ui.open_talk(Loc.t("desk.title"), Loc.t("desk.hello_licensed" if s.guns.licensed() else "desk.hello"), opts)

func _licence() -> void:
	var s := Game.session
	var r := s.guns.buy_licence()
	Sfx.play(self, "cash" if r["ok"] else "error")
	Character.say((staff[0] as Node3D).get_parent() as Node3D, Loc.t("say.licence") if r["ok"] else Loc.t(String(r["err"])), 4.0)

func _pay_desk() -> void:
	var s := Game.session
	var who := (staff[0] as Node3D).get_parent() as Node3D
	var r := s.police.pay_fine()
	if bool(r["ok"]):
		Character.say(who, Loc.t("say.desk_paid"), 3.0)
		s.toast.emit(Loc.t("toast.fine_paid", {"fine": r["fine"]}))
		Sfx.play(self, "cash")
	else:
		Character.say(who, Loc.t(String(r["error"]), {"fine": r["fine"]}), 3.5)
		Sfx.play(self, "click")

## After an arrest: into cell 1, door shut for a few seconds.
func lock_up(player: Player) -> void:
	player.velocity = Vector3.ZERO
	player.global_position = CELL + Vector3(0, 0.1, 0)
	player.rotation.y = PI
	_locked = CELL_TIME
	_door_x = 0.0
	_door.position.x = -4.1
	_door_shape.set_deferred("disabled", false)
	Sfx.play(self, "door", 0.6)

func locked() -> bool:
	return _locked > 0.0

func _process(delta: float) -> void:
	if world == null or world.player == null or Game.session == null or get_tree().paused:
		return
	_t += delta
	if _locked > 0.0:
		_locked -= delta
		if _locked <= 0.0:
			_door_shape.set_deferred("disabled", true)
			Sfx.play(self, "door", 0.8)
			Game.session.toast.emit(Loc.t("toast.released"))
	elif _door_x > -1.15:
		_door_x = maxf(-1.15, _door_x - delta * 1.4)
		_door.position.x = -4.1 + _door_x
	if world.player.global_position.distance_squared_to(C) > 1600.0:
		return
	for i in staff.size():
		Character.animate(staff[i], false, _t + i * 2.1)
	var pol := Game.session.police
	if pol.can_pay_fine():
		desk.prompt_key = "prompt.police_fine"
		desk.prompt_args = {"fine": pol.fine_amount()}
	else:
		desk.prompt_key = "prompt.police_desk"
		desk.prompt_args = {}
