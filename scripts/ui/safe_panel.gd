class_name SafePanel
extends ModalPanel
## The barn safe: cash in here is out of the Wardens' reach.

var info: Label

func setup() -> void:
	build_frame(Loc.t("safe.title"), Vector2(600, 380))
	info = UIKit.label(body, "", 22, UIKit.TEXT)
	UIKit.label(body, Loc.t("safe.put"), 18, UIKit.ACCENT)
	var pr := UIKit.hbox(body, 8)
	for a in [100, 500, 1000, -1]:
		var amount: int = a
		UIKit.button(pr, Loc.t("bank.all") if amount < 0 else "%d $" % amount, func() -> void: _put(amount), 110)
	UIKit.label(body, Loc.t("safe.take"), 18, UIKit.ACCENT)
	var tr := UIKit.hbox(body, 8)
	for a in [100, 500, 1000, -1]:
		var amount: int = a
		UIKit.button(tr, Loc.t("bank.all") if amount < 0 else "%d $" % amount, func() -> void: _take(amount), 110)
	UIKit.label(body, Loc.t("safe.help"), 14, UIKit.DIM, 560)
	refresh()
	UIKit.focus_first(body)

func refresh() -> void:
	var s := Game.session
	info.text = Loc.t("safe.balance", {"safe": s.safe_cash, "cash": s.wallet.cash})

func _put(amount: int) -> void:
	var s := Game.session
	_result(s.safe_put(s.wallet.cash if amount < 0 else mini(amount, s.wallet.cash)))

func _take(amount: int) -> void:
	var s := Game.session
	_result(s.safe_take(s.safe_cash if amount < 0 else mini(amount, s.safe_cash)))

func _result(r: Dictionary) -> void:
	if r["ok"]:
		Sfx.play(self, "buy")
	else:
		Sfx.play(self, "error")
		Game.session.toast.emit(Loc.t(String(r["err"])))
	refresh()
