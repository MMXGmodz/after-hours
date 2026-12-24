class_name StirMinigame
extends VBoxContainer
## Timing game: stop the moving marker inside the glowing zone, 3 rounds.
## Also used for rolling by hand (mode "roll", with a picture of the paper).
## Score 0..max_bonus quality points. Works with interact key, jump/A or the button.

signal finished(bonus: int)

var bar: ProgressBar
var zone: ColorRect
var hint: Label
var t: float = 0.0
var round_i: int = 0
var score: float = 0.0
var zone_center: float = 0.5
var zone_half: float = 0.09
var speed: float = 1.3
var running: bool = false
var rng := RandomNumberGenerator.new()
var max_bonus := 25
var mode := "stir"
var roll_view: RollView

func start(p_max: int = 25, p_mode: String = "stir", product: String = "") -> void:
	max_bonus = p_max
	mode = p_mode
	rng.randomize()
	if mode == "roll":
		roll_view = RollView.new()
		roll_view.product = product
		roll_view.custom_minimum_size = Vector2(300, 110)
		add_child(roll_view)
	UIKit.label(self, Loc.t("ui.%s_title" % mode), 17, UIKit.ACCENT2, 320)
	var holder := Control.new()
	holder.custom_minimum_size = Vector2(300, 28)
	add_child(holder)
	bar = ProgressBar.new()
	bar.show_percentage = false
	bar.max_value = 1.0
	bar.step = 0.001
	bar.set_anchors_preset(Control.PRESET_FULL_RECT)
	holder.add_child(bar)
	zone = ColorRect.new()
	zone.color = Color(1.0, 0.35, 0.75, 0.6)
	zone.mouse_filter = Control.MOUSE_FILTER_IGNORE
	holder.add_child(zone)
	hint = UIKit.label(self, "", 15)
	var b := UIKit.button(self, Loc.t("ui.%s_now" % mode), _hit)
	b.grab_focus()
	_new_round()
	running = true

func _new_round() -> void:
	zone_center = rng.randf_range(0.2, 0.8)
	speed = 1.1 + round_i * 0.35
	zone.position = Vector2(300 * (zone_center - zone_half), 0)
	zone.size = Vector2(300 * zone_half * 2, 28)
	hint.text = Loc.t("ui.stir_round", {"n": round_i + 1})

func _process(delta: float) -> void:
	if not running:
		return
	t += delta * speed
	bar.value = 0.5 + 0.5 * sin(t * PI)

func _unhandled_input(event: InputEvent) -> void:
	if running and (event.is_action_pressed("interact") or event.is_action_pressed("jump")):
		get_viewport().set_input_as_handled()
		_hit()

func _hit() -> void:
	if not running:
		return
	var dist := absf(bar.value - zone_center)
	var pts := clampf(1.0 - dist / (zone_half * 2.5), 0.0, 1.0)
	score += pts
	Sfx.play(self, "stir", 0.8 + pts * 0.6)
	round_i += 1
	if roll_view != null:
		roll_view.advance(round_i / 3.0)
	if round_i >= 3:
		running = false
		if roll_view != null:
			await get_tree().create_timer(0.7).timeout
		finished.emit(int(round(score / 3.0 * max_bonus)))
	else:
		_new_round()
