class_name ItemStack
extends RefCounted
## One stack of identical items. Items stack only if id, quality AND variant
## (sorted effect tags like "flicker+violet") match.

var id: String = ""
var qty: int = 0
var quality: int = 0  # 0..100; 0 for items without quality
var variant: String = ""

func _init(p_id: String = "", p_qty: int = 0, p_quality: int = 0, p_variant: String = "") -> void:
	id = p_id
	qty = p_qty
	quality = p_quality
	variant = p_variant

func is_empty() -> bool:
	return id == "" or qty <= 0

func same_kind(item_id: String, q: int, v: String) -> bool:
	return id == item_id and quality == q and variant == v

func can_stack_with(other: ItemStack) -> bool:
	return other != null and same_kind(other.id, other.quality, other.variant)

func has_effect(effect: String) -> bool:
	return effect == "" or effect in variant.split("+", false)

func duplicate_stack() -> ItemStack:
	return ItemStack.new(id, qty, quality, variant)

func to_dict() -> Dictionary:
	var d := {"id": id, "qty": qty, "q": quality}
	if variant != "":
		d["v"] = variant
	return d

static func from_dict(d: Dictionary) -> ItemStack:
	return ItemStack.new(String(d.get("id", "")), int(d.get("qty", 0)), int(d.get("q", 0)), String(d.get("v", "")))
