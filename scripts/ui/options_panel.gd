class_name OptionsPanel
extends ModalPanel
## Audio / controls / display / language / key rebinding. Stored in user://settings.json.

var waiting_action: String = ""
var bind_buttons: Dictionary = {}

func setup() -> void:
	build_frame(Loc.t("opt.title"), Vector2(760, 620))
	var sc := ScrollContainer.new()
	sc.custom_minimum_size = Vector2(720, 520)
	body.add_child(sc)
	var v := UIKit.vbox(sc, 8)
	v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var lang := _row(v, Loc.t("opt.language"))
	var ob := OptionButton.new()
	for code in Loc.languages:
		ob.add_item(Loc.t("lang." + String(code)))
	ob.selected = Loc.languages.find(String(Game.settings["lang"]))
	ob.item_selected.connect(func(i: int) -> void:
		Game.settings["lang"] = Loc.languages[i]
		Game.save_settings())
	lang.add_child(ob)
	UIKit.label(v, Loc.t("opt.graphics"), 20, UIKit.ACCENT)
	var qr := _row(v, Loc.t("opt.quality"))
	var qb := OptionButton.new()
	for k in ["auto", "low", "medium", "high", "ultra"]:
		qb.add_item(Loc.t("opt.q_" + k))
	qb.selected = int(Game.settings["quality"]) + 1
	qb.item_selected.connect(func(i: int) -> void:
		Game.settings["quality"] = i - 1
		# choosing automatic again gives it a fresh start
		Game.settings["quality_auto"] = Graphics.HIGH
		Game.save_settings())
	qr.add_child(qb)
	_slider(v, "opt.render_scale", "render_scale", 0.5, 1.0, 0.05)
	_check(v, "opt.vsync", "vsync")
	_check(v, "opt.fullscreen", "fullscreen")
	UIKit.label(v, Loc.t("opt.general"), 20, UIKit.ACCENT)
	_slider(v, "opt.volume", "master_volume", 0.0, 1.0, 0.05)
	_slider(v, "opt.mouse_sens", "mouse_sens", 0.02, 0.5, 0.01)
	_slider(v, "opt.pad_sens", "pad_sens", 0.5, 6.0, 0.1)
	_slider(v, "opt.fov", "fov", 60.0, 100.0, 1.0)
	_slider(v, "opt.ui_scale", "ui_scale", 0.75, 1.5, 0.05)
	_check(v, "opt.invert_y", "invert_y")
	UIKit.label(v, Loc.t("opt.bindings"), 20, UIKit.ACCENT)
	UIKit.label(v, Loc.t("opt.bindings_help"), 14, UIKit.DIM)
	for action in InputSetup.REBINDABLE:
		var r := _row(v, Loc.t("action." + action))
		var a: String = action
		var b := UIKit.button(r, InputSetup.key_name(action), func() -> void: _start_bind(a), 140)
		bind_buttons[action] = b
	UIKit.button(v, Loc.t("opt.reset_bindings"), func() -> void:
		Game.settings["bindings"] = {}
		Game.save_settings()
		InputSetup.setup({})
		_refresh_binds())
	UIKit.focus_first(v)

func _row(parent: Node, text: String) -> HBoxContainer:
	var r := UIKit.hbox(parent)
	var l := UIKit.label(r, text, 17)
	l.custom_minimum_size.x = 300
	return r

func _slider(parent: Node, key: String, setting: String, lo: float, hi: float, step: float) -> void:
	var r := _row(parent, Loc.t(key))
	var s := HSlider.new()
	s.min_value = lo
	s.max_value = hi
	s.step = step
	s.value = float(Game.settings[setting])
	s.custom_minimum_size.x = 260
	var val := UIKit.label(r, "", 15)
	r.move_child(val, 1)
	val.text = "%.2f" % s.value
	s.value_changed.connect(func(x: float) -> void:
		val.text = "%.2f" % x
		Game.settings[setting] = x)
	s.drag_ended.connect(func(_c: bool) -> void: Game.save_settings())
	s.focus_exited.connect(func() -> void: Game.save_settings())
	r.add_child(s)

func _check(parent: Node, key: String, setting: String) -> void:
	var r := _row(parent, Loc.t(key))
	var c := CheckButton.new()
	c.button_pressed = bool(Game.settings[setting])
	c.toggled.connect(func(on: bool) -> void:
		Game.settings[setting] = on
		Game.save_settings())
	r.add_child(c)

func _start_bind(action: String) -> void:
	waiting_action = action
	(bind_buttons[action] as Button).text = Loc.t("opt.press_key")

func _input(event: InputEvent) -> void:
	if waiting_action == "" or not (event is InputEventKey) or not event.pressed:
		return
	get_viewport().set_input_as_handled()
	var ke := event as InputEventKey
	if ke.physical_keycode != KEY_ESCAPE:
		var b: Dictionary = Game.settings.get("bindings", {})
		b[waiting_action] = ke.physical_keycode
		Game.settings["bindings"] = b
		Game.save_settings()
		InputSetup.setup(b)
	waiting_action = ""
	_refresh_binds()

func _refresh_binds() -> void:
	for a in bind_buttons:
		(bind_buttons[a] as Button).text = InputSetup.key_name(a)
