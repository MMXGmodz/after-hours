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
	if PortraitFactory.instance() == null:
		var faces := PortraitFactory.new()
		faces.name = "PortraitFactory"
		add_child(faces)
	hud = HUD.new()
	hud.z_index = -1     # always behind open panels, also right after one closed
	add_child(hud)
	hud.build(player)
	debug = DebugOverlay.new()
	add_child(debug)
	debug.build(player)
	Game.session.mix_discovered.connect(on_mix_discovered)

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

func open_station(st: Station, recipe: String = "") -> void:
	var p := StationPanel.new()
	open(p)
	p.setup(st, recipe)

func open_pill_designer(st: Station, recipe: String = "") -> void:
	var p := PillDesignerPanel.new()
	open(p)
	p.setup(st, recipe.trim_prefix("press."))

func open_grow(key: String) -> void:
	var p := GrowPanel.new()
	open(p)
	p.setup(key)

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

## game: "slots" | "cards" | "roulette"
func open_casino(game: String) -> void:
	var p := CasinoPanel.new()
	open(p)
	p.setup(game)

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
	p.finished.connect(func(sold: bool, item_id: String, variant: String) -> void:
		n.react(sold, item_id)
		if sold and item_id != "":
			Character.show_effects(n, variant)
			_maybe_sit(n, variant))

## Handover of an accepted phone deal.
func open_complete_deal(n: Node3D, x: Deal) -> void:
	var p := DealPanel.new()
	open(p)
	p.setup_complete(n, x)
	p.finished.connect(func(sold: bool, item_id: String, variant: String) -> void:
		if sold:
			var line := Loc.t("say.thanks.%d" % randi_range(0, 4))
			Character.say(n, line)
			hud.set_deal_line(line)
			if item_id != "":
				Character.consume(n, item_id)
				Character.show_effects(n, variant)
				_maybe_sit(n, variant))

## Free sample for a stranger: they try it, then decide.
func open_sample(n: Node3D, cid: String) -> void:
	var s := Game.session
	if not s.sample_ready(cid):
		s.toast.emit(Loc.t("err.sample_tomorrow"))
		return
	var p := DealPanel.new()
	open(p)
	p.setup_sample(n, cid)
	p.finished.connect(func(won: bool, item_id: String, variant: String) -> void:
		if item_id == "":
			return
		Character.say(n, Loc.t("sample.wait"), 2.0)
		Character.consume(n, item_id)
		var tw := n.create_tween()
		tw.tween_interval(2.4)
		tw.tween_callback(func() -> void:
			Character.say(n, Loc.t("sample.yes") if won else Loc.t("sample.no"), 3.0, Color(0.5, 1.0, 0.5) if won else Color(1.0, 0.6, 0.5))
			Character.show_effects(n, variant)
			_maybe_sit(n, variant)
			if won:
				hud.show_customer_won(cid)))

## A strong mix knocks people onto the nearest bench for a while.
func _maybe_sit(n: Node3D, variant: String) -> void:
	if variant != "" and Effects.is_strong(Game.db, variant) and n.has_method("go_sit"):
		var tw := n.create_tween()
		tw.tween_interval(4.0)
		tw.tween_callback(func() -> void: n.call("go_sit", 35.0))

## Talking to a stranger first: numbered answers like with dealers.
func open_stranger(n: Node3D, cid: String) -> void:
	var p := TalkPanel.new()
	open(p)
	var nm := Game.session.contact_name(cid)
	p.setup(nm, Loc.t("sample.hi", {"name": nm}), [
		[Loc.t("sample.opt_offer"), func() -> void: call_deferred("open_sample", n, cid)],
		[Loc.t("sample.opt_bye"), func() -> void: pass],
	])

func open_dealer_talk(did: String) -> void:
	var p := DealerTalkPanel.new()
	open(p)
	p.setup(did)

func open_safe() -> void:
	var p := SafePanel.new()
	open(p)
	p.setup()

## "New mix discovered" pops up at the station; mixes your workers find
## wait until no other window is open.
var _pending_mixes: Array = []

func on_mix_discovered(item_id: String, variant: String, quality: int) -> void:
	if current != null and not (current is StationPanel):
		_pending_mixes.append([item_id, variant, quality])
		return
	_show_mix(item_id, variant, quality)

func _show_mix(item_id: String, variant: String, quality: int) -> void:
	var p := NewMixPanel.new()
	open(p)
	p.setup(item_id, variant, quality)

func _process(_d: float) -> void:
	if current == null and not _pending_mixes.is_empty():
		var m: Array = _pending_mixes.pop_front()
		_show_mix(String(m[0]), String(m[1]), int(m[2]))

## focus: property id to show first
func open_estate(focus: String = "") -> void:
	var p := EstatePanel.new()
	open(p)
	p.setup(focus)

func open_shisha() -> void:
	if not Game.session.shisha.open_now():
		Game.session.toast.emit(Loc.t("err.shop_closed"))
		return
	var p := ShishaPanel.new()
	open(p)
	p.setup()

func open_vehicles() -> void:
	var p := VehiclePanel.new()
	open(p)
	p.setup()

func open_clothes() -> void:
	var p := ClothesPanel.new()
	open(p)
	p.setup()

func open_pawn() -> void:
	var p := PawnPanel.new()
	open(p)
	p.setup()

func open_autos(model: String = "") -> void:
	var p := AutosPanel.new()
	open(p)
	p.setup(model)

func open_talk(who: String, line: String, options: Array) -> void:
	var p := TalkPanel.new()
	open(p)
	p.setup(who, line, options)

func open_guns(illegal: bool) -> void:
	var g := Game.session.guns
	if not g.shop_open(illegal):
		Game.session.toast.emit(Loc.t("err.shop_closed"))
		return
	var p := GunShopPanel.new()
	open(p)
	p.setup(illegal)

func open_market(kind: String) -> void:
	var p := MarketPanel.new()
	open(p)
	p.setup(kind)

func open_search(done: Callable) -> void:
	var p := SearchPanel.new()
	open(p)
	p.setup(done)

## kind: "parcel" | "bag" | "jar"
func open_unpack(kind: String, item: String, done: Callable) -> void:
	var p := UnpackPanel.new()
	open(p)
	p.setup(kind, item, done)

func open_parcel(id: int) -> void:
	open_unpack("parcel", "", func() -> String:
		var r := Game.session.mail.unpack(id)
		if not r["ok"]:
			return Loc.t(String(r["err"]))
		var l: Array = []
		for k: String in r["got"]:
			l.append("%d × %s" % [int(r["got"][k]), GullboxApp.name_of(k)])
		return Loc.t("unpack.got", {"list": ", ".join(l)}) + ("" if r["empty"] else "\n" + Loc.t("unpack.rest")))

func open_laptop() -> void:
	var p := PhonePanel.new()
	open(p)
	p.setup(true)

func open_phone() -> void:
	var p := PhonePanel.new()
	open(p)
	p.setup()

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
