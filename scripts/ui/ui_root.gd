class_name UIRoot
extends CanvasLayer
## Owns HUD + modal panels and routes global input (phone, pause, debug).

var hud: HUD
var debug: DebugOverlay
var player: Player
var current: ModalPanel
var world: Node

func build(p_player: Player, p_world: Node) -> void:
	player = p_player
	world = p_world
	add_to_group("ui_root")
	process_mode = Node.PROCESS_MODE_ALWAYS
	if IconFactory.instance() == null:
		var icons := IconFactory.new()
		icons.name = "IconFactory"
		add_child(icons)
		icons.warm_up(Game.db.items.keys() + Game.db.stations.keys() + Game.db.vehicles.keys())
	hud = HUD.new()
	add_child(hud)
	hud.build(player)
	debug = DebugOverlay.new()
	add_child(debug)
	debug.build(player)

func is_open() -> bool:
	return current != null

func open(panel: ModalPanel, pause_game: bool = false) -> void:
	if current != null:
		_close_current()
	current = panel
	panel.root_ui = self
	add_child(panel)
	player.set_input_enabled(false)
	get_tree().paused = pause_game
	panel.closed.connect(_close_current)

func _close_current() -> void:
	if current == null:
		return
	var c := current
	current = null
	c.queue_free()
	get_tree().paused = false
	player.set_input_enabled(true)

func open_station(st: Station) -> void:
	var p := StationPanel.new()
	open(p)
	p.setup(st)

func open_container(inv: Inventory, title_text: String) -> void:
	var p := ContainerPanel.new()
	open(p)
	p.setup(inv, title_text)

func open_shop(shop_id: String) -> void:
	var p := ShopPanel.new()
	open(p)
	p.setup(shop_id)

func open_bag() -> void:
	var p := BagPanel.new()
	open(p)
	p.setup(player)

func open_bank() -> void:
	var p := BankPanel.new()
	open(p)
	p.setup()

## Face-to-face offer to a group member (or a party guest).
func open_offer(n: GroupNPC) -> void:
	var s := Game.session
	if s.police.deals_blocked():
		s.toast.emit(Loc.t("err.too_hot"))
		return
	var p := DealPanel.new()
	open(p)
	var sl := (world as World).street_life
	var party := n.party if n.party != "" else (sl.active_party_at(n.global_position) if sl != null else "")
	p.setup_offer(n, party)
	p.finished.connect(func(sold: bool, item_id: String) -> void: n.react(sold, item_id))

## Handover of an accepted phone deal.
func open_complete_deal(n: Node3D, x: Deal) -> void:
	var p := DealPanel.new()
	open(p)
	p.setup_complete(n, x)
	p.finished.connect(func(sold: bool, item_id: String) -> void:
		if sold:
			Character.say(n, Loc.t("say.thanks.%d" % randi_range(0, 4)))
			if item_id != "":
				Character.consume(n, item_id))

func open_vehicles() -> void:
	var p := VehiclePanel.new()
	open(p)
	p.setup()

func open_phone() -> void:
	var p := PhonePanel.new()
	open(p)
	p.setup()
	hud.mark_read()

func open_pause() -> void:
	var p := PausePanel.new()
	open(p, true)
	p.setup()
	p.request_main_menu.connect(func() -> void:
		Game.save_game()
		_close_current()
		world.back_to_menu())
	p.request_load.connect(func() -> void:
		_close_current()
		world.reload_from_save())

func open_options() -> void:
	var p := OptionsPanel.new()
	open(p, true)
	p.setup()

func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("debug_overlay"):
		Game.debug_enabled = not Game.debug_enabled
		debug.visible = Game.debug_enabled
	if current != null:
		return
	if event.is_action_pressed("pause"):
		get_viewport().set_input_as_handled()
		open_pause()
	elif event.is_action_pressed("phone"):
		get_viewport().set_input_as_handled()
		open_phone()
	elif event.is_action_pressed("inventory"):
		get_viewport().set_input_as_handled()
		open_bag()
	elif event.is_action_pressed("quick_save"):
		Game.save_game()
		Game.session.toast.emit(Loc.t("toast.saved"))
	elif event.is_action_pressed("quick_load"):
		world.reload_from_save()
	elif Game.debug_enabled and event.is_action_pressed("debug_skip_hour"):
		Game.session.advance_minutes(60)
	elif Game.debug_enabled and event.is_action_pressed("debug_money"):
		Game.session.wallet.earn(100, "debug", "F7")
