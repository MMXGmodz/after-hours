class_name BagPanel
extends ModalPanel
## Whole player inventory: the first row is the hotbar, the rest is the bag.
## Clicking a slot swaps it with the selected hotbar slot.

var player: Player
var help: Label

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
	refresh()
	UIKit.focus_first(g)

func refresh() -> void:
	help.text = Loc.t("bag.help", {"slot": player.hotbar_index + 1})

func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("inventory"):
		get_viewport().set_input_as_handled()
		close()
		return
	super(event)
