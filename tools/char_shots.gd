extends Node3D
## Renders a line-up of procedural characters (full body + face close-ups).
## Usage: godot --path . --rendering-driver opengl3 res://tools/char_shots.tscn -- --out=DIR

func _ready() -> void:
	var out := "/tmp/char_shots"
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--out="):
			out = a.substr(6)
	var root3 := Node3D.new()
	add_child(root3)
	var env := WorldEnvironment.new()
	var e := Environment.new()
	e.background_mode = Environment.BG_COLOR
	e.background_color = Color(0.55, 0.62, 0.7)
	e.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	e.ambient_light_color = Color(0.75, 0.75, 0.8)
	e.ambient_light_energy = 0.6
	env.environment = e
	root3.add_child(env)
	var sun := DirectionalLight3D.new()
	sun.rotation = Vector3(-0.6, 0.45, 0)
	sun.light_energy = 1.1
	root3.add_child(sun)
	# our own cast: every customer, two rows, then face close-ups
	var ids: Array = Game.db.customers.keys()
	var per_row := ceili(ids.size() / 2.0)
	for i in ids.size():
		var holder := Node3D.new()
		holder.position = Vector3((i % per_row - (per_row - 1) / 2.0) * 0.85, 0, -30.0 * (i / per_row))
		holder.rotation.y = PI
		add_child(holder)
		Character.build(holder, Game.db.customers[ids[i]].get("look", {}))
	var cam := Camera3D.new()
	add_child(cam)
	get_tree().root.size = Vector2i(1600, 900)
	for row in 2:
		cam.fov = 40
		cam.position = Vector3(0, 1.15, 8.6 - 30.0 * row)
		cam.look_at(Vector3(0, 1.05, -30.0 * row))
		await _snap(out + "/row_%d.png" % row)
	for i in range(0, ids.size(), 3):
		var mid := Vector3((i % per_row - (per_row - 1) / 2.0) * 0.85 + 0.85, 0.95, -30.0 * (i / per_row))
		cam.fov = 40
		cam.position = mid + Vector3(0.9, 0.35, 2.9)
		cam.look_at(mid)
		await _snap(out + "/body_%02d.png" % i)
	for i in ids.size():
		var at := Vector3((i % per_row - (per_row - 1) / 2.0) * 0.85, 1.8 * float(Game.db.customers[ids[i]].get("look", {}).get("height", 1.75)) / 1.75, -30.0 * (i / per_row))
		cam.fov = 28
		cam.position = at + Vector3(0.2, 0.02, 1.35)
		cam.look_at(at)
		await _snap(out + "/face_%02d.png" % i)
	get_tree().quit()

func _snap(path: String) -> void:
	for f in 4:
		await get_tree().process_frame
	await RenderingServer.frame_post_draw
	get_tree().root.get_texture().get_image().save_png(path)
