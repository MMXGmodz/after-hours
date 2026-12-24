class_name HomeItems
extends Node
## Everything placed furniture does once it stands in your place: lamps, TVs,
## signs, clocks, growing plants, goods on shelves, stations, bed, toilet,
## bin and safe. Placement owns the nodes, this node keeps them alive.

var world: World
var live: Dictionary = {}     # key -> {"it", "fid", "fd", "model", "state"}
var _slow := 0.0
var _t := 0.0

func build(p_world: World) -> void:
	world = p_world
	Game.session.grow.changed.connect(func(key: String) -> void:
		if live.has(key):
			_show_plant(key))

func forget(key: String) -> void:
	live.erase(key)

func hook(it: Interactable, key: String, fid: String, fd: Dictionary) -> void:
	var model := it.get_node_or_null("Model") as Node3D
	live[key] = {"it": it, "fid": fid, "fd": fd, "model": model, "state": ""}
	var s := Game.session
	var nm := Loc.t(String(fd.get("name_key", fid)))
	if String(fd.get("layer", "")) == "ceiling":
		_stretch_wires(model, it.global_position)
	if fd.has("app"):
		it.prompt_key = "prompt.laptop"
		it.action_cb = func(_p: Node) -> void: world.ui.open_laptop()
	if fd.has("storage"):
		it.prompt_key = "prompt.open"
		it.action_cb = func(_p: Node) -> void:
			var st: Dictionary = s.storages.get(key, {})
			if not st.is_empty():
				world.ui.open_container(st["inv"], nm)
	if fd.has("station"):
		it.prompt_key = "prompt.use_station"
		it.action_cb = func(_p: Node) -> void:
			if s.stations.has(key):
				world.ui.open_station(s.stations[key])
	if fd.has("grow"):
		var crop := model.get_node_or_null("Crop") as Node3D
		if crop != null:
			crop.visible = false
		it.prompt_key = "prompt.grow"
		it.action_cb = func(_p: Node) -> void: use_plant(key)
		_show_plant(key)
	match String(fd.get("act", "")):
		"lamp", "tv", "sign":
			it.prompt_key = "prompt.act_" + String(fd["act"])
			it.action_cb = func(_p: Node) -> void:
				var r := s.toggle_furniture(key)
				if r["ok"]:
					Sfx.play(self, "click")
					_show_state(key)
			_show_state(key)
		"clock":
			it.prompt_key = "prompt.clock"
		"sleep":
			it.prompt_key = "prompt.sleep"
			it.action_cb = func(_p: Node) -> void: world._sleep()
		"toilet":
			it.prompt_key = "prompt.toilet"
			it.action_cb = func(_p: Node) -> void: _flush(it, fid)
		"bin":
			it.prompt_key = "prompt.bin"
			it.action_cb = func(_p: Node) -> void:
				var r := s.recycle_litter()
				Sfx.play(self, "cash" if r["ok"] else "error")
				s.toast.emit(Loc.t("toast.bin", {"n": int(r["count"]), "paid": int(r["paid"])}) if r["ok"] else Loc.t(String(r["err"])))
		"safe":
			it.prompt_key = "prompt.safe"
			it.action_cb = func(_p: Node) -> void: world.ui.open_safe()
	_tick(key)

## Lamp cables reach up to the ceiling of the room they hang in.
func _stretch_wires(model: Node3D, at: Vector3) -> void:
	var top := Layout.ceiling(Layout.area_at(at.x, at.z)) - at.y
	for n in ["WireL", "WireR"]:
		var w := model.get_node_or_null(n) as MeshInstance3D
		if w == null:
			continue
		var y0 := w.position.y - 0.12
		var l := maxf(0.05, top - y0)
		w.scale.y = l / 0.24
		w.position.y = y0 + l / 2.0

# ------------------------------------------------------------------ lamps, TV, signs
func _show_state(key: String) -> void:
	var e: Dictionary = live[key]
	var f: Dictionary = Game.session.furniture.get(key, {})
	var model: Node3D = e["model"]
	match String((e["fd"] as Dictionary).get("act", "")):
		"lamp":
			switch_lamp(model, bool(f.get("on", true)))
		"tv":
			var sc := model.get_node_or_null("Screen") as Node3D
			if sc != null:
				GearModels.screen(sc, int(f.get("mode", 1)))
		"sign":
			var l := model.get_node_or_null("Text") as Label3D
			if l != null:
				GearModels.sign_words(l, int(f.get("mode", 0)))

## Lights off also means: glowing parts go dull.
static func switch_lamp(model: Node3D, on: bool) -> void:
	for l in model.find_children("*", "Light3D", true, false):
		(l as Light3D).visible = on
	for m: MeshInstance3D in model.find_children("*", "MeshInstance3D", true, false):
		if m.has_meta("lit"):
			if on:
				m.material_override = m.get_meta("lit")
		var mat := m.material_override as StandardMaterial3D
		if mat == null or not mat.emission_enabled or mat.emission_energy_multiplier < 0.6:
			continue
		if not on:
			m.set_meta("lit", mat)
			m.material_override = Geo.mat(mat.albedo_color.darkened(0.45), 0.0, 0.5)

# ------------------------------------------------------------------ plants
func use_plant(key: String) -> void:
	var s := Game.session
	if s.grow.is_ripe(key):
		harvest(key)
		return
	var st := s.player_inv.get_slot(world.player.hotbar_index)
	if st != null and s.grow.job_of(st.id) != "":
		work(key, st.id)
		return
	world.ui.open_grow(key)

func work(key: String, item_id: String) -> Dictionary:
	var s := Game.session
	var r := s.grow.use_item(key, item_id)
	if not r["ok"]:
		Sfx.play(self, "error")
		s.toast.emit(Loc.t(String(r["err"])))
		return r
	Sfx.play(self, {"soil": "crunch", "seed": "pluck", "boost": "done"}.get(String(r["job"]), "spray" if item_id == "spray_bottle" else "bubble"))
	if String(r["job"]) == "water":
		_splash(key)
	s.toast.emit(Loc.t("toast.grow_" + String(r["job"]), {"name": Game.db.item_name(item_id)}))
	return r

func harvest(key: String) -> Dictionary:
	var s := Game.session
	var r := s.grow.harvest(key)
	if r["ok"]:
		Sfx.play(self, "done")
		s.toast.emit(Loc.t("toast.grow_harvest", {"n": int(r["qty"]), "name": Game.db.item_name(String(r["id"])), "q": int(r["quality"])}))
	else:
		Sfx.play(self, "error")
		s.toast.emit(Loc.t(String(r["err"])))
	return r

func _splash(key: String) -> void:
	var it: Node3D = live[key]["it"]
	world.hand_use.puff_at(it.global_position + Vector3(0, 1.0, 0), Vector3(0, -0.6, 0), Color(0.6, 0.85, 1.0, 0.3), 14, 1.0)

## Pots with soil and the plant as it is right now.
func _show_plant(key: String) -> void:
	var e: Dictionary = live[key]
	var model: Node3D = e["model"]
	var show := model.get_node_or_null("Show") as Node3D
	if show == null:
		return
	draw_plant(show, Game.session.grow.plant(key), String(e["fid"]))
	_grow_prompt(key)

static func draw_plant(show: Node3D, p: Dictionary, fid: String) -> void:
	for c in show.get_children():
		show.remove_child(c)
		c.queue_free()
	var soil := String(p.get("soil", ""))
	var tent := fid == "grow_tent"
	var dark: Color = {"soil_long": Color(0.17, 0.12, 0.08), "soil_xl": Color(0.09, 0.07, 0.06)}.get(soil, Color(0.26, 0.17, 0.1))
	if float(p.get("water", 0.0)) < 0.2:
		dark = dark.lightened(0.22)
	var seed := String(p.get("seed", ""))
	var out: Dictionary = Game.db.item(seed).get("seed", {}) if seed != "" else {}
	var g := float(p.get("growth", 0.0))
	for at: Vector3 in show.get_meta("spots", []):
		if tent:
			GearModels.pot(show, at, 0.16, 0.24, dark, soil != "")
		elif soil != "":
			GearModels._c(show, 0.125, 0.012, at + Vector3(0, -0.008, 0), dark)
		if not out.is_empty():
			GearModels.plant(show, at + Vector3(0, 0.22 if tent else 0.0, 0), g, Color(String(out.get("color", "#6aa84f"))), 1.02 if tent else 0.8, seed == "seed_coca")

func grow_state(key: String) -> String:
	var s := Game.session
	var p := s.grow.plant(key)
	if String(p.get("soil", "")) == "":
		return Loc.t("grow.st_empty")
	if String(p.get("seed", "")) == "":
		return Loc.t("grow.st_soil", {"n": int(p["uses"])})
	var nm := Game.db.item_name(String(s.grow.seed_def(String(p["seed"]))["out"]))
	if s.grow.is_ripe(key):
		return Loc.t("grow.st_ripe", {"name": nm, "n": s.grow.yield_of(key)})
	return Loc.t("grow.st_dry" if float(p["water"]) <= 0.0 else "grow.st_grow", {"name": nm, "p": int(float(p["growth"]) * 100.0), "w": int(float(p["water"]) * 100.0)})

func _grow_prompt(key: String) -> void:
	(live[key]["it"] as Interactable).prompt_args = {"state": grow_state(key)}

# ------------------------------------------------------------------ small acts
func _flush(it: Node3D, fid: String) -> void:
	Sfx.play(self, "bubble", 0.6)
	Sfx.play(self, "spray", 0.5)
	if randf() < 0.35:
		Sfx.play(self, "toot", randf_range(0.8, 1.2))
	if fid == "toilet_gold":
		world.hand_use.puff_at(it.global_position + Vector3(0, 0.6, 0), Vector3(0, 0.5, 0), Color(1.0, 0.85, 0.35, 0.4), 14, 1.4)
	Game.session.toast.emit(Loc.t("toast.flush_gold" if fid == "toilet_gold" else "toast.flush"))

# ------------------------------------------------------------------ ticking
func _process(delta: float) -> void:
	if world == null or world.player == null or Game.session == null:
		return
	_t += delta
	for key in live:
		if String(live[key]["fid"]) == "clock_grand":
			var p := (live[key]["model"] as Node3D).get_node_or_null("Pendulum") as Node3D
			if p != null:
				p.rotation.z = sin(_t * PI) * 0.16
	_slow += delta
	if _slow < 0.6:
		return
	_slow = 0.0
	var pp := world.player.global_position
	for key: String in live:
		if (live[key]["it"] as Node3D).global_position.distance_squared_to(pp) < 900.0:
			_tick(key)

func _tick(key: String) -> void:
	var s := Game.session
	var e: Dictionary = live[key]
	var fd: Dictionary = e["fd"]
	var it: Interactable = e["it"]
	var model: Node3D = e["model"]
	if fd.has("grow"):
		_grow_prompt(key)
	if fd.has("station") and s.stations.has(key):
		_tick_station(key, s.stations[key])
	elif fd.has("storage") and s.storages.has(key):
		_tick_goods(e, s.storages[key]["inv"])
	match String(fd.get("act", "")):
		"clock":
			var m := s.clock.minute_of_day()
			it.prompt_args = {"time": s._fmt_time(m)}
			for h in [["HandH", (m % 720) / 720.0], ["HandM", (m % 60) / 60.0]]:
				var n := model.find_child(String(h[0]), true, false) as Node3D
				if n != null:
					n.rotation.z = TAU * float(h[1])
		"safe":
			it.prompt_args = {"cash": s.safe_cash}
		"bin":
			it.prompt_args = {"n": s.player_inv.count("litter")}

## Goods on open shelves and in glass cabinets, one model per stack.
func _tick_goods(e: Dictionary, inv: Inventory) -> void:
	var show := (e["model"] as Node3D).get_node_or_null("Show") as Node3D
	if show == null:
		return
	var ids: Array = []
	for i in inv.size():
		var st := inv.get_slot(i)
		if st != null:
			ids.append(st.id)
	var state := ",".join(ids)
	if state == String(e["state"]):
		return
	e["state"] = state
	for c in show.get_children():
		show.remove_child(c)
		c.queue_free()
	var spots: Array = show.get_meta("spots", [])
	for i in mini(ids.size(), spots.size()):
		var m := ItemModels.build(show, String(ids[i]))
		m.position = spots[i]
		m.rotation.y = PI
		m.scale = Vector3.ONE * float(show.get_meta("scale", 0.9))

func _tick_station(key: String, st: Station) -> void:
	var e: Dictionary = live[key]
	var it: Interactable = e["it"]
	var nm := Loc.t(String((e["fd"] as Dictionary)["name_key"]))
	it.prompt_args = {"name": nm + (" (%d %%)" % int(st.progress() * 100.0) if st.is_busy() else "")}
	if st.is_busy() and st.kind() in ["chem", "oven", "cauldron", "mix"] and randf() < 0.35:
		var col: Color = {"cauldron": Color(0.8, 0.95, 0.6, 0.3), "oven": Color(1.0, 0.75, 0.5, 0.2)}.get(st.kind(), Color(0.8, 0.9, 1.0, 0.25))
		world.hand_use.puff_at(it.global_position + Vector3(0, FurnitureModels.height(String(e["fid"])), 0), Vector3(0, 0.4, 0), col, 8, 1.8)
	var show := (e["model"] as Node3D).get_node_or_null("Show") as Node3D
	if show == null:
		return
	var n := 0
	for i in st.output.size():
		if st.output.get_slot(i) != null:
			n += st.output.get_slot(i).qty
	var state := "%s|%d|%d" % [st.job.get("recipe", ""), int(st.progress() * 12.0) if st.is_busy() else -1, n]
	if state == String(e["state"]):
		return
	e["state"] = state
	for c in show.get_children():
		show.remove_child(c)
		c.queue_free()
	if st.kind() == "rack":
		Barn._show_rack(show, st)
	elif st.kind() == "bed":
		var grown := st.progress() if st.is_busy() else (1.0 if n > 0 else 0.0)
		if grown <= 0.0:
			return
		var rng := RandomNumberGenerator.new()
		rng.seed = hash(key)
		var many := 6 + int(grown * 20.0) if st.is_busy() else mini(26, n)
		for i in many:
			BarnModels.mushroom(show, Vector3(rng.randf_range(-0.68, 0.68), 0.8, rng.randf_range(-0.42, 0.42)), (0.06 + rng.randf() * 0.1) * clampf(grown * 1.3, 0.15, 1.0) * 1.6, BarnModels.CAP.lerp(Color(0.95, 0.8, 0.5), rng.randf() * 0.3), rng.randf_range(-0.2, 0.2))
