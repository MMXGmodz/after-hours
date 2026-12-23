extends Node
## Autoload "Game": content DB, the running session, settings, profile.

signal session_started
signal settings_changed

const SETTINGS_PATH := "user://settings.json"

var db: DataDB
var session: GameSession
var profile: String = "player1"
var settings: Dictionary = {
	"quality": -1, "quality_auto": 2, "render_scale": 1.0, "vsync": true,
	"lang": "de", "master_volume": 0.8, "mouse_sens": 0.12, "invert_y": false,
	"fov": 75.0, "fullscreen": false, "ui_scale": 1.0, "pad_sens": 2.6, "bindings": {},
}
var debug_enabled: bool = false
var autosave_hour: int = 7

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	db = DataDB.new()
	db.load_all()
	load_settings()
	InputSetup.setup(settings.get("bindings", {}))
	GameLog.info("game", "AFTER HOURS started, data items=%d" % db.items.size())

func new_session(p_profile: String, seed: int = -1) -> void:
	profile = p_profile
	if seed < 0:
		seed = int(Time.get_unix_time_from_system()) % 1000000
	session = GameSession.new(db, seed)
	session.new_game()
	_hook_session()
	save_game()
	session_started.emit()

func load_session(p_profile: String) -> bool:
	var s := GameSession.new(db)
	if not SaveSystem.load_into(s, p_profile):
		return false
	profile = p_profile
	session = s
	_hook_session()
	session_started.emit()
	return true

func _hook_session() -> void:
	session.clock.hour_passed.connect(func(h: int) -> void:
		if h == autosave_hour:
			save_game()
			session.toast.emit(Loc.t("toast.autosaved")))

func save_game() -> bool:
	if session == null:
		return false
	get_tree().call_group("world", "store_state")
	var ok := SaveSystem.save(session, profile)
	GameLog.info("save", "saved profile %s: %s" % [profile, ok])
	return ok

# ---------------------------------------------------------------- settings
func load_settings() -> void:
	if FileAccess.file_exists(SETTINGS_PATH):
		var f := FileAccess.open(SETTINGS_PATH, FileAccess.READ)
		var d: Variant = JSON.parse_string(f.get_as_text())
		if d is Dictionary:
			for k in d:
				settings[k] = d[k]
	apply_settings()

func save_settings() -> void:
	var f := FileAccess.open(SETTINGS_PATH, FileAccess.WRITE)
	f.store_string(JSON.stringify(settings, "\t"))
	apply_settings()
	settings_changed.emit()

func apply_settings() -> void:
	Loc.set_language(String(settings["lang"]))
	var bus := AudioServer.get_bus_index("Master")
	AudioServer.set_bus_volume_db(bus, linear_to_db(clampf(float(settings["master_volume"]), 0.0001, 1.0)))
	if DisplayServer.get_name() != "headless":
		DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_FULLSCREEN if bool(settings["fullscreen"]) else DisplayServer.WINDOW_MODE_WINDOWED)
	get_tree().root.content_scale_factor = float(settings.get("ui_scale", 1.0))
	Graphics.apply()
