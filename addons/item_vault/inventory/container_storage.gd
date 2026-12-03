class_name ContainerStorage
extends RefCounted
## Storage-strategy contract for [ItemContainer] (#147).
##
## Removes the slot/free-list fork from [ItemContainer]'s public method bodies.
## Concrete strategies ([FreeListStorage], [SlotStorage]) own their data and the
## validation/weight/capacity rules for their mode; [ItemContainer] delegates
## every public operation to the active strategy instead of branching on
## [method ItemContainer.is_slot_based].

var type: ContainerType = null


## Reconfigure for a (possibly new) [ContainerType]. Subclasses reset and
## allocate their backing storage here.
func configure(p_type: ContainerType) -> void:
	type = p_type


func clear() -> void:
	pass


## Returns the leftover [ItemStack] (still holding the un-stored remainder) or
## null when the whole input was stored. Must not mutate the caller's stack.
func add(p_stack: ItemStack) -> ItemStack:
	return p_stack


func remove(id: StringName, amount: int) -> int:
	return 0


## Remove concrete stack fragments in storage order. Unlike remove(), this
## preserves each fragment's definition, instance identity, overrides, and
## stack boundaries for transfer/rollback callers.
func extract_stacks(id: StringName, amount: int) -> Array[ItemStack]:
	return []


## Remove concrete stack fragments with their original slot index. Free-list
## fragments use -1; transfer rollback uses this to restore slot topology.
func extract_fragments(id: StringName, amount: int) -> Array:
	return []


func count(id: StringName) -> int:
	return 0


func has_space(p_quantity: int) -> bool:
	return false


func can_accept(p_stack: ItemStack) -> bool:
	return false


func weight() -> float:
	return 0.0


func all_items() -> Array[ItemStack]:
	return []


func stacks() -> Array[ItemStack]:
	return []


func slots() -> Array[ContainerSlot]:
	return []


func stack_at(index: int) -> ItemStack:
	return null


func slot_at(index: int) -> ContainerSlot:
	return null


## Add a fragment back to its original slot when this strategy supports slots.
func add_at_slot(index: int, p_stack: ItemStack) -> ItemStack:
	return p_stack


func to_dict() -> Dictionary:
	return {}


## Restore this strategy's state from a serialized dict fragment. The
## container-level envelope (mode, type id) is handled by [ItemContainer].
func load_from(d: Dictionary, db: ItemDatabase) -> void:
	pass
