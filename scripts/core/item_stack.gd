class_name ItemStack
extends RefCounted
## One stack of identical items. Items stack only if id AND quality match.

var id: String = ""
var qty: int = 0
var quality: int = 0  # 0..100; 0 for items without quality

func _init(p_id: String = "", p_qty: int = 0, p_quality: int = 0) -> void:
	id = p_id
	qty = p_qty
	quality = p_quality

func is_empty() -> bool:
	return id == "" or qty <= 0

func can_stack_with(other: ItemStack) -> bool:
	return other != null and other.id == id and other.quality == quality

func duplicate_stack() -> ItemStack:
	return ItemStack.new(id, qty, quality)

func to_dict() -> Dictionary:
	return {"id": id, "qty": qty, "q": quality}

static func from_dict(d: Dictionary) -> ItemStack:
	return ItemStack.new(String(d.get("id", "")), int(d.get("qty", 0)), int(d.get("q", 0)))
