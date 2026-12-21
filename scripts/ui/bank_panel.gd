class_name BankPanel
extends ModalPanel
## Cash machine: move money between cash and the bank account. Deposits have
## a daily limit (GameSession.deposit_limit); equipment, property, vehicles
## and supplier orders are paid by card (bank first).

var info: Label
var limit_label: Label

func setup() -> void:
	build_frame(Loc.t("bank.title"), Vector2(620, 420))
	info = UIKit.label(body, "", 22, UIKit.TEXT)
	limit_label = UIKit.label(body, "", 15, UIKit.DIM, 580)
	UIKit.label(body, Loc.t("bank.deposit"), 18, UIKit.ACCENT)
	var dr := UIKit.hbox(body, 8)
	for a in [50, 100, 250, -1]:
		var amount: int = a
		UIKit.button(dr, Loc.t("bank.all") if amount < 0 else "%d $" % amount, func() -> void: _deposit(amount), 110)
	UIKit.label(body, Loc.t("bank.withdraw"), 18, UIKit.ACCENT)
	var wr := UIKit.hbox(body, 8)
	for a in [50, 100, 250, -1]:
		var amount: int = a
		UIKit.button(wr, Loc.t("bank.all") if amount < 0 else "%d $" % amount, func() -> void: _withdraw(amount), 110)
	UIKit.label(body, Loc.t("bank.help"), 14, UIKit.DIM, 580)
	Game.session.wallet.changed.connect(refresh)
	refresh()
	UIKit.focus_first(body)

func refresh() -> void:
	var s := Game.session
	info.text = Loc.t("bank.balances", {"cash": s.wallet.cash, "bank": s.wallet.bank})
	limit_label.text = Loc.t("bank.limit", {"left": maxi(0, s.deposit_limit() - s.deposited_today()), "limit": s.deposit_limit()})

func _deposit(amount: int) -> void:
	var s := Game.session
	var a := amount
	if a < 0:
		a = mini(s.wallet.cash, s.deposit_limit() - s.deposited_today())
	_result(s.bank_deposit(a))

func _withdraw(amount: int) -> void:
	var s := Game.session
	_result(s.bank_withdraw(s.wallet.bank if amount < 0 else amount))

func _result(r: Dictionary) -> void:
	if r["ok"]:
		Sfx.play(self, "buy")
	else:
		Sfx.play(self, "error")
		Game.session.toast.emit(Loc.t(String(r["err"])))
	refresh()
