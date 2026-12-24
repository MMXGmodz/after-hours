extends Node3D
## Renders cars, furniture and items on a plain stage.
## Usage: godot --path . res://tools/model_shots.tscn -- --out=DIR

func _ready() -> void:
	var out := "/tmp/model_shots"
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--out="):
			out = a.substr(6)
	var we := WorldEnvironment.new()
	var e := Environment.new()
	var sky := Sky.new()
	sky.sky_material = ProceduralSkyMaterial.new()
	e.background_mode = Environment.BG_SKY
	e.sky = sky
	e.ambient_light_energy = 0.8
	e.tonemap_mode = Environment.TONE_MAPPER_ACES
	e.tonemap_white = 6.0
	e.ssao_enabled = true
	we.environment = e
	add_child(we)
	var sun := DirectionalLight3D.new()
	sun.rotation = Vector3(-0.8, 0.6, 0)
	sun.light_energy = 1.6
	sun.shadow_enabled = true
	add_child(sun)
	Geo.box(self, Vector3(140, 0.1, 140), Vector3(0, -0.05, 0), Color(0.5, 0.5, 0.52), false, 0.0, "concrete")
	var cam := Camera3D.new()
	cam.fov = 35
	add_child(cam)
	get_tree().root.size = Vector2i(1600, 900)
	if OS.get_environment("AH_PART") == "gear":
		await _gear(cam, out)
		get_tree().quit()
		return
	var ids: Array = Game.db.cars.keys()
	for i in ids.size():
		var h := Node3D.new()
		h.position = Vector3((i % 3 - 1) * 4.0, 0, (i / 3) * -16.0)
		h.rotation.y = PI - 0.7
		add_child(h)
		CarModels.build(h, ids[i], 0)
	var pc := PoliceCar.new()
	add_child(pc)
	pc.build()
	pc.position = Vector3(0, 0, -48)
	pc.rotation.y = PI - 0.7
	for r in 4:
		var z := r * -16.0 if r < 3 else -48.0
		cam.position = Vector3(0, 2.6, z + 9.5 if r < 3 else z + 8.0)
		cam.look_at(Vector3(0, 0.7, z))
		await _snap(out + "/car_%d.png" % r)
	var fids: Array = Game.db.furniture.keys()
	for i in fids.size() + 1:
		var h := Node3D.new()
		h.position = Vector3(30 + (i % 7 - 3) * 2.2, 0, (i / 7) * -12.0)
		h.rotation.y = PI - 0.4
		add_child(h)
		if i < fids.size():
			FurnitureModels.build(h, fids[i])
		else:
			FurnitureModels.bed(h, Vector2(2.0, 1.2), Color(0.24, 0.32, 0.52))
	for r in ceili((fids.size() + 1) / 7.0):
		cam.position = Vector3(30, 2.8, r * -12.0 + 8.0)
		cam.look_at(Vector3(30, 0.8, r * -12.0))
		await _snap(out + "/fur_%d.png" % r)
	var its: Array = Game.db.items.keys()
	for i in its.size():
		var h := Node3D.new()
		h.position = Vector3(-30 + (i % 14 - 6.5) * 0.52, 3.0 - (i / 14) % 6 * 0.55, -20.0 * (i / 84))
		h.rotation.y = -0.5
		add_child(h)
		ItemModels.build(h, its[i])
	for r in ceili(its.size() / 84.0):
		cam.fov = 30
		cam.position = Vector3(-30, 2.6, r * -20.0 + 6.9)
		cam.look_at(Vector3(-30, 1.75, r * -20.0))
		await _snap(out + "/item_%d.png" % r)
	get_tree().quit()

## Only grow gear, stations, wall pieces and the items that came with them.
func _gear(cam: Camera3D, out: String) -> void:
	var fids: Array = Game.db.furniture.keys().slice(18) + ["grow_tent", "tv_stand"]
	for i in fids.size():
		var h := Node3D.new()
		var ly := String(Game.db.furniture[fids[i]].get("layer", "floor"))
		h.position = Vector3(30 + (i % 6 - 2.5) * 2.5, 0.9 if ly in ["wall", "ceiling"] else 0.0, (i / 6) * -14.0)
		h.rotation.y = PI - 0.35
		add_child(h)
		FurnitureModels.build(h, fids[i])
	for r in ceili(fids.size() / 6.0):
		cam.position = Vector3(30, 3.0, r * -14.0 + 11.0)
		cam.look_at(Vector3(30, 0.75, r * -14.0))
		await _snap(out + "/gear_%d.png" % r)
	var its: Array = Game.db.items.keys().filter(func(id: String) -> bool: return Game.db.items.keys().find(id) >= Game.db.items.keys().find("soil"))
	its.append("bmx")
	for i in its.size():
		var h := Node3D.new()
		h.position = Vector3(-30 + (i % 8 - 3.5) * 0.52, 3.0 - (i / 8) % 4 * 0.55, -20.0 * (i / 32))
		h.rotation.y = -0.5
		add_child(h)
		ItemModels.build(h, its[i])
	for r in ceili(its.size() / 32.0):
		cam.fov = 30
		cam.position = Vector3(-30, 2.7, r * -20.0 + 4.6)
		cam.look_at(Vector3(-30, 2.3, r * -20.0))
		await _snap(out + "/new_item_%d.png" % r)

func _snap(path: String) -> void:
	for f in 4:
		await get_tree().process_frame
	await RenderingServer.frame_post_draw
	get_tree().root.get_texture().get_image().save_png(path)
