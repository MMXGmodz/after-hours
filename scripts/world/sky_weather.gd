class_name SkyWeather
extends Node3D
## Day, night and weather in the 3D world: sky with sun, moon, stars and
## clouds, light colours over the day, rain with splashes, lightning, fog,
## wind in the trees and wet streets. Blends slowly between weather kinds.

const SKY := "shader_type sky;
uniform vec3 sun_dir = vec3(0.0, 1.0, 0.0);
uniform float day = 1.0;
uniform float dusk = 0.0;
uniform float cloud = 0.2;
uniform float flash = 0.0;
uniform float t = 0.0;
float hash(vec2 p) { return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453); }
float noise(vec2 p) { vec2 i = floor(p); vec2 f = fract(p); f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(i), hash(i + vec2(1.0, 0.0)), f.x), mix(hash(i + vec2(0.0, 1.0)), hash(i + vec2(1.0, 1.0)), f.x), f.y); }
float fbm(vec2 p) { float a = 0.5; float s = 0.0; for (int i = 0; i < 5; i++) { s += a * noise(p); p = p * 2.03 + 11.3; a *= 0.5; } return s; }
void sky() {
	vec3 d = EYEDIR;
	float up = max(d.y, 0.0);
	vec3 top = mix(vec3(0.012, 0.018, 0.06), vec3(0.13, 0.33, 0.72), day);
	vec3 hor = mix(vec3(0.05, 0.05, 0.13), vec3(0.62, 0.75, 0.88), day);
	float toward = pow(max(dot(normalize(vec3(d.x, 0.0, d.z) + 0.0001), normalize(vec3(sun_dir.x, 0.0, sun_dir.z) + 0.0001)) * 0.5 + 0.5, 0.0), 2.0);
	hor = mix(hor, mix(vec3(0.75, 0.3, 0.42), vec3(1.0, 0.5, 0.18), toward), dusk * (0.45 + 0.55 * toward));
	top = mix(top, vec3(0.2, 0.14, 0.36), dusk * 0.55);
	vec3 c = mix(hor, top, pow(up, 0.55));
	float clear_sky = 1.0 - smoothstep(0.35, 0.95, cloud);
	// stars and moon
	float night = 1.0 - day;
	vec2 sp = d.xz / (abs(d.y) + 0.35) * 60.0;
	float s = hash(floor(sp));
	float star = step(0.985, s) * smoothstep(0.42, 0.0, length(fract(sp) - 0.5)) * (0.6 + 0.4 * sin(t * 2.0 + s * 900.0));
	c += vec3(0.9, 0.95, 1.0) * star * night * night * clear_sky * step(0.02, d.y) * 1.4;
	vec3 md = normalize(vec3(-sun_dir.x, max(-sun_dir.y, 0.25), -sun_dir.z));
	float m = dot(d, md);
	float disc = smoothstep(0.99885, 0.9991, m);
	float crater = noise(d.xy * 90.0) * 0.25;
	c += vec3(0.95, 0.95, 0.85) * disc * (0.95 - crater) * night * mix(0.15, 1.0, clear_sky);
	c += vec3(0.3, 0.36, 0.55) * pow(max(m, 0.0), 90.0) * night * 0.6 * clear_sky;
	// sun
	float su = dot(d, sun_dir);
	c += vec3(1.0, 0.93, 0.75) * smoothstep(0.9985, 0.9992, su) * 5.0 * clear_sky * step(-0.03, sun_dir.y);
	c += mix(vec3(1.0, 0.85, 0.6), vec3(1.0, 0.45, 0.15), dusk) * pow(max(su, 0.0), 24.0) * 0.45 * mix(0.15, 1.0, clear_sky) * max(day, dusk);
	// clouds
	if (d.y > 0.01) {
		vec2 p = d.xz / (d.y + 0.12) * 0.9 + vec2(t * 0.012, t * 0.005);
		float n = fbm(p * 1.6);
		float cov = smoothstep(0.78 - cloud * 0.62, 0.95 - cloud * 0.4, n + 0.08);
		float shade = fbm(p * 1.6 + sun_dir.xz * 0.25);
		vec3 lit = mix(vec3(0.05, 0.055, 0.09), mix(vec3(1.0), vec3(0.42, 0.45, 0.5), cloud * cloud), day);
		lit = mix(lit, vec3(1.0, 0.55, 0.38), dusk * 0.7 * (1.0 - cloud * 0.6));
		lit *= mix(1.0, 0.68, smoothstep(0.35, 0.75, shade));
		c = mix(c, lit, cov * smoothstep(0.01, 0.16, d.y) * 0.95);
	}
	c = mix(c, mix(vec3(0.05, 0.055, 0.08), vec3(0.5, 0.54, 0.58), day), smoothstep(0.6, 1.0, cloud) * (1.0 - smoothstep(0.0, 0.4, d.y)) * 0.8);
	c += vec3(0.7, 0.75, 1.0) * flash * (0.4 + 0.6 * noise(d.xz * 4.0));
	float g = dot(c, vec3(0.3, 0.55, 0.15));
	COLOR = max(mix(vec3(g), c, 1.0 + 0.4 * day) * mix(1.0, 0.86, day), vec3(0.0));
}"

var world: World
var sky_m: ShaderMaterial
var cur: Dictionary = {}
var kind := ""
var day := 1.0
var night := 0.0
var dusk := 0.0
var indoors := false
var _t := 0.0
var _flash := 0.0
var _next_bolt := 6.0
var _roof_t := 0.0
var _rain: GPUParticles3D
var _splash: GPUParticles3D
var _snd: AudioStreamPlayer
var _bolt: MeshInstance3D
var _night_snd: AudioStreamPlayer

func build(p_world: World) -> void:
	world = p_world
	var sh := Shader.new()
	sh.code = SKY
	sky_m = ShaderMaterial.new()
	sky_m.shader = sh
	world.env.sky.sky_material = sky_m
	world.env.sky.process_mode = Sky.PROCESS_MODE_INCREMENTAL
	world.env.sky.radiance_size = Sky.RADIANCE_SIZE_128
	cur = (Weather.FX[_now_kind()] as Dictionary).duplicate()
	_build_rain()
	_snd = AudioStreamPlayer.new()
	_snd.stream = Sfx.loop("rain")
	_snd.volume_db = -60
	add_child(_snd)
	_night_snd = AudioStreamPlayer.new()
	_night_snd.stream = Sfx.loop("crickets")
	_night_snd.volume_db = -60
	add_child(_night_snd)

func _now_kind() -> String:
	return Game.session.weather.kind_at(Game.session.clock.total_minutes)

func _build_rain() -> void:
	_rain = GPUParticles3D.new()
	var pm := ParticleProcessMaterial.new()
	pm.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
	pm.emission_box_extents = Vector3(16, 0.5, 16)
	pm.direction = Vector3(0, -1, 0)
	pm.spread = 1.5
	pm.initial_velocity_min = 17.0
	pm.initial_velocity_max = 21.0
	pm.gravity = Vector3(1.5, -6, 0.5)
	_rain.process_material = pm
	var q := QuadMesh.new()
	q.size = Vector2(0.018, 0.75)
	var mat := StandardMaterial3D.new()
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.billboard_mode = BaseMaterial3D.BILLBOARD_FIXED_Y
	mat.albedo_color = Color(0.75, 0.83, 0.95, 0.34)
	mat.disable_receive_shadows = true
	q.material = mat
	_rain.draw_pass_1 = q
	_rain.amount = 1400
	_rain.lifetime = 0.75
	_rain.visibility_aabb = AABB(Vector3(-20, -16, -20), Vector3(40, 20, 40))
	_rain.emitting = false
	_rain.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_rain)
	_splash = GPUParticles3D.new()
	var sm := ParticleProcessMaterial.new()
	sm.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
	sm.emission_box_extents = Vector3(11, 0.01, 11)
	sm.gravity = Vector3.ZERO
	sm.scale_min = 0.5
	var curve := Curve.new()
	curve.add_point(Vector2(0, 0.1))
	curve.add_point(Vector2(1, 1))
	var ct := CurveTexture.new()
	ct.curve = curve
	sm.scale_curve = ct
	var grad := Gradient.new()
	grad.set_color(0, Color(1, 1, 1, 0.7))
	grad.set_color(1, Color(1, 1, 1, 0.0))
	var gt := GradientTexture1D.new()
	gt.gradient = grad
	sm.color_ramp = gt
	_splash.process_material = sm
	var ring := TorusMesh.new()
	ring.inner_radius = 0.075
	ring.outer_radius = 0.09
	ring.rings = 10
	ring.ring_segments = 3
	var rm := StandardMaterial3D.new()
	rm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	rm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	rm.vertex_color_use_as_albedo = true
	rm.albedo_color = Color(0.8, 0.88, 1.0, 0.6)
	ring.material = rm
	_splash.draw_pass_1 = ring
	_splash.amount = 260
	_splash.lifetime = 0.4
	_splash.visibility_aabb = AABB(Vector3(-12, -1, -12), Vector3(24, 2, 24))
	_splash.emitting = false
	add_child(_splash)

## A roof within 9 m above the camera: no rain in here.
func _check_roof(eye: Vector3) -> void:
	var q := PhysicsRayQueryParameters3D.create(eye, eye + Vector3(0, 9, 0), 1)
	q.exclude = [world.player.get_rid()]
	indoors = not get_world_3d().direct_space_state.intersect_ray(q).is_empty()

func _physics_process(delta: float) -> void:
	_roof_t -= delta
	if _roof_t <= 0.0 and world.player != null:
		_roof_t = 0.2
		_check_roof(world.player.global_position + Vector3(0, 1.7, 0))

## Jump straight to the current weather (after sleeping, loading, tours).
func snap() -> void:
	cur = (Weather.FX[_now_kind()] as Dictionary).duplicate()

func update(delta: float) -> void:
	_t += delta
	var k := _now_kind()
	if k != kind:
		if kind != "":
			Game.session.toast.emit(Loc.t("toast.weather." + k))
		kind = k
	for f in cur:
		cur[f] = move_toward(float(cur[f]), float(Weather.FX[k][f]), delta * (0.02 if f == "wet" and float(Weather.FX[k][f]) < float(cur[f]) else 0.09))
	var hours := Game.session.clock.day_fraction() * 24.0
	# the sun is up from 6 to 20 h
	var a := (hours - 6.0) / 14.0 * PI if hours >= 6.0 and hours < 20.0 else PI + fposmod(hours - 20.0, 24.0) / 10.0 * PI
	var alt := sin(a)
	day = smoothstep(-0.1, 0.35, alt)
	night = 1.0 - smoothstep(-0.05, 0.22, alt)
	dusk = clampf(1.0 - absf(alt - 0.06) / 0.3, 0.0, 1.0) * (1.0 - float(cur["cloud"]) * 0.75)
	var sd := Vector3(cos(a) * 0.86, alt, 0.42).normalized()
	var cloud: float = cur["cloud"]
	_lightning(delta)
	sky_m.set_shader_parameter("sun_dir", sd)
	sky_m.set_shader_parameter("day", day)
	sky_m.set_shader_parameter("dusk", dusk)
	sky_m.set_shader_parameter("cloud", cloud)
	sky_m.set_shader_parameter("flash", _flash * night_or(0.4))
	sky_m.set_shader_parameter("t", _t)
	# one directional light: sun by day, moon by night
	var ld := sd if alt > -0.02 else Vector3(-sd.x, maxf(-sd.y, 0.35), -sd.z).normalized()
	world.sun.look_at_from_position(Vector3.ZERO, -Vector3(ld.x, maxf(ld.y, 0.12), ld.z), Vector3.UP if absf(ld.y) < 0.98 else Vector3.RIGHT)
	var shade := 1.0 - smoothstep(0.3, 1.0, cloud) * 0.72
	if alt > -0.02:
		world.sun.light_energy = (0.08 + 2.1 * smoothstep(-0.02, 0.4, alt)) * shade
		world.sun.light_color = Color(1.0, 0.94, 0.84).lerp(Color(1.0, 0.56, 0.28), dusk)
	else:
		world.sun.light_energy = 0.5 * smoothstep(0.02, 0.2, -alt) * shade
		world.sun.light_color = Color(0.5, 0.62, 1.0)
	world.sun.light_energy += _flash * 2.2
	if _flash > 0.05:
		world.sun.light_color = Color(0.8, 0.86, 1.0)
	var haze := Color(0.05, 0.06, 0.13).lerp(Color(0.64, 0.74, 0.85).lerp(Color(0.55, 0.58, 0.62), cloud), day).lerp(Color(0.86, 0.5, 0.38), dusk * 0.6)
	var env := world.env
	env.ambient_light_energy = lerpf(0.95, 0.86, day) + float(cur["cloud"]) * day * 0.35 + _flash * 0.5
	env.ambient_light_source = Environment.AMBIENT_SOURCE_SKY
	env.ambient_light_sky_contribution = 0.45 * day
	env.ambient_light_color = Color(0.26, 0.31, 0.55).lerp(Color(0.66, 0.74, 0.9), day).lerp(Color(0.72, 0.52, 0.5), dusk * 0.6)
	env.fog_light_color = haze
	env.fog_density = 0.0011 + float(cur["fog"]) * 0.026 * (1.0 if not indoors else 0.5)
	env.fog_sky_affect = clampf(float(cur["fog"]) * 0.9, 0.0, 0.92)
	env.fog_aerial_perspective = 0.35
	env.glow_intensity = lerpf(1.05, 0.55, day)
	env.adjustment_saturation = lerpf(1.16, 0.96, smoothstep(0.5, 1.0, cloud) * day)
	world.face_light.light_energy = 0.16 + day * 0.34 * lerpf(1.0, 0.75, cloud)
	CityMats.set_all("night", snappedf(night, 0.01))
	CityMats.set_all("wet", snappedf(float(cur["wet"]), 0.01))
	CityMats.set_all("wind", snappedf(float(cur["wind"]), 0.01))
	_rain_step()

func night_or(m: float) -> float:
	return maxf(night, m)

func _rain_step() -> void:
	var r: float = cur["rain"]
	var on := r > 0.05 and not indoors
	_rain.emitting = on
	_splash.emitting = on
	_rain.visible = on
	_splash.visible = on
	if on:
		var cam := get_viewport().get_camera_3d()
		var eye := cam.global_position if cam != null else world.player.global_position
		_rain.global_position = Vector3(eye.x, eye.y + 11.0, eye.z)
		_splash.global_position = Vector3(eye.x, 0.09, eye.z)
		_rain.amount_ratio = clampf(r, 0.1, 1.0)
		_splash.amount_ratio = clampf(r, 0.1, 1.0)
	_loop(_snd, r * (0.35 if indoors else 1.0) * 0.5)
	_loop(_night_snd, night * (1.0 - r) * (0.0 if indoors else 0.12))

func _loop(p: AudioStreamPlayer, vol: float) -> void:
	if vol < 0.01:
		if p.playing:
			p.stop()
		return
	p.volume_db = linear_to_db(vol)
	if not p.playing:
		p.play()

func _lightning(delta: float) -> void:
	_flash = move_toward(_flash, 0.0, delta * 3.5)
	if _bolt != null and _flash < 0.35:
		_bolt.queue_free()
		_bolt = null
	if kind != "storm" or float(cur["rain"]) < 0.7:
		return
	_next_bolt -= delta
	if _next_bolt > 0.0:
		return
	_next_bolt = randf_range(7.0, 22.0)
	strike()

## A bolt over the sea, light first, thunder a moment later.
func strike() -> void:
	_flash = 1.0
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var p := Vector3.ZERO
	while p.y > -150.0:
		var q := p + Vector3(randf_range(-9, 9), randf_range(-16, -8), 0)
		var w := Vector3(0.9, 0, 0)
		for v in [p - w, p + w, q + w, p - w, q + w, q - w]:
			st.add_vertex(v)
		p = q
	_bolt = MeshInstance3D.new()
	_bolt.mesh = st.commit()
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	m.albedo_color = Color(0.9, 0.93, 1.0)
	m.disable_fog = true
	_bolt.material_override = m
	add_child(_bolt)
	var a := world.player.rotation.y + PI + randf_range(-0.7, 0.7)
	_bolt.global_position = world.player.global_position + Vector3(sin(a) * 260, 150, cos(a) * 260)
	_bolt.rotation.y = a
	get_tree().create_timer(randf_range(0.4, 1.6)).timeout.connect(func() -> void:
		if is_inside_tree():
			Sfx.play(self, "thunder", randf_range(0.75, 1.1)))
