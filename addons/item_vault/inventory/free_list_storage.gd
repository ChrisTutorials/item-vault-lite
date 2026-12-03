class_name FreeListStorage
extends ContainerStorage
## Free-list storage strategy for [ItemContainer] (#147).
## Owns [member _stacks] and the merge/new-stack/weight-capacity rules.

## Tolerance for floating-point weight comparisons. Repeated magic-number
## tolerances (0.001) were scattered across add/can_accept; this centralizes
## them so the threshold is auditable and consistent (#152).
const WEIGHT_EPSILON := 0.001

var _stacks: Array[ItemStack] = []


func clear() -> void:
	_stacks.clear()


func add(p_stack: ItemStack) -> ItemStack:
	var remaining := p_stack.copy_with_quantity(p_stack.quantity)
	var unmerged: ItemStack = _merge_into_existing(remaining)
	if unmerged == null:
		return null
	return _spill_into_new_stacks(unmerged)

## Phase 1: merge into existing stacks, respecting weight caps.
## Item equivalence uses the canonical stable item id, NOT resource reference
## identity (issue #176): two distinct ItemDefinition instances with the same
## id are the same item for stacking, matching count()/remove()/save semantics
## and the Rust backend's string-id comparison.
## Returns the un-stored remainder, or null when the whole input was merged.
func _merge_into_existing(p_remaining: ItemStack) -> ItemStack:
	for stack in _stacks:
		if not _same_item(stack, p_remaining):
			continue
		var accepted := min(p_remaining.quantity, stack.space())
		if accepted <= 0:
			continue
		if type.max_weight > 0.0:
			var w_after: float = weight() + accepted * p_remaining.effective_weight()
			if w_after > type.max_weight + WEIGHT_EPSILON:
				# Try to fit as many as weight allows.
				accepted = _weight_capped_accept(p_remaining, accepted)
				if accepted <= 0:
					continue
		stack.quantity += accepted
		p_remaining.quantity -= accepted
		if p_remaining.quantity <= 0:
			return null
	return p_remaining

## Phase 2: create new stacks until the remainder is stored or the
## stack-count/weight caps stop us. Returns null when everything was stored.
func _spill_into_new_stacks(p_remaining: ItemStack) -> ItemStack:
	while p_remaining.quantity > 0 and _stacks.size() < type.max_stacks:
		var accepted := min(p_remaining.quantity, p_remaining.effective_max())
		if type.max_weight > 0.0:
			var w_after: float = weight() + accepted * p_remaining.effective_weight()
			if w_after > type.max_weight + WEIGHT_EPSILON:
				accepted = _weight_capped_accept(p_remaining, accepted)
				if accepted <= 0:
					break
		_stacks.append(_clone_stack(p_remaining, accepted))
		p_remaining.quantity -= accepted
	if p_remaining.quantity <= 0:
		return null
	return p_remaining


func remove(id: StringName, amount: int) -> int:
	var removed := 0
	var remaining := amount
	for stack in _stacks:
		if stack.item.id != id:
			continue
		var taken := min(remaining, stack.quantity)
		stack.quantity -= taken
		removed += taken
		remaining -= taken
		if remaining <= 0:
			break
	_cleanup_empty_stacks()
	return removed


func extract_stacks(id: StringName, amount: int) -> Array[ItemStack]:
	var extracted: Array[ItemStack] = []
	for fragment in extract_fragments(id, amount):
		extracted.append(fragment["stack"])
	return extracted


func extract_fragments(id: StringName, amount: int) -> Array:
	var extracted: Array = []
	var remaining := amount
	var retained: Array[ItemStack] = []
	for stack in _stacks:
		if remaining > 0 and stack.item != null and stack.item.id == id:
			var taken := min(remaining, stack.quantity)
			if taken > 0:
				extracted.append({"stack": stack.copy_with_quantity(taken), "slot_index": -1})
				stack.quantity -= taken
				remaining -= taken
		if stack.quantity > 0:
			retained.append(stack)
	_stacks = retained
	return extracted


func count(id: StringName) -> int:
	if id.is_empty():
		var total := 0
		for stack in _stacks:
			total += stack.quantity
		return total
	var total := 0
	for stack in _stacks:
		if stack.item.id == id:
			total += stack.quantity
	return total


func has_space(p_quantity: int) -> bool:
	if _stacks.size() < type.max_stacks:
		return true
	for stack in _stacks:
		if stack.space() > 0:
			return true
	return false


func can_accept(p_stack: ItemStack) -> bool:
	if p_stack == null or p_stack.quantity <= 0:
		return false
	# Check merge capacity first (item equivalence by stable id, #176).
	var merge_space := _merge_space_for(p_stack)
	if merge_space > 0:
		return _merge_fits(p_stack, merge_space)
	# No merge capacity: check if we can create a new stack.
	return _new_stack_fits(p_stack)

## Total space in existing stacks that `p_stack` may merge into.
func _merge_space_for(p_stack: ItemStack) -> int:
	var merge_space := 0
	for stack in _stacks:
		if _same_item(stack, p_stack):
			merge_space += stack.space()
	return merge_space

## Whether merging up to `p_merge_space` units fits under the weight cap. Even
## when the full merge would exceed it, a partial merge may still fit.
func _merge_fits(p_stack: ItemStack, p_merge_space: int) -> bool:
	if type.max_weight <= 0.0:
		return true
	var w_after: float = weight() + min(p_merge_space, p_stack.quantity) * p_stack.effective_weight()
	if w_after <= type.max_weight + WEIGHT_EPSILON:
		return true
	return _partial_merge_weight_ok(p_stack, p_merge_space)

## Whether a brand-new stack for `p_stack` fits the stack-count and weight caps.
func _new_stack_fits(p_stack: ItemStack) -> bool:
	if _stacks.size() >= type.max_stacks:
		return false
	if type.max_weight <= 0.0:
		return true
	return weight() + p_stack.effective_weight() <= type.max_weight + WEIGHT_EPSILON


func _partial_merge_weight_ok(p_stack: ItemStack, merge_space: int) -> bool:
	var unit_weight := p_stack.effective_weight()
	if unit_weight <= 0.0:
		return true
	var room := type.max_weight - weight()
	if room < unit_weight:
		return false
	return min(merge_space, p_stack.quantity) >= 1


## Two stacks are the same item iff their [ItemDefinition] ids match and all
## concrete-stack state that would be collapsed by a merge is equivalent.
## Resource *reference* identity is not authoritative: two distinct
## ItemDefinition instances loaded from independent catalogs/resources share a
## stable id and may merge, but retained resources such as durability/charges
## are instance state and must remain distinct when their values differ (#263).
static func _same_item(a: ItemStack, b: ItemStack) -> bool:
	if a == null or b == null or a.item == null or b.item == null:
		return false
	if a.item.id != b.item.id:
		return false
	# Per-instance metadata is part of the concrete stack identity. Two plain
	# stacks with the same stable item id still merge only when every retained
	# value agrees; otherwise a merge would destroy one stack's state.
	if a.instance_id != b.instance_id:
		return a.instance_id.is_empty() and b.instance_id.is_empty()
	if a.stack_id != b.stack_id:
		return a.stack_id.is_empty() and b.stack_id.is_empty()
	if a.max_override != b.max_override or not is_equal_approx(a.weight_override, b.weight_override):
		return false
	return a.resources == b.resources


func weight() -> float:
	var total := 0.0
	for stack in _stacks:
		total += stack.quantity * stack.effective_weight()
	return total


func all_items() -> Array[ItemStack]:
	return _stacks.duplicate()


func stacks() -> Array[ItemStack]:
	return _stacks.duplicate()


func stack_at(index: int) -> ItemStack:
	if index < 0 or index >= _stacks.size():
		return null
	return _stacks[index]


func to_dict() -> Dictionary:
	var d: Dictionary = {}
	d["stacks"] = []
	for stack in _stacks:
		d["stacks"].append(stack.to_dict())
	return d


func load_from(dict: Dictionary, db: ItemDatabase) -> void:
	_stacks.clear()
	var stacks := dict.get("stacks", [])
	for stack_data in stacks:
		var stack := ItemStack.from_dict(stack_data, db)
		if stack != null:
			_stacks.append(stack)


func _weight_capped_accept(p_stack: ItemStack, desired: int) -> int:
	# Return the maximum quantity we can add without exceeding max_weight.
	if type.max_weight <= 0.0:
		return desired
	var unit_weight := p_stack.effective_weight()
	if unit_weight <= 0.0:
		return desired
	var room := type.max_weight - weight()
	if room <= 0.0:
		return 0
	return min(desired, int(room / unit_weight))


func _clone_stack(source: ItemStack, quantity: int) -> ItemStack:
	return source.copy_with_quantity(quantity)


func _cleanup_empty_stacks() -> void:
	var cleaned: Array[ItemStack] = []
	for stack in _stacks:
		if stack.quantity > 0:
			cleaned.append(stack)
	_stacks = cleaned
