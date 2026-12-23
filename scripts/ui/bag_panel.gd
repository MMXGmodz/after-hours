class_name BagPanel
extends ModalPanel
## Whole player inventory: the first row is the hotbar, the rest is the bag.
## Clicking a slot swaps it with the selected hotbar slot.

var player: Player
var help: Label
var extra: HBoxContainer
var mood: Label

func setup(p_player: Player) -> void:
	player = p_player
	var inv := Game.session.player_inv
	build_frame(Loc.t("bag.title"), Vector2(960, 300 + 100 * ((inv.size() - 1) / 9)))
	help = UIKit.label(body, "", 15, UIKit.DIM, 920)
	var g := InvGrid.new()
	body.add_child(g)
	g.setup(inv, 9)
	g.slot_clicked.connect(func(i: int, _single: bool) -> void:
		inv.swap(i, player.hotbar_index)
		Sfx.play(self, "click")
		refresh())
	extra = UIKit.hbox(body, 10)
	mood = UIKit.label(body, "", 15, UIKit.ACCENT2, 920)
	refresh()
	UIKit.focus_first(g)

func refresh() -> void:
	help.text = Loc.t("bag.help", {"slot": player.hotbar_index + 1})
	if extra == null:
		return
	UIKit.clear(extra)
	var s := Game.session
	var slot := player.hotbar_index
	if s.can_unpack(slot):
		var st := s.player_inv.get_slot(slot)
		UIKit.label(extra, Loc.t("unpack.open", {"item": s.db.item_name(st.id)}), 17)
		for n: int in [1, 10]:
			if n == 1 or st.qty >= n:
				UIKit.button(extra, "%d ×" % n, func() -> void: _unpack(slot, n), 80)
	elif s.player_inv.get_slot(slot) != null and not Vitals.use_of(s.db, s.player_inv.get_slot(slot).id).is_empty():
		var id := s.player_inv.get_slot(slot).id
		UIKit.button(extra, Loc.t("use.verb_" + String(Vitals.use_of(s.db, id)["kind"])), func() -> void: _use(slot), 130)
		UIKit.label(extra, "%s: %s" % [s.db.item_name(id), HandUse.describe(id)], 16)
	else:
		UIKit.label(extra, Loc.t("unpack.hint"), 14, UIKit.DIM)
	var on: Array = []
	for e in s.vitals.active():
		var nm := Loc.t("map.shisha") if String(e[0]) == "shisha" else s.db.item_name(String(e[0]))
		on.append("%s %d min" % [nm, int(e[1])])
	mood.text = Loc.t("use.active", {"list": ", ".join(on)}) if not on.is_empty() else ""

## The gesture belongs in the world, so the bag closes first.
func _use(slot: int) -> void:
	var w: World = root_ui.world
	var why := Game.session.vitals.blocked(Game.session.player_inv.get_slot(slot).id)
	if why != "":
		Sfx.play(self, "error")
		Game.session.toast.emit(Loc.t(why))
		help.text = Loc.t(why)
		return
	close()
	w.hand_use.trigger()

func _unpack(slot: int, n: int) -> void:
	var id := Game.session.player_inv.get_slot(slot).id
	root_ui.open_unpack(String(GameSession.UNPACK[id][3]), id, func() -> String:
		var r := Game.session.unpack_item(slot, n)
		return Loc.t("unpack.got", {"list": "%d × %s" % [int(r["qty"]), Game.db.item_name(String(r["content"]))]}) if r["ok"] else Loc.t(String(r["err"])))

func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("inventory"):
		get_viewport().set_input_as_handled()
		close()
		return
	super(event)
