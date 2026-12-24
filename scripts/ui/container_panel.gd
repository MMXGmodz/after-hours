class_name ContainerPanel
extends ModalPanel
## Move items between the player and a storage container.

var other: Inventory
var title_key: String

func setup(p_other: Inventory, p_title: String) -> void:
	other = p_other
	title_key = p_title
	build_frame(p_title, Vector2(980, 520))
	UIKit.label(body, Loc.t("ui.transfer_help"), 15, UIKit.DIM, 900)
	var row := UIKit.hbox(body, 30)
	var left := UIKit.vbox(row)
	UIKit.label(left, Loc.t("ui.your_inventory"), 18, UIKit.ACCENT)
	var g1 := InvGrid.new()
	left.add_child(g1)
	g1.setup(Game.session.player_inv, 3)
	g1.slot_clicked.connect(func(i: int, single: bool) -> void:
		Game.session.transfer(Game.session.player_inv, i, other, 1 if single else -1))
	var right := UIKit.vbox(row)
	UIKit.label(right, p_title, 18, UIKit.ACCENT)
	var g2 := InvGrid.new()
	right.add_child(g2)
	g2.setup(other, 4 if other.size() <= 20 else (5 if other.size() <= 25 else 7))
	if other.size() > 20:
		frame.custom_minimum_size.x = 1180
	g2.slot_clicked.connect(func(i: int, single: bool) -> void:
		Game.session.transfer(other, i, Game.session.player_inv, 1 if single else -1))
