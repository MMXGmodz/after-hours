extends Node
## Entry scene: main menu with profiles; swaps in the World when a game starts.
## Command line: --smoke-run=N runs the world N seconds headless and quits (CI).
##               --screenshot=path.png saves a frame after loading.

var menu: CanvasLayer
var world: World
var smoke_seconds: float = -1.0
var screenshot_path: String = ""
var shots_dir: String = ""
var _t: float = 0.0

func _ready() -> void:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--smoke-run="):
			smoke_seconds = float(a.split("=")[1])
		elif a.begins_with("--screenshot="):
			screenshot_path = a.split("=")[1]
		elif a.begins_with("--shots="):
			shots_dir = a.split("=")[1]
	if shots_dir != "":
		_run_shots()
		return
	if "--e2e" in OS.get_cmdline_user_args():
		_run_e2e()
		return
	if smoke_seconds > 0.0 or screenshot_path != "":
		var prof := "ci_smoke"
		Game.new_session(prof, 4242)
		_start_world()
		return
	show_menu()

func _process(delta: float) -> void:
	if smoke_seconds > 0.0 or screenshot_path != "":
		_t += delta
		if screenshot_path != "" and _t > 2.0:
			var img := get_viewport().get_texture().get_image()
			img.save_png(screenshot_path)
			print("screenshot saved ", screenshot_path)
			screenshot_path = ""
			if smoke_seconds <= 0.0:
				get_tree().quit()
		if smoke_seconds > 0.0 and _t > smoke_seconds:
			print("SMOKE RUN OK t=%s cash=%d" % [Game.session.clock.time_string(), Game.session.wallet.cash])
			get_tree().quit()

func show_menu() -> void:
	if world != null:
		world.queue_free()
		world = null
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	menu = CanvasLayer.new()
	add_child(menu)
	var bg := ColorRect.new()
	bg.color = Color(0.02, 0.02, 0.05)
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	menu.add_child(bg)
	var c := UIKit.center(bg)
	var p := UIKit.panel(c, Vector2(620, 520))
	var v := UIKit.vbox(p, 12)
	var t := UIKit.label(v, "AFTER HOURS", 64, UIKit.ACCENT)
	t.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	var st := UIKit.label(v, Loc.t("menu.subtitle"), 18, UIKit.ACCENT2, 600)
	st.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	var profiles := SaveSystem.list_profiles()
	profiles.erase("ci_smoke")
	if not profiles.is_empty():
		UIKit.label(v, Loc.t("menu.continue"), 18, UIKit.DIM)
		for prof in profiles:
			var pr: String = prof
			var row := UIKit.hbox(v)
			var b := UIKit.button(row, "▶ " + pr, func() -> void: load_profile(pr), 360)
			b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			UIKit.button(row, Loc.t("menu.delete"), func() -> void:
				SaveSystem.delete_profile(pr)
				_rebuild_menu())
	UIKit.label(v, Loc.t("menu.new_profile"), 18, UIKit.DIM)
	var row2 := UIKit.hbox(v)
	var name_edit := LineEdit.new()
	name_edit.text = "player%d" % (profiles.size() + 1)
	name_edit.custom_minimum_size.x = 300
	name_edit.theme = UIKit.theme()
	row2.add_child(name_edit)
	UIKit.button(row2, Loc.t("menu.new_game"), func() -> void:
		var n := name_edit.text.strip_edges()
		if n == "":
			n = "player1"
		_new_game(n))
	UIKit.button(v, Loc.t("pause.options"), _open_options)
	UIKit.button(v, Loc.t("pause.quit"), func() -> void: get_tree().quit())
	UIKit.label(v, Loc.t("menu.controls"), 14, UIKit.DIM, 600)
	UIKit.focus_first(v)

func _rebuild_menu() -> void:
	menu.queue_free()
	show_menu()

func _open_options() -> void:
	var o := OptionsPanel.new()
	menu.add_child(o)
	o.setup()
	o.closed.connect(func() -> void:
		o.queue_free()
		_rebuild_menu())

func _new_game(prof: String) -> void:
	Game.new_session(prof)
	_start_world()

func load_profile(prof: String) -> void:
	if world != null:
		world.queue_free()
		world = null
	get_tree().paused = false
	if not Game.load_session(prof):
		show_menu()
		return
	_start_world()

func _start_world() -> void:
	if menu != null:
		menu.queue_free()
		menu = null
	world = World.new()
	add_child(world)
	world.exit_to_menu.connect(func() -> void: call_deferred("show_menu"))

## Scripted visual tour used for review screenshots (not part of normal play).
func _run_shots() -> void:
	Game.new_session("ci_shots", 777)
	_start_world()
	var s := Game.session
	var p := world.player
	await _wait(1.5)
	await _shot("01_room")
	p.global_position = Vector3(-18, 0.1, -3)
	p.rotation.y = -PI / 2
	await _wait(0.5)
	await _shot("02_street_day")
	world.ui.open_shop("kessler")
	await _shot("03_shop")
	world.ui.current.close()
	s.buy("glowspore", 2)
	s.buy("resin", 1)
	s.buy("vial", 4)
	s.transfer(s.player_inv, 0, s.stations["room_vat"].input)
	s.transfer(s.player_inv, 1, s.stations["room_vat"].input)
	world.ui.open_station(s.stations["room_vat"])
	await _shot("04_station")
	(world.ui.current as StationPanel)._on_start()
	await _wait(0.4)
	await _shot("05_minigame")
	world.ui.current.close()
	s.station_start("room_vat", "mix_lumen", 15)
	s.advance_minutes(61)
	s.collect_output("room_vat")
	world.ui.open_phone()
	await _shot("06_phone")
	world.ui.current.close()
	s.advance_minutes(13 * 60)
	p.global_position = Vector3(-10, 0.1, 3)
	p.rotation.y = PI / 2 + 0.3
	await _wait(1.0)
	await _shot("07_street_night")
	world.ui.open_pause()
	await _shot("08_pause")
	get_tree().paused = false
	get_tree().quit()

func _wait(sec: float) -> void:
	await get_tree().create_timer(sec, true, false, true).timeout

func _shot(name: String) -> void:
	await _wait(0.6)
	var img := get_viewport().get_texture().get_image()
	img.save_png(shots_dir.path_join(name + ".png"))
	print("shot ", name)

## In-engine end-to-end check of the M1 loop through real world nodes
## (shop counter, stations, NPC walking to the spot, delivery by interaction,
## upgrade, save, reload via the main scene). Exit code 0 = pass.
func _run_e2e() -> void:
	var fails: Array = []
	Game.new_session("ci_e2e", 31337)
	_start_world()
	await _wait(0.3)
	var s := Game.session
	# physically walk out of the room through the door (collision check)
	world.player.global_position = World.ROOM + Vector3(0, 0.1, 0)
	world.player.rotation.y = PI  # face south (+z)
	Input.action_press("move_forward")
	await _wait(2.5)
	Input.action_release("move_forward")
	if world.player.global_position.z < -7.0:
		fails.append("could not walk out of the room: %s" % str(world.player.global_position))
	world.player.rotation.y = -PI / 2  # face east, walk along the sidewalk
	Input.action_press("move_forward")
	await _wait(2.0)
	Input.action_release("move_forward")
	if world.player.global_position.x < -12.0:
		fails.append("blocked on the street: %s" % str(world.player.global_position))
	s.clock.minutes_per_second = 30.0  # fast-forward walking/production time
	# buy through the shop panel
	world.ui.open_shop("kessler")
	var shop := world.ui.current as ShopPanel
	shop._buy("glowspore", 2)
	shop._buy("resin", 1)
	shop._buy("vial", 4)
	shop.close()
	if s.current_quest().get("id", "") != "tut_mix":
		fails.append("buy quest")
	# load vat through the station panel grid
	world.ui.open_station(s.stations["room_vat"])
	var sp := world.ui.current as StationPanel
	for i in s.player_inv.size():
		var st := s.player_inv.get_slot(i)
		if st != null and st.id != "vial":
			s.transfer(s.player_inv, i, sp.station.input)
	sp._begin("mix_lumen", 12)
	sp.close()
	await _wait(3.0)
	if s.collect_output("room_vat") != 4:
		fails.append("vat output")
	world.ui.open_station(s.stations["room_bench"])
	sp = world.ui.current as StationPanel
	for i in s.player_inv.size():
		var st := s.player_inv.get_slot(i)
		if st != null:
			s.transfer(s.player_inv, i, sp.station.input)
	sp._begin("bottle_lumen", 0)
	sp.close()
	await _wait(1.5)
	s.collect_output("room_bench")
	if s.player_inv.count("lumen_vial") != 4:
		fails.append("bottling: %d vials" % s.player_inv.count("lumen_vial"))
	var offers := s.open_deals()
	if offers.size() != 1:
		fails.append("otto offer missing")
	else:
		var x: Deal = offers[0]
		s.accept_deal(x.id)
		var npc: CustomerNPC = world.npcs["otto"]
		world.player.global_position = npc.spot_pos + Vector3(0, 0.1, -1.5)
		var waited := 0.0
		while not npc.at_spot() and waited < 20.0:
			await _wait(0.25)
			waited += 0.25
		await _wait(0.5)
		var cash := s.wallet.cash
		npc.interact(world.player)
		if s.wallet.cash <= cash:
			fails.append("delivery via NPC failed (npc at spot: %s)" % npc.at_spot())
	s.wallet.earn(300, "debug", "e2e")
	s.add_xp(200)
	while not s.shop_open():
		s.advance_minutes(30)
	world.ui.open_shop("kessler")
	(world.ui.current as ShopPanel)._buy_equipment("vat_pro")
	world.ui.current.close()
	if s.stations["room_vat"].type_id != "vat_pro":
		fails.append("upgrade")
	var cash_before := s.wallet.cash
	Game.save_game()
	load_profile("ci_e2e")
	await _wait(0.5)
	if Game.session.wallet.cash != cash_before or Game.session.stations["room_vat"].type_id != "vat_pro":
		fails.append("reload")
	SaveSystem.delete_profile("ci_e2e")
	if fails.is_empty():
		print("E2E OK")
		get_tree().quit(0)
	else:
		print("E2E FAIL: ", fails)
		get_tree().quit(1)
