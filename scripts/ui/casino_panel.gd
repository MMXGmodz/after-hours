class_name CasinoPanel
extends ModalPanel
## The three casino games. The result is decided by GameSession when the
## stake is paid; reels, cards and wheel only play it back, and the win is
## booked when the animation ends (or when the panel closes).

const WHEEL := [0, 32, 15, 19, 4, 21, 2, 25, 17, 34, 6, 27, 13, 36, 11, 30, 8, 23, 10, 5, 24, 16, 33, 1, 20, 14, 31, 9, 22, 18, 29, 7, 28, 12, 35, 3, 26]
const FELT := Color(0.32, 0.07, 0.14)
const GOLD := Color(0.88, 0.68, 0.28)

var game := "slots"
var bet := 10
var view: Control
var cash_label: Label
var result: Label
var actions: HBoxContainer
var bet_buttons: Array = []
var busy := false
var t := 0.0
# slots
var strips: Array = [["fish"], ["gull"], ["anchor"]]
var win_line := false
# cards: shown cards and the flip progress of the newest one
var shown: Array = []
var last_hit := true
# roulette
var kind := "red"
var number := 17
var landed := -1

func setup(p_game: String) -> void:
	game = p_game
	build_frame(Loc.t("casino." + game), Vector2(820, 600))
	var top := UIKit.hbox(body, 8)
	cash_label = UIKit.label(top, "", 20, UIKit.ACCENT)
	cash_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	UIKit.label(top, Loc.t("casino.bet"), 18, UIKit.DIM)
	for b in Casino.BETS:
		var amount: int = b
		var btn := UIKit.button(top, "%d $" % amount, func() -> void: _set_bet(amount), 66)
		bet_buttons.append(btn)
	view = Control.new()
	view.custom_minimum_size = Vector2(800, 350)
	view.clip_contents = true
	view.draw.connect(_draw_view)
	body.add_child(view)
	result = UIKit.label(body, Loc.t("casino.good_luck"), 24, GOLD)
	result.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	actions = UIKit.hbox(body, 8)
	actions.alignment = BoxContainer.ALIGNMENT_CENTER
	if game != "slots":
		UIKit.label(body, Loc.t("casino.card_help" if game == "cards" else "casino.roulette_help"), 14, UIKit.DIM, 790)
	refresh()

func _exit_tree() -> void:
	# leaving the table: pay what is still open
	if Game.session != null:
		Game.session.casino_settle()
		Game.session.casino_card_cash()

func _set_bet(b: int) -> void:
	if busy or not Game.session.card_game.is_empty():
		return
	bet = b
	refresh()

func refresh() -> void:
	var s := Game.session
	cash_label.text = Loc.t("casino.cash", {"cash": s.wallet.cash})
	for i in bet_buttons.size():
		var on: bool = Casino.BETS[i] == bet
		bet_buttons[i].modulate = Color(1.0, 0.85, 0.45) if on else Color(1, 1, 1, 0.75)
		bet_buttons[i].disabled = busy or not s.card_game.is_empty()
	UIKit.clear(actions)
	match game:
		"slots":
			_action(Loc.t("casino.spin"), _spin_slots, 220)
		"roulette":
			for k in Casino.roulette_kinds():
				var kk := String(k)
				var b := _action(Loc.t("casino." + kk, {"n": number}), func() -> void:
					kind = kk
					refresh(), 0)
				if kk == kind:
					b.modulate = Color(1.0, 0.85, 0.45)
			_action("−", func() -> void: _number(-1), 36)
			_action("+", func() -> void: _number(1), 36)
			_action(Loc.t("casino.spin"), _spin_wheel, 90)
		"cards":
			if s.card_game.is_empty():
				_action(Loc.t("casino.deal"), _deal, 220)
			else:
				var r: int = (s.card_game["cards"] as Array).size()
				for ch in Casino.CHOICES[r]:
					var c := String(ch)
					_action(Loc.t("casino." + c), func() -> void: _guess(c), 120)
				_action(Loc.t("casino.take", {"win": s.casino_card_value()}), _take, 220)
	if not busy:
		UIKit.focus_first(actions)
	view.queue_redraw()

func _action(text: String, cb: Callable, w: float) -> Button:
	var b := UIKit.button(actions, text, cb, w)
	b.disabled = busy
	return b

func _say(text: String, col: Color = GOLD) -> void:
	result.text = text
	result.add_theme_color_override("font_color", col)

func _fail(r: Dictionary) -> void:
	Sfx.play(self, "error")
	_say(Loc.t(String(r["err"])), UIKit.ACCENT2)

func _finish(win: int) -> void:
	busy = false
	Game.session.casino_settle()
	if win > bet:
		_say(Loc.t("casino.win", {"win": win}))
		Sfx.play(self, "cash")
	elif win > 0:
		_say(Loc.t("casino.back"))
		Sfx.play(self, "buy")
	else:
		_say(Loc.t("casino.lose"), UIKit.DIM)
	refresh()

# -------------------------------------------------------------------- slots
func _spin_slots() -> void:
	var r := Game.session.casino_slot(bet)
	if not r["ok"]:
		_fail(r)
		return
	busy = true
	win_line = false
	t = 0.0
	for k in 3:
		var strip: Array = [strips[k][-1]]
		for i in 12 + k * 7:
			strip.append(Casino.SYMBOLS[randi() % 6])
		strip.append(r["reels"][k])
		strips[k] = strip
	_say("…", UIKit.DIM)
	refresh()
	for k in 3:
		await get_tree().create_timer(0.9 if k == 0 else 0.55).timeout
		Sfx.play(self, "click", 0.8 + k * 0.15)
	await get_tree().create_timer(0.15).timeout
	win_line = int(r["win"]) > 0
	_finish(int(r["win"]))

func _draw_slots() -> void:
	var o := Vector2(20, 20)
	view.draw_style_box(_round(Color(0.08, 0.3, 0.34), 24), Rect2(o, Vector2(500, 310)))
	view.draw_style_box(_round(GOLD, 14), Rect2(o + Vector2(28, 58), Vector2(444, 194)))
	for k in 3:
		var win := Rect2(o + Vector2(38 + k * 144, 68), Vector2(136, 174))
		view.draw_rect(win, Color(0.97, 0.94, 0.86))
		var strip: Array = strips[k]
		var dur := 0.9 + k * 0.55
		var x := clampf(t / dur, 0.0, 1.0)
		var pos := (strip.size() - 1) * (1.0 - pow(1.0 - x, 2.4))
		if not busy:
			pos = strip.size() - 1
		for i in range(maxi(int(pos) - 1, 0), mini(int(pos) + 3, strip.size())):
			var y := win.position.y + 37 + (pos - i) * 118.0
			var full := Rect2(win.position.x + 18, y, 100, 100)
			var part := full.intersection(win)
			if part.has_area():
				var k2 := CasinoArt.N / 100.0
				view.draw_texture_rect_region(CasinoArt.texture(strip[i]), part, Rect2((part.position - full.position) * k2, part.size * k2))
		# curved-reel shading
		for i in 8:
			var a := 0.34 * (1.0 - i / 8.0)
			view.draw_rect(Rect2(win.position + Vector2(0, i * 5), Vector2(136, 5)), Color(0.2, 0.1, 0.05, a))
			view.draw_rect(Rect2(win.position + Vector2(0, 169 - i * 5), Vector2(136, 5)), Color(0.2, 0.1, 0.05, a))
	if win_line:
		view.draw_rect(Rect2(o + Vector2(32, 92), Vector2(436, 126)), Color(1.0, 0.35, 0.6, 0.6 + 0.4 * sin(t * 9.0)), false, 5.0)
	for i in 22:
		var on := (int(t * 6.0) + i) % 3 == 0
		view.draw_circle(o + Vector2(26 + i * 21.3, 30), 5, Color(1.0, 0.86, 0.45) if on else Color(0.5, 0.38, 0.2))
		view.draw_circle(o + Vector2(26 + i * 21.3, 282), 5, Color(1.0, 0.86, 0.45) if on else Color(0.5, 0.38, 0.2))
	# paytable
	view.draw_style_box(_round(Color(0.09, 0.06, 0.1), 14), Rect2(540, 20, 240, 310))
	for i in 6:
		var sym: String = Casino.SYMBOLS[5 - i]
		var y := 30.0 + i * 38
		for k in 3:
			view.draw_texture_rect(CasinoArt.texture(sym), Rect2(554 + k * 36, y, 32, 32), false)
		_txt("×%d" % int(Casino.TRIPLE[sym]), Vector2(712, y + 24), 22, GOLD)
	view.draw_line(Vector2(556, 262), Vector2(764, 262), Color(1, 1, 1, 0.2), 1.0)
	view.draw_texture_rect(CasinoArt.texture("fish"), Rect2(554, 274, 32, 32), false)
	view.draw_texture_rect(CasinoArt.texture("anchor"), Rect2(590, 274, 32, 32), false)
	_txt(Loc.t("casino.pair"), Vector2(664, 296), 15, UIKit.TEXT)
	_txt("×1", Vector2(742, 298), 20, GOLD)

# -------------------------------------------------------------------- cards
func _deal() -> void:
	var r := Game.session.casino_card_start(bet)
	if not r["ok"]:
		_fail(r)
		return
	shown = []
	last_hit = true
	Sfx.play(self, "click")
	_say(Loc.t("casino.q0"), UIKit.TEXT)
	refresh()

func _guess(choice: String) -> void:
	var r := Game.session.casino_card_guess(choice)
	if not r["ok"]:
		_fail(r)
		return
	busy = true
	t = 0.0
	shown = r["cards"]
	last_hit = true
	_say("…", UIKit.DIM)
	Sfx.play(self, "step")
	refresh()
	await get_tree().create_timer(0.7).timeout
	last_hit = r["hit"]
	if r["over"]:
		_finish(int(r["win"]))
	else:
		busy = false
		Sfx.play(self, "done")
		_say(Loc.t("casino.q%d" % shown.size()), UIKit.TEXT)
		refresh()

func _take() -> void:
	var v := Game.session.casino_card_cash()
	_finish(v)

func _draw_cards() -> void:
	view.draw_style_box(_round(Color(0.12, 0.07, 0.07), 60), Rect2(10, 6, 780, 338))
	view.draw_style_box(_round(FELT, 48), Rect2(26, 22, 748, 306))
	var running := not Game.session.card_game.is_empty()
	for i in 4:
		var x := 90.0 + i * 168
		var lit := shown.size() > i and not (i == shown.size() - 1 and (busy or not last_hit))
		# lantern above each place lights up when the answer was right
		var tint := Color(1, 1, 1) if lit else Color(0.38, 0.3, 0.34)
		if lit:
			view.draw_circle(Vector2(x + 58, 66), 40, Color(1.0, 0.6, 0.25, 0.22 + 0.05 * sin(t * 3 + i)))
		view.draw_texture_rect(CasinoArt.texture("lantern"), Rect2(x + 32, 38, 52, 52), false, tint)
		_txt("×%s" % str(Casino.CARD_MULT[i + 1]).trim_suffix(".0"), Vector2(x + 58, 118), 24, GOLD if lit else GOLD.darkened(0.25))
		_txt(Loc.t("casino.r%d" % i), Vector2(x + 58, 312), 15, UIKit.TEXT)
		var r := Rect2(x, 130, 116, 162)
		if shown.size() > i:
			var turn := clampf(t / 0.6, 0.0, 1.0) if busy and i == shown.size() - 1 else 1.0
			_card(r, int(shown[i]), turn)
			if i == shown.size() - 1 and not last_hit:
				view.draw_rect(r.grow(3), UIKit.ACCENT2, false, 4.0)
		else:
			view.draw_style_box(_round(Color(1, 1, 1, 0.06), 10), r)
			view.draw_rect(r, Color(1, 1, 1, 0.35 if running and i == shown.size() else 0.14), false, 2.0)

func _card(r: Rect2, card: int, turn: float) -> void:
	var w := r.size.x * absf(cos(turn * PI))
	var rr := Rect2(r.position.x + (r.size.x - w) / 2, r.position.y, maxf(w, 2.0), r.size.y)
	if turn < 0.5:
		view.draw_style_box(_round(Color(0.13, 0.3, 0.5), 10), rr)
		view.draw_rect(rr.grow_individual(-w * 0.08, -8, -w * 0.08, -8), GOLD, false, 2.0)
		return
	view.draw_style_box(_round(Color(0.98, 0.96, 0.92), 10), rr)
	if turn < 0.95:
		return
	var suit := Casino.suit_of(card)
	var col := Color(0.8, 0.12, 0.16) if suit < 2 else Color(0.1, 0.1, 0.13)
	var names := {11: "J", 12: "Q", 13: "K", 14: "A"}
	var rank := String(names.get(Casino.rank_of(card), str(Casino.rank_of(card))))
	_txt(rank, r.position + Vector2(24, 34), 30, col)
	_suit(r.position + Vector2(24, 54), 11, suit, col)
	_suit(r.get_center() + Vector2(10, 16), 32, suit, col)

func _suit(p: Vector2, s: float, suit: int, col: Color) -> void:
	var tri := func(a: Vector2, b: Vector2, c: Vector2) -> void:
		view.draw_colored_polygon(PackedVector2Array([p + a * s, p + b * s, p + c * s]), col)
	match suit:
		0:
			view.draw_circle(p + Vector2(-0.45, -0.3) * s, 0.5 * s, col)
			view.draw_circle(p + Vector2(0.45, -0.3) * s, 0.5 * s, col)
			tri.call(Vector2(-0.91, -0.08), Vector2(0.91, -0.08), Vector2(0, 1.0))
		1:
			tri.call(Vector2(-0.72, 0), Vector2(0, -1), Vector2(0.72, 0))
			tri.call(Vector2(-0.72, 0), Vector2(0.72, 0), Vector2(0, 1))
		2:
			for d in [Vector2(0, -0.5), Vector2(-0.48, 0.18), Vector2(0.48, 0.18)]:
				view.draw_circle(p + d * s, 0.44 * s, col)
			tri.call(Vector2(0, -0.1), Vector2(0.35, 1), Vector2(-0.35, 1))
		3:
			view.draw_circle(p + Vector2(-0.45, 0.2) * s, 0.47 * s, col)
			view.draw_circle(p + Vector2(0.45, 0.2) * s, 0.47 * s, col)
			tri.call(Vector2(-0.88, 0.02), Vector2(0, -1), Vector2(0.88, 0.02))
			tri.call(Vector2(0, 0), Vector2(0.35, 1), Vector2(-0.35, 1))

# ----------------------------------------------------------------- roulette
func _number(d: int) -> void:
	number = posmod(number + d, 37)
	kind = "number"
	refresh()

func _spin_wheel() -> void:
	var r := Game.session.casino_roulette(bet, kind, number)
	if not r["ok"]:
		_fail(r)
		return
	busy = true
	t = 0.0
	landed = int(r["number"])
	_say("…", UIKit.DIM)
	refresh()
	for i in 8:
		await get_tree().create_timer(0.16 + i * 0.075).timeout
		Sfx.play(self, "click", 1.4)
	await get_tree().create_timer(0.3).timeout
	var win := int(r["win"])
	_finish(win)
	_say(Loc.t("casino.landed", {"n": landed}) + " " + result.text, GOLD if win > 0 else UIKit.DIM)

func _draw_roulette() -> void:
	var c := Vector2(190, 175)
	view.draw_circle(c, 168, Color(0.3, 0.16, 0.1))
	view.draw_circle(c, 156, GOLD)
	var step := TAU / 37.0
	for i in 37:
		var n: int = WHEEL[i]
		var a := i * step - PI / 2
		var pts := PackedVector2Array()
		for k in 5:
			pts.append(c + Vector2.from_angle(a - step / 2 + step * k / 4.0) * 152)
		for k in 5:
			pts.append(c + Vector2.from_angle(a + step / 2 - step * k / 4.0) * 98)
		view.draw_colored_polygon(pts, _num_col(n))
		view.draw_set_transform(c + Vector2.from_angle(a) * 138, a + PI / 2)
		_txt(str(n), Vector2(0, 5), 13, Color.WHITE)
		view.draw_set_transform(Vector2.ZERO)
	view.draw_circle(c, 98, Color(0.42, 0.24, 0.13))
	view.draw_circle(c, 60, Color(0.34, 0.18, 0.1))
	for i in 4:
		view.draw_line(c, c + Vector2.from_angle(i * PI / 2 + 0.4) * 52, GOLD, 6.0)
	view.draw_circle(c, 14, GOLD)
	if landed >= 0:
		var x := clampf(t / 3.6, 0.0, 1.0) if busy else 1.0
		var e := 1.0 - pow(1.0 - x, 2.2)
		var a := WHEEL.find(landed) * step - PI / 2 + (1.0 - e) * TAU * 5.0
		view.draw_circle(c + Vector2.from_angle(a) * lerpf(146, 110, smoothstep(0.6, 1.0, e)), 8, Color(0.98, 0.98, 0.95))
	# betting field with the current bet highlighted
	for n in 37:
		var col := (n - 1) / 3
		var r := Rect2(420 + col * 29, 40 + (2 - (n - 1) % 3) * 58, 27, 55) if n > 0 else Rect2(388, 40, 30, 171)
		view.draw_rect(r, _num_col(n))
		_txt(str(n), r.get_center() + Vector2(0, 6), 15, Color.WHITE)
		if Casino.roulette_mult(kind, number, n) > 0:
			view.draw_rect(r.grow(-1), GOLD, false, 2.5)
		if n == landed and not busy:
			view.draw_rect(r, Color(1, 1, 1, 0.45 + 0.3 * sin(t * 7.0)))
	_txt("%s · %d $ · ×%d" % [Loc.t("casino." + kind, {"n": number}), bet, {"number": 36, "dozen1": 3, "dozen2": 3, "dozen3": 3}.get(kind, 2)], Vector2(578, 262), 24, GOLD)

func _num_col(n: int) -> Color:
	return Color(0.08, 0.5, 0.28) if n == 0 else (Color(0.72, 0.12, 0.15) if n in Casino.RED else Color(0.08, 0.08, 0.1))

# ------------------------------------------------------------------ drawing
func _process(delta: float) -> void:
	t += delta
	if view != null:
		view.queue_redraw()

func _draw_view() -> void:
	match game:
		"slots": _draw_slots()
		"cards": _draw_cards()
		"roulette": _draw_roulette()

func _round(col: Color, r: int) -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.bg_color = col
	sb.set_corner_radius_all(r)
	return sb

func _txt(text: String, p: Vector2, fs: int, col: Color) -> void:
	var f := get_theme_default_font()
	var w := f.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x
	view.draw_string(f, p - Vector2(w / 2.0, 0), text, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, col)
