class_name Compass
extends Control
## Strip at the top of the screen: N/E/S/W and ticks scroll with where you look.

var player: Player
const W := 560.0
const SPAN := PI * 0.9  # visible angle

func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	custom_minimum_size = Vector2(W, 26)
	size = custom_minimum_size

func _process(_d: float) -> void:
	queue_redraw()

func _draw() -> void:
	if player == null:
		return
	draw_rect(Rect2(0, 0, W, 26), Color(0, 0, 0, 0.35))
	var yaw := player.rotation.y
	if player.ride == "car":
		yaw += player.head.rotation.y
	# forward is -Z; heading 0 = north (-Z), clockwise positive
	var heading := wrapf(-yaw, 0.0, TAU)
	var font := get_theme_default_font()
	for i in 24:
		var a := i * TAU / 24.0
		var d := wrapf(a - heading, -PI, PI)
		if absf(d) > SPAN / 2.0:
			continue
		var x := W / 2.0 + d / (SPAN / 2.0) * (W / 2.0)
		var alpha := 1.0 - absf(d) / (SPAN / 2.0) * 0.7
		if i % 6 == 0:
			var t: String = ["N", "O" if Loc.lang == "de" else "E", "S", "W"][i / 6]
			draw_string(font, Vector2(x - 6, 19), t, HORIZONTAL_ALIGNMENT_LEFT, -1, 16, Color(1, 1, 1, alpha))
		else:
			draw_line(Vector2(x, 8), Vector2(x, 18), Color(1, 1, 1, alpha * 0.7), 2.0)
	draw_line(Vector2(W / 2.0, 0), Vector2(W / 2.0, 5), UIKit.ACCENT, 3.0)
