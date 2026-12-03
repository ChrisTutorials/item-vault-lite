class_name RemoveItemOperation
extends RefCounted
## Removes items from an inventory.
var item_id: StringName
var quantity: int
var source_container_id: StringName = &""

var _removed_count: int = 0
## Containers this operation mutated, each with its pre-mutation serialized
## snapshot. Rollback restores every touched container exactly, so a removal
## spanning multiple containers (issue #227) stays atomic with the exact-state
## guarantee from #171.
var _touched: Array = []  # of {container: ItemContainer, snapshot: Dictionary}
var _db: ItemDatabase = null
## Wallet balance captured before a currency removal, restored on rollback.
var _wallet_touched: bool = false
var _wallet_before: int = 0

func _init(p_item_id: StringName, p_quantity: int, p_source_container_id: StringName = &"") -> void:
	item_id = p_item_id
	quantity = p_quantity
	source_container_id = p_source_container_id

func execute(p_inventory: Inventory) -> bool:
	if item_id.is_empty() or quantity <= 0:
		return false

	var def := _resolve_definition(p_inventory)
	if def == null:
		return false

	_touched.clear()
	_removed_count = 0
	_wallet_touched = false

	# Currency lives in the wallet, never in containers; route removal there so
	# transactions and crafting agree with Inventory.add and the backend
	# (issue #227).
	if def.category == &"currency" and p_inventory.wallet != null:
		return _remove_from_wallet(p_inventory)

	if not _remove_from_containers(p_inventory, _candidate_containers(p_inventory)):
		return false
	# Exactly-once committed event per successful mutation, emitted after
	# commit to mirror the add path (#150 ordering). Early rollbacks returned
	# above, so a rolled-back removal never emits.
	_emit_committed_events(p_inventory)
	return true

## Resolve the item's definition and bind the database rollback restores
## through. Null when the inventory has no database or the id is unknown.
func _resolve_definition(p_inventory: Inventory) -> ItemDefinition:
	var db := p_inventory.get_meta("item_database", null) as ItemDatabase
	if db == null:
		return null
	var def := db.get_def(item_id)
	if def == null:
		return null
	_db = db
	return def

## Currency lives in the wallet, never in containers; route removal there so
## transactions and crafting agree with Inventory.add and the backend
## (issue #227). A shortfall here means insufficient balance.
func _remove_from_wallet(p_inventory: Inventory) -> bool:
	_wallet_touched = true
	_wallet_before = p_inventory.wallet.get_balance(item_id)
	_removed_count = p_inventory.wallet.remove(item_id, quantity)
	if _removed_count != quantity:
		rollback(p_inventory)
		return false
	return true

## An explicit source is the only candidate; otherwise every container is a
## candidate and the loop spans containers until the quantity is satisfied
## (issue #227: unscoped removal aggregates across containers, matching
## Inventory.get_item_count and the backend removal path).
func _candidate_containers(p_inventory: Inventory) -> Array[ItemContainer]:
	if source_container_id.is_empty():
		return p_inventory.containers()
	var candidates: Array[ItemContainer] = []
	for c in p_inventory.containers():
		if c.type != null and c.type.id == source_container_id:
			candidates.append(c)
			break
	return candidates

## Remove the requested quantity across the candidates, failing (and rolling
## back) when they cannot satisfy it in aggregate.
func _remove_from_containers(p_inventory: Inventory, p_candidates: Array[ItemContainer]) -> bool:
	var available := 0
	for c in p_candidates:
		available += c.count(item_id)
	if available < quantity:
		return false

	var remaining := quantity
	for c in p_candidates:
		if remaining <= 0:
			break
		if c.count(item_id) <= 0:
			continue
		_snapshot_container(c)
		var taken := c.remove(item_id, remaining)
		_removed_count += taken
		remaining -= taken

	if _removed_count != quantity:
		rollback(p_inventory)
		return false
	return true

## Emits one item_removed per mutated container, using the same per-container
## delta shape the add path reports. The bus is resolved dynamically: direct
## container manipulation has none.
func _emit_committed_events(p_inventory: Inventory) -> void:
	if not p_inventory.has_method(&"get_bus"):
		return
	var bus: ItemVaultBus = p_inventory.get_bus()
	if bus == null:
		return
	for entry in _touched:
		var container: ItemContainer = entry["container"]
		if container == null or container.type == null:
			continue
		# The snapshot predates this op's first mutation of the container, so
		# the delta is exactly what this committed op removed.
		var before: int = _count_in_snapshot(entry["snapshot"], item_id)
		var after: int = container.count(item_id)
		var delta: int = before - after
		if delta > 0:
			bus.item_removed.emit(item_id, delta, container.type.id)

## Count an item in a serialized container snapshot (pre-mutation state).
## Handles BOTH storage shapes, because `mode` decides which one a container
## serializes: free-list containers write `stacks`, slot-based containers write
## `slots` with the stack nested one level deeper (see save-schema.md). Reading
## only `stacks` counted 0 for every slot container, so the computed delta went
## negative and no `item_removed` event was ever emitted for hotbars, equipment,
## and chest UIs (#300).
func _count_in_snapshot(snapshot: Dictionary, p_item_id: StringName) -> int:
	var total := 0
	total += _count_free_stacks(snapshot.get("stacks", []), p_item_id)
	total += _count_slot_stacks(snapshot.get("slots", []), p_item_id)
	return total


## Free-list shape: a flat array of ItemStack.to_dict() rows.
func _count_free_stacks(p_stacks: Variant, p_item_id: StringName) -> int:
	if not p_stacks is Array:
		return 0
	var total := 0
	for raw: Variant in p_stacks as Array:
		if not raw is Dictionary:
			continue
		var row: Dictionary = raw
		# ItemStack.to_dict shape: {"id": ..., "qty": ...}.
		if StringName(String(row.get("id", &""))) != p_item_id:
			continue
		total += int(row.get("qty", 0))
	return total


## Slot shape: each element is `{}` when empty or `{"stack": {...}}` when
## occupied (save-schema.md, "Slot-based mode").
func _count_slot_stacks(p_slots: Variant, p_item_id: StringName) -> int:
	if not p_slots is Array:
		return 0
	var total := 0
	for raw: Variant in p_slots as Array:
		if not raw is Dictionary:
			continue
		var slot: Dictionary = raw
		if not slot.has("stack"):
			continue
		total += _count_free_stacks([slot["stack"]], p_item_id)
	return total

## Records a container's exact serialized state the first time this operation
## touches it, so rollback can restore it (issue #171/#227).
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
	_removed_count = 0
	return ok
