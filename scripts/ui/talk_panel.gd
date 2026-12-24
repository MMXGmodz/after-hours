class_name TalkPanel
extends ModalPanel
## Small conversation window with numbered answers (keys 1-9). Each option
## is [text, Callable]; choosing one closes the window and runs it.

var lines: VBoxContainer

func setup(who: String, line: String, options: Array) -> void:
	build_frame(who, Vector2(620, 300))
	UIKit.label(body, line, 22, UIKit.TEXT, 580)
	lines = UIKit.vbox(body, 6)
	for i in options.size():
		var cb: Callable = options[i][1]
		var b := UIKit.button(lines, "[%d]  %s" % [i + 1, String(options[i][0])], func() -> void:
			close()
			cb.call(), 560)
		b.alignment = HORIZONTAL_ALIGNMENT_LEFT
	UIKit.focus_first(lines)

func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo:
		var k: int = event.keycode - KEY_1
		if k >= 0 and k < lines.get_child_count():
			get_viewport().set_input_as_handled()
			(lines.get_child(k) as Button).pressed.emit()
			return
	super._unhandled_input(event)
