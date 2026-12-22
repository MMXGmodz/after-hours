class_name SearchPanel
extends ModalPanel
## Body search: the Warden's hand moves from pocket to pocket. Click and
## hold a pocket to palm what is in it. Rules: BodySearch.

var search: BodySearch
var on_done: Callable
var view: Control
var held := -1
var _wait := 1.2
var _after := 0.0
var _keys := 0              # pocket selected with keyboard or pad
const CELL := 92.0
const GAP := 10.0
const COLS := 9

func setup(done: Callable) -> void:
	on_done = done
	search = BodySearch.new(Game.session)
	var dim := ColorRect.new()
	dim.color = Color(0.02, 0.03, 0.08, 0.72)
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(dim)
	var c := UIKit.center(self)
	body = UIKit.vbox(c, 14)
	var t := UIKit.label(body, Loc.t("search.title"), 40, Color(0.55, 0.75, 1.0))
	t.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	var h := UIKit.label(body, Loc.t("search.help"), 18, UIKit.TEXT, 900)
	h.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	view = Control.new()
	var rows := int(ceil(search.n / float(COLS)))
	view.custom_minimum_size = Vector2(COLS * (CELL + GAP), rows * (CELL + 74.0))
	view.focus_mode = Control.FOCUS_ALL
	body.add_child(view)
	for i in search.n:
		var hold := Control.new()
		hold.position = cell_rect(i).position
		hold.size = Vector2(CELL, CELL)
		hold.mouse_filter = Control.MOUSE_FILTER_IGNORE
		view.add_child(hold)
		SlotView.make(hold, 62.0).set_stack.call_deferred(Game.session.player_inv.get_slot(i))
	view.show_behind_parent = false
	var top := Control.new()
	top.set_anchors_preset(Control.PRESET_FULL_RECT)
	top.mouse_filter = Control.MOUSE_FILTER_IGNORE
	view.add_child(top)
	view.draw.connect(_draw_cells)
	top.draw.connect(_draw_top.bind(top))
	view.set_meta("top", top)
	view.grab_focus()

func cell_rect(i: int) -> Rect2:
	return Rect2((i % COLS) * (CELL + GAP) + GAP / 2, (i / COLS) * (CELL + 74.0) + 64.0, CELL, CELL)

func _process(delta: float) -> void:
	if search == null:
		return
	held = -1
	if Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT):
		var m := view.get_local_mouse_position()
		for i in search.n:
			if cell_rect(i).has_point(m):
				held = i
	elif Input.is_action_pressed("interact"):
		held = _keys
	step(delta, held, Input.is_key_pressed(KEY_SPACE))

## One tick; also used by the tests and tours.
func step(delta: float, hold: int, fast: bool) -> void:
	held = hold
	if _wait > 0.0:
		_wait -= delta
		search.update(0.0, held)
		for i in search.n:
			search.hidden[i] = move_toward(search.hidden[i], 1.0 if i == held else 0.0, delta / BodySearch.HIDE)
	elif not search.done:
		search.update(delta, held, fast)
	else:
		_after += delta
		if _after > 0.9:
			var ok := search.clean()
			var cb := on_done
			on_done = Callable()
			set_process(false)
			closed.emit()
			if cb.is_valid():
				cb.call(ok)
			return
	view.queue_redraw()
	(view.get_meta("top") as Control).queue_redraw()

func _draw_cells() -> void:
	for i in search.n:
		var r := cell_rect(i)
		var hot := search.hot(i)
		view.draw_rect(r, Color(0.12, 0.14, 0.2))
		view.draw_rect(r, Color(1.0, 0.45, 0.35) if hot else Color(0.35, 0.4, 0.5), false, 3.0 if hot else 1.5)

func _draw_top(top: Control) -> void:
	for i in search.n:
		var r := cell_rect(i)
		var k := search.hidden[i]
		if k > 0.0:
			top.draw_rect(Rect2(r.position + Vector2(0, r.size.y * (1.0 - k)), Vector2(r.size.x, r.size.y * k)), Color(0.05, 0.06, 0.1, 0.88))
			if k >= 0.95:
				AppIcon._txt(top, r.get_center(), "✋", 30, Color(1, 1, 1, 0.7))
		if i == _keys and Input.get_connected_joypads().size() > 0:
			top.draw_rect(r.grow(4), UIKit.ACCENT, false, 2.0)
		if search.found == i:
			top.draw_rect(r.grow(5), Color(1.0, 0.2, 0.2), false, 6.0)
	# the Warden: cap and face above the pocket being checked
	var at := maxf(search.at, -0.6)
	var i := clampi(int(floor(at)), 0, search.n - 1)
	var r := cell_rect(i)
	var x := r.position.x + CELL / 2 + clampf(at - i - 0.5, -0.5, 0.5) * (CELL + GAP) * (0.9 if i % COLS < COLS - 1 else 0.3)
	var p := Vector2(x, r.position.y - 32.0)
	top.draw_circle(p, 25, Color(0.1, 0.16, 0.34))
	top.draw_circle(p + Vector2(0, 4), 15, Color(0.88, 0.7, 0.55))
	top.draw_rect(Rect2(p.x - 18, p.y - 16, 36, 11), Color(0.14, 0.24, 0.52))
	top.draw_rect(Rect2(p.x - 21, p.y - 6, 42, 4), Color(0.06, 0.08, 0.14))
	top.draw_circle(p + Vector2(0, -11), 4, Color(1.0, 0.82, 0.3))
	for sx in [-5.0, 5.0]:
		top.draw_circle(p + Vector2(sx, 4), 2, Color.BLACK)
	top.draw_colored_polygon([p + Vector2(-7, 27), p + Vector2(7, 27), p + Vector2(0, 36)], Color(1.0, 0.82, 0.3))
	if search.done:
		AppIcon._txt(top, Vector2(view.size.x / 2, 12), Loc.t("search.clean" if search.clean() else "search.found"), 30, Color(0.5, 1.0, 0.6) if search.clean() else Color(1.0, 0.4, 0.35))

## No way out until it is over.
func _unhandled_input(event: InputEvent) -> void:
	for e in [["ui_right", 1], ["ui_left", -1], ["ui_down", COLS], ["ui_up", -COLS]]:
		if event.is_action_pressed(e[0]):
			_keys = wrapi(_keys + int(e[1]), 0, search.n)
	get_viewport().set_input_as_handled()
