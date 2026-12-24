class_name StationPanel
extends ModalPanel
## Load inputs, pick a recipe, play the stir minigame, watch progress, collect.

var station: Station
var recipe_pick: OptionButton
var info: Label
var status: Label
var progress: ProgressBar
var dirt_label: Label
var clean_btn: Button
var start_btn: Button
var collect_btn: Button
var recipe_ids: Array = []
var user_picked := false
var game_box: VBoxContainer
var preview_row: HBoxContainer
var preview_fx: Label
var _preview_key := ""
var minigame: Control  # StirMinigame or PressMinigame

func setup(p_station: Station, pick: String = "") -> void:
	station = p_station
	build_frame(Loc.t(String(station.definition().get("name_key", ""))), Vector2(1180, 620))
	UIKit.label(body, Loc.t("ui.station_help"), 15, UIKit.DIM, 1100)
	var row := UIKit.hbox(body, 24)
	var c1 := UIKit.vbox(row)
	UIKit.label(c1, Loc.t("ui.your_inventory"), 18, UIKit.ACCENT)
	var pg := InvGrid.new()
	c1.add_child(pg)
	pg.setup(Game.session.player_inv, 3)
	pg.slot_clicked.connect(func(i: int, single: bool) -> void:
		Game.session.transfer(Game.session.player_inv, i, station.input, 1 if single else -1)
		refresh())
	var c2 := UIKit.vbox(row)
	UIKit.label(c2, Loc.t("ui.station_input"), 18, UIKit.ACCENT)
	var ig := InvGrid.new()
	c2.add_child(ig)
	ig.setup(station.input, 2)
	ig.slot_clicked.connect(func(i: int, single: bool) -> void:
		Game.session.transfer(station.input, i, Game.session.player_inv, 1 if single else -1)
		refresh())
	var c3 := UIKit.vbox(row)
	c3.custom_minimum_size.x = 320
	UIKit.label(c3, Loc.t("ui.recipe"), 18, UIKit.ACCENT)
	recipe_pick = OptionButton.new()
	recipe_ids = station.recipes()
	for rid in recipe_ids:
		recipe_pick.add_item(Loc.t(String(Game.db.recipes[rid]["name_key"])))
	recipe_pick.item_selected.connect(func(_i: int) -> void:
		user_picked = true
		refresh())
	c3.add_child(recipe_pick)
	if pick in recipe_ids:
		recipe_pick.select(recipe_ids.find(pick))
		user_picked = true
	if station.kind() == "pillpress":
		UIKit.button(c3, Loc.t("pill.open_designer"), func() -> void:
			(root_ui as UIRoot).open_pill_designer(station, _selected_recipe()), 340)
	var pv := UIKit.panel(c3, Vector2(340, 0))
	var pvb := UIKit.vbox(pv, 6)
	UIKit.label(pvb, Loc.t("ui.preview"), 14, UIKit.DIM)
	preview_row = UIKit.hbox(pvb, 4)
	preview_row.alignment = BoxContainer.ALIGNMENT_CENTER
	preview_fx = UIKit.label(pvb, "", 16, UIKit.ACCENT, 320)
	info = UIKit.label(c3, "", 15, UIKit.TEXT, 340)
	start_btn = UIKit.button(c3, Loc.t("ui.start"), _on_start)
	start_btn.custom_minimum_size = Vector2(340, 56)
	start_btn.add_theme_font_size_override("font_size", 24)
	progress = ProgressBar.new()
	progress.custom_minimum_size.y = 22
	progress.max_value = 1.0
	progress.step = 0.001
	c3.add_child(progress)
	status = UIKit.label(c3, "", 15, UIKit.ACCENT2, 320)
	var drow := UIKit.hbox(c3, 8)
	dirt_label = UIKit.label(drow, "", 14, UIKit.DIM, 200)
	clean_btn = UIKit.button(drow, Loc.t("station.clean"), func() -> void:
		var r := Game.session.clean_station(station.uid)
		if r["ok"]:
			Sfx.play(self, "done")
			Game.session.toast.emit(Loc.t("toast.cleaned", {"name": Loc.t(String(station.definition().get("name_key", "")))}))
		else:
			Sfx.play(self, "error")
		refresh(), 130)
	game_box = UIKit.vbox(c3)
	var c4 := UIKit.vbox(row)
	UIKit.label(c4, Loc.t("ui.station_output"), 18, UIKit.ACCENT)
	var og := InvGrid.new()
	c4.add_child(og)
	og.setup(station.output, 2)
	og.slot_clicked.connect(func(_i: int, _single: bool) -> void: _collect())
	collect_btn = UIKit.button(c4, Loc.t("ui.collect_all"), _collect)
	station.changed.connect(refresh)
	refresh()

func _selected_recipe() -> String:
	if recipe_ids.is_empty():
		return ""
	return String(recipe_ids[maxi(0, recipe_pick.selected)])

## Until the player chooses, preselect the first recipe the input can make.
func _auto_pick() -> void:
	if user_picked or recipe_ids.is_empty() or station.possible_batches(_selected_recipe()) > 0:
		return
	for i in recipe_ids.size():
		if station.possible_batches(String(recipe_ids[i])) > 0:
			recipe_pick.select(i)
			return

func refresh() -> void:
	if station == null or info == null:
		return
	_auto_pick()
	var rid := _selected_recipe()
	var lines: Array = []
	_refresh_preview(rid)
	var possible := station.possible_batches(rid)
	lines.append(Loc.t("ui.batches_possible", {"n": possible, "max": int(station.definition().get("max_batches", 1))}))
	var miss := station.missing_for(rid)
	if possible == 0 and not miss.is_empty():
		var m: Array = []
		for k in miss:
			m.append("%d× %s" % [int(miss[k]), Game.db.item_name(k)])
		lines.append(Loc.t("ui.missing", {"list": ", ".join(m)}))
	info.text = "\n".join(lines)
	start_btn.disabled = station.is_busy() or possible == 0 or minigame != null
	progress.value = station.progress()
	if station.is_blocked():
		status.text = Loc.t("err.output_full")
	elif station.is_busy():
		status.text = Loc.t("ui.working", {"min": int(station.job["remaining"])})
	else:
		status.text = Loc.t("ui.idle")
	dirt_label.text = Loc.t("station.dirt", {"n": int(station.dirt), "q": station.dirt_penalty()})
	dirt_label.add_theme_color_override("font_color", UIKit.DIM if station.dirt < 30.0 else Color(1.0, 0.6, 0.3))
	clean_btn.disabled = station.dirt <= 0.0 or station.is_busy()

## "raw + additive -> result" with icons. An effect blend the player has not
## made yet shows as "?" instead of its effects.
func _refresh_preview(rid: String) -> void:
	var pv := station.preview(rid)
	var key := JSON.stringify(pv)
	if key == _preview_key:
		return
	_preview_key = key
	UIKit.clear(preview_row)
	if pv.is_empty():
		preview_fx.text = ""
		return
	var first := true
	for e in pv["inputs"]:
		if not first:
			UIKit.label(preview_row, "+", 26, UIKit.DIM)
		first = false
		_preview_slot(String(e["id"]), int(e["qty"]), String(e["variant"]), true)
	UIKit.label(preview_row, "→", 30, UIKit.ACCENT)
	var out_v := ""
	var out_id := ""
	for e in pv["outputs"]:
		out_id = String(e["id"])
		out_v = String(e["variant"])
		var known := Game.session.is_discovered(out_id, out_v)
		_preview_slot(out_id, int(e["qty"]), out_v if known else "", known)
	if String(pv["effect"]) == "" and out_v == "":
		preview_fx.text = ""
	elif out_v == "":
		preview_fx.text = Loc.t("ui.preview_plain")
	elif Game.session.is_discovered(out_id, out_v):
		preview_fx.text = Loc.t("ui.preview_known", {"fx": Effects.display(Game.db, out_v)}) + "   " + Loc.t("ui.preview_value", {"m": "%.2f" % Effects.value_mult(Game.db, out_v)})
	else:
		preview_fx.text = Loc.t("ui.preview_unknown")
	preview_fx.add_theme_color_override("font_color", UIKit.ACCENT if not preview_fx.text.begins_with("?") else UIKit.ACCENT2)

func _preview_slot(id: String, qty: int, variant: String, known: bool) -> void:
	var box := Control.new()
	box.custom_minimum_size = Vector2(60, 60)
	preview_row.add_child(box)
	if id == "":
		var q := UIKit.label(box, "?", 30, UIKit.DIM)
		q.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
		return
	var c := CenterContainer.new()
	c.set_anchors_preset(Control.PRESET_FULL_RECT)
	box.add_child(c)
	ItemIcon.make(c, id, 56.0, variant)
	var n := UIKit.label(box, "%d×" % qty, 14)
	n.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.9))
	n.add_theme_constant_override("outline_size", 4)
	n.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_LEFT)
	if not known:
		var q := UIKit.label(box, "?", 22, UIKit.ACCENT2)
		q.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.9))
		q.add_theme_constant_override("outline_size", 5)
		q.set_anchors_and_offsets_preset(Control.PRESET_TOP_RIGHT)
		q.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	box.tooltip_text = Game.db.item_name(id)

func _process(_d: float) -> void:
	if station != null and station.is_busy():
		progress.value = station.progress()

func _on_start() -> void:
	var rid := _selected_recipe()
	var r: Dictionary = Game.db.recipes.get(rid, {})
	var kind := String(r.get("minigame", ""))
	if kind != "":
		var on_done := func(bonus: int) -> void:
			minigame.queue_free()
			minigame = null
			_hand_mode(false)
			_begin(rid, bonus)
		var top := int(r.get("hand_max", 25))
		_hand_mode(true)
		if kind == "press":
			var pm := PressMinigame.new()
			minigame = pm
			game_box.add_child(pm)
			pm.finished.connect(on_done)
			pm.start(top, String(r["quality_from"]), String((r["outputs"] as Dictionary).keys()[0]))
		else:
			var sm := StirMinigame.new()
			minigame = sm
			game_box.add_child(sm)
			sm.finished.connect(on_done)
			sm.start(top, kind, String((r["outputs"] as Dictionary).keys()[0]))
		refresh()
	else:
		_begin(rid, 0)

## While working by hand the panel makes room for the minigame.
func _hand_mode(on: bool) -> void:
	for c in [info, start_btn, progress, status, clean_btn, dirt_label]:
		(c as Control).visible = not on

func _begin(rid: String, bonus: int) -> void:
	var res := Game.session.station_start(station.uid, rid, bonus)
	if res["ok"]:
		Sfx.play(self, "stir")
		if bonus > 0:
			Game.session.toast.emit(Loc.t("toast.%s_bonus" % String(Game.db.recipes[rid].get("minigame", "stir")), {"n": bonus}))
	else:
		Sfx.play(self, "error")
		Game.session.toast.emit(Loc.t(String(res["err"])))
	refresh()

func _collect() -> void:
	var n := Game.session.collect_output(station.uid)
	if n == 0 and not station.output.is_empty():
		Game.session.toast.emit(Loc.t("err.inventory_full"))
		Sfx.play(self, "error")
	refresh()
