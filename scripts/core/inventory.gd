class_name Inventory
extends RefCounted
## Slot-based container. All mutations conserve items: whatever does not fit
## is reported back to the caller and never silently dropped.

signal changed

var slots: Array = []  # Array of ItemStack or null
var db: DataDB

func _init(p_slot_count: int = 9, p_db: DataDB = null) -> void:
	db = p_db
	slots.resize(p_slot_count)
	for i in p_slot_count:
		slots[i] = null

func size() -> int:
	return slots.size()

func resize(n: int) -> void:
	# Only grows; shrinking would lose items.
	if n <= slots.size():
		return
	var old := slots.size()
	slots.resize(n)
	for i in range(old, n):
		slots[i] = null
	changed.emit()

func max_stack(item_id: String) -> int:
	if db == null:
		return 99
	return db.max_stack(item_id)

func get_slot(i: int) -> ItemStack:
	if i < 0 or i >= slots.size():
		return null
	return slots[i]

## Returns how many of the given item could be added right now.
func space_for(item_id: String, quality: int = 0, variant: String = "") -> int:
	var cap := max_stack(item_id)
	var space := 0
	for s in slots:
		if s == null:
			space += cap
		elif s.same_kind(item_id, quality, variant):
			space += maxi(0, cap - s.qty)
	return space

## Adds up to qty items; returns the number that did NOT fit (0 = all added).
func add(item_id: String, qty: int, quality: int = 0, variant: String = "") -> int:
	if qty <= 0 or item_id == "":
		return 0
	var remaining := qty
	var cap := max_stack(item_id)
	# 1) top up existing stacks
	for s in slots:
		if remaining <= 0:
			break
		if s != null and s.same_kind(item_id, quality, variant) and s.qty < cap:
			var n: int = mini(cap - s.qty, remaining)
			s.qty += n
			remaining -= n
	# 2) fill empty slots
	for i in slots.size():
		if remaining <= 0:
			break
		if slots[i] == null:
			var n: int = mini(cap, remaining)
			slots[i] = ItemStack.new(item_id, n, quality, variant)
			remaining -= n
	if remaining != qty:
		changed.emit()
	return remaining

## All-or-nothing add. Returns true if everything was added.
func try_add_all(item_id: String, qty: int, quality: int = 0, variant: String = "") -> bool:
	if space_for(item_id, quality, variant) < qty:
		return false
	var left := add(item_id, qty, quality, variant)
	assert(left == 0)
	return true

## effect: only count stacks whose variant contains this effect tag ("" = any).
func count(item_id: String, min_quality: int = -1, effect: String = "") -> int:
	var n := 0
	for s in slots:
		if s != null and s.id == item_id and s.quality >= min_quality and s.has_effect(effect):
			n += s.qty
	return n

func count_family(ids: Array, min_quality: int = -1, effect: String = "") -> int:
	var n := 0
	for id in ids:
		n += count(String(id), min_quality, effect)
	return n

## Removes exactly qty of item (lowest quality first unless prefer_high).
## Returns removed stacks (with their qualities). Removes nothing if not enough.
func remove(item_id: String, qty: int, min_quality: int = -1, prefer_high: bool = false, effect: String = "") -> Array:
	if qty <= 0 or count(item_id, min_quality, effect) < qty:
		return []
	var idx: Array = []
	for i in slots.size():
		var s: ItemStack = slots[i]
		if s != null and s.id == item_id and s.quality >= min_quality and s.has_effect(effect):
			idx.append(i)
	idx.sort_custom(func(a, b):
		var qa: int = slots[a].quality
		var qb: int = slots[b].quality
		return qa > qb if prefer_high else qa < qb)
	var removed: Array = []
	var remaining := qty
	for i in idx:
		if remaining <= 0:
			break
		var s: ItemStack = slots[i]
		var n: int = mini(s.qty, remaining)
		s.qty -= n
		remaining -= n
		removed.append(ItemStack.new(item_id, n, s.quality, s.variant))
		if s.qty <= 0:
			slots[i] = null
	changed.emit()
	return removed

## Swaps two slots (moving items inside the bag / hotbar).
func swap(i: int, j: int) -> void:
	if i == j or i < 0 or j < 0 or i >= slots.size() or j >= slots.size():
		return
	var a = slots[i]
	slots[i] = slots[j]
	slots[j] = a
	changed.emit()

## Takes up to qty from a slot. Returns the taken stack (or null).
func take_from_slot(i: int, qty: int = -1) -> ItemStack:
	var s := get_slot(i)
	if s == null:
		return null
	var n := s.qty if qty < 0 else mini(qty, s.qty)
	if n <= 0:
		return null
	s.qty -= n
	var out := ItemStack.new(s.id, n, s.quality, s.variant)
	if s.qty <= 0:
		slots[i] = null
	changed.emit()
	return out

## Moves up to qty items from slot i of this inventory into target.
## Only the amount that fits is moved. Returns the moved amount.
func transfer_slot_to(i: int, target: Inventory, qty: int = -1) -> int:
	var s := get_slot(i)
	if s == null or target == null or target == self:
		return 0
	var want := s.qty if qty < 0 else mini(qty, s.qty)
	var fit: int = mini(want, target.space_for(s.id, s.quality, s.variant))
	if fit <= 0:
		return 0
	var moved := take_from_slot(i, fit)
	var left := target.add(moved.id, moved.qty, moved.quality, moved.variant)
	assert(left == 0)
	return fit

func total_items() -> int:
	var n := 0
	for s in slots:
		if s != null:
			n += s.qty
	return n

func is_empty() -> bool:
	return total_items() == 0

func clear() -> void:
	for i in slots.size():
		slots[i] = null
	changed.emit()

func to_array() -> Array:
	var out: Array = []
	for s in slots:
		out.append(null if s == null else s.to_dict())
	return out

func load_array(arr: Array) -> void:
	if arr.size() > slots.size():
		resize(arr.size())
	for i in slots.size():
		slots[i] = null
	for i in arr.size():
		if arr[i] is Dictionary:
			var st := ItemStack.from_dict(arr[i])
			if not st.is_empty():
				slots[i] = st
	changed.emit()

## Removes qty units of any of the given ids, in the given id order, lowest
## quality first. Returns removed stacks, or [] (nothing removed) if not enough.
func remove_any(ids: Array, qty: int, min_quality: int = -1, effect: String = "") -> Array:
	if count_family(ids, min_quality, effect) < qty:
		return []
	var out: Array = []
	var need := qty
	for id in ids:
		var take: int = mini(need, count(String(id), min_quality, effect))
		if take > 0:
			out.append_array(remove(String(id), take, min_quality, false, effect))
			need -= take
	return out
