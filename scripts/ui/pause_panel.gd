class_name PausePanel
extends ModalPanel
## Pauses the simulation. Save / load / options / main menu / quit.

signal request_main_menu
signal request_load

func setup() -> void:
	build_frame(Loc.t("pause.title"), Vector2(420, 420))
	UIKit.button(body, Loc.t("pause.resume"), close)
	UIKit.button(body, Loc.t("pause.save"), func() -> void:
		var ok := Game.save_game()
		Game.session.toast.emit(Loc.t("toast.saved") if ok else Loc.t("err.save_failed")))
	UIKit.button(body, Loc.t("pause.load"), func() -> void: request_load.emit())
	UIKit.button(body, Loc.t("pause.options"), func() -> void: root_ui.open_options())
	UIKit.button(body, Loc.t("pause.main_menu"), func() -> void: request_main_menu.emit())
	UIKit.button(body, Loc.t("pause.quit"), func() -> void:
		Game.save_game()
		get_tree().quit())
	UIKit.focus_first(body)
