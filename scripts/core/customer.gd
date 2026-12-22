class_name CustomerState
extends RefCounted
## Runtime state of one customer (static data lives in DataDB.customers).

var id: String = ""
var trust: float = 0.2
var unlocked: bool = false
var next_request_at: int = 0
var deals_done: int = 0
var deals_missed: int = 0
var complaints: int = 0
var addiction: float = 0.0    # 0..1, regulars who are hooked order more often

func to_dict() -> Dictionary:
	return {"id": id, "trust": trust, "unlocked": unlocked, "next": next_request_at,
		"done": deals_done, "missed": deals_missed, "complaints": complaints, "addiction": addiction}

func load_dict(d: Dictionary) -> void:
	id = String(d.get("id", id))
	trust = float(d.get("trust", trust))
	unlocked = bool(d.get("unlocked", unlocked))
	next_request_at = int(d.get("next", next_request_at))
	deals_done = int(d.get("done", 0))
	deals_missed = int(d.get("missed", 0))
	complaints = int(d.get("complaints", 0))
	addiction = float(d.get("addiction", 0.0))
