extends RefCounted
## Casino rules: payouts, house edge, money flow, saving mid-round.
var t

func _s() -> GameSession:
	var s := TestHelpers.session(77)
	s.wallet.cash = 2000
	return s

func test_slot_return_exact() -> void:
	var sum := 0.0
	for a in Casino.SYMBOLS:
		for b in Casino.SYMBOLS:
			for c in Casino.SYMBOLS:
				sum += Casino.slot_mult([a, b, c]) * int(Casino.WEIGHTS[a]) * int(Casino.WEIGHTS[b]) * int(Casino.WEIGHTS[c]) / 9261.0
	t.check(sum > 0.9 and sum < 0.98, "slot pays back 90-98%% (is %.3f)" % sum)

func test_roulette_return_exact() -> void:
	for kind in Casino.roulette_kinds():
		var sum := 0
		for n in 37:
			sum += Casino.roulette_mult(kind, 17, n)
		t.eq(sum, 36, "roulette %s returns 36/37" % kind)

func test_card_rules() -> void:
	t.check(Casino.card_hit([], 5, "red") and Casino.card_hit([], 40, "black"), "colours")
	t.check(Casino.card_hit([5], 8, "higher") and not Casino.card_hit([5], 18, "higher"), "same rank loses")
	t.check(Casino.card_hit([0, 10], 5, "inside") and Casino.card_hit([3, 6], 12, "outside"), "inside and outside")
	t.check(not Casino.card_hit([3, 6], 16, "inside") and not Casino.card_hit([3, 6], 16, "outside"), "edge rank loses")
	t.check(Casino.card_hit([0, 1, 2], 51, "spades"), "suit")

## Best play over random tables: at every step stop or take the likelier
## answer. The house must keep an edge.
func test_card_game_no_winning_strategy() -> void:
	var ev2: Array = [] # value after two cards, per pair of ranks
	var total := 0.0
	var pairs := 0
	for a in range(0, 13):
		var best_hi := 0.0
		var best_lo := 0.0
		for b in 52:
			if b == a:
				continue
			var v := _value_after_two(a, b)
			if Casino.card_hit([a], b, "higher"):
				best_hi += v / 51.0
			if Casino.card_hit([a], b, "lower"):
				best_lo += v / 51.0
		total += maxf(float(Casino.CARD_MULT[1]), maxf(best_hi, best_lo))
		pairs += 1
	var ev := 0.5 * total / pairs
	t.check(ev > 0.88 and ev < 1.0, "best play returns below 100%% (is %.3f)" % ev)

func _value_after_two(a: int, b: int) -> float:
	var hits := {"inside": 0, "outside": 0}
	for c in 52:
		if c == a or c == b:
			continue
		for ch in hits:
			if Casino.card_hit([a, b], c, ch):
				hits[ch] += 1
	# suit: at best 13 of 49 cards left
	var third := maxf(float(Casino.CARD_MULT[3]), float(Casino.CARD_MULT[4]) * 13.0 / 49.0)
	return maxf(float(Casino.CARD_MULT[2]), third * maxi(hits["inside"], hits["outside"]) / 50.0)

func test_money_flow() -> void:
	var s := _s()
	var earned := s.wallet.total_earned
	for i in 60:
		var before := s.wallet.cash
		var r := s.casino_slot(10)
		s.casino_settle()
		t.check(r["ok"] and s.wallet.cash == before - 10 + int(r["win"]), "slot books stake and win")
	var before2 := s.wallet.cash
	var rr := s.casino_roulette(50, "red")
	s.casino_settle()
	t.eq(s.wallet.cash, before2 - 50 + int(rr["win"]), "roulette books stake and win")
	t.eq(s.wallet.total_earned, earned, "gambling does not count as earnings")
	t.check(not s.casino_slot(7)["ok"], "only the offered stakes")
	s.wallet.cash = 5
	t.eq(String(s.casino_slot(10)["err"]), "err.no_money", "no credit")

func test_card_round_and_save() -> void:
	var s := _s()
	t.check(s.casino_card_start(100)["ok"], "round started")
	t.check(not s.casino_card_start(100)["ok"], "only one round at a time")
	t.eq(s.casino_card_cash(), 100, "stake back before the first card")
	t.eq(s.wallet.cash, 2000, "nothing lost")
	var wins := 0
	for i in 40:
		s.casino_card_start(10)
		var r := s.casino_card_guess("red")
		if r["hit"]:
			wins += 1
			t.eq(s.casino_card_cash(), 19, "x1.9 after round 1")
		else:
			t.check(s.card_game.is_empty(), "a miss ends the round")
	t.check(wins > 8 and wins < 32, "about half are red")
	s.wallet.cash = 500
	s.casino_card_start(100)
	var d: Dictionary = JSON.parse_string(JSON.stringify(s.to_dict()))
	var s2 := TestHelpers.session(1)
	s2.load_dict(d)
	t.eq(s2.wallet.cash, 500, "stake returned after loading mid-round")
