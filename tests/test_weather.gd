extends RefCounted
var t

func test_weather_is_deterministic_and_varied() -> void:
	var a := Weather.new(42)
	var b := Weather.new(42)
	var seen: Dictionary = {}
	for i in 400:
		t.check(a.kind_of_block(i) == b.kind_of_block(i), "equal")
		seen[a.kind_of_block(i)] = int(seen.get(a.kind_of_block(i), 0)) + 1
	for k in Weather.KINDS:
		t.check(int(seen.get(k, 0)) >= 4, "kind too rare: " + k)
	t.check(int(seen["clear"]) > int(seen["storm"]), "more clear than storm")
	t.check(a.kind_at(8 * 60) == "clear", "equal")

func test_forecast_matches_what_comes() -> void:
	var w := Weather.new(7)
	var f := w.forecast(5000, 5)
	t.check(f.size() == 5, "equal")
	for e in f:
		t.check(w.kind_at(int(e[0]) + 10) == String(e[1]), "equal")
