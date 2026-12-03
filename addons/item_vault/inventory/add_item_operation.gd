class_name AddItemOperation
extends RefCounted
## Adds items to an inventory.
var item_id: StringName
var quantity: int
var target_container_id: StringName = &""
## Optional concrete stack snapshot. When present, insertion preserves its
## instance/stack ids, overrides, and retained resources instead of
## reconstructing an id+quantity-only stack (#262).
var source_stack: ItemStack = null

var _created_stack: ItemStack = null
var _added_count: int = 0
## Containers this operation mutated, each with its pre-mutation serialized
## snapshot. Rollback restores every touched container exactly, so a placement
## spanning multiple containers (issue #172) stays atomic with the exact-state
## guarantee from #171.
var _touched: Array = []  # of {container: ItemContainer, snapshot: Dictionary}
var _db: ItemDatabase = null
## Wallet balance captured before a currency add, restored on rollback.
var _wallet_touched: bool = false
var _wallet_before: int = 0

func _init(
	p_item_id: StringName,
	p_quantity: int,
	p_target_container_id: StringName = &"",
	p_source_stack: ItemStack = null,
) -> void:
	item_id = p_item_id
	quantity = p_quantity
	target_container_id = p_target_container_id
	source_stack = p_source_stack

func execute(p_inventory: Inventory) -> bool:
	if not _request_is_valid():
		return false

	var def := _prepare(p_inventory)
	if def == null:
		return false

	_touched.clear()
	_added_count = 0
	_wallet_touched = false

	# Currency routes through the wallet (symmetric with Inventory.add and the
	# backend, issue #227).
	if def.category == &"currency" and p_inventory.wallet != null:
		return _execute_wallet_add(p_inventory)

	var remaining: ItemStack = _place_in_candidates(_candidate_containers(p_inventory))
	if remaining != null and _added_count > 0:
		# Undo partial placement so the transaction fails cleanly (#172/#171).
		rollback(p_inventory)
	return remaining == null

## The queued request must name an item and a positive quantity, and a concrete
## source stack must describe that same item and quantity; otherwise this
## operation would add something other than what was requested (#262).
func _request_is_valid() -> bool:
	if item_id.is_empty() or quantity <= 0:
		return false
	if source_stack == null:
		return true
	if source_stack.item == null or source_stack.item.id != item_id:
		return false
	return source_stack.quantity == quantity

## Resolve the definition, bind the database rollback restores through, and
## build the stack to insert. Null when the inventory has no database, the id is
## unknown, or a concrete source stack cannot be canonicalized to this id.
func _prepare(p_inventory: Inventory) -> ItemDefinition:
	var db := p_inventory.get_meta("item_database", null) as ItemDatabase
	if db == null:
		return null
	var def := db.get_def(item_id)
	if def == null:
		return null
	_db = db
	if not _build_created_stack(p_inventory, def):
		return null
	return def

## Reuse Inventory's canonicalization policy so duplicate ItemDefinition
## resources resolve exactly as on the ordinary add path (#176).
func _build_created_stack(p_inventory: Inventory, p_def: ItemDefinition) -> bool:
	if source_stack == null:
		_created_stack = ItemStack.new(p_def, quantity)
		return true
	_created_stack = p_inventory._canonicalize_stack(source_stack)
	return _created_stack != null and _created_stack.item != null and _created_stack.item.id == item_id

## Currency routes through the wallet (symmetric with Inventory.add and the
## backend, issue #227). A concrete stack with stack-specific state cannot be
## represented by the aggregate wallet, so fail closed rather than discard its
## identity/resources (#262).
func _execute_wallet_add(p_inventory: Inventory) -> bool:
	if source_stack != null and _has_concrete_state(_created_stack):
		return false
	_wallet_touched = true
	_wallet_before = p_inventory.wallet.get_balance(item_id)
	var added: int = p_inventory.wallet.add(item_id, quantity)
	if added < 0:
		rollback(p_inventory)
		return false
	_added_count = quantity
	return true

## An explicit target is the only candidate; otherwise every container is a
## candidate and the loop continues past incompatible ones (issue #172 AC:
## placement must evaluate the actual stack and continue after a rejection).
func _candidate_containers(p_inventory: Inventory) -> Array[ItemContainer]:
	if target_container_id.is_empty():
		return p_inventory.containers()
	var candidates: Array[ItemContainer] = []
	for c in p_inventory.containers():
		if c.type != null and c.type.id == target_container_id:
			candidates.append(c)
			break
	return candidates

## Distribute the created stack across the candidates, returning the unplaced
## remainder (null once every unit is placed).
func _place_in_candidates(p_candidates: Array[ItemContainer]) -> ItemStack:
	var remaining: ItemStack = _created_stack.copy_with_quantity(_created_stack.quantity)
	for container in p_candidates:
		remaining = _place_in_container(container, remaining)
		if remaining == null:
			return null
	return remaining

## Offer the remainder to one container. The item-aware gate only tries
## containers that can store at least one unit; a rejection returns the
## remainder unchanged so placement continues with the next candidate (#172).
func _place_in_container(container: ItemContainer, p_remaining: ItemStack) -> ItemStack:
	if not container.can_accept(p_remaining):
		return p_remaining
	_snapshot_container(container)
	var before := container.count(item_id)
	var overflow: ItemStack = container.add(p_remaining.copy_with_quantity(p_remaining.quantity))
	var placed := container.count(item_id) - before
	_added_count += placed
	p_remaining.quantity -= placed
	if p_remaining.quantity <= 0:
		return null
	return p_remaining

func _has_concrete_state(stack: ItemStack) -> bool:
	if stack == null:
		return false
	return not stack.instance_id.is_empty() \
		or not stack.stack_id.is_empty() \
		or stack.max_override > 0 \
		or not is_zero_approx(stack.weight_override) \
		or not stack.resources.is_empty()

## Records a container's exact serialized state the first time this operation
## touches it, so rollback can restore it (issue #171).
func _snapshot_container(container: ItemContainer) -> void:
	for entry in _touched:
		if entry["container"] == container:
			return
	_touched.append({"container": container, "snapshot": container.to_dict()})

func rollback(p_inventory: Inventory) -> bool:
	# Restore every touched container and the wallet to its pre-transaction
	# serialized state. Each snapshot predates the first mutation of its
	# container, so restoring all yields the exact pre-op state including
	# instance_id, overrides, topology, and slot placement (see #171).
	var ok := true
	if _wallet_touched and p_inventory.wallet != null:
		p_inventory.wallet.set_balance(item_id, _wallet_before)
		_wallet_touched = false
	for entry in _touched:
		(entry["container"] as ItemContainer).restore_state(entry["snapshot"], _db)
	_touched.clear()
	_added_count = 0
	return ok
