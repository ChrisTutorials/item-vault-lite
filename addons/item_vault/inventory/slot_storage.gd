class_name SlotStorage
extends ContainerStorage
## Slot-based storage strategy for [ItemContainer] (#147).
## Owns [member _slots] and delegates per-slot acceptance to [ContainerSlot].

var _slots: Array[ContainerSlot] = []


func configure(p_type: ContainerType) -> void:
	super.configure(p_type)
	_ensure_slots()


func clear() -> void:
	_slots.clear()
	_ensure_slots()


func add(p_stack: ItemStack) -> ItemStack:
	# Distribute the incoming stack across slots in index order, spilling the
	# remainder into later slots instead of returning it as overflow after the
	# first slot (issue #172/#137). `remaining` is a private clone so the
	# caller's stack is never mutated; we shrink it as each slot accepts units.
	if p_stack == null or p_stack.quantity <= 0:
		return p_stack
	var remaining: ItemStack = p_stack.copy_with_quantity(p_stack.quantity)
	for slot in _slots:
		if _fill_slot(slot, remaining):
			return null
	if remaining.quantity <= 0:
		return null
	return remaining

## Offer `p_remaining` to one slot, shrinking it by the units actually stored.
## Returns true when the remainder is fully stored, so nothing is left to spill.
func _fill_slot(p_slot: ContainerSlot, p_remaining: ItemStack) -> bool:
	if p_remaining == null or p_remaining.quantity <= 0:
		return true
	var portion: ItemStack = _stack_for_slot(p_slot, p_remaining)
	if portion == null or portion.quantity <= 0 or not p_slot.can_accept(portion):
		return false
	var portion_qty := portion.quantity
	var result := p_slot.add(portion)
	# `slot.add` consumes from the clone `portion`; reduce `remaining` by the
	# units actually placed (portion minus whatever the slot handed back).
	var handed_back := 0 if result == null else result.quantity
	p_remaining.quantity -= (portion_qty - handed_back)
	return p_remaining.quantity <= 0


func remove(id: StringName, amount: int) -> int:
	var removed := 0
	var remaining := amount
	for slot in _slots:
		if slot.stack == null or slot.stack.item.id != id:
			continue
		removed += slot.remove(remaining)
		remaining = amount - removed
		if remaining <= 0:
			break
	return removed


func extract_stacks(id: StringName, amount: int) -> Array[ItemStack]:
	var extracted: Array[ItemStack] = []
	for fragment in extract_fragments(id, amount):
		extracted.append(fragment["stack"])
	return extracted


func extract_fragments(id: StringName, amount: int) -> Array:
	var extracted: Array = []
	var remaining := amount
	for slot in _slots:
		if remaining <= 0 or slot.stack == null or slot.stack.item == null or slot.stack.item.id != id:
			continue
		var taken := min(remaining, slot.stack.quantity)
		if taken <= 0:
			continue
		extracted.append({"stack": slot.stack.copy_with_quantity(taken), "slot_index": slot.index})
		slot.remove(taken)
		remaining -= taken
	return extracted


func count(id: StringName) -> int:
	var total := 0
	if id.is_empty():
		for slot in _slots:
			total += slot.count()
		return total
	for slot in _slots:
		if slot.stack and slot.stack.item.id == id:
			total += slot.count()
	return total


func has_space(p_quantity: int) -> bool:
	# GENERIC structural capacity only: any empty slot or any non-full stack
	# counts, regardless of category/identity constraints. Use [method can_accept]
	# when you need to know whether a SPECIFIC stack can actually be stored
	# (issue #172). `p_quantity` is accepted for interface parity with
	# [ContainerStorage] but does not gate item-aware acceptance here.
	for slot in _slots:
		if slot.is_empty() or slot.effective_max() > slot.count():
			return true
	return false


## Item-aware acceptance: true iff at least one unit of `p_stack` would be
## stored by [method add] without unrelated state changes (issue #172). Evaluates
## every slot's constraints (allowed_category, stackable_only), existing-stack
## identity, and per-slot/per-item max: the same checks [method add] uses.
func can_accept(p_stack: ItemStack) -> bool:
	if p_stack == null or p_stack.quantity <= 0 or p_stack.item == null:
		return false
	var probe := _clone_stack(p_stack, 1)
	for slot in _slots:
		if slot.can_accept(probe):
			return true
	return false


func weight() -> float:
	var total := 0.0
	for slot in _slots:
		total += slot.weight()
	return total


func all_items() -> Array[ItemStack]:
	var result: Array[ItemStack] = []
	for slot in _slots:
		if slot.stack != null:
			result.append(slot.stack)
	return result


func slots() -> Array[ContainerSlot]:
	return _slots.duplicate()


func slot_at(index: int) -> ContainerSlot:
	if index < 0 or index >= _slots.size():
		return null
	return _slots[index]


func add_at_slot(index: int, p_stack: ItemStack) -> ItemStack:
	if p_stack == null or index < 0 or index >= _slots.size():
		return p_stack
	return _slots[index].add(p_stack)


func to_dict() -> Dictionary:
	var d: Dictionary = {}
	d["slots"] = []
	for slot in _slots:
		d["slots"].append(slot.to_dict())
	return d


func load_from(dict: Dictionary, db: ItemDatabase) -> void:
	_slots.clear()
	var slots := dict.get("slots", [])
	for index in range(slots.size()):
		var slot_data: Variant = slots[index]
		var slot := ContainerSlot.from_dict(slot_data, db, index)
		slot.apply_constraint(type.constraint_for(index))
		_slots.append(slot)
	_ensure_slots()


func _stack_for_slot(slot: ContainerSlot, source: ItemStack) -> ItemStack:
	var quantity := source.quantity
	if slot.is_empty():
		if slot.max_override > 0:
			quantity = min(quantity, slot.effective_max())
		else:
			quantity = min(quantity, source.effective_max())
	else:
		quantity = min(quantity, max(_slot_space(slot), 0))
	return _clone_stack(source, quantity)


func _slot_space(slot: ContainerSlot) -> int:
	if slot.stack == null:
		return slot.effective_max()
	return slot.effective_max() - slot.stack.quantity


func _clone_stack(source: ItemStack, quantity: int) -> ItemStack:
	return source.copy_with_quantity(quantity)


func _ensure_slots() -> void:
	if type == null or not type.slot_based:
		return
	var desired := max(type.slot_count, _slots.size())
	while _slots.size() < desired:
		var index := _slots.size()
		_slots.append(ContainerSlot.new(index, type.constraint_for(index)))
