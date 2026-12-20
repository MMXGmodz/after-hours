extends Node
## Autoload "Game": owns the DataDB and the running GameSession plus settings.
var db: DataDB
var session: GameSession
var profile: String = "player1"

func _ready() -> void:
	db = DataDB.new()
	db.load_all()
