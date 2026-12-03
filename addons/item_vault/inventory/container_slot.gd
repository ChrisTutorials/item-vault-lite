class_name ContainerSlot
extends RefCounted
## A single slot in a slot-based container.

var index: int = 0
var stack: ItemStack = null
var allowed_category: StringName = &""
var stackable_only: bool = false
var max_override: int = 0

func _init(p_index: int = 0, p_constraint: ContainerSlotConstraint = null) -> void:
	index = p_index
	apply_constraint(p_constraint)

func apply_constraint(p_constraint: ContainerSlotConstraint) -> void:
	if p_constraint == null:
		return
	allowed_category = p_constraint.allowed_category
	stackable_only = p_constraint.stackable_only
	max_override = p_constraint.max_override

func effective_max() -> int:
	if max_override > 0:
		return max_override
	if stack:
		return stack.effective_max()
	return 1

func is_empty() -> bool:
	return stack == null

func can_accept(p_stack: ItemStack) -> bool:
	if p_stack == null or p_stack.quantity <= 0 or p_stack.item == null:
		return false
	if stack:
		# Accept when at least one more unit fits. add() caps the accepted
		# quantity to the remaining space and returns the exact overflow, so a
		# directed add can partially fill an occupied slot (issue #227).
		return _accepts_merge(p_stack) and effective_max() - stack.quantity > 0
	if allowed_category != &"" and p_stack.item.category != allowed_category:
		return false
	# A default unconstrained slot accepts any item, including non-stackables
	# (one per slot). Previously non-stackables (effective_max <= 1) were
	# rejected outright, making it impossible to store weapons/keys/armor in
	# default slots (issue #137). The quantity cap below enforces one-per-slot
	# for non-stackables naturally.
	if stackable_only and p_stack.effective_max() <= 1:
		return false
	return p_stack.quantity <= _slot_max_for(p_stack)

## An occupied slot accepts more of the SAME concrete stack kind only. Stable
## item id remains authoritative for the definition (#176), while retained
## per-stack state must agree so merging cannot erase durability, charges, fuel,
## or another resource value (#263).
func _accepts_merge(p_stack: ItemStack) -> bool:
	if stack.item == null or p_stack.item == null or stack.item.id != p_stack.item.id:
		return false
	if not _ids_compatible(stack.instance_id, p_stack.instance_id):
		return false
	if not _ids_compatible(stack.stack_id, p_stack.stack_id):
		return false
	if stack.max_override != p_stack.max_override or not is_equal_approx(stack.weight_override, p_stack.weight_override):
		return false
	return stack.resources == p_stack.resources

## Optional identity ids must either match exactly or both be unset: one set and
## the other empty means a different concrete stack kind (#263).
static func _ids_compatible(a: StringName, b: StringName) -> bool:
	if a == b:
		return true
	return a.is_empty() and b.is_empty()

## How many units an unoccupied slot accepts: its own cap when it has one,
## otherwise the incoming stack's effective max.
func _slot_max_for(p_stack: ItemStack) -> int:
	if max_override > 0:
		return max_override
	return p_stack.effective_max()

func add(p_stack: ItemStack) -> ItemStack:
	if not can_accept(p_stack):
		return p_stack
	if stack == null:
		# Store a defensive copy so a caller that later mutates its own stack
		# cannot alias the slot's stored stack (issue #224).
		stack = p_stack.copy_with_quantity(p_stack.quantity)
		return null
	# Accept at most the incoming quantity, capped by remaining slot space.
	# Pre-#176 this added the FULL remaining space regardless of
	# p_stack.quantity, over-filling the slot when a partial stack was merged.
	var space := effective_max() - stack.quantity
	# If the slot's effective_max was lowered below the current stack quantity
	# (e.g. apply_constraint with a smaller max_override, or save/load with
	# changed templates), space would be negative; accepting it would REDUCE
	# the slot and return a LARGER overflow, duplicating items.
	# Guard: accept nothing, return the full input as overflow (issue #137).
	if space <= 0:
		return p_stack
	var accepted := min(p_stack.quantity, space)
	stack.quantity += accepted
	if accepted >= p_stack.quantity:
		return null
	return p_stack.copy_with_quantity(p_stack.quantity - accepted)

func remove(amount: int = 1) -> int:
	if stack == null or amount <= 0:
		return 0
	var removed := min(amount, stack.quantity)
	stack.quantity -= removed
	if stack.quantity <= 0:
		stack = null
	return removed

func count() -> int:
	if stack == null:
		return 0
	return stack.quantity

func weight() -> float:
	if stack == null:
		return 0.0
	return stack.quantity * stack.effective_weight()

func to_dict() -> Dictionary:
	var d: Dictionary = {}
	if stack != null:
		d["stack"] = stack.to_dict()
	return d

static func from_dict(d: Dictionary, db: ItemDatabase, p_index: int = 0) -> ContainerSlot:
	var slot := ContainerSlot.new(p_index)
	if not d.has("stack"):
		return slot
	var stack := ItemStack.from_dict(d.get("stack"), db)
	if stack == null:
		return slot
	slot.stack = stack
	return slot
