class_name BagPanel
extends ModalPanel
## Whole player inventory: the first row is the hotbar, the rest is the bag.
## Clicking a slot swaps it with the selected hotbar slot.

var player: Player
var help: Label
var extra: HBoxContainer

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
	else:
		UIKit.label(extra, Loc.t("unpack.hint"), 14, UIKit.DIM)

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
