class_name ModalPanel
extends Control
## Base for full-screen menus. UIRoot shows at most one at a time.

signal closed

var root_ui: Node
var body: VBoxContainer
var frame: PanelContainer

func _init() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	process_mode = Node.PROCESS_MODE_ALWAYS

func build_frame(title_text: String, min_size: Vector2 = Vector2(900, 560)) -> void:
	var dim := ColorRect.new()
	dim.color = Color(0, 0, 0, 0.45)
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(dim)
	var c := UIKit.center(self)
	frame = UIKit.panel(c, min_size)
	body = UIKit.vbox(frame, 10)
	var top := UIKit.hbox(body)
	var t := UIKit.title(top, title_text)
	t.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	UIKit.button(top, Loc.t("ui.close"), close)

func refresh() -> void:
	pass

func close() -> void:
	closed.emit()

func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("pause") or event.is_action_pressed("ui_cancel"):
		get_viewport().set_input_as_handled()
		close()
