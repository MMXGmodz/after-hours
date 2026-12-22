class_name PressMinigame
extends VBoxContainer
## Hand press for bricks: hold the lever to build pressure, let go inside
## the green zone. Three strokes, the powder gets flatter each time.
## Score 0..max_bonus quality points.

signal finished(bonus: int)

const ROUNDS := 3
const ZONE_HALF := Station.PRESS_ZONE

var max_bonus := 12
var pressure := 0.0
var round_i := 0
var score := 0.0
var zone_center := 0.7
var holding := false
var running := false
var view: PressView
var hint: Label
var btn: Button
var rng := RandomNumberGenerator.new()

## source: what is pressed; product: a tablet id for the tablet press.
func start(p_max: int, source: String, product: String = "") -> void:
	max_bonus = p_max
	rng.randomize()
	UIKit.label(self, Loc.t("ui.press_title"), 17, UIKit.ACCENT2, 320)
	view = PressView.new()
	view.game = self
	view.powder = Color(0.97, 0.97, 0.98) if source == "cocaine" else Color(0.45, 0.75, 0.95)
	if PillDesign.is_pill(product):
		var d := PillDesign.decode(product)
		view.powder = PillDesign.color(int(d["c1"]))
		view.pill = ImageTexture.create_from_image(PillModels.image(d))
		view.ring = PillModels.outline(String(d["shape"]))
	view.custom_minimum_size = Vector2(320, 190)
	add_child(view)
	hint = UIKit.label(self, "", 15)
	btn = UIKit.button(self, Loc.t("ui.press_now"), func() -> void: pass)
	btn.custom_minimum_size.y = 50
	btn.button_down.connect(hold)
	btn.button_up.connect(release)
	btn.grab_focus()
	_new_round()
	running = true

func _new_round() -> void:
	pressure = 0.0
	zone_center = rng.randf_range(0.55, 0.88)
	hint.text = Loc.t("ui.press_round", {"n": round_i + 1})

func hold() -> void:
	if running:
		holding = true

func release() -> void:
	if not running or not holding:
		return
	holding = false
	var pts := Station.press_points(pressure, zone_center)
	score += pts
	Sfx.play(self, "door", 0.8 + pts * 0.5)
	round_i += 1
	if round_i >= ROUNDS:
		running = false
		btn.disabled = true
		view.queue_redraw()
		await get_tree().create_timer(0.6).timeout
		finished.emit(int(round(score / float(ROUNDS) * max_bonus)))
	else:
		_new_round()

func _process(delta: float) -> void:
	if not running:
		return
	if holding:
		pressure = minf(1.0, pressure + delta * (0.55 + round_i * 0.15))
		if pressure >= 1.0:
			release()  # bottomed out
	view.queue_redraw()

## Keys work even when the button lost focus; the button handles the rest.
func _input(event: InputEvent) -> void:
	if not running or event.is_echo():
		return
	if event.is_action("interact") or event.is_action("jump"):
		get_viewport().set_input_as_handled()
		if event.is_pressed():
			hold()
		else:
			release()

## Drawing: frame, mould with powder, ram and the pressure gauge.
class PressView extends Control:
	var game: PressMinigame
	var powder := Color.WHITE
	var pill: Texture2D
	var ring := PackedVector2Array()

	func _draw() -> void:
		var steel := Color(0.72, 0.74, 0.78)
		var red := Color(0.82, 0.16, 0.12)
		draw_rect(Rect2(0, 0, 320, 190), Color(0.07, 0.08, 0.13))
		draw_rect(Rect2(30, 8, 200, 16), red)
		draw_rect(Rect2(30, 8, 14, 174), red.darkened(0.2))
		draw_rect(Rect2(216, 8, 14, 174), red.darkened(0.2))
		draw_rect(Rect2(20, 168, 220, 14), red)
		var done := float(game.round_i) / PressMinigame.ROUNDS
		var h := lerpf(66.0, 38.0, done)
		var ram := lerpf(44.0, 168.0 - h, game.pressure if game.holding else 0.0)
		if not game.running:
			ram = 44.0
		var squeeze := maxf(0.0, ram - (168.0 - h) + 6.0) if game.holding else 0.0
		if game.running or pill == null:
			draw_rect(Rect2(74, 168 - h + squeeze, 112, h - squeeze), powder)
		if not game.running and pill != null:
			# finished: the stamped tablet
			var pts := PackedVector2Array()
			var uv := PackedVector2Array()
			for p in ring:
				pts.append(Vector2(130, 118) + p * 42.0)
				uv.append((p / 1.16 + Vector2.ONE) / 2.0)
			draw_polygon(pts, PackedColorArray([Color.WHITE]), uv, pill)
		elif not game.running:
			# finished: a sharp edged brick with a tape band
			draw_rect(Rect2(74, 168 - h, 112, h), Color(0.92, 0.9, 0.84))
			draw_rect(Rect2(122, 168 - h, 16, h), Color(0.85, 0.2, 0.25))
		else:
			for i in 14:
				draw_circle(Vector2(80 + (i * 37) % 102, 172 - h + squeeze + (i * 23) % int(h - 8)), 1.6, powder.darkened(0.18))
		draw_rect(Rect2(62, 100, 12, 68), steel.darkened(0.55))
		draw_rect(Rect2(186, 100, 12, 68), steel.darkened(0.55))
		draw_rect(Rect2(120, 24, 20, maxf(0.0, ram - 24)), steel.darkened(0.15))
		draw_rect(Rect2(78, ram - 12, 104, 12), steel)
		# gauge
		var g := Rect2(262, 14, 30, 162)
		draw_rect(g, Color(0.15, 0.16, 0.22))
		var z0 := g.end.y - (game.zone_center + PressMinigame.ZONE_HALF) * g.size.y
		draw_rect(Rect2(g.position.x, z0, g.size.x, PressMinigame.ZONE_HALF * 2 * g.size.y), Color(0.25, 0.9, 0.4, 0.75))
		var y := g.end.y - game.pressure * g.size.y
		draw_rect(Rect2(g.position.x - 6, y - 2, g.size.x + 12, 4), Color(1, 1, 1))
