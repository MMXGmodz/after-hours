extends Node3D
## Shows every mix effect that came with the 75-effect wave on a person.
## Usage: godot --path . --rendering-driver vulkan res://tools/effect_shots.tscn -- --out=DIR [--only=id,id]
## 15 effects per picture; --only also takes mixes like "halo+royal".
## With --check (works headless) it puts every effect on and takes it off again
## and reports "EFFECT CHECK OK" when nothing is left behind.

const COLS := 5
const ROWS := 3
var _cast: Array = []

func _ready() -> void:
	var out := "/tmp/effect_shots"
	var only := ""
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--out="):
			out = a.substr(6)
		elif a.begins_with("--only="):
			only = a.substr(7)
	if "--check" in OS.get_cmdline_user_args():
		_check()
		return
	DirAccess.make_dir_recursive_absolute(out)
	var env := WorldEnvironment.new()
	var e := Environment.new()
	e.background_mode = Environment.BG_COLOR
	e.background_color = Color(0.17, 0.18, 0.25)
	e.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	e.ambient_light_color = Color(0.75, 0.76, 0.85)
	e.ambient_light_energy = 0.55
	e.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	e.glow_enabled = true
	e.glow_intensity = 0.5
	env.environment = e
	add_child(env)
	var sun := DirectionalLight3D.new()
	sun.rotation = Vector3(-0.65, 0.5, 0)
	sun.light_energy = 1.15
	add_child(sun)
	var cam := Camera3D.new()
	add_child(cam)
	cam.projection = Camera3D.PROJECTION_ORTHOGONAL
	cam.size = 12.0
	cam.position = Vector3(0, 6.0, 20.0)
	cam.rotation.x = -0.06
	get_tree().root.size = Vector2i(1800, 1500)
	var ids: Array = []
	for c in Game.db.effect_changes.values():
		for to in (c as Dictionary).values():
			if not to in ids:
				ids.append(to)
	ids.sort_custom(func(a: String, b: String) -> bool: return Game.db.effects.keys().find(a) < Game.db.effects.keys().find(b))
	if only != "":
		ids = Array(only.split(","))
	for page in ceili(ids.size() / float(COLS * ROWS)):
		await _page(ids.slice(page * COLS * ROWS, (page + 1) * COLS * ROWS))
		get_tree().root.get_texture().get_image().save_png(out + "/effects_%d.png" % page)
	get_tree().quit()

func _page(ids: Array) -> void:
	for c in _cast:
		c.queue_free()
	_cast.clear()
	var looks: Array = Game.db.customers.values()
	for i in ids.size():
		var n := Node3D.new()
		n.position = Vector3((i % COLS - (COLS - 1) / 2.0) * 2.75, 8.1 - (i / COLS) * 3.95, 0)
		n.rotation.y = PI + 0.32
		add_child(n)
		_cast.append(n)
		Character.build(n, (looks[(i * 5 + 1) % looks.size()] as Dictionary)["look"])
		Character.show_effects(n, String(ids[i]), 600.0)
		var rig := n.get_node_or_null("EffectFX/Rig") as EffectRig
		if rig != null:
			rig._t = 2.0  # skip the slow start
		var fx: Dictionary = Game.db.effects.get(String(ids[i]), {})
		var l := Label3D.new()
		l.text = Effects.display(Game.db, String(ids[i]))
		l.modulate = Color(String(fx.get("color", "#ffffff")))
		l.font_size = 60
		l.outline_size = 14
		l.pixel_size = 0.0042
		l.position = n.position + Vector3(0, -0.22, 1.2)
		add_child(l)
		_cast.append(l)
	var t0 := Time.get_ticks_msec()
	while Time.get_ticks_msec() - t0 < 4500:
		await get_tree().process_frame
		for c in _cast:
			var b: Node3D = c.get_node_or_null("Body")
			if b != null:
				Character.animate(b, false, Time.get_ticks_msec() * 0.001)
	await RenderingServer.frame_post_draw

func _state(body: Node3D) -> Array:
	var out: Array = [body.transform]
	for n in body.find_children("*", "Node3D", true, false):
		out.append([n.transform, n.visible, (n as MeshInstance3D).material_override if n is MeshInstance3D else null, (n as MeshInstance3D).material_overlay if n is MeshInstance3D else null])
	return out

func _check() -> void:
	var bad: Array = []
	var all: Array = Game.db.effects.keys()
	all.append("cyclops+high_beams+weightless+turbo+carrot_top+makeover+big_ideas+monsoon")
	for e: String in all:
		for v: String in Game.db.effects.get(e, {}).get("visuals", []):
			if ":" in v and not EffectRig.handles(v):
				bad.append("%s: unknown look %s" % [e, v])
		var n := Node3D.new()
		add_child(n)
		var body := Character.build(n, {"hair_style": "cap", "glasses": true, "jacket": Color.RED})
		var before := _state(body)
		Character.show_effects(n, e, 60.0)
		var rig := n.get_node_or_null("EffectFX/Rig") as EffectRig
		if rig == null and Game.db.is_change_result(e):
			bad.append(e + ": nothing to see")
		if rig != null:
			for k in 5:
				rig._process(0.4)
		Character.clear_effects(n)
		await get_tree().process_frame
		var after := _state(body)
		if after.size() != before.size():
			bad.append("%s: %d parts left behind" % [e, after.size() - before.size()])
		else:
			for i in before.size():
				if str(before[i]) != str(after[i]):
					bad.append("%s: %s is now %s" % [e, before[i], after[i]])
					break
		n.queue_free()
	for b in bad:
		print("EFFECT CHECK FAIL ", b)
	if bad.is_empty():
		print("EFFECT CHECK OK, %d looks" % all.size())
	get_tree().quit(0 if bad.is_empty() else 1)
