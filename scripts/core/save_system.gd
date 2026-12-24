class_name SaveSystem
extends RefCounted
## Profile-based JSON saves with atomic write, one rolling backup and
## version migration. Layout: <root>/<profile>/<slot>.json (+ .bak)

const VERSION := 3
static var root: String = "user://profiles"

static func profile_dir(profile: String) -> String:
	return root.path_join(_safe(profile))

static func slot_path(profile: String, slot: String) -> String:
	return profile_dir(profile).path_join(_safe(slot) + ".json")

static func _safe(s: String) -> String:
	var out := ""
	for ch in s:
		if ch.is_valid_identifier() or ch.is_valid_int() or ch == "-":
			out += ch
		else:
			out += "_"
	return out if out != "" else "default"

static func list_profiles() -> Array:
	var out: Array = []
	var d := DirAccess.open(root)
	if d == null:
		return out
	for n in d.get_directories():
		out.append(n)
	out.sort()
	return out

static func has_save(profile: String, slot: String = "main") -> bool:
	return FileAccess.file_exists(slot_path(profile, slot)) or FileAccess.file_exists(slot_path(profile, slot) + ".bak")

static func save(session: GameSession, profile: String, slot: String = "main") -> bool:
	DirAccess.make_dir_recursive_absolute(profile_dir(profile))
	var path := slot_path(profile, slot)
	var payload := {
		"version": VERSION,
		"saved_at": Time.get_datetime_string_from_system(),
		"game": session.to_dict(),
	}
	var tmp := path + ".tmp"
	var f := FileAccess.open(tmp, FileAccess.WRITE)
	if f == null:
		push_error("SaveSystem: cannot write " + tmp)
		return false
	f.store_string(JSON.stringify(payload, "\t"))
	f.close()
	if FileAccess.file_exists(path):
		if FileAccess.file_exists(path + ".bak"):
			DirAccess.remove_absolute(path + ".bak")
		DirAccess.rename_absolute(path, path + ".bak")
	var err := DirAccess.rename_absolute(tmp, path)
	return err == OK

## Returns the migrated "game" dictionary, or {} on failure. Falls back to the
## backup if the main file is unreadable.
static func load_data(profile: String, slot: String = "main") -> Dictionary:
	var path := slot_path(profile, slot)
	for p in [path, path + ".bak"]:
		var d := _read(p)
		if not d.is_empty():
			var m := migrate(d)
			if not m.is_empty():
				return m
			push_warning("SaveSystem: could not migrate " + p)
	return {}

static func load_into(session: GameSession, profile: String, slot: String = "main") -> bool:
	var g := load_data(profile, slot)
	if g.is_empty():
		return false
	session.load_dict(g)
	return true

static func _read(p: String) -> Dictionary:
	if not FileAccess.file_exists(p):
		return {}
	var f := FileAccess.open(p, FileAccess.READ)
	if f == null:
		return {}
	var v: Variant = JSON.parse_string(f.get_as_text())
	return v if v is Dictionary else {}

## Upgrades older save payloads step by step to VERSION.
static func migrate(payload: Dictionary) -> Dictionary:
	var v := int(payload.get("version", 1))
	var g: Dictionary = payload.get("game", {})
	if g.is_empty():
		return {}
	if v > VERSION:
		push_warning("SaveSystem: save is from a newer version")
		return {}
	while v < VERSION:
		match v:
			1:
				g = _migrate_1_to_2(g)
			2:
				g = _migrate_2_to_3(g)
		v += 1
	return g

## v1 stored money as a plain int "money" and the hotbar as "hotbar".
static func _migrate_1_to_2(g: Dictionary) -> Dictionary:
	if g.has("money") and not g.has("wallet"):
		g["wallet"] = {"cash": int(g["money"]), "bank": 0, "ledger": [], "earned": 0, "spent": 0}
		g.erase("money")
	if g.has("hotbar") and not g.has("player_inv"):
		g["player_inv"] = g["hotbar"]
		g.erase("hotbar")
	return g

static func delete_profile(profile: String) -> void:
	var dir := profile_dir(profile)
	var d := DirAccess.open(dir)
	if d == null:
		return
	for f in d.get_files():
		DirAccess.remove_absolute(dir.path_join(f))
	DirAccess.remove_absolute(dir)

## v3 (M2): quests became tracks, item variants, supplier orders, drop locker.
static func _migrate_2_to_3(g: Dictionary) -> Dictionary:
	if g.has("quest_index") and not g.has("quests"):
		g["quests"] = {"main": int(g["quest_index"]), "side_done": []}
		g.erase("quest_index")
	if not g.has("discovered"):
		g["discovered"] = {}
	if not g.has("orders"):
		g["orders"] = []
	return g
