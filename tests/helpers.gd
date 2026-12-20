class_name TestHelpers
extends RefCounted

static func db() -> DataDB:
	var d := DataDB.new()
	d.load_all()
	return d

static func session(seed: int = 42) -> GameSession:
	var s := GameSession.new(db(), seed)
	s.new_game()
	return s
