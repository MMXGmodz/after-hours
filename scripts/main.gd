extends Node
## Entry scene: main menu with profiles; swaps in the World when a game starts.
## Command line: --smoke-run=N runs the world N seconds headless and quits (CI).
##               --screenshot=path.png saves a frame after loading.

var menu: CanvasLayer
var world: World
var smoke_seconds: float = -1.0
var screenshot_path: String = ""
var fly_cam: Camera3D
var shots_dir: String = ""
var barn_only := false
var casino_only := false
var police_only := false
var m3_only := false
var content_only := false
var roll_only := false
var pill_only := false
var city_only := false
var town_only := false
var look_only := false
var fx_only := false
var guns_only := false
var goods_only := false
var home_only := false
var street_only := false
var ui_only := false
var _t: float = 0.0

func _ready() -> void:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--smoke-run="):
			smoke_seconds = float(a.split("=")[1])
		elif a.begins_with("--screenshot="):
			screenshot_path = a.split("=")[1]
		elif a.begins_with("--shots="):
			shots_dir = a.split("=")[1]
		elif a.begins_with("--ui-shots="):
			shots_dir = a.split("=")[1]
			ui_only = true
		elif a.begins_with("--street-shots="):
			shots_dir = a.split("=")[1]
			street_only = true
		elif a.begins_with("--m3-shots="):
			shots_dir = a.split("=")[1]
			m3_only = true
		elif a.begins_with("--casino-shots="):
			shots_dir = a.substr(15)
			casino_only = true
		elif a.begins_with("--roll-shots="):
			shots_dir = a.split("=")[1]
			roll_only = true
		elif a.begins_with("--pill-shots="):
			shots_dir = a.split("=")[1]
			pill_only = true
		elif a.begins_with("--city-shots="):
			shots_dir = a.split("=")[1]
			city_only = true
		elif a.begins_with("--look-shots="):
			shots_dir = a.split("=")[1]
			look_only = true
		elif a.begins_with("--fx-shots="):
			shots_dir = a.split("=")[1]
			fx_only = true
		elif a.begins_with("--home-shots="):
			shots_dir = a.split("=")[1]
			home_only = true
		elif a.begins_with("--goods-shots="):
			shots_dir = a.split("=")[1]
			goods_only = true
		elif a.begins_with("--guns-shots="):
			shots_dir = a.split("=")[1]
			guns_only = true
		elif a.begins_with("--town-shots="):
			shots_dir = a.split("=")[1]
			town_only = true
		elif a.begins_with("--police-shots="):
			shots_dir = a.split("=")[1]
			police_only = true
		elif a.begins_with("--barn-shots="):
			shots_dir = a.split("=")[1]
			barn_only = true
		elif a.begins_with("--content-shots="):
			shots_dir = a.split("=")[1]
			content_only = true
	if shots_dir != "":
		Graphics.watch_fps = false
		if m3_only:
			_run_m3_shots()
		elif barn_only:
			_run_barn_shots()
		elif roll_only:
			_run_roll_shots()
		elif fx_only:
			_run_fx_shots()
		elif look_only:
			_run_look_shots()
		elif city_only:
			_run_city_shots()
		elif home_only:
			_run_home_shots()
		elif goods_only:
			_run_goods_shots()
		elif guns_only:
			_run_guns_shots()
		elif town_only:
			_run_town_shots()
		elif pill_only:
			_run_pill_shots()
		elif police_only:
			_run_police_shots()
		elif casino_only:
			_run_casino_shots()
		elif street_only:
			_run_street_shots()
		elif content_only:
			_run_content_shots()
		elif ui_only:
			_run_ui_shots()
		else:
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
	bg.add_child(MenuBackdrop.new())
	var side := MarginContainer.new()
	side.set_anchors_preset(Control.PRESET_LEFT_WIDE)
	for e in ["left", "top", "bottom"]:
		side.add_theme_constant_override("margin_" + e, 70 if e == "left" else 40)
	bg.add_child(side)
	var col := UIKit.vbox(side, 10)
	col.alignment = BoxContainer.ALIGNMENT_CENTER
	MenuBackdrop.neon(col, "AFTER HOURS", 92, UIKit.ACCENT)
	UIKit.label(col, Loc.t("menu.subtitle"), 20, UIKit.ACCENT2, 560)
	var p := UIKit.panel(col, Vector2(560, 0))
	var v := UIKit.vbox(p, 12)
	var profiles := SaveSystem.list_profiles()
	profiles = profiles.filter(func(n: String) -> bool: return not n.begins_with("ci_"))
	if not profiles.is_empty():
		UIKit.label(v, Loc.t("menu.continue"), 18, UIKit.DIM)
		var scroll := ScrollContainer.new()
		scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
		scroll.custom_minimum_size.y = minf(profiles.size() * 52.0, 208.0)
		v.add_child(scroll)
		var list := UIKit.vbox(scroll, 8)
		list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		for prof in profiles:
			var pr: String = prof
			var row := UIKit.hbox(list)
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
	p.rotation.y = 0.35
	await _wait(1.5)
	await _shot("01_room")
	p.rotation.y = PI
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
	world.ui.current.close()
	# --- M2 views
	s.add_xp(400)
	s.wallet.earn(800, "debug", "shots")
	s.advance_minutes(10 * 60)
	s.buy_equipment("desk_basic")
	var vat: Station = s.stations["room_vat"]
	vat.input.add("raw_lumen", 2, 60)
	vat.input.add("nightberry", 1)
	s.station_start("room_vat", "infuse_lumen", 0)
	s.advance_minutes(40)
	vat.input.add("static_dust", 1)
	vat.output.transfer_slot_to(0, vat.input)
	s.station_start("room_vat", "infuse_lumen", 0)
	s.advance_minutes(40)
	s.collect_output("room_vat")
	s.player_inv.add("nightberry", 2)
	s.player_inv.add("saltglass", 1)
	p.global_position = World.ROOM + Vector3(0.5, 0.1, -0.5)
	p.rotation.y = -PI * 0.75
	await _wait(0.5)
	await _shot("09_room_desk")
	world.ui.open_container(s.player_inv, "Inventar")
	await _shot("10_inventory_variants")
	world.ui.current.close()
	world.ui.open_phone()
	var ph := world.ui.current as PhonePanel
	for tab in [[4, "11_phone_map"], [5, "12_phone_recipes"], [6, "13_phone_supplier"], [3, "14_phone_tasks"]]:
		ph.open_app(tab[0])
		await _shot(tab[1])
	world.ui.current.close()
	p.global_position = Vector3(-38, 0.1, 4)
	p.rotation.y = PI * 0.8
	await _wait(1.5)
	await _shot("15_park_people")
	# close-ups of characters for the visual pass
	p.global_position = World.SHOP + Vector3(0, 0.1, 0.3)
	p.rotation.y = 0.0
	await _wait(0.4)
	await _shot("16_kessler")
	var lineup := ["otto", "juno", "sable", "pike", "ines", "wren"]
	for i in lineup.size():
		var n: CustomerNPC = world.npcs[lineup[i]]
		n.set_physics_process(false)
		n.visible = true
		n.global_position = Vector3(-6 + i * 1.2, 0, -6.5)
		n.rotation.y = PI
	p.global_position = Vector3(-3, 0.1, -2.2)
	p.rotation.y = 0.0
	await _wait(0.4)
	await _shot("17_lineup")
	var v2: Station = s.stations["room_vat"]
	v2.input.add("glowspore", 2)
	v2.input.add("resin", 1)
	s.station_start("room_vat", "mix_lumen", 10)
	p.global_position = World.ROOM + Vector3(-0.8, 0.1, 0.2)
	p.look_at(World.ROOM + Vector3(-3.0, 1.2, -2.4), Vector3.UP)
	p.rotation.x = 0.0
	p.rotation.z = 0.0
	s.clock.total_minutes = s.clock.day() * 1440 + 22 * 60
	await _wait(1.0)
	await _shot("18_vat_night")
	get_tree().paused = false
	get_tree().quit()

## Short tour of the menus only (UI pass): shop with cart, inventory with
## variant dots, station preview, phone contacts.
func _run_ui_shots() -> void:
	Game.new_session("ci_ui_shots", 778)
	_start_world()
	var s := Game.session
	s.add_xp(400)
	s.wallet.earn(600, "debug", "shots")
	s.advance_minutes(3 * 60)
	await _wait(2.5)
	# software rendering is slow: let the icon factory finish first
	var f := IconFactory.instance()
	var tries := 0
	while f != null and (not f._queue.is_empty() or f._busy != "") and tries < 200:
		await _wait(0.2)
		tries += 1
	world.ui.open_shop("kessler")
	var shop := world.ui.current as ShopPanel
	shop._add_to_cart("glowspore", 4)
	shop._add_to_cart("resin", 2)
	shop._add_to_cart("vial", 8)
	await _shot("ui_01_shop")
	shop.category = "additive"
	shop.refresh()
	await _shot("ui_02_shop_additives")
	shop._checkout()
	world.ui.current.close()
	s.player_inv.add("raw_lumen", 3, 70)
	s.player_inv.add("lumen_vial", 4, 80, "aurora+crisp")
	s.player_inv.add("lumen_vial", 2, 55, "violet")
	s.player_inv.add("nightberry", 3)
	world.ui.open_container(s.player_inv, "Inventar")
	await _shot("ui_03_inventory")
	world.ui.current.close()
	var vat: Station = s.stations["room_vat"]
	vat.input.add("raw_lumen", 2, 60)
	vat.input.add("static_dust", 1)
	world.ui.open_station(vat)
	await _shot("ui_04_station_preview")
	world.ui.current.close()
	s.customers["juno"].unlocked = true
	s.customers["juno"].trust = 0.6
	s.customers["otto"].trust = 0.8
	world.ui.open_phone()
	var ph := world.ui.current as PhonePanel
	ph.open_app(2)
	ph.graph.select("otto")
	await _shot("ui_05_phone_contacts")
	ph.graph.select("pike")
	await _shot("ui_05b_phone_locked")
	world.ui.current.close()
	await _wait(0.3)
	await _shot("ui_06_hud")
	get_tree().paused = false
	get_tree().quit()

## Tour of the content wave: workshop, hash line, bank, bag, staff,
## Pier Motors, riding and the car with its trunk.
func _run_content_shots() -> void:
	Game.new_session("ci_content_shots", 779)
	_start_world()
	var s := Game.session
	var p := world.player
	s.add_xp(900)
	s.wallet.earn(6000, "debug", "shots")
	while not s.shop_open():
		s.advance_minutes(30)
	await _wait(2.5)
	var f := IconFactory.instance()
	var tries := 0
	while f != null and (not f._queue.is_empty() or f._busy != "") and tries < 300:
		await _wait(0.2)
		tries += 1
	for r in [s.rent_property("garage"), s.buy_equipment("sieve_basic"), s.buy_equipment("freezer_basic"), s.buy_equipment("press_basic"), s.buy_equipment("bag_large")]:
		if not r["ok"]:
			print("content shots: ", r["err"])
	await _wait(0.5)
	p.global_position = Garage.CENTER + Vector3(0, 0.1, 3.4)
	p.rotation.y = 0.0
	p.head.rotation.x = -0.15
	await _wait(0.8)
	await _shot("c_01_workshop")
	var sieve: Station = s.stations["garage_sieve"]
	sieve.input.add("haze_herb", 4, 70)
	world.ui.open_station(sieve)
	await _shot("c_02_sieve")
	world.ui.current.close()
	s.player_inv.add("haze_sift", 3, 62)
	s.player_inv.add("frost_sift", 2, 84)
	s.player_inv.add("static_sift", 2, 92)
	s.player_inv.add("haze_mousse", 1, 98)
	s.player_inv.add("haze_block", 4, 40)
	s.player_inv.add("haze_oil", 3, 70, "amber")
	world.ui.open_bag()
	await _shot("c_03_bag_hash")
	world.ui.current.close()
	world.ui.open_bank()
	await _shot("c_04_bank")
	world.ui.current.close()
	s.hire("lena")
	s.assign("lena", "garage_sieve", "sift_haze", "garage_rack")
	s.advance_minutes(2)
	world.ui.open_phone()
	(world.ui.current as PhonePanel).open_app(8)
	await _shot("c_05_phone_staff")
	world.ui.current.close()
	p.global_position = Garage.CENTER + Vector3(-1.0, 0.1, 0.0)
	p.look_at(Garage.CENTER + Vector3(-3.0, 1.0, -3.0), Vector3.UP)
	p.rotation.x = 0.0
	p.rotation.z = 0.0
	await _wait(1.0)
	await _shot("c_06_worker_at_sieve")
	p.global_position = World.DEALER + Vector3(-1.5, 0.1, -5.0)
	p.look_at(World.DEALER + Vector3(0, 1.2, 0), Vector3.UP)
	p.rotation.x = 0.0
	p.rotation.z = 0.0
	p.head.rotation.x = 0.0
	await _wait(0.8)
	await _shot("c_07_pier_motors")
	world.ui.open_vehicles()
	await _shot("c_08_dealer_panel")
	for vid in ["skateboard", "escooter", "car"]:
		(world.ui.current as VehiclePanel)._buy(vid)
	await _shot("c_09_dealer_bought")
	world.ui.current.close()
	p.global_position = Vector3(20, 0.1, -2.0)
	p.rotation.y = -PI / 2
	p.toggle_ride()
	p.head.rotation.x = -0.55
	await _wait(1.0)
	await _shot("c_10_escooter")
	p.toggle_ride()
	p.head.rotation.x = 0.0
	(s.storages["car_trunk"]["inv"] as Inventory).add("haze_herb", 10, 60)
	(s.storages["car_trunk"]["inv"] as Inventory).add("frost_pack", 4)
	p.global_position = Vector3(39.5, 0.1, -1.5)
	p.look_at(Vector3(44, 0.5, -3.6), Vector3.UP)
	p.rotation.x = 0.0
	p.rotation.z = 0.0
	await _wait(0.8)
	await _shot("c_11_car_parked")
	for c in world.car_node.get_children():
		if c is Interactable:
			(c as Interactable).interact(p)
	await _shot("c_12_trunk")
	world.ui.current.close()
	world._enter_car()
	p.rotation.y = PI / 2
	await _wait(1.0)
	await _shot("c_13_driving")
	get_tree().paused = false
	get_tree().quit()

## Tour of vapes, street groups, parties, the deal window and the Wardens.
func _run_street_shots() -> void:
	Game.new_session("ci_street_shots", 780)
	_start_world()
	var s := Game.session
	var p := world.player
	s.add_xp(900)
	s.wallet.earn(4000, "debug", "shots")
	while not s.shop_open():
		s.advance_minutes(30)
	await _wait(2.5)
	var f := IconFactory.instance()
	var tries := 0
	while f != null and (not f._queue.is_empty() or f._busy != "") and tries < 300:
		await _wait(0.2)
		tries += 1
	s.buy_equipment("mixer_basic")
	var mx: Station = s.stations["room_mixer"]
	mx.input.add("vape_liquid", 2, 66, "berry")
	mx.input.add("aroma_menthol", 1)
	s.discovered["vape"] = ["berry", "mango", "frost_berry", "tropic"]
	p.global_position = World.ROOM + Vector3(0.6, 0.1, -0.6)
	p.look_at(World.ROOM + Vector3(2.3, 1.0, -2.9), Vector3.UP)
	p.rotation.x = 0.0
	p.rotation.z = 0.0
	await _wait(0.8)
	await _shot("s_01_mixer_room")
	world.ui.open_station(mx)
	await _shot("s_02_mixer_panel")
	world.ui.current.close()
	world.ui.open_phone()
	(world.ui.current as PhonePanel).open_app(5)
	await _shot("s_03_flavours")
	world.ui.current.close()
	# groups by day and evening
	s.clock.total_minutes = s.clock.day() * 1440 + 12 * 60
	await _wait(0.6)
	p.global_position = Vector3(-46.0, 0.1, 6.5)
	p.look_at(Vector3(-48.5, 1.0, 14.0), Vector3.UP)
	p.rotation.x = 0.0
	p.rotation.z = 0.0
	await _wait(1.2)
	await _shot("s_04_hippies_park")
	s.clock.total_minutes = s.clock.day() * 1440 + 18 * 60
	await _wait(0.6)
	p.global_position = Vector3(30.0, 0.1, 6.0)
	p.look_at(Vector3(25.5, 1.0, 9.0), Vector3.UP)
	p.rotation.x = 0.0
	p.rotation.z = 0.0
	await _wait(1.2)
	await _shot("s_05_bikers_pier")
	p.global_position = Vector3(-8.0, 0.1, 6.0)
	p.look_at(Vector3(-14.0, 1.0, 9.5), Vector3.UP)
	p.rotation.x = 0.0
	p.rotation.z = 0.0
	await _wait(1.2)
	await _shot("s_06_static_choir")
	# offer window to a biker
	var biker: GroupNPC = null
	for n in world.street_life.groups:
		if (n as GroupNPC).gid == "bikers":
			biker = n
			break
	s.player_inv.add("haze_block", 4, 72)
	s.player_inv.add("haze_wax", 2, 88, "ember")
	s.player_inv.add("vape_pen", 3, 60, "frost_berry")
	p.global_position = biker.global_position + Vector3(0, 0.1, -1.8)
	p.look_at(biker.global_position + Vector3(0, 1.4, 0), Vector3.UP)
	p.rotation.x = 0.0
	p.rotation.z = 0.0
	await _wait(0.5)
	world.ui.open_offer(biker)
	var dp := world.ui.current as DealPanel
	for i in s.player_inv.size():
		var st := s.player_inv.get_slot(i)
		if st != null and st.id == "haze_block":
			s.transfer(s.player_inv, i, dp.offer, 2)
	dp._changed()
	dp._nudge(10)
	await _shot("s_07_offer_deal")
	dp._nudge(-30)
	var hb: Button = dp.find_children("*", "InvGrid", true, false)[0].get_child(0)
	dp._show_tip(hb, dp.offer, 0)
	await _shot("s_08_offer_cheaper_tooltip")
	dp.price = 1
	dp._confirm()
	await _wait(1.5)
	await _shot("s_09_consume_thanks")
	# phone deal handover window
	var x := s.create_offer("otto", 2)
	s.accept_deal(x.id)
	s.player_inv.add("lumen_vial", 3, 70, "aurora")
	world.ui.open_complete_deal(world.npcs["otto"], x)
	var cp := world.ui.current as DealPanel
	for i in s.player_inv.size():
		var st := s.player_inv.get_slot(i)
		if st != null and st.id == "lumen_vial":
			s.transfer(s.player_inv, i, cp.offer, 2)
	cp._changed()
	var cb: Button = cp.find_children("*", "InvGrid", true, false)[0].get_child(0)
	cp._show_tip(cb, cp.offer, 0)
	await _shot("s_10_complete_deal")
	cp.close()
	# party: Saturday 23:00
	while not (s.clock.weekday() == 5 and s.clock.hour() == 23):
		s.clock.total_minutes += 60
	await _wait(1.0)
	p.global_position = Vector3(-22.0, 0.1, 3.0)
	p.look_at(Vector3(-28.0, 1.2, 8.6), Vector3.UP)
	p.rotation.x = 0.0
	p.rotation.z = 0.0
	await _wait(1.5)
	await _shot("s_11_club_night")
	# wanted: 3 badges, officers and the patrol car
	s.police.at_least(3)
	p.global_position = Vector3(2.0, 0.1, -3.0)
	p.rotation.y = PI / 2
	await _wait(0.5)
	for o in world.street_life.officers:
		(o as PoliceOfficer).global_position = p.global_position + Vector3(-9.0 + randf() * 3.0, 0, randf_range(-3.0, -1.5))
	await _wait(1.0)
	await _shot("s_12_wanted_3")
	for o in world.street_life.officers:
		(o as PoliceOfficer).global_position = p.global_position + Vector3(-25.0, 0, -1.0)
	s.police.at_least(6)
	await _wait(0.6)
	await _shot("s_13_wanted_6")
	get_tree().paused = false
	get_tree().quit()

func _aim(pos: Vector3, target: Vector3) -> void:
	var p := world.player
	p.global_position = pos
	p.look_at(Vector3(target.x, pos.y, target.z), Vector3.UP)
	p.rotation.x = 0.0
	p.rotation.z = 0.0
	var d := target - (pos + Vector3(0, 1.6, 0))
	p.head.rotation.x = atan2(d.y, Vector2(d.x, d.z).length())

## Barn wave tour: barn, mushrooms, harvest, mixing, dealers, samples,
## south road, third person, checkpoint, recycling.
## Casino, cash machines, map and the new character look (needs a display).
func _run_casino_shots() -> void:
	Game.new_session("ci_casino_shots", 783)
	_start_world()
	var s := Game.session
	s.wallet.earn(3000, "debug", "shots")
	s.clock.total_minutes = s.clock.day() * 1440 + 20 * 60 + 15
	await _wait(3.0)
	var c := CasinoBuilding.C
	var ui := world.ui
	_aim(Vector3(101, 0.1, 3.2), Vector3(117, 4.2, -0.4))
	await _shot("c_01_casino_front")
	_aim(Vector3(118.2, 0.1, 0.4), Vector3(128, 1.2, -2.0))
	await _shot("c_02_inside")
	_aim(Vector3(123.1, 0.1, -5.4), Vector3(124.4, 1.2, -8.2))
	await _shot("c_03_slot_machines")
	_aim(c + Vector3(3.4, 0.1, 2.2), c + Vector3(3.6, 1.1, 5.4))
	await _shot("c_04_card_table")
	_aim(c + Vector3(-3.0, 0.1, 2.2), c + Vector3(-3.2, 1.0, 5.2))
	await _shot("c_05_roulette_table")
	s.rng.seed = 5
	ui.open_casino("slots")
	ui.current._set_bet(50)
	ui.current._spin_slots()
	await _wait(0.5)
	await _shot("c_06_slots_spinning")
	while ui.current.busy:
		await _wait(0.2)
	await _shot("c_07_slots_result")
	ui.open_casino("cards")
	ui.current._set_bet(100)
	s.casino_card_start(100)
	s.card_game["cards"] = [7, 24]
	ui.current.shown = [7, 24]
	ui.current._say(Loc.t("casino.q2"), UIKit.TEXT)
	ui.current.refresh()
	await _shot("c_08_four_lanterns")
	ui.open_casino("roulette")
	ui.current._spin_wheel()
	while ui.current.busy:
		await _wait(0.2)
	await _shot("c_09_roulette")
	ui._close_current()
	_aim(Vector3(68.2, 0.1, -4.6), Vector3(66.0, 1.2, -7.8))
	await _shot("c_10_atm_saltwick")
	ui.open_phone()
	ui.current.open_app(4)
	await _shot("c_11_map")
	ui.current.open_app(2)
	await _shot("c_12_contacts")
	ui._close_current()
	s.clock.total_minutes = (s.clock.day() + 1) * 1440 + 12 * 60
	await _wait(1.0)
	var i := 0
	for cid in ["juno", "otto", "rudi", "mott"]:
		if world.npcs.has(cid):
			var n: Node3D = world.npcs[cid]
			n.set_process(false)
			n.set_physics_process(false)
			n.visible = true
			n.global_position = Vector3(-3.0 + i * 1.1, 0, 5.6)
			n.rotation.y = PI
			i += 1
	_aim(Vector3(-1.4, 0.1, 8.4), Vector3(-1.4, 1.35, 5.6))
	await _shot("c_13_people")
	get_tree().quit()

func _run_barn_shots() -> void:
	Game.new_session("ci_barn_shots", 781)
	_start_world()
	var s := Game.session
	var p := world.player
	s.add_xp(2500)
	s.wallet.earn(9000, "debug", "shots")
	s.clock.total_minutes = s.clock.day() * 1440 + 11 * 60
	await _wait(2.5)
	await _icons_done()
	var b := Barn.CENTER
	_aim(b + Vector3(9, 0.1, -13.5), b + Vector3(-1, 2.2, -7))     # on the lane, the south row ends at z -15
	await _wait(1.0)
	await _shot("b_01_barn_for_rent")
	var r := s.rent_property("barn")
	print("rent barn ", r)
	# crops: two growing, two ready
	for k in 4:
		var st: Station = s.stations["barn_bed%d" % (k + 1)]
		if k < 2:
			st.input.add("spore_syringe", 1)
			st.input.add("substrate", 2)
			st.start("grow_shrooms")
			st.tick(120 + k * 160)
		else:
			st.output.add("fresh_shrooms", 6, 62)
	(s.stations["barn_rack1"] as Station).output.add("shrooms", 6, 64)
	(s.stations["barn_rack2"] as Station).output.add("cocaine", 4, 58)
	var inv1: Inventory = s.storages["barn_store1"]["inv"]
	for e in [["shrooms", 20], ["cocaine", 12], ["meth", 16], ["coke_brick", 2], ["spore_syringe", 5], ["substrate", 10], ["coca_leaf", 20], ["glow_gel", 3]]:
		inv1.add(String(e[0]), int(e[1]), 60)
	var inv2: Inventory = s.storages["barn_store2"]["inv"]
	for e in [["meth_brick", 2], ["crystal_base", 10], ["catalyst", 6], ["lab_reagent", 6], ["grave_moss", 3], ["eye_drops", 3]]:
		inv2.add(String(e[0]), int(e[1]), 55)
	await _wait(1.2)
	_aim(b + Vector3(1.0, 0.1, -5.6), b + Vector3(-6, 0.8, 1.5))
	await _wait(1.0)
	await _shot("b_02_barn_beds")
	_aim(b + Vector3(-0.5, 0.1, -1.0), b + Vector3(10, 1.2, 0))
	await _wait(0.8)
	await _shot("b_03_barn_storage")
	_aim(b + Vector3(-1.8, 0.1, 3.0), b + Vector3(-3.5, 0.9, 2.3))
	p.head.rotation.x = -0.75
	await _wait(1.0)
	await _shot("b_04_harvest")
	var bed: Interactable = null
	for c in world.south.barn.shows["barn_bed4"].get_children():
		if c is Interactable:
			bed = c
			break
	if bed != null:
		bed.interact(p)
		await _wait(0.6)
		for c in world.south.barn.shows["barn_bed4"].get_children():
			if c is Interactable:
				(c as Interactable).interact(p)
				break
		await _wait(0.8)
		await _shot("b_05_harvest_2of8")
	# mixing station with unknown effects
	var mx: Station = s.stations["barn_mix"]
	mx.input.add("shrooms", 2, 66)
	mx.input.add("glow_gel", 1)
	world.ui.open_station(mx)
	await _shot("b_06_mix_station")
	world.ui.current.close()
	world.ui.on_mix_discovered("shrooms", "glowing", 66)
	await _wait(0.3)
	await _shot("b_07_new_mix")
	if world.ui.current != null:
		world.ui.current.close()
	# dealers
	s.hire_dealer("nico")
	var dinv := s.dealer_inv("nico")
	dinv.add("shrooms", 6, 64)
	dinv.add("haze_block", 4, 70)
	for cid in s.customers:
		if (s.customers[cid] as CustomerState).unlocked and (s.dealers["nico"]["customers"] as Array).size() < 3:
			s.dealer_assign("nico", String(cid))
	s.dealers["nico"]["cash"] = 214
	world.ui.open_phone()
	var ph := world.ui.current as PhonePanel
	ph.open_app(ph.tabs.get_tab_count() - 1)
	await _shot("b_08_phone_dealers")
	world.ui.current.close()
	var nico: Interactable = world.south.dealer_items["nico"]
	_aim(nico.global_position + Vector3(0, 0.1, -1.8), nico.global_position + Vector3(0, 1.5, 0))
	await _wait(0.6)
	world.ui.open_dealer_talk("nico")
	await _shot("b_09_dealer_talk")
	world.ui.current.close()
	# free sample for a stranger in the park
	var bea: Node3D = world.npcs["bea"]
	await _wait(0.5)
	_aim(bea.global_position + Vector3(1.6, 0.1, -1.0), bea.global_position + Vector3(0, 1.5, 0))
	s.player_inv.add("lumen_vial", 2, 74, "aurora")
	s.player_inv.add("shrooms", 2, 64)
	await _wait(0.6)
	world.ui.open_stranger(bea, "bea")
	await _shot("b_10_stranger_talk")
	world.ui.current.close()
	world.ui.open_sample(bea, "bea")
	var dp := world.ui.current as DealPanel
	for i in s.player_inv.size():
		var st := s.player_inv.get_slot(i)
		if st != null and st.id == "lumen_vial":
			s.transfer(s.player_inv, i, dp.offer, 1)
			break
	dp._changed()
	await _shot("b_11_free_sample")
	dp.close()
	world.ui.hud.show_customer_won("bea")
	Character.show_effects(bea, "nebula", 20.0)
	await _wait(1.5)
	await _shot("b_12_customer_won_rainbow")
	# deal banner and visible effects
	s.deal_completed.emit({"customer": "otto", "name": s.contact_name("otto"), "satisfaction": 87, "trust": 0.6, "paid": 139})
	world.ui.hud.set_deal_line("Genau das hab ich gebraucht.")
	var hip: Node3D = null
	for n in world.street_life.groups:
		if (n as GroupNPC).gid == "hippies":
			hip = n
			break
	Character.show_effects(hip, "toxic", 20.0)
	_aim(hip.global_position + Vector3(2.2, 0.1, -2.0), hip.global_position + Vector3(0, 1.3, 0))
	await _wait(1.5)
	await _shot("b_13_deal_banner_effect")
	# south road by evening
	s.clock.total_minutes = s.clock.day() * 1440 + 20 * 60 + 30
	await _wait(0.8)
	_aim(Vector3(-30, 0.1, 22.5), Vector3(-12, 2.0, 31))
	await _wait(1.0)
	await _shot("b_14_gas_station_evening")
	_aim(Vector3(-1, 0.1, 25), Vector3(6, 2.0, 33))
	await _wait(0.8)
	await _shot("b_15_tattoo_curfew")
	world.ui.open_shop("fuel")
	await _shot("b_16_fuel_shop")
	world.ui.current.close()
	_aim(Vector3(-7.5, 0.1, 28.5), Vector3(-5.2, 1.0, 31.2))
	s.pick_litter("l10")
	s.pick_litter("l11")
	await _wait(0.8)
	await _shot("b_17_recycling")
	# third person on the skateboard with trails
	s.vehicles["skateboard"] = {}
	s.clock.total_minutes = s.clock.day() * 1440 + 13 * 60
	_aim(Vector3(-20, 0.1, 2.5), Vector3(20, 1.0, 2.5))
	p.head.rotation.x = 0.0
	p.set_third_person(true)
	p.toggle_ride()
	p.input_enabled = true
	Input.action_press("move_forward")
	await _wait(1.0)
	for k in 14:
		p.rotation.y += 0.06
		await _wait(0.1)
	await _shot("b_18_third_person_trail")
	Input.action_release("move_forward")
	p._set_ride("")
	await _wait(0.5)
	p.set_third_person(false)
	# checkpoint at night with the car
	s.vehicles["car"] = {"pos": [-36.5, 2.2], "yaw": -PI / 2}
	world._refresh_car()
	await _wait(0.3)
	_aim(Vector3(-44, 0.1, -3.5), Vector3(-34, 1.0, 1.5))
	await _wait(1.0)
	await _shot("b_19_checkpoint")
	# van with cargo shelves, by day
	s.clock.total_minutes = s.clock.day() * 1440 + 24 * 60 + 13 * 60
	s.vehicles.erase("car")
	s.buy_vehicle("car")
	print("van ", s.buy_vehicle("van"))
	s.vehicles["car"] = {"pos": [-36.0, 2.6], "yaw": PI / 2}
	var hold: Inventory = s.storages["car_trunk"]["inv"]
	for e in [["shrooms", 12], ["cocaine", 10], ["meth", 14], ["coke_brick", 2], ["haze_block", 8], ["vape_pen", 6], ["lumen_vial", 9], ["meth_brick", 1]]:
		hold.add(String(e[0]), int(e[1]), 60)
	world._refresh_car()
	await _wait(1.2)
	_aim(Vector3(-30.6, 0.1, 3.0), Vector3(-35.0, 1.0, 2.6))
	await _wait(0.8)
	await _shot("b_20_van_shelves")
	# packaging station in the barn
	var pk: Station = s.stations["barn_pack"]
	pk.input.add("cocaine", 5, 60)
	pk.input.add("baggie", 5)
	_aim(Barn.CENTER + Vector3(5.2, 0.1, 3.4), Barn.CENTER + Vector3(6.0, 1.0, 6.2))
	await _wait(0.8)
	await _shot("b_21_packaging_station")
	world.ui.open_station(pk)
	await _shot("b_22_packaging_panel")
	world.ui.current.close()
	# a strong mix sends a hippie to the park bench
	var hp: GroupNPC = null
	for n in world.street_life.groups:
		if (n as GroupNPC).gid == "hippies":
			hp = n
			break
	Character.show_effects(hp, "nebula", 40.0)
	hp.go_sit(60.0)
	for k in 40:
		if hp._seated:
			break
		await _wait(0.25)
	_aim(Vector3(-46.0, 0.1, 9.6), Vector3(-47.0, 0.8, 13.2))
	await _wait(1.0)
	await _shot("b_23_bench_after_mix")
	get_tree().quit()

## M3 rest tour: build mode, furniture, transport/cleaning workers, grime,
## second district Saltwick with standing.
func _run_m3_shots() -> void:
	Game.new_session("ci_m3_shots", 782)
	_start_world()
	var s := Game.session
	s.add_xp(2500)
	s.wallet.earn(9000, "debug", "shots")
	s.clock.total_minutes = s.clock.day() * 1440 + 13 * 60
	await _wait(2.5)
	var f := IconFactory.instance()
	var tries := 0
	while f != null and (not f._queue.is_empty() or f._busy != "") and tries < 300:
		await _wait(0.2)
		tries += 1
	var pl := world.placement
	var R := World.ROOM
	# 1) build mode: pick up the vat and carry it to a new spot
	_aim(R + Vector3(0.5, 0.1, 2.4), R + Vector3(-3.0, 0.6, -2.4))
	await _wait(0.5)
	pl.toggle()
	pl._pick("room_vat")
	_aim(R + Vector3(0.0, 0.1, 2.6), R + Vector3(-2.2, 0.0, -0.6))
	await _wait(0.8)
	await _shot("m_01_build_mode_carry")
	_aim(R + Vector3(0.6, 0.1, 1.6), R + Vector3(0.0, 0.0, 3.0))
	await _wait(0.8)
	await _shot("m_02_blocked_at_door")
	_aim(R + Vector3(0.0, 0.1, 2.6), R + Vector3(-2.2, 0.0, -0.6))
	await _wait(0.6)
	pl._place()
	# 2) furniture: catalog, then a furnished room
	pl._open_catalog()
	await _wait(0.6)
	await _shot("m_03_furniture_catalog")
	pl._close_catalog()
	var spots := [["sofa", Vector3(-1.0, 0, 2.6), 0], ["plant", Vector3(-4.0, 0, -0.6), 0], ["floor_lamp", Vector3(1.0, 0, 2.9), 0],
		["arcade", Vector3(4.0, 0, 2.6), 3], ["metal_shelf", Vector3(-0.6, 0, -1.3), 0], ["speaker", Vector3(2.6, 0, 2.9), 0]]
	for e in spots:
		var r := s.buy_furniture(String(e[0]), "room", (R + (e[1] as Vector3)).x, (R + (e[1] as Vector3)).z, int(e[2]) * PI / 2)
		print("furniture ", e[0], " ", r)
	pl.sync_furniture()
	pl.stop()
	(s.stations["room_vat"] as Station).dirt = 64.0
	(s.stations["room_bench"] as Station).dirt = 30.0
	await _wait(1.5)
	_aim(R + Vector3(2.4, 0.1, 0.4), R + Vector3(-3.0, 0.4, 1.4))
	await _wait(1.0)
	await _shot("m_04_furnished_room")
	# 3) grime and cleaning
	world.ui.open_station(s.stations["room_vat"])
	await _wait(0.6)
	await _shot("m_05_station_grime")
	world.ui.current.close()
	s.hire("kai")
	s.hire("mo")
	s.assign_role("kai", "clean")
	s.assign_role("mo", "transport", "@outputs", "room_shelf")
	(s.stations["room_bench"] as Station).output.add("lumen_vial", 6, 60)
	s.advance_minutes(1)
	(s.stations["room_vat"] as Station).dirt = 64.0
	await _wait(1.5)
	_aim(R + Vector3(2.0, 0.1, 2.8), R + Vector3(-2.0, 0.6, -1.0))
	await _wait(1.0)
	await _shot("m_06_cleaner_at_work")
	world.ui.open_phone()
	var ph := world.ui.current as PhonePanel
	ph.open_app(8)
	await _wait(0.6)
	await _shot("m_07_phone_staff_roles")
	world.ui.current.close()
	# 4) Saltwick
	_aim(Vector3(50.0, 0.1, -3.0), Vector3(66.0, 2.0, 0.0))
	await _wait(1.5)
	await _shot("m_08_canal_bridge")
	s.rep_add("saltwick", 26.0)
	_aim(Vector3(66.0, 0.1, 3.5), Vector3(90.0, 2.5, -2.0))
	await _wait(1.5)
	await _shot("m_09_saltwick_street")
	_aim(Vector3(74.0, 0.1, 4.0), Vector3(79.0, 1.2, 10.5))
	await _wait(1.2)
	await _shot("m_10_fish_market")
	_aim(Vector3(80.0, 0.1, -3.0), Vector3(87.0, 4.0, -15.0))
	await _wait(1.2)
	await _shot("m_11_crane_yard")
	world.ui.open_phone()
	ph = world.ui.current as PhonePanel
	ph.open_app(4)
	await _wait(0.8)
	await _shot("m_12_phone_map_standing")
	world.ui.current.close()
	# 5) barn rearranged (placements are applied when the world loads)
	s.rent_property("barn")
	s.set_placement("barn_bed1", -48.0, 39.5, PI / 2)
	s.set_placement("barn_bed2", -44.5, 39.5, PI / 2)
	pl.items["barn_bed1"]["node"].global_position = Vector3(-48.0, 0, 39.5)
	pl.items["barn_bed1"]["node"].rotation.y = PI / 2
	pl.items["barn_bed2"]["node"].global_position = Vector3(-44.5, 0, 39.5)
	pl.items["barn_bed2"]["node"].rotation.y = PI / 2
	var b := Barn.CENTER
	_aim(b + Vector3(-1.0, 0.1, -3.0), b + Vector3(-7, 0.4, 5.0))
	await _wait(1.5)
	await _shot("m_13_barn_rearranged")
	get_tree().quit()

func _wait(sec: float) -> void:
	await get_tree().create_timer(sec, true, false, true).timeout

## Picture right now, for quick moments.
func _snap(name: String) -> void:
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(shots_dir.path_join(name + ".png"))

func _shot(name: String) -> void:
	await _wait(0.6)
	for i in 6:      # slow renders: the hand and the slots need a few frames
		await get_tree().process_frame
	await RenderingServer.frame_post_draw
	var img := get_viewport().get_texture().get_image()
	img.save_png(shots_dir.path_join(name + ".png"))
	print("shot ", name)

## M2 part of the end-to-end check: desk purchase shows the desk, phone tabs
## build, supplier order lands in the drop locker, NPC follows its schedule.
func _e2e_m2(s: GameSession) -> Array:
	var fails: Array = []
	s.wallet.earn(600, "debug", "e2e")
	while not s.shop_open():
		s.advance_minutes(30)
	world.ui.open_shop("kessler")
	(world.ui.current as ShopPanel)._buy_equipment("desk_basic")
	world.ui.current.close()
	if not s.stations.has("room_desk") or not world.desk_node.visible:
		fails.append("desk purchase / desk visible")
	world.ui.open_phone()
	var ph := world.ui.current as PhonePanel
	if ph.tabs.get_tab_count() != 12:
		fails.append("phone tabs: %d" % ph.tabs.get_tab_count())
	for i in ph.tabs.get_tab_count():
		ph.open_app(i)
		await _wait(0.1)
	ph._cart("glowspore", 5)
	ph._cart("blank_board", 5)
	var orders_before := s.orders.size()
	ph._refresh_supplier()
	for b in ph.supplier_box.find_children("*", "Button", true, false):
		if (b as Button).text == Loc.t("phone.order_send"):
			(b as Button).pressed.emit()
	ph.close()
	if s.orders.size() != orders_before + 1:
		fails.append("supplier order not placed")
	s.advance_minutes(125)
	var drop: Inventory = s.storages["laundry_drop"]["inv"]
	if drop.count("glowspore") != 5 or drop.count("blank_board") != 5:
		fails.append("drop locker contents")
	# Juno walks to Kessler's at 09:xx per her schedule
	var juno: CustomerNPC = world.npcs["juno"]
	s.customers["juno"].unlocked = true
	while s.clock.hour() != 9:
		s.advance_minutes(15)
	var waited := 0.0
	while juno.global_position.distance_to(world.nav.place_pos("kessler")) > 0.5 and waited < 25.0:
		await _wait(0.25)
		waited += 0.25
	if juno.global_position.distance_to(world.nav.place_pos("kessler")) > 0.5:
		fails.append("juno did not reach kessler: %s" % str(juno.global_position))
	return fails

## In-engine end-to-end check of the M1 loop through real world nodes
## (shop counter, stations, NPC walking to the spot, delivery by interaction,
## upgrade, save, reload via the main scene). Exit code 0 = pass.
## Steps the player's collider along waypoints; returns the blocked legs.
func _blocked_legs(points: Array) -> Array:
	var out: Array = []
	var p := world.player
	for i in points.size() - 1:
		var from: Vector3 = points[i] + Vector3(0, 0.12, 0)
		if p.test_move(Transform3D(p.global_transform.basis, from), points[i + 1] - points[i]):
			out.append("%s -> %s" % [points[i], points[i + 1]])
	return out

## Arrest: into the locked cell, door opens, way out to the street is free.
## Traffic stays on the asphalt and moves; a leased car can be driven and left.
func _e2e_town(s: GameSession) -> Array:
	var fails: Array = []
	world.traffic.set_active(true)
	var from: Array = world.traffic.cars.map(func(c: Traffic.Car) -> Vector3: return c.node.position)
	await _wait(6.0)
	var moved := 0
	for i in from.size():
		var c: Traffic.Car = world.traffic.cars[i]
		var q := Vector2(c.node.position.x, c.node.position.z)
		if c.node.visible and world.city.plan.road_dist(q, false) > 0.6:
			fails.append("traffic car %d off the road at %s" % [i, q])
		if c.node.position.distance_to(from[i]) > 5.0:
			moved += 1
	if moved < 3:
		fails.append("traffic stands still (%d moved)" % moved)
	for id in ["musician", "brawl", "mugger", "fireworks"]:
		world.events.start(id)
		await _wait(0.6)
		if world.events.current != id:
			fails.append("street event %s ended at once" % id)
	world.events.stop()
	world.traffic.set_active(false)
	s.wallet.bank += 5000
	var r := s.fleet.lease("pebble", 0)
	if not bool(r["ok"]):
		return fails + ["lease refused"]
	await _wait(0.1)
	world.fleet_view.enter(int(r["id"]))
	var a := world.player.global_position
	Input.action_press("move_forward")
	await _wait(1.0)
	Input.action_release("move_forward")
	if world.player.ride != "car" or world.player.global_position.distance_to(a) < 1.0:
		fails.append("leased car does not drive")
	world._exit_car()
	await _wait(0.2)
	if world.player.ride != "":
		fails.append("cannot leave the leased car")
	return fails

## A bat against a gang member: hit, fight back, knock-out, loot, wake up.
func _e2e_melee(s: GameSession) -> Array:
	var fails: Array = []
	var p := world.player
	var t0 := s.clock.total_minutes
	s.player_inv.add("w_bat", 1)
	var slot := -1
	for i in 9:
		var st := s.player_inv.get_slot(i)
		if st != null and st.id == "w_bat":
			slot = i
	if slot < 0:
		return ["bat not in the hotbar"]
	p.select_hotbar(slot)
	p.set_input_enabled(true)
	var foe := Passerby.new()
	foe.nav = world.nav
	world.add_child(foe)
	foe.build(4242, Color.GRAY)
	foe.active_from = 0
	foe.active_to = 24
	foe.add_to_group("muggers")
	p.global_position = Vector3(-60, 0.1, -40)
	p.rotation.y = 0.0
	foe.global_position = p.global_position + Vector3(0, -0.1, -1.4)
	await _wait(0.2)
	var hp0 := s.combat.hp
	if not world.melee.swing():
		fails.append("bat does not swing")
	await _wait(0.5)
	var f0 := Engine.get_physics_frames()
	var b := Brawler.of(foe)
	if b == null or b.hp >= 50.0:
		fails.append("bat did not hit")
	for i in 24:
		if s.combat.hp < hp0:
			break
		await _wait(0.5)
	print("melee: hit back, hp ", s.combat.hp, " after ", Engine.get_physics_frames() - f0, " physics frames")
	if s.combat.hp >= hp0:
		fails.append("mugger does not hit back (hp %s -> %s, state %s, dist %.1f)" % [hp0, s.combat.hp, b.state if b else -1, foe.global_position.distance_to(p.global_position)])
	for i in 14:
		var d := foe.global_position - p.global_position
		p.rotation.y = atan2(-d.x, -d.z)
		world.melee.swing()
		await _wait(0.4)
		if b != null and b.state == Brawler.KO:
			break
	if b == null or b.state != Brawler.KO:
		fails.append("mugger not knocked out")
	foe.queue_free()
	await _wait(0.1)
	s.combat.hurt(500.0)
	await _wait(3.2)
	if p.global_position.distance_to(World.ROOM) > 4.0 or s.clock.total_minutes < t0 + 180:
		fails.append("no wake-up at home after a knock-out")
	s.combat.hp = 100.0
	s.player_inv.remove("w_bat", 1)
	return fails

## Licence at the desk, gun shop with range, Keel and night market by night,
## camper, laptop, a parcel on the doorstep, build mode from the store room.
func _e2e_guns(s: GameSession) -> Array:
	var fails: Array = []
	var p := world.player
	world.traffic.set_active(false)
	s.rank = maxi(s.rank, 2)
	s.wallet.earn(6000, "debug", "e2e")
	s.clock.total_minutes = (s.clock.day() + 1) * 1440 + 11 * 60
	s.police.cool(0.0)
	world.station._use_desk()
	if not world.ui.current is TalkPanel:
		fails.append("police desk has no menu")
	world.ui.current.close()
	world.station._licence()
	if not s.guns.licensed():
		fails.append("no licence at the desk")
	world.shady._refresh()
	var legs := {"guns": [Vector3(-38.1, 0, -66), Vector3(-38.1, 0, -72), Vector3(-37.9, 0, -77.4)],
		"range": [Vector3(-38.1, 0, -72), Vector3(-34.9, 0, -71.4), Vector3(-31.2, 0, -71.4), Vector3(-31.2, 0, -72.6)],
		"camper": [Vector3(-88.05, 0, 119), Vector3(-88.05, 0, 117.4)]}
	for k in legs:
		var bl := _blocked_legs(legs[k])
		if not bl.is_empty():
			fails.append("way to %s blocked: %s" % [k, bl])
	if world.shady.market.visible or world.shady.keel_open[0].visible:
		fails.append("market or Keel open by day")
	world.ui.open_guns(false)
	(world.ui.current as GunShopPanel)._buy("g_heron")
	for i in 2:
		(world.ui.current as GunShopPanel)._buy("ammo_pistol")
	world.ui.current.close()
	var slot := -1
	for i in 9:
		var st := s.player_inv.get_slot(i)
		if st != null and st.id == "g_heron":
			slot = i
	if slot < 0:
		return fails + ["revolver not in the hotbar"]
	p.select_hotbar(slot)
	p.set_input_enabled(true)
	_aim(Vector3(-31.2, 0.1, -72.4), Vector3(-31.2, 1.55, -80.6))
	await _wait(0.3)
	s.guns.reload("g_heron")
	for i in 5:
		p.head.rotation.x = atan2(-0.05, 8.2)
		world.gunplay.fire()
		await _wait(0.7)
	if world.gunplay.hits_on_targets < 3 or s.police.level() > 0:
		fails.append("shooting range: %d of 5 on the target, %d badges" % [world.gunplay.hits_on_targets, s.police.level()])
	# walk up the camper steps
	p.global_position = Vector3(-88.05, 0.1, 117.2)
	p.rotation.y = 0.0
	Input.action_press("move_forward")
	await _wait(1.6)
	Input.action_release("move_forward")
	if p.global_position.z > 114.8 or p.global_position.y < 0.4:
		fails.append("cannot walk into the camper: %s" % p.global_position)
	var left := s.finds.rv_left().size()
	world.shady._rv_take(0)
	if s.finds.rv_left().size() != left - 1 or int(s.mail.store.get("uv_frame", 0)) != 1:
		fails.append("camper loot")
	# laptop, order, parcel, unpack, set up
	world.ui.open_laptop()
	for i in 15:
		(world.ui.current as PhonePanel).open_app(i)
		await _wait(0.05)
	world.ui.current.close()
	s.mail.order({"laptop_desk": 1}, "room", true)
	s.advance_minutes(60)
	world.shady.sync_parcels()
	if world.shady.parcel_nodes.size() != 1:
		fails.append("no parcel on the doorstep")
	else:
		world.ui.open_parcel(int(s.mail.parcels[0]["id"]))
		var up := world.ui.current as UnpackPanel
		up._advance(1.0)
		# the lid opens in game time, which lags on a slow machine
		for i in 60:
			if not up.on_done.is_valid():
				break
			await _wait(0.1)
		world.ui.current.close()
	if int(s.mail.store.get("laptop_desk", 0)) != 1:
		fails.append("parcel not unpacked")
	p.global_position = World.ROOM + Vector3(0.4, 0.1, 0.8)
	world.placement.toggle()
	if not world.placement.buy_and_hold("laptop_desk", true)["ok"]:
		fails.append("stored desk cannot be set up")
	await _wait(0.2)
	world.placement._store_held()
	world.placement.stop()
	if int(s.mail.store.get("laptop_desk", 0)) != 1:
		fails.append("desk not back in store")
	# pat-down: hidden goods pass
	s.police.at_least(1)
	var res: Array = []
	world.ui.open_search(func(ok: bool) -> void: res.append(ok))
	for i in 400:
		if not world.ui.current is SearchPanel or not res.is_empty():
			break
		(world.ui.current as SearchPanel).step(0.05, -1, true)
		if i % 20 == 0:
			await _wait(0.05)
	await _wait(0.2)
	if res.is_empty():
		fails.append("body search never ends")
	if world.ui.current != null:
		world.ui.current.close()
	s.police.cool(0.0)
	# night: both secret places open, ways in are free
	s.clock.total_minutes = 1 * 1440 + 23 * 60 if s.clock.day() < 1 else s.clock.day() * 1440 + 23 * 60
	while s.night_market.raided():
		s.clock.total_minutes += 1440
	world.shady._refresh()
	await _wait(0.1)
	if not world.shady.market.visible or not world.shady.keel_open[0].visible or world.shady.keel_door.visible:
		fails.append("market or Keel closed at night")
	for l in [[Vector3(96.5, 0, 48), Vector3(96.5, 0, 41)], [Vector3(117.25, 0, 47), Vector3(117.25, 0, 38.2)]]:
		var bl := _blocked_legs(l)
		if not bl.is_empty():
			fails.append("night place blocked: %s" % [bl])
	s.clock.total_minutes += 13 * 60
	world.shady._refresh()
	for i in s.player_inv.size():
		var st := s.player_inv.get_slot(i)
		if st != null and (st.id == "g_heron" or st.id == "ammo_pistol"):
			s.player_inv.take_from_slot(i, st.qty)
	p.global_position = World.ROOM + Vector3(0, 0.1, 0)
	return fails

## Eat from the hand, rent the lock-up through its gate, sit down for a shisha.
func _e2e_goods(s: GameSession) -> Array:
	var fails: Array = []
	var slot := -1
	s.player_inv.add("donut", 2)
	for i in s.player_inv.size():
		var st := s.player_inv.get_slot(i)
		if st != null and st.id == "donut":
			slot = i
	var before := s.player_inv.count("donut")
	if slot < 0 or slot > 8:
		s.player_inv.swap(maxi(slot, 0), 8)
		slot = 8
	world.player.hotbar_index = slot
	await _wait(0.2)
	if not world.hand_use.trigger():
		fails.append("donut cannot be eaten from the hand")
	await _wait(1.3)
	if s.player_inv.count("donut") != before - 1 or world.hand_use.busy():
		fails.append("eating did not use up one donut")
	var r := _venue("lockup")
	var way := [Vector3(r.get_center().x, 0, r.end.y + 2.0), Vector3(r.get_center().x, 0, r.end.y - 2.0)]
	if _blocked_legs(way).is_empty():
		fails.append("lock-up gate is open before renting")
	s.wallet.earn(2000, "debug", "e2e")
	var res := s.rent_property("lockup")
	await _wait(0.3)
	if not bool(res["ok"]) or not _blocked_legs(way).is_empty():
		fails.append("lock-up not open after renting: %s" % str(res))
	for id in ["weed", "shisha"]:
		var v := _venue(id)
		var c := v.get_center()
		var blocked := _blocked_legs([Vector3(c.x, 0, v.end.y + 2.0), Vector3(c.x, 0, v.end.y - 2.0)])
		if not blocked.is_empty():
			fails.append("entrance of %s blocked" % id)
	return fails

## Buy, place, grow, blow up, light up, ride: the grow and furniture wave.
func _e2e_home(s: GameSession) -> Array:
	var fails: Array = []
	s.wallet.earn(60000, "debug", "e2e")
	var keep := s.rank
	s.rank = 4
	var pl := world.placement
	for pid in ["motel", "bungalow", "warehouse", "mansion"]:
		var r := _venue(pid)
		var c := Rect2(Layout.AREAS[pid]["door"]).get_center()
		var way := [Vector3(c.x, 0, r.end.y + 1.2), Vector3(c.x, 0, r.end.y - 2.0)]
		if _blocked_legs(way).is_empty():
			fails.append("%s is open before renting" % pid)
		var res := s.rent_property(pid)
		await _wait(0.2)
		if not bool(res["ok"]) or not _blocked_legs(way).is_empty():
			fails.append("%s not open after renting: %s" % [pid, str(res)])
		var area: Rect2 = Layout.AREAS[pid]["rect"]
		for uid in world.rentals.items:
			var e: Array = world.rentals.items[uid]
			if String(e[3]) == pid:
				var n: Node3D = e[0]
				if not area.encloses(Layout.footprint(n.position.x, n.position.z, e[1], Layout.quarter_of(n.rotation.y))):
					fails.append("%s sticks out of its room" % uid)
	var mid: Vector2 = Rect2(Layout.AREAS["warehouse"]["rect"]).get_center()
	world.player.global_position = Vector3(mid.x, 0.1, mid.y + 3.0)
	world.player.rotation.y = 0.0
	pl.toggle()
	for fid in ["grow_tent", "tv", "lamp_led", "mat_2"]:
		var r := pl.buy_and_hold(fid)
		await _wait(0.2)
		if not r["ok"] or not pl._valid:
			fails.append("cannot place %s (%s)" % [fid, str(r)])
		pl._place()
	pl.stop()
	var tent := ""
	for k in s.furniture:
		if String(s.furniture[k]["id"]) == "grow_tent":
			tent = k
	for id in ["soil", "seed_og", "watering_can", "bomb", "flashlight"]:
		s.player_inv.add(id, 1)
		if id in ["soil", "seed_og", "watering_can"] and not pl.homes.work(tent, id)["ok"]:
			fails.append("%s does not work on the tent" % id)
	await _wait(0.2)
	if (pl.homes.live[tent]["model"] as Node).get_node("Show").get_child_count() < 4:
		fails.append("the plant is not shown")
	world.ui.open_grow(tent)
	await _wait(0.2)
	await _close_ui()
	for i in s.player_inv.size():
		if s.player_inv.get_slot(i) != null and s.player_inv.get_slot(i).id == "bomb":
			world.gadgets.light_fuse(i)
			break
	await _wait(5.0)
	if world.gadgets.blasts != 1:
		fails.append("the bomb did not go off")
	world.gadgets.toggle_torch()
	await _wait(0.1)
	if not world.gadgets.torch.visible:
		fails.append("flashlight stays dark")
	world.gadgets.toggle_torch()
	s.police.heat = 0.0
	s.rank = keep
	return fails

func _e2e_police(s: GameSession) -> Array:
	var fails: Array = []
	s.police.at_least(1)
	world.street_life._bust()
	await _wait(0.3)
	if world.player.global_position.distance_to(PoliceStation.CELL) > 1.5 or not world.station.locked():
		fails.append("arrest did not end in the cell: %s" % str(world.player.global_position))
	var out := [PoliceStation.CELL, Vector3(-4.1, 0, -17.4), Vector3(-4.1, 0, -15.4)]
	if _blocked_legs(out).is_empty():
		fails.append("cell door does not block")
	await _wait(PoliceStation.CELL_TIME + 1.0)
	var way := out + [Vector3(1.9, 0, -14.3), Vector3(3.0, 0, -13.2), Vector3(3.0, 0, -11.0), Vector3(-1, 0, -10.2), Vector3(-1, 0, -6.5)]
	var blocked := _blocked_legs(way)
	if not blocked.is_empty():
		fails.append("way out of the station blocked: %s" % str(blocked))
	blocked = _blocked_legs([Vector3(100, 0, 0), Vector3(114, 0, 0), Vector3(121, 0, 0), Vector3(121, 0, -5)])
	if not blocked.is_empty():
		fails.append("casino entrance blocked: %s" % str(blocked))
	world.player.global_position = Vector3(-1, 0.1, -10.0)
	s.police.at_least(3)
	await _wait(2.2)
	if s.police.level() != 0 or not world.station.locked():
		fails.append("walking in with 3 badges should end in the cell")
	world.player.global_position = World.ROOM + Vector3(0, 0.1, 0)
	return fails

## Police tour: uniforms, patrol car, station inside and out, map.
func _fly(pos: Vector3, target: Vector3) -> void:
	if fly_cam == null:
		fly_cam = Camera3D.new()
		fly_cam.fov = 65
		add_child(fly_cam)
	fly_cam.position = pos
	fly_cam.look_at(target)
	fly_cam.make_current()

## The large town from above and from the street.
## Streets with traffic, events, fireworks, graffiti.
func _life_shots() -> void:
	var s := Game.session
	var ap := Vector3.ZERO
	world.player.set_third_person(false)
	world.melee.calm_all()
	s.clock.total_minutes = 1440 + 15 * 60
	world.skies.snap()
	for v in [["street", Vector3(-36, 0.1, -56.4), Vector3(0, 2.5, -63)], ["core", Vector3(-30, 0.1, 5.9), Vector3(10, 2, -2)], ["cedar", Vector3(-30, 0.1, 81.0), Vector3(20, 1.5, 87)], ["gull", Vector3(-57.2, 0.1, 20), Vector3(-62, 2, -30)]]:
		_aim(v[1], v[2])
		await _wait(9.0)
		await _shot("l_0_" + String(v[0]))
	world.events.start("musician")
	ap = (world.events._actors[0] as Node3D).global_position
	var fw: Vector3 = -(world.events._actors[0] as Node3D).global_transform.basis.z
	_aim(ap + fw.rotated(Vector3.UP, 0.2) * 1.9 + Vector3(0, 0.1, 0), ap + Vector3(0, 1.1, 0))
	await _wait(2.0)
	await _shot("l_1_musician")
	s.clock.total_minutes = 1440 + 22 * 60
	world.skies.snap()
	_aim(Vector3(-45, 0.1, -57.0), Vector3(0, 3, -63))
	world.events.start("brawl")
	ap = (world.events._actors[0] as Node3D).global_position
	_aim(ap + Vector3(3.2, 0.1, 3.2), ap + Vector3(0.6, 1.0, 0))
	await _wait(1.6)
	await _shot("l_2_brawl")
	world.events.start("fireworks")
	_aim(Vector3(-20, 0.1, -100), Vector3(-20, 40, -150))
	for k in 5:
		world.events.burst(Vector3(-62 + k * 22, 42 + (k % 2) * 14, -165), Color.from_hsv(k * 0.2, 0.7, 1.0))
	for k in 2:
		await get_tree().process_frame
	await _snap("l_3_fireworks")
	await _wait(6.0)
	await _snap("l_4_fireworks")
	var k2 := 0
	for c in world.get_children():
		if c is Graffiti:
			print("TOWN graffiti ", c.count)
			for g in c.get_children():
				if k2 < 3 and (g as Node3D).global_position.length() < 90:
					s.clock.total_minutes = 1440 + 13 * 60
					world.skies.snap()
					var n3 := g as Node3D
					_aim(n3.global_position + n3.global_transform.basis.z * 5.0 + n3.global_transform.basis.x * 2.0, n3.global_position + Vector3(0, 1.8, 0))
					await _shot("l_5_graffiti%d" % k2)
					k2 += 1
	print("TOWN fps ", Engine.get_frames_per_second(), " draw ", RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME))

## Clothes shop, pawn shop, dealer, driving, own figure.
## Gun shops, night market, camper, laptop, GULLBOX, build mode, search and
## unpacking. Env AH_PART = a (phone), b (places) or c (panels), else all.
func _run_guns_shots() -> void:
	var part := OS.get_environment("AH_PART")
	Game.new_session("ci_guns_shots" + part, 791)
	_start_world()
	var s := Game.session
	s.rank = 4
	s.wallet.bank = 60000
	s.wallet.cash = 5000
	s.weather.forced = "clear"
	s.rent_property("barn")
	s.clock.total_minutes = s.clock.day() * 1440 + 12 * 60
	for cid in s.customers:
		s.customers[cid].unlocked = true
		s.customers[cid].trust = fmod(cid.hash() % 100 / 100.0, 1.0)
		s.customers[cid].addiction = cid.hash() % 60 / 100.0
	for id in ["lumen_vial", "pulse_chip", "haze_joint", "coke_brick", "mdma", "vape_pen", "cocaine", "ketamine"]:
		if not s.db.item(id).is_empty():
			s.stats["produced"][id] = 12
	s.market.toggle_fav("lumen_vial")
	s.market.set_listed("coke_brick", false)
	await _wait(1.0)
	world.skies.snap()
	if part in ["", "a"]:
		await _guns_phone(s)
	if part in ["", "b"]:
		await _guns_places(s)
	if part in ["", "c"]:
		await _guns_panels(s)
	get_tree().quit(0)

## Goods to use, weed shop, shisha lounge, boulders, new places.
## Env AH_PART = a (shops), b (places) or c (panels and effects), else all.
func _run_goods_shots() -> void:
	var part := OS.get_environment("AH_PART")
	Game.new_session("ci_goods_shots" + part, 792)
	_start_world()
	var s := Game.session
	s.rank = 4
	s.wallet.bank = 90000
	s.wallet.cash = 5000
	s.weather.forced = "clear"
	s.clock.total_minutes = s.clock.day() * 1440 + 17 * 60
	await _wait(1.0)
	world.skies.snap()
	if part in ["", "a"]:
		await _goods_shops(s)
	if part in ["", "b"]:
		await _goods_places(s)
	if part in ["", "c"]:
		await _goods_panels(s)
	get_tree().quit(0)

## Grow gear, furniture, gadgets and the four new places.
func _run_home_shots() -> void:
	var part := OS.get_environment("AH_PART")
	Game.new_session("ci_home_shots" + part, 795)
	_start_world()
	var s := Game.session
	s.rank = 4
	s.wallet.bank = 90000
	s.wallet.cash = 400000
	s.weather.forced = "clear"
	s.clock.total_minutes = s.clock.day() * 1440 + 16 * 60
	await _wait(1.0)
	world.skies.snap()
	if part in ["", "a"]:
		await _home_places(s)
	if part in ["", "b"]:
		await _home_rooms(s)
	if part in ["", "c"]:
		await _home_panels(s)
	if part in ["", "d"]:
		await _home_gadgets(s)
	if part == "e":
		await _home_bomb(s)
	get_tree().quit(0)

func _home_places(s: GameSession) -> void:
	for pid in ["motel", "bungalow", "warehouse", "mansion"]:
		var r := _venue(pid)
		var c := r.get_center()
		_aim(Vector3(c.x + 5.0, 0.1, r.end.y + (13.0 if pid != "mansion" else 15.0)), Vector3(c.x, 2.6, r.end.y))
		world.ui.hud.visible = false
		await _shot("a_%s_0_front" % pid)
		s.rent_property(pid)
		var a: Rect2 = Layout.AREAS[pid]["rect"]
		c = a.get_center()
		_aim(Vector3(c.x + 0.4, 0.1, a.end.y - 0.7), Vector3(c.x - 0.4, 1.3, a.position.y))
		await _shot("a_%s_1_inside" % pid)
		_aim(Vector3(c.x + (0.5 if pid != "warehouse" else 6.0), 0.1, a.end.y - 2.2 if pid != "mansion" else a.position.y + 6.7), Vector3(a.position.x, 0.9, c.y - (0.0 if pid == "mansion" else 1.5)))
		await _shot("a_%s_2_west" % pid)
		_aim(Vector3(c.x - (0.5 if pid != "warehouse" else 6.0), 0.1, a.end.y - 2.2 if pid != "mansion" else a.position.y + 6.7), Vector3(a.end.x, 0.9, c.y - (0.0 if pid == "mansion" else 1.5)))
		await _shot("a_%s_3_east" % pid)
	s.clock.total_minutes = s.clock.day() * 1440 + 22 * 60
	world.skies.snap()
	await _wait(1.5)
	var m := _venue("motel")
	_aim(Vector3(m.get_center().x - 3.0, 0.1, m.end.y + 13.0), Vector3(m.get_center().x - 4.0, 3.4, m.end.y))
	await _shot("a_motel_4_night")

## Put a piece down at floor point (x, z) inside `area`.
func _set_up(s: GameSession, area: String, fid: String, x: float, z: float, quarter: int, extra: Dictionary = {}) -> String:
	var r := s.buy_furniture(fid, area, x, z, quarter * PI / 2.0)
	if not r["ok"]:
		print("no ", fid, " ", r)
		return ""
	var k := String(r["key"])
	var fd: Dictionary = s.db.furniture[fid]
	if String(fd.get("layer", "")) == "wall":
		var w := Layout.wall_spot(area, x, z, Vector2(fd["size"][0], fd["size"][1]))
		s.furniture[k].merge({"x": w[0], "z": w[1], "yaw": w[2] * PI / 2.0}, true)
	s.furniture[k].merge(extra, true)
	return k

func _rebuild_furniture() -> void:
	var pl := world.placement
	for k in pl.furn_nodes.keys():
		(pl.furn_nodes[k] as Node).queue_free()
		pl.items.erase(k)
	pl.furn_nodes.clear()
	pl.sync_furniture()
	Game.session.grow.forget_surroundings()

func _grow_room(s: GameSession) -> void:
	s.rent_property("lockup")
	var a: Rect2 = Layout.AREAS["garage_west"]["rect"]
	s.rent_property("garage_west")
	var c := a.get_center()
	var seeds := ["seed_og", "seed_purple", "seed_cake", "seed_coca", "seed_ape", "seed_crack"]
	var spots := [["grow_tent", -4.4, 0.2], ["grow_tent", -2.9, 0.2], ["suspension_rack", -0.6, 0.1], ["suspension_rack", 1.4, 0.1], ["grow_tent", 3.2, 0.2]]
	for i in spots.size():
		var e: Array = spots[i]
		var k := _set_up(s, "garage_west", e[0], c.x + e[1], c.y + e[2], 2)
		s.grow.plants[k] = {"soil": ["soil", "soil_long", "soil_xl"][i % 3], "uses": 2, "seed": seeds[i], "water": 0.8, "growth": [1.0, 0.9, 1.0, 0.75, 0.35][i], "fert": false, "pgr": false, "dry": 0}
	_set_up(s, "garage_west", "lamp_full", c.x - 0.6, c.y + 0.1, 0)
	_set_up(s, "garage_west", "lamp_led", c.x + 1.4, c.y + 0.1, 0)
	_set_up(s, "garage_west", "lamp_halogen", c.x + 2.9, c.y + 2.2, 0)
	_set_up(s, "garage_west", "ac_unit", c.x + 4.4, c.y + 3.6, 1)
	_set_up(s, "garage_west", "soil_pourer", c.x + 0.4, c.y + 1.6, 2)
	_set_up(s, "garage_west", "sprinkler_big", c.x - 3.6, c.y + 1.7, 2)
	_set_up(s, "garage_west", "sprinkler_pot", c.x + 0.4, c.y - 0.4, 2)

func _home_rooms(s: GameSession) -> void:
	world.ui.hud.visible = false
	_grow_room(s)
	var g: Vector2 = Rect2(Layout.AREAS["garage_west"]["rect"]).get_center()
	# stations and shelves in the warehouse
	s.rent_property("warehouse")
	var a: Rect2 = Layout.AREAS["warehouse"]["rect"]
	var c := a.get_center()
	var x := c.x - 7.6
	for fid in ["st_pack", "st_pack2", "st_mix", "st_chem", "st_oven", "st_cauldron"]:
		x += float(s.db.furniture[fid]["size"][0]) / 2.0
		_set_up(s, "warehouse", fid, x, c.y - 1.2, 2)
		x += float(s.db.furniture[fid]["size"][0]) / 2.0 + 0.35
	x = c.x - 7.6
	for fid in ["st_dry", "st_press", "st_spawn", "st_bed", "rack_s", "rack_m", "rack_l"]:
		x += float(s.db.furniture[fid]["size"][0]) / 2.0
		var k := _set_up(s, "warehouse", fid, x, c.y + 2.2, 2)
		x += float(s.db.furniture[fid]["size"][0]) / 2.0 + 0.3
		if fid.begins_with("rack"):
			for id in ["soil", "soil_long", "soil_xl", "fertilizer", "pgr", "speed_grow", "jar", "acid", "phosphorus", "iodine", "horse_canister", "haribo_whisky", "v_bar_gold", "v_bar_silver", "bomb", "rdx", "seed_og", "bud_purple", "viagra", "grain_bag"]:
				(s.storages[k]["inv"] as Inventory).add(id, 1)
	# a furnished flat in the bungalow and the room
	s.rent_property("bungalow")
	var b: Rect2 = Layout.AREAS["bungalow"]["rect"]
	var bc := b.get_center()
	x = bc.x + 0.2
	for fid in ["closet_s", "closet_m", "closet_l", "closet_xl"]:
		x += float(s.db.furniture[fid]["size"][0]) / 2.0
		_set_up(s, "bungalow", fid, x, bc.y - 1.3, 2)
		x += float(s.db.furniture[fid]["size"][0]) / 2.0 + 0.1
	s.rent_property("mansion")
	var m: Rect2 = Layout.AREAS["mansion"]["rect"]
	var mc := m.get_center()
	var hall := [["table_wood", -3.4, 4.6, 2], ["table_metal", -2.1, 4.6, 2], ["table_plastic", -0.8, 4.6, 2], ["coffee_table", 0.6, 4.6, 2], ["toilet_used", 1.8, 4.6, 2], ["toilet_gold", 2.6, 4.6, 2], ["safe", 3.5, 4.6, 2], ["mat_1", -3.4, 2.2, 0], ["mat_2", -1.6, 2.2, 0], ["rug_persian", 1.4, 2.2, 0]]
	for e in hall:
		_set_up(s, "mansion", e[0], mc.x + e[1], mc.y + e[2], e[3])
	# picture wall
	s.rent_property("lockup")
	var l: Rect2 = Layout.AREAS["loft"]["rect"]
	s.rent_property("loft")
	var wz := l.position.y + 0.1
	var lx := l.position.x + 0.9
	for e in [["art_1", 0.0, 2.2], ["art_2", 1.4, 2.1], ["art_3", 2.6, 2.1], ["art_4", 4.1, 2.1], ["art_5", 5.5, 2.0], ["art_6", 6.6, 2.0], ["sign_wood", 1.5, 1.5], ["sign_metal", 2.7, 1.5], ["wall_lamp_old", 0.0, 1.5], ["wall_lamp_new", 6.7, 1.3], ["clock_wall", 3.7, 1.5], ["wall_shelf", 4.8, 1.3]]:
		_set_up(s, "loft", e[0], lx + e[1], wz, 0, {"y": e[2]})
	_rebuild_furniture()
	await _wait(1.0)
	_aim(Vector3(g.x - 0.2, 0.1, g.y + 5.0), Vector3(g.x - 0.8, 1.1, g.y))
	await _shot("b_0_grow")
	_aim(Vector3(g.x - 3.0, 0.1, g.y + 2.6), Vector3(g.x - 3.6, 1.0, g.y))
	await _shot("b_1_tents")
	_aim(Vector3(g.x + 0.4, 0.1, g.y + 2.9), Vector3(g.x + 0.4, 1.1, g.y))
	await _shot("b_2_racks")
	_aim(Vector3(c.x - 4.0, 0.1, c.y + 1.2), Vector3(c.x - 4.6, 0.8, c.y - 1.2))
	await _shot("b_3_stations")
	_aim(Vector3(c.x, 0.1, c.y + 1.2), Vector3(c.x + 0.6, 0.8, c.y - 1.2))
	await _shot("b_4_stations")
	_aim(Vector3(c.x - 5.2, 0.1, c.y + 5.0), Vector3(c.x - 5.2, 0.8, c.y + 2.2))
	await _shot("b_5_stations")
	_aim(Vector3(c.x + 1.6, 0.1, c.y + 5.4), Vector3(c.x + 1.8, 0.9, c.y + 2.2))
	await _shot("b_6_racks")
	_aim(Vector3(bc.x + 2.8, 0.1, bc.y + 2.6), Vector3(bc.x + 3.0, 0.9, bc.y - 1.3))
	await _shot("b_7_closets")
	_aim(Vector3(mc.x, 0.1, mc.y - 0.6), Vector3(mc.x, 0.5, mc.y + 3.6))
	await _shot("b_8_hall")
	_aim(Vector3(mc.x + 0.6, 0.1, mc.y + 6.6), Vector3(mc.x - 0.2, 0.2, mc.y + 3.4))
	await _shot("b_8_hall_back")
	_aim(Vector3(l.get_center().x, 0.1, l.position.y + 4.4), Vector3(l.get_center().x, 1.7, l.position.y))
	await _shot("b_9_wall")

func _home_panels(s: GameSession) -> void:
	_grow_room(s)
	_rebuild_furniture()
	var g: Vector2 = Rect2(Layout.AREAS["garage_west"]["rect"]).get_center()
	_aim(Vector3(g.x - 4.2, 0.1, g.y + 2.4), Vector3(g.x - 4.4, 1.0, g.y))
	for id in ["soil_xl", "seed_og", "seed_crack", "watering_can", "spray_bottle", "fertilizer", "pgr", "speed_grow"]:
		s.player_inv.add(id, 2 if not id in ["watering_can", "spray_bottle"] else 1)
	await _shot("c_0_prompt")
	var keys: Array = s.grow.plants.keys()
	for i in [3, 0]:
		world.ui.open_grow(keys[i])
		await _icons_done()
		await _shot("c_1_grow_%d" % i)
		await _close_ui()
	s.grow.plants[keys[4]] = s.grow.empty_pot()
	world.ui.open_grow(keys[4])
	await _icons_done()
	await _shot("c_1_grow_empty")
	await _close_ui()
	world.placement.toggle()
	await _wait(0.2)
	world.placement.cat = "grow"
	world.placement._open_catalog()
	await _icons_done()
	await _shot("c_2_catalog")
	world.placement._close_catalog()
	world.placement.buy_and_hold("art_4")
	_aim(Vector3(g.x + 3.4, 0.1, g.y + 2.0), Vector3(g.x + 3.6, 1.6, g.y + 6.0))
	await _shot("c_3_place_wall")
	world.placement.stop()
	for id in ["weed", "vex", "kessler", "fuel"]:
		world.ui.open_shop(id)
		await _icons_done()
		await _shot("c_4_shop_" + id)
		await _close_ui()
	var k := _set_up(s, "garage_west", "closet_xl", g.x, g.y + 3.0, 0)
	for id in s.db.items.keys().slice(0, 34):
		(s.storages[k]["inv"] as Inventory).add(id, 1)
	world.ui.open_container(s.storages[k]["inv"], Loc.t("furn.closet_xl"))
	await _icons_done()
	await _shot("c_5_closet")
	await _close_ui()
	world.ui.open_estate("mansion")
	await _shot("c_6_estate")
	await _close_ui()
	world.ui.open_laptop()
	await _wait(0.4)
	(world.ui.current as PhonePanel).open_app(11)
	await _icons_done()
	await _shot("c_7_gullbox")
	await _close_ui()

func _hold(id: String) -> void:
	var inv := Game.session.player_inv
	if inv.count(id) <= 0:
		inv.add(id, 1)
	for i in inv.size():
		if inv.get_slot(i) != null and inv.get_slot(i).id == id:
			if i > 7:
				inv.swap(i, 7)
			world.player.hotbar_index = mini(i, 7)
			return

func _home_gadgets(s: GameSession) -> void:
	# hats side by side
	for i in 3:
		var n := Node3D.new()
		world.add_child(n)
		n.global_position = Vector3(-14.0, 0.07, -6.8 + i * 1.1)
		n.rotation.y = PI / 2
		Character.build(n, {"skin": "#d8a878", "shirt": ["#3a6a7a", "#b04a5a", "#5a8a4a"][i], "pants": "#26282e", "hair": "#3a2415", "hair_style": ["beerhat", "mushroom", "beerhat"][i]})
	_aim(Vector3(-16.3, 0.1, -5.7), Vector3(-14, 1.5, -5.7))
	await _shot("d_0_hats")
	_aim(Vector3(-20, 0.1, -5.5), Vector3(4, 1.6, -5.5))
	for id in ["watering_can", "trash_grabber", "trash_bag", "seed_og", "haribo_whisky", "bomb", "rdx", "flashlight", "g_marsh"]:
		_hold(id)
		await _wait(0.5)
		await _icons_done()
		await _shot("d_1_hold_" + id)
	_aim(Vector3(-9, 0.1, 1.5), Vector3(4, 1.6, 3.5))
	world.player.set_third_person(true)
	world.player._set_ride("bmx")
	await _wait(1.0)
	await _shot("d_2_bmx")
	world.player._set_ride("")
	world.player.set_third_person(false)
	s.clock.total_minutes = s.clock.day() * 1440 + 23 * 60
	world.skies.snap()
	await _wait(1.5)
	_aim(SouthSide.FUEL + Vector3(-14, 0.1, 14.0), SouthSide.FUEL + Vector3(-22, 0.4, 24.0))
	await _shot("d_3_dark")
	_hold("flashlight")
	world.gadgets.toggle_torch()
	await _shot("d_3_torch")
	world.gadgets.toggle_torch()
	await _home_bomb(s)

func _home_bomb(s: GameSession) -> void:
	s.clock.total_minutes = s.clock.day() * 1440 + 40 * 60
	world.skies.snap()
	await _wait(1.5)
	_aim(Vector3(-20, 0.1, -1.5), Vector3(-6, 1.0, -1.5))
	_hold("bomb")
	world.gadgets.trigger()
	await _wait(0.9)
	await _snap("d_4_fuse")
	for i in 400:
		if world.gadgets.blasts > 0:
			break
		await get_tree().process_frame
	await _wait(0.12)
	await _snap("d_5_boom")
	await _wait(0.35)
	await _snap("d_6_smoke")
	await _wait(0.4)
	await _snap("d_7_smoke")

func _venue(id: String) -> Rect2:
	return CityPlan.shared().venues[id]["rect"]

func _goods_shops(s: GameSession) -> void:
	for id in ["weed", "shisha"]:
		var r := _venue(id)
		var c := r.get_center()
		_aim(Vector3(c.x + 3.0, 0.1, r.end.y + 9.5), Vector3(c.x, 3.0, r.end.y))
		await _shot("a_%s_0_front" % id)
		_aim(Vector3(c.x + 1.0, 0.1, r.end.y - 1.4), Vector3(c.x - 0.6, 1.5, r.position.y))
		await _shot("a_%s_1_inside" % id)
		_aim(Vector3(c.x + 0.6, 0.1, c.y + 1.2), Vector3(r.position.x, 1.0, c.y + 0.6))
		await _shot("a_%s_2_left" % id)
		_aim(Vector3(c.x - 1.6, 0.1, c.y + 0.5), Vector3(r.end.x, 1.0, c.y + 1.4))
		await _shot("a_%s_3_right" % id)
	world.ui.open_shisha()
	var p := world.ui.current as ShishaPanel
	await _shot("a_s_0_flavours")
	p._start("grape")
	p._btn = true
	await _wait(1.0)
	await _snap("a_s_1_draw")
	p._btn = false
	p.amount = 0.72
	p._holding = true
	await _wait(1.0)
	await _snap("a_s_2_rings")
	await _wait(1.2)
	p.amount = 0.5
	p._holding = true
	await _wait(0.8)
	await _snap("a_s_3_cloud")
	await _close_ui()
	_aim(SouthSide.FUEL + Vector3(1.2, 0.1, 1.2), SouthSide.FUEL + Vector3(-3.6, 0.9, 3.4))
	await _shot("a_f_0_shelf")
	_aim(SouthSide.FUEL + Vector3(-1.2, 0.1, 1.2), SouthSide.FUEL + Vector3(3.6, 0.9, 3.4))
	await _shot("a_f_1_shelf")

func _goods_places(s: GameSession) -> void:
	for pid in ["lockup", "garage_west", "loft", "house", "garage", "barn"]:
		var a: Rect2 = Layout.AREAS[pid]["rect"]
		var c := a.get_center()
		var out := -1.0 if pid == "barn" else 1.0
		var face := a.position.y if pid == "barn" else a.end.y
		_aim(Vector3(c.x + (2.0 if pid == "loft" else 4.5), 0.1, face + out * 10.0), Vector3(c.x, 2.0, face))
		world.ui.hud.visible = false
		await _shot("b_%s_0_front" % pid)
		world.ui.hud.visible = true
	for pid in ["lockup", "garage_west", "loft", "house"]:
		s.rent_property(pid)
		var a: Rect2 = Layout.AREAS[pid]["rect"]
		var c := a.get_center()
		for uid in s.db.properties[pid]["storages"]:
			for g in ["donut", "cola_can", "chili", "petrol", "banana", "milk", "corn"]:
				(s.storages[uid]["inv"] as Inventory).add(g, 2)
		_aim(Vector3(c.x + 0.8, 0.1, a.end.y - 0.7), Vector3(c.x - 0.8, 1.1, a.position.y))
		await _shot("b_%s_1_inside" % pid)
		_aim(Vector3(a.end.x - 1.8, 0.1, a.end.y - 1.0), Vector3(a.position.x, 0.8, c.y))
		await _shot("b_%s_2_west" % pid)
		_aim(Vector3(c.x + (0.9 if pid == "house" else -1.5), 0.1, a.end.y - 1.0), Vector3(a.end.x, 0.8, c.y - 1.0))
		await _shot("b_%s_3_east" % pid)
	# boulder with the pickaxe
	s.player_inv.add("pickaxe", 1)
	for i in s.player_inv.size():
		if s.player_inv.get_slot(i) != null and s.player_inv.get_slot(i).id == "pickaxe":
			world.player.hotbar_index = i
	world.boulders.refresh()
	for i in world.boulders.nodes.keys().slice(0, 2):
		var q: Vector3 = (world.boulders.nodes[i] as Node3D).global_position
		_aim(q + Vector3(0.3, 0.1, 2.0), q + Vector3(0, 0.4, 0))
		await _shot("b_rock_%d" % i)

func _goods_panels(s: GameSession) -> void:
	s.rent_property("lockup")
	s.buy_property("garage_west")
	world.ui.open_estate("loft")
	await _shot("c_0_estate")
	await _close_ui()
	for id in ["fuel", "weed", "kessler"]:
		world.ui.open_shop(id)
		await _icons_done()
		await _shot("c_1_shop_" + id)
		await _close_ui()
	s.player_inv.add("lighter", 1)
	for id in ["preroll_og", "red_bolt", "donut", "beans", "paracetamol", "mouthwash", "hairspray", "tomato"]:
		s.player_inv.add(id, 3)
	s.vitals.apply("coffee_beans", Vitals.use_of(s.db, "coffee_beans"))
	world.player.hotbar_index = 3
	world.ui.open_bag()
	(world.ui.current as BagPanel).refresh()
	await _icons_done()
	await _shot("c_2_bag")
	await _close_ui()
	world.ui.open_phone()
	await _shot("c_3_phone")
	await _close_ui()
	_aim(Vector3(-20, 0.1, -5.5), Vector3(4, 1.6, -5.5))
	for id in ["preroll_og", "red_bolt", "donut"]:
		for i in 9:
			if s.player_inv.get_slot(i) != null and s.player_inv.get_slot(i).id == id:
				world.player.hotbar_index = i
		await _wait(0.4)
		await _shot("c_4_hold_" + id)
		world.hand_use.trigger()
		while world.hand_use._t >= 0.0 and world.hand_use._t < HandUse.GESTURE * 0.45:
			await get_tree().process_frame
		await _snap("c_4_use_" + id)
		while world.hand_use.busy():
			await get_tree().process_frame
		await _snap("c_4_after_" + id)
	# the new looks side by side
	s.vitals.high_until = 0
	var fx := ["gassy", "big_fro", "ghostly", "tomato_red", "popcorn", "oily"]
	for i in fx.size():
		var n := Node3D.new()
		world.add_child(n)
		n.global_position = Vector3(-14.0, 0.07, -7.4 + i * 1.15 + 0.6)
		n.rotation.y = PI / 2
		Character.build(n, {"skin": "#d8a878", "shirt": ["#3a6a7a", "#b04a5a", "#5a8a4a", "#333a55", "#c8963a", "#e6e2da"][i], "pants": "#26282e", "hair": "#3a2415", "hair_style": "short"})
		Character.show_effects(n, fx[i], 60.0)
	world.player.hotbar_index = 8
	_aim(Vector3(-18.6, 0.1, -3.9), Vector3(-14, 1.1, -3.9))
	await _wait(1.5)
	await _shot("c_5_effects")

func _close_ui() -> void:
	if world.ui.current != null:
		world.ui.current.close()
	await _wait(0.2)

func _guns_phone(s: GameSession) -> void:
	world.ui.open_phone()
	await _icons_done()
	await _shot("a_00_phone_home")
	var ph := world.ui.current as PhonePanel
	for i in [10, 11]:
		ph.open_app(i)
		await _icons_done()
		await _wait(1.0)
		await _shot("a_%02d_phone_app" % i)
	await _close_ui()
	s.mail.order({"uv_frame": 1, "baggie": 40}, "room", true)
	s.advance_minutes(50)
	s.mail.order({"laptop_desk": 1, "shelf_metal": 1} if s.db.furniture.has("shelf_metal") else {"laptop_desk": 1}, "room", false)
	world.ui.open_laptop()
	ph = world.ui.current as PhonePanel
	await _icons_done()
	await _shot("a_20_laptop_home")
	for i in 15:
		ph.open_app(i)
		await _icons_done()
		await _wait(0.6)
		await _shot("a_%02d_laptop_app" % (30 + i))
		if i == 2:
			ph.graph.select("juno")
			await _shot("a_32b_contact")
			ph.show_district("saltwick")
			await _shot("a_32c_district")
	await _close_ui()

func _guns_places(s: GameSession) -> void:
	_aim(Vector3(-34, 0.1, -62.5), Vector3(-34.5, 3.4, -70))
	await _shot("b_00_guns_front")
	_aim(Vector3(-36.5, 0.1, -71.5), Vector3(-37.5, 1.7, -81))
	await _shot("b_01_guns_inside")
	_aim(Vector3(-31.2, 0.1, -72.4), Vector3(-31.2, 1.5, -81))
	s.player_inv.add("g_heron", 1)
	s.player_inv.add("ammo_pistol", 50)
	s.guns.buy_licence()
	world.player.hotbar_index = 0
	s.guns.reload("g_heron")
	await _wait(1.0)
	await _shot("b_02_range")
	world.gunplay.fire()
	await _snap("b_03_range_shot")
	await _wait(0.5)
	await _shot("b_04_range_hit")
	_aim(Vector3(-16.6, 0.1, -5.5), Vector3(-16.2, 0.3, -8.6))
	s.mail.order({"baggie": 40}, "room", true)
	s.advance_minutes(50)
	await _wait(1.5)
	await _shot("b_05_parcel")
	_aim(Vector3(-89, 0.1, 122), Vector3(-89, 1.6, 113))
	await _shot("b_06_camper")
	_aim(Vector3(-86.6, 0.65, 114.2), Vector3(-92, 1.4, 113.2))
	await _shot("b_07_camper_in")
	_aim(Vector3(-90.4, 0.65, 114.2), Vector3(-85.5, 1.2, 113.0))
	await _shot("b_08_camper_in2")
	_aim(Vector3(101.6, 0.1, 71.0), Vector3(101.6, 0.2, 68.4))
	await _shot("b_09_lost_board")
	s.clock.total_minutes = s.clock.day() * 1440 + 23 * 60
	s.weather.forced = "clear"
	await _wait(1.5)
	world.skies.snap()
	_aim(Vector3(96.5, 0.1, 50.5), Vector3(96.5, 1.7, 38))
	world.shady._refresh()
	await _shot("b_10_market")
	_aim(Vector3(88.9, 0.1, 42.0), Vector3(88.9, 1.4, 38))
	await _shot("b_11_market_stall")
	_aim(Vector3(117.2, 0.1, 50.0), Vector3(117.2, 2.4, 43))
	await _shot("b_12_keel_front")
	_aim(Vector3(117.2, 0.1, 42.6), Vector3(117.2, 1.3, 34))
	await _shot("b_13_keel_inside")

func _guns_panels(s: GameSession) -> void:
	world.ui.open_guns(false)
	await _icons_done()
	await _shot("c_00_guns_panel")
	await _close_ui()
	s.clock.total_minutes = s.clock.day() * 1440 + 23 * 60
	world.ui.open_guns(true)
	await _icons_done()
	await _shot("c_01_keel_panel")
	await _close_ui()
	s.player_inv.add("cocaine", 20, 70)
	s.player_inv.add("lumen_vial", 12, 85)
	s.player_inv.add("baggie", 30)
	s.player_inv.add("coke_brick", 3, 70)
	s.police.at_least(2)
	for k in ["goods", "bulk", "papers"]:
		world.ui.open_market(k)
		await _icons_done()
		await _shot("c_02_market_" + k)
		await _close_ui()
	world.ui.open_vehicles()
	await _icons_done()
	await _shot("c_03_boards")
	await _close_ui()
	world.ui.open_bag()
	await _icons_done()
	await _shot("c_04_bag")
	await _close_ui()
	world.ui.open_search(func(_ok: bool) -> void: pass)
	var sp := world.ui.current as SearchPanel
	sp.set_process(false)
	for k in 30:
		sp.step(0.05, 0, false)
	sp.view.queue_redraw()
	await _icons_done()
	await _shot("c_05_search")
	await _close_ui()
	for k in ["parcel", "bag", "jar"]:
		world.ui.open_unpack(k, "coke_brick" if k == "bag" else "lumen_vial", func() -> String: return "40 × Baggie")
		var up := world.ui.current as UnpackPanel
		up.set_process(false)
		up._advance(0.45)
		up.view.queue_redraw()
		await _shot("c_06_unpack_" + k)
		up.set_process(true)
		up._advance(1.0)
		up._pour = 0.99
		await _wait(2.0)
		await _shot("c_07_unpacked_" + k)
		await _close_ui()
	s.clock.total_minutes = (s.clock.day() + 1) * 1440 + 12 * 60
	world.skies.snap()
	var yard := World.ROOM + Vector3(0.4, 0.05, 0.6)
	_aim(yard, World.ROOM + Vector3(-1.68, 0.8, -3.05))
	await _shot("c_08_room_laptop")
	world.placement.toggle()
	s.mail.put_stored("uv_frame")
	world.placement.buy_and_hold("uv_frame", true)
	_aim(yard + Vector3(0, 0, 0.8), World.ROOM + Vector3(0.2, 0.0, -1.4))
	await _wait(1.0)
	await _shot("c_09_ghost")
	world.placement._put_back()
	world.placement._open_catalog()
	await _icons_done()
	await _shot("c_10_catalog")
	world.placement.stop()

func _run_town_shots() -> void:
	Game.new_session("ci_town_shots", 788)
	_start_world()
	var s := Game.session
	if OS.has_environment("AH_LATE"):
		await _wait(1.0)
		await _life_shots()
		get_tree().quit(0)
		return
	s.rank = 4
	s.wallet.bank = 60000
	s.wallet.cash = 2000
	s.weather.forced = "clear"
	s.clock.total_minutes = 11 * 60
	await _wait(1.0)
	world.skies.snap()
	_aim(Vector3(-2, 0.1, -64.0), Vector3(-2, 3.2, -70))
	await _shot("t_00_clothes_front")
	_aim(Vector3(-2, 0.1, -70.8), Vector3(-1.4, 1.2, -78))
	await _shot("t_01_clothes_inside")
	_aim(Vector3(3.6, 0.1, -72.5), Vector3(-5, 1.0, -79))
	await _shot("t_02_clothes_inside2")
	world.ui.open_clothes()
	for id in ["jacket_velvet", "tee_black", "chain_gold", "fedora", "shades", "pants_white", "shoes_gold"]:
		s.wardrobe.buy(id)
	(world.ui.current as ClothesPanel).tab = "jacket"
	world.ui.current.refresh()
	await _wait(0.4)
	await _shot("t_03_clothes_panel")
	world.ui.current.close()
	world.player.set_third_person(true)
	_aim(Vector3(-10, 0.1, -62.0), Vector3(-40, 1.0, -62))
	world.player.arm.rotation.y = PI
	await _shot("t_04_me")
	world.player.arm.rotation.y = 0
	world.player.set_third_person(false)
	_aim(Vector3(14.2, 0.1, -63.8), Vector3(14.6, 3.0, -70))
	await _shot("t_05_pawn_front")
	_aim(Vector3(14.25, 0.1, -71.0), Vector3(13.6, 1.4, -80))
	await _shot("t_06_pawn_inside")
	s.player_inv.add("v_watch", 2)
	s.player_inv.add("v_camera", 1)
	world.ui.open_pawn()
	await _wait(12.0)
	await _shot("t_07_pawn_panel")
	world.ui.current.close()
	_aim(Vector3(81, 0.1, -64), Vector3(81, 3.4, -86))
	await _shot("t_08_autos_front")
	_aim(Vector3(81.5, 0.1, -87.4), Vector3(74, 0.7, -95))
	await _shot("t_09_showroom")
	_aim(Vector3(81.5, 0.1, -87.4), Vector3(90, 0.7, -95))
	await _shot("t_10_showroom2")
	_aim(Vector3(66.5, 0.1, -76.5), Vector3(84, 1.4, -82))
	await _shot("t_11_trucks")
	for m in ["zephyr", "docker"]:
		world.ui.open_autos(m)
		await _wait(0.3)
		await _shot("t_12_autos_" + m)
		world.ui.current.close()
	var id := int(s.fleet.buy("bandit", 0)["id"])
	s.fleet.lease("mule", 0)
	world.ui.open_autos()
	(world.ui.current as AutosPanel)._page(true)
	await _shot("t_13_garage")
	world.ui.current.close()
	_aim(Vector3(76, 0.1, -66.5), Vector3(73, 0.8, -75))
	await _shot("t_14_yard")
	world.fleet_view.enter(id)
	world.player.global_position = Vector3(20, 0.1, -59.5)
	world.player.rotation.y = PI / 2
	await _wait(0.3)
	await _shot("t_15_drive_first")
	world.player.set_third_person(true)
	await _shot("t_16_drive_third")
	s.clock.total_minutes = 22 * 60
	world.skies.snap()
	await _wait(0.6)
	await _shot("t_17_drive_night")
	world._exit_car()
	await _wait(0.3)
	world.player.set_third_person(false)
	s.clock.total_minutes = 1440 + 13 * 60
	world.skies.snap()
	var arms := ["w_bat", "w_machete", "w_knife", "w_baton", "w_knuckles", "w_golf", "w_tennis", "w_bottle"]
	for i in arms.size():
		s.player_inv.take_from_slot(0, 99)
		s.player_inv.add(arms[i], 1)
		world.player.select_hotbar(0)
		_aim(Vector3(-60, 0.1, -40), Vector3(-60, 1.2, -60))
		await _shot("u_%02d_%s" % [i, arms[i]])
	s.player_inv.take_from_slot(0, 99)
	s.player_inv.add("w_bat", 1)
	var who: Array = world.passersby.slice(0, 3)
	for k in 3:
		var n: Passerby = who[k]
		n.active_from = 0
		n.active_to = 24
		n.add_to_group("muggers")
		n.path = PackedVector3Array()
		n.pause = 9.0
		n.global_position = Vector3(-61 + k * 1.1, 0, -42.0)
	await _wait(0.3)
	world.melee.swing()
	await _wait(0.2)
	await _snap("u_10_hit")
	for k in 6:
		world.melee.swing()
		await _wait(0.8)
	await _snap("u_11_fight")
	world.player.set_third_person(true)
	world.melee.swing()
	await _wait(0.15)
	await _snap("u_12_third")
	await _life_shots()
	print("TOWN exit ride='%s' pos=%s car=%s" % [world.player.ride, world.player.global_position, s.fleet.get_car(id)["pos"]])
	get_tree().quit(0)

func _run_city_shots() -> void:
	Game.new_session("ci_city_shots", 787)
	_start_world()
	var s := Game.session
	s.clock.total_minutes = s.clock.day() * 1440 + 13 * 60
	await _wait(2.0)
	print("batch nodes: ", world.city.get_child_count(), " trees ", world.city.greenery.tree_count, " plants ", world.city.greenery.plant_count, " lots ", world.city.plan.lots.size())
	world.ui.visible = false
	var views := [["overview", Vector3(-40, 190, 190), Vector3(10, 0, 0)], ["north", Vector3(-60, 40, -110), Vector3(10, 0, -40)], ["south", Vector3(-70, 30, 130), Vector3(-10, 0, 60)], ["harbour", Vector3(30, 22, 75), Vector3(60, 0, 20)], ["heron", Vector3(150, 25, 60), Vector3(225, 0, 25)]]
	for i in views.size():
		_fly(views[i][1], views[i][2])
		await _wait(0.5)
		await _shot("v_%02d_%s" % [i, views[i][0]])
	world.player.camera.make_current()
	var walks := [["beacon", Vector3(-45, 0.1, -55.6), Vector3(0, 3, -66)], ["beacon_east", Vector3(20, 0.1, -58), Vector3(-30, 3, -58)], ["cedar", Vector3(-80, 0.1, 82), Vector3(-50, 1.5, 94)], ["park", Vector3(42, 0.1, -72), Vector3(42, 1, -90)], ["woods", Vector3(-100, 0.1, 111), Vector3(-72, 1.5, 128)],
		["west", Vector3(-140, 0.1, -5.5), Vector3(-100, 2, -2)], ["industry", Vector3(140, 0.1, -48), Vector3(110, 2, -46)], ["core", Vector3(-50, 0.1, 5.8), Vector3(0, 3, -3)], ["island", Vector3(204, 0.1, 17), Vector3(240, 1.5, 40)], ["court", Vector3(-91, 0.1, 6.5), Vector3(-91, 1, 20)]]
	for i in walks.size():
		_aim(walks[i][1], walks[i][2])
		await _wait(0.6)
		await _shot("w_%02d_%s" % [i, walks[i][0]])
	var wx := [["dawn", 6.6, "clear", Vector3(-45, 0.1, -55.6), Vector3(0, 6, -60)], ["dusk", 19.3, "clear", Vector3(66, 0.1, 46), Vector3(20, 2, 34)], ["night", 23.0, "clear", Vector3(20, 0.1, -56), Vector3(-30, 4, -66)], ["rain", 15.0, "rain", Vector3(-45, 0.1, 5.8), Vector3(0, 3, -3)],
		["storm", 22.0, "storm", Vector3(-20, 0.1, -108), Vector3(-20, 14, -140)], ["fog", 8.0, "fog", Vector3(-80, 0.1, 82), Vector3(-50, 1.5, 94)], ["night_rain", 22.0, "rain", Vector3(-10, 0.1, -66), Vector3(-45, 3, -60)], ["cloudy", 12.0, "cloudy", Vector3(46, 0.1, -80), Vector3(42, 1, -92)]]
	for i in wx.size():
		var e: Array = wx[i]
		s.weather.forced = e[2]
		s.clock.total_minutes = s.clock.day() * 1440 + int(float(e[1]) * 60)
		_aim(e[3], e[4])
		world.skies.snap()
		await _wait(1.6)
		if e[2] == "storm":
			world.player.rotation.y = 0.0
			world.skies.strike()
			await get_tree().process_frame
			await get_tree().process_frame
			get_viewport().get_texture().get_image().save_png(shots_dir.path_join("x_%02d_%s.png" % [i, e[0]]))
			continue
		await _shot("x_%02d_%s" % [i, e[0]])
	s.weather.forced = ""
	world.ui.visible = true
	world.ui.open_phone()
	await _wait(0.4)
	var ph := world.ui.current as PhonePanel
	ph.open_app(4)
	await _shot("y_00_map_near")
	ph.map_view.show_all()
	await _shot("y_01_map_all")
	print("fps ", Engine.get_frames_per_second(), " draw ", RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME), " prims ", RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME))
	get_tree().quit(0)

## Graphics review: the same fixed views every time, for before/after
## pictures. AH_PART picks views by name prefix (comma separated).
func _run_look_shots() -> void:
	Game.new_session("ci_look_shots" + OS.get_environment("AH_PART").replace(",", ""), 787)
	_start_world()
	var s := Game.session
	await _wait(1.0)
	world.ui.visible = false
	var views := [
		["a_room", 13.0, "clear", World.ROOM + Vector3(3.2, 0.1, 2.4), World.ROOM + Vector3(-2.2, 1.0, -2.2)],
		["a_shop", 13.0, "clear", World.SHOP + Vector3(0.6, 0.1, 2.6), World.SHOP + Vector3(-0.2, 1.3, -2.0)],
		["b_core", 15.0, "clear", Vector3(-44, 0.1, 5.8), Vector3(-10, 3.2, -7)],
		["b_alley", 11.0, "clear", Vector3(-14, 0.1, 3.0), Vector3(-26, 3.0, -8)],
		["c_beacon", 14.0, "clear", Vector3(-45, 0.1, -55.6), Vector3(0, 4, -66)],
		["c_homes", 10.0, "clear", Vector3(-80, 0.1, 82), Vector3(-50, 2.5, 94)],
		["d_park", 13.0, "clear", Vector3(42, 0.1, -72), Vector3(42, 1.4, -90)],
		["d_woods", 16.0, "clear", Vector3(-100, 0.1, 111), Vector3(-72, 1.8, 128)],
		["e_dusk", 19.3, "clear", Vector3(66, 0.1, 46), Vector3(20, 2.5, 34)],
		["e_night", 23.0, "clear", Vector3(20, 0.1, -56), Vector3(-30, 4, -66)],
		["f_rain", 22.0, "rain", Vector3(-10, 0.1, -58), Vector3(-45, 3, -62)],
		["f_industry", 12.0, "cloudy", Vector3(140, 0.1, -48), Vector3(110, 2.6, -46)]]
	var want := OS.get_environment("AH_PART").split(",", false)
	for v in views:
		if not want.is_empty() and not Array(want).any(func(w: String) -> bool: return String(v[0]).begins_with(w)):
			continue
		s.weather.forced = v[2]
		s.clock.total_minutes = s.clock.day() * 1440 + int(float(v[1]) * 60)
		_aim(v[3], v[4])
		world.skies.snap()
		await _wait(1.2)
		await _shot(v[0])
	var part := func(id: String) -> bool: return want.is_empty() or Array(want).any(func(w: String) -> bool: return id.begins_with(w))
	if part.call("g_people"):
		s.weather.forced = "clear"
		s.clock.total_minutes = s.clock.day() * 1440 + 11 * 60
		_aim(Vector3(-19.0, 0.1, 4.6), Vector3(-19.6, 1.1, 0.0))
		world.skies.snap()
		var at := world.player.global_position
		var ids := ["pike", "hask", "dima", "juno"]
		var cast: Array = []
		for i in ids.size():
			var n := Node3D.new()
			world.add_child(n)
			var fwd := -world.player.global_basis.z
			var side := world.player.global_basis.x
			n.global_position = Vector3(at.x, 0.12, at.z) + fwd * (2.3 + 0.35 * (i % 2)) + side * (i - 1.5) * 0.72
			n.look_at(Vector3(at.x, n.global_position.y, at.z))
			cast.append(Character.build(n, Game.db.customers[ids[i]]["look"]))
		for k in 12:
			await _wait(0.1)
			for c in cast:
				Character.alive(c, 1.0)
		await _shot("g_people")
	if part.call("k_hands"):
		s.weather.forced = "clear"
		s.clock.total_minutes = s.clock.day() * 1440 + 11 * 60
		_aim(Vector3(-44, 0.1, 5.8), Vector3(-10, 2.4, -7))
		world.skies.snap()
		for id in ["w_bat", "w_knife", "g_pelican", "g_marsh"]:
			s.player_inv.slots[0] = null
			s.player_inv.add(id, 1, 50)
			world.player.hotbar_index = 0
			await _wait(1.0)
			await _shot("k_" + id)
	if part.call("m_menu"):
		# the picture behind the main menu (assets/menu/street.webp)
		get_window().size = Vector2i(1920, 1080)
		s.weather.forced = "clear"
		s.clock.total_minutes = s.clock.day() * 1440 + 22 * 60 + 30
		_aim(Vector3(9.6, 0.1, -58.4), Vector3(-34, 1.9, -61.7))
		world.skies.snap()
		var base := world.player.global_transform
		var here := func(right: float, ahead: float) -> Vector3: return base * Vector3(right, 0.02, -ahead)
		var crew := [["pike", 0.55, 3.6], ["dima", 1.35, 4.4], ["juno", 2.0, 3.7], ["hask", 3.1, 4.4]]
		for c in crew:
			var n := Node3D.new()
			world.add_child(n)
			n.global_position = here.call(c[1], c[2])
			n.look_at(Vector3(base.origin.x, n.global_position.y, base.origin.z))
			Character.alive(Character.build(n, Game.db.customers[c[0]]["look"]), 1.0)
		for l in [[Color(1.0, 0.72, 0.45), here.call(2.6, 1.2) + Vector3(0, 2.4, 0), 2.2, 6.0], [Color(1.0, 0.3, 0.75), here.call(-0.6, 5.0) + Vector3(0, 2.2, 0), 3.0, 5.0], [Color(0.2, 0.85, 0.95), here.call(3.6, 7.0) + Vector3(0, 2.4, 0), 3.0, 6.0]]:
			var o := OmniLight3D.new()
			o.light_color = l[0]
			o.light_energy = l[2]
			o.omni_range = l[3]
			world.add_child(o)
			o.global_position = l[1]
		await _wait(1.0)
		await _shot("m_menu")
	if part.call("n_title"):
		show_menu()
		await _wait(0.5)
		await _shot("n_title")
		get_tree().quit(0)
		return
	if part.call("h_phone"):
		for cid in s.customers:
			(s.customers[cid] as CustomerState).unlocked = true
			(s.customers[cid] as CustomerState).trust = 0.35 + 0.05 * (hash(cid) % 9)
		world.ui.visible = true
		get_viewport().disable_3d = true
		world.ui.open_phone()
		var ph := world.ui.current as PhonePanel
		ph.graph.select("hask")
		ph.open_app(2)
		while not PortraitFactory.instance().idle():
			await _wait(0.2)
		await _wait(1.0)
		await _shot("h_contacts")
		for m in [["dima", 100], ["mara", 101], ["juno", 102]]:
			s.send_message(m[0], "msg.mara.saltwick")
		ph.refresh()
		ph.open_app(1)
		await _wait(0.5)
		await _shot("h_messages")
		for app in [8, 9]:
			ph.open_app(app)
			await _wait(0.5)
			await _shot("h_app%d" % app)
	if OS.has_environment("AH_STAT"):
		var by := {}
		var tris := {}
		for m in world.find_children("*", "GeometryInstance3D", true, false):
			if not (m as Node3D).is_visible_in_tree():
				continue
			var mesh: Mesh = null
			var c := 1
			if m is MeshInstance3D:
				mesh = m.mesh
			elif m is MultiMeshInstance3D:
				mesh = m.multimesh.mesh
				c = m.multimesh.instance_count
			if mesh == null:
				continue
			if not tris.has(mesh):
				var t := 0
				for k in mesh.get_surface_count():
					var a := mesh.surface_get_arrays(k)
					t += (a[Mesh.ARRAY_INDEX].size() if a[Mesh.ARRAY_INDEX] != null else a[Mesh.ARRAY_VERTEX].size()) / 3
				tris[mesh] = t
			var path := str(world.get_path_to(m)).split("/")
			var key := path[0].lstrip("@").get_slice("@", 0)
			var o: Node = world.get_node(NodePath(path[0]))
			if o.get_script() != null:
				key = (o.get_script() as Script).resource_path.get_file()
			if m is MultiMeshInstance3D:
				key += " MM r%d t%d" % [int(m.visibility_range_end), tris[mesh]]
			if not by.has(key):
				by[key] = [0, 0, 0]
			by[key][0] += 1
			by[key][1] += c
			by[key][2] += tris[mesh] * c
		var ks: Array = by.keys()
		ks.sort_custom(func(x: String, y: String) -> bool: return by[x][2] > by[y][2])
		for k in ks.slice(0, 25):
			print("STAT ", k, " nodes ", by[k][0], " inst ", by[k][1], " tris ", by[k][2])
	print("draw ", RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME), " prims ", RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME))
	get_tree().quit(0)

func _icons_done() -> void:
	var f := IconFactory.instance()
	# software rendering: skip the street while the icons are being drawn
	get_viewport().disable_3d = true
	while f != null and (not f._queue.is_empty() or f._busy != ""):
		await _wait(0.2)
	get_viewport().disable_3d = false

## Tablet designer, tablet press and the new substances.
func _run_pill_shots() -> void:
	Game.new_session("ci_pill_shots", 786)
	_start_world()
	var s := Game.session
	s.wallet.earn(20000, "debug", "shots")
	s.add_xp(3000)
	s.clock.total_minutes = s.clock.day() * 1440 + 13 * 60
	s.rent_property("barn")
	s.buy_equipment("pill_press")
	var ids: Array = [String(s.pills[0]["id"])]
	for e in [["heart", 3, 0, "speckle", "smile", "mdma", "Herzklopfen"], ["star", 5, 4, "ring", "bolt", "c2b", "Nordstern"], ["hexagon", 8, 9, "split", "crown", "ketamine", "Kronjuwel"],
			["flower", 11, 2, "stripes", "eye", "mdma", "Pfauenauge"], ["shield", 9, 0, "split", "lantern", "c2b", "Hafenlicht"], ["triangle", 6, 7, "speckle", "mushroom", "ketamine", "Waldgeist"],
			["capsule", 10, 0, "split", "none", "cocaine", "Express"], ["drop", 12, 1, "ring", "moon", "mdma", "Mondtropfen"], ["square", 14, 15, "solid", "wave", "meth", "Brandung"]]:
		var d := PillDesign.default_design()
		d.merge({"shape": e[0], "c1": e[1], "c2": e[2], "pattern": e[3], "motif": PillDesign.motif_hex(PillDesign.MOTIFS[e[4]]), "main": e[5]}, true)
		ids.append(String(s.create_pill(d, e[6])["id"]))
	for id in ids.slice(0, 5) + ["mdma", "ketamine", "c2b"]:
		s.player_inv.add(id, 6, 70)
	await _wait(3.0)
	var press: Station = s.stations["barn_pill"]
	world.ui.open_pill_designer(press, PillDesign.recipe_id(ids[1]))
	await _wait(1.0)
	await _icons_done()
	await _wait(0.6)
	await _shot("t_01_designer")
	var dp := world.ui.current as PillDesignerPanel
	dp._set_field("shape", "star")
	dp._set_field("c1", 5)
	dp._set_field("pattern", "ring")
	dp._set_field("second", "ketamine")
	dp._set_field("additive", "glow_gel")
	dp._set_motif(PillDesign.motif_hex(PillDesign.MOTIFS["none"]))
	for i in 10:
		dp.paint(Vector2i(1 + i, 1 + i), true)
		dp.paint(Vector2i(10 - i, 1 + i), true)
		dp.paint(Vector2i(1 + i, 1), true)
		dp.paint(Vector2i(1 + i, 10), true)
	dp.name_edit.text = "Sanduhr"
	await _wait(0.8)
	await _shot("t_02_own_drawing")
	dp._save()
	press.input.add("mdma", 6, 65)
	press.input.add("ketamine", 6, 65)
	press.input.add("glow_gel", 6)
	press.input.add("press_powder", 6)
	await _wait(1.0)
	await _icons_done()
	await _wait(0.5)
	await _shot("t_03_press_panel")
	var pn := world.ui.current as StationPanel
	pn._on_start()
	for k in 3:
		var pm := pn.minigame as PressMinigame
		pm.hold()
		while pm.holding and pm.pressure < pm.zone_center:
			await get_tree().process_frame
		pm.release()
	await _wait(0.1)
	await _shot("t_04_stamped")
	while pn.minigame != null:
		await _wait(0.1)
	print("press job: ", press.job)
	world.ui.current.close()
	for id in ids.slice(0, 5):
		press.output.add(id, 9, 70)
	_aim(Barn.CENTER + Vector3(-0.2, 0.1, -1.0), Barn.CENTER + Vector3(0.0, 1.1, 1.2))
	await _wait(1.2)
	await _shot("t_05_press_barn")
	_aim(Barn.CENTER + Vector3(-0.5, 0.1, 0.25), Barn.CENTER + Vector3(-0.56, 0.8, 1.15))
	await _wait(0.5)
	await _shot("t_06_tray")
	var show := Node3D.new()
	world.add_child(show)
	for i in ids.size():
		var m := PillModels.pill(show, ids[i], 0.16)
		m.position = Vector3(-40.95 + (i % 5) * 0.42, 1.85 - (i / 5) * 0.42, 31.6)
		m.rotation = Vector3(-PI / 2 + 0.25, 0.25, 0)
		m.rotation.y = PI
	_aim(Vector3(-40.1, 0.1, 30.2), Vector3(-40.1, 1.62, 31.6))
	await _wait(0.5)
	await _shot("t_07_designs")
	world.ui.open_bag()
	await _wait(1.0)
	await _icons_done()
	await _shot("t_08_bag")
	world.ui.current.close()
	get_tree().quit(0)

## Rolling table, joints, cigarettes, kokarettes and the hand press.
func _run_roll_shots() -> void:
	Game.new_session("ci_roll_shots", 785)
	_start_world()
	var s := Game.session
	s.wallet.earn(9000, "debug", "shots")
	s.add_xp(3000)
	s.clock.total_minutes = s.clock.day() * 1440 + 13 * 60
	s.rent_property("barn")
	s.buy_equipment("roll_table")
	s.buy_equipment("desk_basic")
	var table: Station = s.stations["room_roller"]
	table.output.add("joint", 12, 70)
	table.output.add("kokarette", 6, 70)
	for e in [["joint", 8], ["cigarette", 20], ["kokarette", 6], ["tobacco", 10], ["rolling_papers", 40], ["filter_tip", 40], ["haze_herb", 12], ["coke_brick", 1]]:
		s.player_inv.add(String(e[0]), int(e[1]), 70)
	for id in ["cocaine", "roll_table"]:
		IconFactory.get_icon(id)
	await _wait(3.0)
	world.ui.open_station(table)
	await _wait(1.0)
	world.ui.current.close()
	while IconFactory.instance() != null and (not IconFactory.instance()._queue.is_empty() or IconFactory.instance()._busy != ""):
		await _wait(0.2)
	_aim(World.ROOM + Vector3(1.0, 0.1, 0.1), World.ROOM + Vector3(3.9, 0.7, 0.45))
	await _wait(0.8)
	await _shot("r_01_table_room")
	_aim(World.ROOM + Vector3(3.05, 0.1, 0.45), World.ROOM + Vector3(3.9, 0.85, 0.45))
	await _shot("r_02_table_close")
	table.input.add("haze_herb", 6)
	table.input.add("rolling_papers", 6)
	table.input.add("filter_tip", 6)
	world.ui.open_station(table)
	await _wait(1.5)
	var pn := world.ui.current as StationPanel
	pn.recipe_pick.select(pn.recipe_ids.find("roll_joint"))
	pn.refresh()
	await _shot("r_03_roll_panel")
	pn._on_start()
	await _wait(0.4)
	(pn.minigame as StirMinigame)._hit()
	await _wait(1.0)
	await _shot("r_04_rolling")
	(pn.minigame as StirMinigame)._hit()
	(pn.minigame as StirMinigame)._hit()
	while pn.minigame != null:
		await _wait(0.1)
	print("rolling job: ", table.job)
	world.ui.current.close()
	# hand press in the barn
	var press: Station = s.stations["barn_press"]
	press.input.add("cocaine", 20, 60)
	world.ui.open_station(press)
	await _wait(1.0)
	await _shot("r_05_press_panel")
	pn = world.ui.current as StationPanel
	pn._on_start()
	for k in 3:
		var pm := pn.minigame as PressMinigame
		pm.hold()
		while pm.holding and pm.pressure < pm.zone_center:
			await get_tree().process_frame
		if k == 1:
			await _shot("r_06_pressing")
		pm.release()
		if k == 2:
			await _wait(0.2)
			await _shot("r_07_brick_done")
	while pn.minigame != null:
		await _wait(0.1)
	print("press job: ", press.job)
	world.ui.current.close()
	s.advance_minutes(12)
	_aim(Barn.CENTER + Vector3(5.6, 0.1, -6.2), Barn.CENTER + Vector3(6.5, 1.15, -4.2))
	await _wait(1.0)
	await _shot("r_08_press_running")
	s.advance_minutes(30)
	press.output.add("coke_brick", 3, 65)
	await _wait(1.0)
	await _shot("r_09_bricks")
	var shop_at := s.clock.day() * 1440 + 13 * 60
	s.clock.total_minutes = shop_at
	world.ui.open_shop("kessler")
	await _wait(2.5)
	for sc in world.ui.current.find_children("*", "ScrollContainer", true, false):
		(sc as ScrollContainer).scroll_vertical = 900
	await _shot("r_10_shop")
	world.ui.current.close()
	world.ui.open_bag()
	await _wait(1.5)
	await _shot("r_11_bag")
	world.ui.current.close()
	get_tree().quit(0)

func _run_police_shots() -> void:
	Game.new_session("ci_police_shots", 784)
	_start_world()
	var s := Game.session
	s.wallet.earn(3000, "debug", "shots")
	s.clock.total_minutes = s.clock.day() * 1440 + 13 * 60
	await _wait(3.0)
	_aim(Vector3(-1.5, 0.1, 4.6), Vector3(-1.0, 2.9, -8))
	await _shot("p_01_station_day")
	var rng := RandomNumberGenerator.new()
	rng.seed = 11
	var line := Node3D.new()
	world.add_child(line)
	var kinds := ["patrol", "patrol", "sergeant", "traffic", "tactical"]
	for i in kinds.size() * 2:
		var n := Node3D.new()
		n.position = Vector3(20.0 + (i % 5) * 0.95 + (0.0 if i < 5 else 6.0), 0, 5.8)
		n.rotation.y = PI if i < 5 else 0.0
		line.add_child(n)
		Character.build(n, Uniform.look(kinds[i % 5], rng))
	_aim(Vector3(21.9, 0.1, 9.2), Vector3(21.9, 1.15, 5.8))
	await _shot("p_02_uniforms_front")
	_aim(Vector3(22.6, 0.1, 7.5), Vector3(22.4, 1.55, 5.8))
	await _shot("p_03_uniforms_close")
	_aim(Vector3(27.9, 0.1, 9.2), Vector3(27.9, 1.15, 5.8))
	await _shot("p_04_uniforms_back")
	line.queue_free()
	_aim(Vector3(-9.2, 0.1, -0.6), Vector3(-5.6, 0.75, -4.0))
	await _shot("p_05_car_front")
	_aim(Vector3(-2.6, 0.1, 0.2), Vector3(-5.0, 0.8, -4.0))
	await _shot("p_06_car_side")
	_aim(Vector3(1.5, 0.1, -8.6), Vector3(-2.2, 1.2, -13.0))
	await _shot("p_07_lobby")
	_aim(Vector3(1.6, 0.1, -13.4), Vector3(3.2, 1.0, -18.0))
	await _shot("p_08_office")
	_aim(Vector3(-0.4, 0.1, -13.4), Vector3(-4.2, 1.3, -17.5))
	await _shot("p_09_cells")
	s.police.at_least(2)
	world.player.set_physics_process(true)
	_aim(Vector3(-1.2, 0.1, -10.6), Vector3(-1.2, 1.4, -13.0))
	await _wait(0.4)
	await _shot("p_10_desk_fine")
	s.police.heat = 0.0
	s.police.at_least(1)
	world.street_life._bust()
	await _wait(0.5)
	await _shot("p_11_in_the_cell")
	s.clock.total_minutes = s.clock.day() * 1440 + 21 * 60
	await _wait(PoliceStation.CELL_TIME)
	_aim(Vector3(-3.5, 0.1, 4.8), Vector3(-1.0, 2.6, -8))
	await _shot("p_12_station_night")
	_aim(Vector3(-38.5, 0.1, 1.0), Vector3(-29.0, 1.0, -2.8))
	await _shot("p_13_checkpoint")
	s.police.at_least(5)
	_aim(Vector3(20.0, 0.1, 3.0), Vector3(12.0, 1.0, -0.5))
	world.street_life._car_x = 8.0
	world.street_life._car_dir = 1.0
	await _wait(0.6)
	var k := 0
	for o in world.street_life.officers:
		(o as Node3D).global_position = Vector3(12.5 + (k % 3) * 1.2, 0, -2.6 + (k / 3) * 1.4)
		k += 1
	await _shot("p_14_chase")
	s.police.heat = 0.0
	world.ui.open_phone()
	world.ui.current.open_app(4)
	await _shot("p_15_map")
	get_tree().quit()

func _run_e2e() -> void:
	var fails: Array = []
	Game.new_session("ci_e2e", 31337)
	_start_world()
	# the scripted walks go straight ahead; cars would stop right in the way
	world.traffic.set_active(false)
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
		# the handover window: put the products in the slots, press Done
		var dp := world.ui.current as DealPanel
		if dp == null:
			fails.append("deal window did not open")
		else:
			for i in s.player_inv.size():
				var st := s.player_inv.get_slot(i)
				if st != null and String(Game.db.item(st.id).get("category", "")) == "product":
					s.transfer(s.player_inv, i, dp.offer)
			dp._changed()
			if dp.done_btn.disabled:
				fails.append("deal window: Done stays disabled")
			dp._confirm()
			await _wait(0.2)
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
	fails.append_array(await _e2e_m2(s))
	fails.append_array(await _e2e_melee(s))
	fails.append_array(await _e2e_guns(s))
	fails.append_array(await _e2e_town(s))
	fails.append_array(await _e2e_goods(s))
	fails.append_array(await _e2e_home(s))
	fails.append_array(await _e2e_police(s))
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

## Mix effects in the game: station, new mix, bag card, effect book, street.
func _run_fx_shots() -> void:
	Game.new_session("ci_fx_shots", 91)
	_start_world()
	var s := Game.session
	s.wallet.cash = 5000
	s.add_xp(4000)
	await _wait(1.0)
	var full := "cyclops+high_beams+weightless+turbo+carrot_top+makeover+big_ideas+monsoon"
	full = Effects.join(Effects.tags(full))
	s.discovered["lumen"] = ["chill", "cloud_nine+weightless", "awake+electric+high_beams", "amber+carrot_top+tomato_red", "awake+big_ideas", "stardust+flicker", "chromed+crisp", full]
	s.player_inv.add("lumen_vial", 10, 92, full)
	s.name_mix("lumen_vial", full, "Monsun Express")
	var at := Vector3(-19.0, 0.1, 4.6)
	s.clock.total_minutes = s.clock.day() * 1440 + 15 * 60
	s.weather.forced = "clear"
	_aim(at, Vector3(-19.6, 1.35, 0.0))
	world.skies.snap()
	var mixes := ["halo+winged", full, "gilded+payday", "fishbowl+bubbly", "little_devil+lava"]
	var ids := ["pike", "hask", "dima", "juno", "sable"]
	var cast: Array = []
	for i in ids.size():
		var n := Node3D.new()
		world.add_child(n)
		var fwd := -world.player.global_basis.z
		var side := world.player.global_basis.x
		n.global_position = Vector3(at.x, 0.12, at.z) + fwd * (3.4 + 0.4 * (i % 2)) + side * (i - 2.0) * 1.15
		n.look_at(Vector3(at.x, n.global_position.y, at.z))
		cast.append(Character.build(n, Game.db.customers[ids[i]]["look"]))
		Character.show_effects(n, mixes[i], 300.0)
		(n.get_node("EffectFX/Rig") as EffectRig)._t = 2.0
	world.ui.visible = false
	for k in 25:
		await _wait(0.1)
		for c in cast:
			Character.alive(c, 1.0)
	await _shot("x_1_street")
	world.ui.visible = true
	world.ui._show_mix("lumen_vial", full, 92)
	await _wait(1.5)
	await _shot("x_2_new_mix")
	world.ui.current.close()
	world.ui.open_bag()
	await _wait(1.0)
	var grid := world.ui.current.find_children("*", "InvGrid", true, false)[0] as InvGrid
	for b: Control in grid.get_children():
		if (b as InvGrid.SlotButton).stack != null and (b as InvGrid.SlotButton).stack.variant != "":
			# what hovering the slot shows, no real mouse needed
			var card := PanelContainer.new()
			card.theme_type_variation = "TooltipPanel"
			card.add_child(b._make_custom_tooltip(""))
			world.ui.current.add_child(card)
			card.global_position = b.global_position + Vector2(50, 60)
	await _wait(1.0)
	await _shot("x_3_bag_card")
	world.ui.current.close()
	world.ui.open_phone()
	(world.ui.current as PhonePanel).open_app(5)
	await _wait(1.0)
	await _shot("x_4_effect_book")
	var sc := (world.ui.current as PhonePanel).recipes_box.get_parent()
	if sc is ScrollContainer:
		(sc as ScrollContainer).scroll_vertical = 640
	await _shot("x_5_effect_book")
	world.ui.current.close()
	get_tree().quit()
