class_name PawnPanel
extends ModalPanel
## Pawn shop counter: today's used goods on the left, what you can sell or
## pawn on the right, open tickets below.

var cash: Label
var shelf: GridContainer
var mine: VBoxContainer
var tickets: VBoxContainer

func setup() -> void:
	build_frame(Loc.t("pawn.title"), Vector2(1180, 660))
	cash = UIKit.label(body, "", 18, UIKit.ACCENT2)
	var main := UIKit.hbox(body, 16)
	var left := UIKit.vbox(main, 6)
	UIKit.label(left, Loc.t("pawn.shelf"), 20, UIKit.ACCENT)
	var sc := ScrollContainer.new()
	sc.custom_minimum_size = Vector2(660, 500)
	sc.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	left.add_child(sc)
	shelf = GridContainer.new()
	shelf.columns = 4
	sc.add_child(shelf)
	var right := UIKit.vbox(main, 6)
	UIKit.label(right, Loc.t("pawn.yours"), 20, UIKit.ACCENT)
	var sc2 := ScrollContainer.new()
	sc2.custom_minimum_size = Vector2(450, 290)
	sc2.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	right.add_child(sc2)
	mine = UIKit.vbox(sc2, 4)
	UIKit.label(right, Loc.t("pawn.tickets"), 20, UIKit.ACCENT)
	tickets = UIKit.vbox(right, 4)
	refresh()
	UIKit.focus_first(shelf)

func _done(r: Dictionary) -> void:
	Sfx.play(self, "cash" if r["ok"] else "error")
	if not r["ok"]:
		Game.session.toast.emit(Loc.t(String(r["err"])))
	refresh()

func refresh() -> void:
	var s := Game.session
	cash.text = Loc.t("bank.balances", {"cash": s.wallet.cash, "bank": s.wallet.bank})
	UIKit.clear(shelf)
	var st := s.pawn.stock()
	for i: int in range(st.size()):
		if s.pawn.is_sold(i):
			continue
		var e: Dictionary = st[i]
		var idx := i
		var p := UIKit.panel(shelf, Vector2(156, 178))
		var v := UIKit.vbox(p, 3)
		var nm := ""
		match String(e["kind"]):
			"clothes":
				nm = Loc.t(String(s.db.clothes[e["id"]]["name_key"]))
				var h := UIKit.hbox(v, 3)
				h.custom_minimum_size.y = 64
				for k in s.db.clothes[e["id"]]["look"].values():
					if k is String and String(k).begins_with("#"):
						var cr := ColorRect.new()
						cr.color = Color.html(String(k))
						cr.custom_minimum_size = Vector2(44, 44)
						h.add_child(cr)
			"vehicle":
				nm = Loc.t(String(s.db.vehicles[e["id"]]["name_key"]))
				ItemIcon.make(UIKit.center(v), e["id"], 64)
			_:
				nm = s.db.item_name(e["id"])
				if int(e.get("qty", 1)) > 1:
					nm = "%d × %s" % [int(e["qty"]), nm]
				ItemIcon.make(UIKit.center(v), e["id"], 64)
				var w := s.combat.weapon(e["id"])
				if not w.is_empty():
					p.tooltip_text = Loc.t("pawn.weapon", {"dmg": int(w["damage"]), "reach": "%.1f" % float(w["reach"]), "speed": "%.1f" % (1.0 / float(w["cooldown"]))})
					nm += "\n" + p.tooltip_text
		var l := UIKit.label(v, nm, 13, UIKit.TEXT, 142)
		l.size_flags_vertical = Control.SIZE_EXPAND_FILL
		UIKit.button(v, "$%d" % int(e["price"]), func() -> void: _done(Game.session.pawn.buy(idx)), 140)
	UIKit.clear(mine)
	var any := false
	for i: int in range(s.player_inv.size()):
		var it := s.player_inv.get_slot(i)
		if it == null or s.pawn.offer_for(it.id) <= 0:
			continue
		any = true
		var idx := i
		var r := UIKit.hbox(mine, 6)
		ItemIcon.make(r, it.id, 40)
		UIKit.label(r, "%d × %s" % [it.qty, s.db.item_name(it.id)], 14, UIKit.TEXT, 150)
		UIKit.button(r, Loc.t("pawn.sell", {"p": s.pawn.offer_for(it.id)}), func() -> void: _done(Game.session.pawn.sell(idx)), 104)
		UIKit.button(r, Loc.t("pawn.pawn", {"p": s.pawn.loan_for(it.id)}), func() -> void: _done(Game.session.pawn.pawn(idx)), 104)
	if not any:
		UIKit.label(mine, Loc.t("pawn.nothing"), 15, UIKit.DIM, 430)
	UIKit.clear(tickets)
	if s.pawn.tickets.is_empty():
		UIKit.label(tickets, Loc.t("pawn.no_tickets", {"d": PawnShop.DAYS}), 14, UIKit.DIM, 430)
	for i: int in range(s.pawn.tickets.size()):
		var t: Dictionary = s.pawn.tickets[i]
		var idx := i
		var r := UIKit.hbox(tickets, 6)
		UIKit.label(r, Loc.t("pawn.ticket", {"item": s.db.item_name(t["stack"]["id"]), "d": maxi(0, int(t["due"]) - s.clock.day())}), 14, UIKit.TEXT, 260)
		UIKit.button(r, Loc.t("pawn.redeem", {"p": s.pawn.redeem_price(i)}), func() -> void: _done(Game.session.pawn.redeem(idx)), 150)
