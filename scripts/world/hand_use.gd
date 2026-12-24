class_name HandUse
extends Node3D
## Eating, drinking, smoking and tuning in the world: shows a usable item in
## your hand, plays the gesture and the cloud, and the wobbly view after a
## joint. Rules and numbers: Vitals.

const GESTURE := 0.95

var world: World
var hand: Node3D
var item_id := ""
var _t := -1.0                 # seconds into the running gesture
var _done := true
var _slot := 0
var _look: ColorRect
var _amount := 0.0
var _flame: OmniLight3D

func build(p_world: World) -> void:
	world = p_world
	hand = Node3D.new()
	world.player.camera.add_child(hand)
	_flame = OmniLight3D.new()
	_flame.light_color = Color(1.0, 0.6, 0.25)
	_flame.omni_range = 1.6
	_flame.light_energy = 0.35
	_flame.visible = false
	world.player.camera.add_child(_flame)
	_flame.position = Vector3(0, -0.1, -0.4)
	var layer := CanvasLayer.new()
	layer.layer = -1
	add_child(layer)
	_look = ColorRect.new()
	_look.set_anchors_preset(Control.PRESET_FULL_RECT)
	_look.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var sh := Shader.new()
	sh.code = """shader_type canvas_item;
uniform sampler2D screen : hint_screen_texture, repeat_disable, filter_linear;
uniform float k = 0.0;
uniform vec3 tint = vec3(0.75, 0.45, 1.0);
void fragment() {
	vec2 uv = SCREEN_UV;
	vec2 c = uv - 0.5;
	uv += vec2(sin(uv.y * 9.0 + TIME * 0.9), cos(uv.x * 8.0 + TIME * 0.7)) * 0.006 * k;
	uv -= c * 0.02 * k * (1.0 + sin(TIME * 0.6));
	float s = 0.004 * k * length(c) * 2.0;
	vec3 a = vec3(texture(screen, uv + c * s).r, texture(screen, uv).g, texture(screen, uv - c * s).b);
	vec3 soft = (texture(screen, uv + vec2(0.004, 0.0)).rgb + texture(screen, uv - vec2(0.004, 0.0)).rgb + texture(screen, uv + vec2(0.0, 0.006)).rgb + texture(screen, uv - vec2(0.0, 0.006)).rgb) * 0.25;
	a = mix(a, max(a, soft * 1.08), k);
	float g = dot(a, vec3(0.3, 0.59, 0.11));
	a = mix(vec3(g), a, 1.0 + 0.45 * k);
	a = mix(a, a * tint * 1.5, 0.3 * k * smoothstep(0.25, 0.8, length(c)));
	COLOR = vec4(a, 1.0);
}"""
	var m := ShaderMaterial.new()
	m.shader = sh
	_look.material = m
	_look.visible = false
	layer.add_child(_look)

func busy() -> bool:
	return _t >= 0.0

## Can the selected item be used at all (the HUD shows a hint then)?
func usable() -> bool:
	var st := Game.session.player_inv.get_slot(world.player.hotbar_index)
	return st != null and not Vitals.use_of(Game.db, st.id).is_empty()

## Left click with something edible, smokable or useful in the hand.
func trigger() -> bool:
	if busy() or world.placement.active or world.melee._down or not usable():
		return false
	var s := Game.session
	_slot = world.player.hotbar_index
	var id := s.player_inv.get_slot(_slot).id
	var why := s.vitals.blocked(id)
	if why != "":
		Sfx.play(self, "error")
		s.toast.emit(Loc.t(why))
		return false
	_t = 0.0
	_done = false
	match String(Vitals.use_of(s.db, id)["kind"]):
		"smoke": Sfx.play(self, "lighter")
		"spray": Sfx.play(self, "spray")
		"tune": Sfx.play(self, "stir", 0.7)
		"eat": Sfx.play(self, "crunch")
		"pill": Sfx.play(self, "click", 0.8)
		_: Sfx.play(self, "gulp")
	return true

func _show(id: String) -> void:
	item_id = id
	for c in hand.get_children():
		hand.remove_child(c)
		c.queue_free()
	if id == "":
		return
	var h := Node3D.new()
	hand.add_child(h)
	if id in ["joint", "cigarette", "preroll_og", "preroll_lemon", "preroll_frost"]:
		SmokeModels.stick(h, "cigarette" if id == "cigarette" else "joint", Vector3(0, 0.06, -0.05), 0.12, PI / 2, 0.25)
	else:
		var m := ItemModels.build(h, id)
		m.scale = Vector3.ONE * (0.75 if String(Vitals.use_of(Game.db, id).get("kind", "")) == "tune" or id in ["trash_grabber", "flashlight"] else 0.42)
		m.position = Vector3(0, -0.03, 0.0)
		m.rotation.y = 0.35
	Character.fist(hand, Game.session.wardrobe.look())
	for g in hand.find_children("*", "GeometryInstance3D", true, false):
		(g as GeometryInstance3D).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

func _process(delta: float) -> void:
	var s := Game.session
	if s == null or world == null or world.placement == null:
		return
	var p := world.player
	var st := s.player_inv.get_slot(p.hotbar_index)
	var id := ""
	if st != null and p.ride != "car" and s.combat.weapon(st.id).is_empty() and (usable() or Gadgets.verb(st.id) != ""):
		id = st.id
	if id != item_id and not busy():
		_show(id)
	hand.visible = not p.third_person and p.input_enabled and item_id != ""
	if busy():
		_t += delta
		if not _done and _t >= GESTURE * 0.62:
			_done = true
			if p.hotbar_index == _slot:
				_finish(s.vitals.use(_slot))
		if _t >= GESTURE:
			_t = -1.0
	_flame.visible = busy() and _t < 0.4 and item_id != "" and String(Vitals.use_of(s.db, item_id).get("kind", "")) == "smoke"
	var k := sin(clampf(_t / GESTURE, 0.0, 1.0) * PI) if busy() else 0.0
	var bob := sin(Time.get_ticks_msec() * 0.002) * 0.005
	var rest := Transform3D(Basis.from_euler(Vector3(-0.15, 0.2, -0.1)), Vector3(0.3, -0.3 + bob, -0.6))
	var mouth := Transform3D(Basis.from_euler(Vector3(0.75, 0.0, 0.1)), Vector3(0.05, -0.17, -0.36))
	hand.transform = rest.interpolate_with(mouth, smoothstep(0.0, 1.0, k))
	_amount = move_toward(_amount, s.vitals.high(), delta * 0.6)
	_look.visible = _amount > 0.01
	(_look.material as ShaderMaterial).set_shader_parameter("k", _amount)

func _finish(r: Dictionary) -> void:
	if not r["ok"]:
		Game.session.toast.emit(Loc.t(String(r["err"])))
		return
	var id := String(r["id"])
	var u: Dictionary = r["use"]
	var p := world.player
	Game.session.toast.emit(Loc.t("toast.used_" + String(u["kind"]), {"name": Game.db.item_name(id), "fx": describe(id)}))
	match String(u["kind"]):
		"smoke":
			Sfx.play(self, "puff")
			cloud(Color(0.86, 0.87, 0.9, 0.42), 26)
		"spray":
			cloud(Color(0.95, 0.85, 0.95, 0.3), 16)
		"drink", "rinse":
			Sfx.play(self, "gulp", 0.85)
	if bool(u.get("gas", false)):
		var tw := create_tween()
		tw.tween_interval(1.6)
		tw.tween_callback(func() -> void:
			Sfx.play(self, "toot", randf_range(0.8, 1.2))
			puff_at(p.global_position + Vector3(0, 0.8, 0) + p.global_transform.basis.z * 0.3, p.global_transform.basis.z * 0.7, Color(0.6, 0.75, 0.25, 0.35), 18))
	var tags := Effects.tags(String(r["variant"]))
	if not tags.is_empty() and p.body.get_child_count() > 0:
		Character.show_effects(p.body, String(r["variant"]), 30.0)

## A cloud out of your own mouth.
func cloud(col: Color, n: int, life: float = 2.4) -> void:
	var cam := world.player.camera.global_transform
	puff_at(cam.origin - cam.basis.z * 0.45 - cam.basis.y * 0.12, -cam.basis.z * 0.9, col, n, life)

func puff_at(pos: Vector3, vel: Vector3, col: Color, n: int, life: float = 2.4) -> void:
	var h := Node3D.new()
	h.position = pos
	world.add_child(h)
	smoke(h, vel, col, n, life)
	var tw := h.create_tween()
	tw.tween_interval(life + 1.0)
	tw.tween_callback(h.queue_free)

static var _smoke_tex: GradientTexture2D

## Soft billboard smoke that grows and fades (one burst).
static func smoke(parent: Node3D, vel: Vector3, col: Color, n: int, life: float) -> CPUParticles3D:
	if _smoke_tex == null:
		_smoke_tex = GradientTexture2D.new()
		var g := Gradient.new()
		g.offsets = PackedFloat32Array([0.0, 0.45, 1.0])
		g.colors = PackedColorArray([Color(1, 1, 1, 0.9), Color(1, 1, 1, 0.35), Color(1, 1, 1, 0.0)])
		_smoke_tex.gradient = g
		_smoke_tex.fill = GradientTexture2D.FILL_RADIAL
		_smoke_tex.fill_from = Vector2(0.5, 0.5)
		_smoke_tex.fill_to = Vector2(1.0, 0.5)
	var p := CPUParticles3D.new()
	p.amount = n
	p.lifetime = life
	p.one_shot = true
	p.explosiveness = 0.6
	p.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
	p.emission_sphere_radius = 0.09
	p.direction = vel.normalized() if vel.length() > 0.01 else Vector3.UP
	p.spread = 30.0
	p.initial_velocity_min = vel.length() * 0.5
	p.initial_velocity_max = vel.length() * 1.2
	p.damping_min = 0.35
	p.damping_max = 0.6
	p.gravity = Vector3(0, 0.12, 0)
	p.angle_max = 360.0
	var c := Curve.new()
	c.add_point(Vector2(0, 0.25))
	c.add_point(Vector2(1, 1.0))
	p.scale_amount_curve = c
	p.scale_amount_min = 0.7
	p.scale_amount_max = 1.5
	var q := QuadMesh.new()
	q.size = Vector2(0.55, 0.55)
	var m := StandardMaterial3D.new()
	m.albedo_texture = _smoke_tex
	m.albedo_color = Color(col, 0.0)
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	m.proximity_fade_enabled = RenderingServer.get_current_rendering_method() != "gl_compatibility"
	m.proximity_fade_distance = 0.3
	p.mesh = q
	p.material_override = m
	p.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(p)
	p.emitting = true
	# the whole puff fades through its material (particle colours came out
	# black in the town scene)
	var tw := p.create_tween()
	tw.tween_property(m, "albedo_color:a", col.a * 0.3, 0.15)
	tw.tween_property(m, "albedo_color:a", 0.0, life * 1.1).set_ease(Tween.EASE_IN).set_trans(Tween.TRANS_SINE)
	return p

## "+15 Leben · Tempo +10 % (60 min)" for bag and toasts.
static func describe(id: String) -> String:
	return describe_use(Vitals.use_of(Game.db, id))

static func describe_use(u: Dictionary) -> String:
	var out: Array = []
	if int(u.get("hp", 0)) != 0:
		out.append(Loc.t("use.hp", {"n": "%+d" % int(u["hp"])}))
	if u.has("speed"):
		out.append(Loc.t("use.speed", {"n": "%+d" % roundi((float(u["speed"]) - 1.0) * 100.0)}))
	if u.has("charm"):
		out.append(Loc.t("use.charm", {"n": "%+d" % roundi(float(u["charm"]) * 100.0)}))
	if u.has("tune"):
		out.append(Loc.t("use.tune_" + String(u["tune"])))
	if u.has("high"):
		out.append(Loc.t("use.high"))
	var t := " · ".join(out)
	if u.has("minutes") and (u.has("speed") or u.has("charm") or u.has("tune")):
		t += " (%s)" % Loc.t("use.minutes", {"n": int(u["minutes"])})
	return t
