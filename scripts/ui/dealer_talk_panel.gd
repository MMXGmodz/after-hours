class_name DealerTalkPanel
extends ModalPanel
## Talking to one of your dealers in person: numbered answers (keys 1-4).

var did: String
var lines: VBoxContainer
var say_label: Label

func setup(p_did: String) -> void:
	did = p_did
	var dd: Dictionary = Game.db.dealers[did]
	build_frame(String(dd["name"]), Vector2(640, 360))
	var row := UIKit.hbox(body, 14)
	if DisplayServer.get_name() != "headless":
		row.add_child(HeadView.new(dd.get("look", {}), Vector2(120, 130)))
	say_label = UIKit.label(row, Loc.t("dealer.hi"), 22, UIKit.TEXT, 460)
	lines = UIKit.vbox(body, 6)
	_options()
	UIKit.focus_first(lines)

func _options() -> void:
	UIKit.clear(lines)
	var cash := int(Game.session.dealers[did]["cash"])
	var opts := [
		[Loc.t("dealer.opt_trade"), _trade],
		[Loc.t("dealer.opt_collect", {"cash": cash}), _collect],
		[Loc.t("dealer.opt_how"), _how],
		[Loc.t("dealer.opt_bye"), close],
	]
	for i in opts.size():
		var b := UIKit.button(lines, "[%d]  %s" % [i + 1, String(opts[i][0])], opts[i][1], 580)
		b.alignment = HORIZONTAL_ALIGNMENT_LEFT
		if i == 1 and cash > 0:
			b.add_theme_color_override("font_color", Color(0.45, 0.95, 0.4))

func _trade() -> void:
	var ui: Node = root_ui
	var inv := Game.session.dealer_inv(did)
	var title := Loc.t("dealer.stock_title", {"name": String(Game.db.dealers[did]["name"])})
	close()
	ui.call_deferred("open_container", inv, title)

func _collect() -> void:
	var got := Game.session.dealer_collect(did)
	if got > 0:
		Sfx.play(self, "buy")
		say_label.text = Loc.t("dealer.paid", {"cash": got})
	else:
		say_label.text = Loc.t("dealer.nothing")
	_options()

func _how() -> void:
	say_label.text = Loc.t("dealer.how")

func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo:
		var k: int = event.keycode - KEY_1
		if k >= 0 and k < lines.get_child_count():
			get_viewport().set_input_as_handled()
			(lines.get_child(k) as Button).pressed.emit()
			return
	super._unhandled_input(event)
