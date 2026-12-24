class_name StationPanel
extends ModalPanel
## Load inputs, pick a recipe, play the stir minigame, watch progress, collect.

var station: Station
var recipe_pick: OptionButton
var info: Label
var status: Label
var progress: ProgressBar
var start_btn: Button
var collect_btn: Button
var recipe_ids: Array = []
var user_picked := false
var game_box: VBoxContainer
var minigame: StirMinigame

func setup(p_station: Station) -> void:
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
	info = UIKit.label(c3, "", 15, UIKit.TEXT, 320)
	start_btn = UIKit.button(c3, Loc.t("ui.start"), _on_start)
	progress = ProgressBar.new()
	progress.custom_minimum_size.y = 22
	progress.max_value = 1.0
	progress.step = 0.001
	c3.add_child(progress)
	status = UIKit.label(c3, "", 15, UIKit.ACCENT2, 320)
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
	var r: Dictionary = Game.db.recipes.get(rid, {})
	var lines: Array = []
	var ins: Array = []
	for k in r.get("inputs", {}):
		ins.append("%d× %s" % [int(r["inputs"][k]), Game.db.item_name(k)])
	var outs: Array = []
	for k in r.get("outputs", {}):
		outs.append("%d× %s" % [int(r["outputs"][k]), Game.db.item_name(k)])
	lines.append(Loc.t("ui.recipe_line", {"in": ", ".join(ins), "out": ", ".join(outs)}))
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

func _process(_d: float) -> void:
	if station != null and station.is_busy():
		progress.value = station.progress()

func _on_start() -> void:
	var rid := _selected_recipe()
	var r: Dictionary = Game.db.recipes.get(rid, {})
	if String(r.get("minigame", "")) == "stir":
		minigame = StirMinigame.new()
		game_box.add_child(minigame)
		minigame.finished.connect(func(bonus: int) -> void:
			minigame.queue_free()
			minigame = null
			_begin(rid, bonus))
		minigame.start()
		refresh()
	else:
		_begin(rid, 0)

func _begin(rid: String, bonus: int) -> void:
	var res := Game.session.station_start(station.uid, rid, bonus)
	if res["ok"]:
		Sfx.play(self, "stir")
		if bonus > 0:
			Game.session.toast.emit(Loc.t("toast.stir_bonus", {"n": bonus}))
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
