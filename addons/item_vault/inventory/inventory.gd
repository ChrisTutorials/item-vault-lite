class_name Inventory
extends RefCounted
## Tier-1 inventory aggregator. Owns multiple containers and a wallet.

var id: StringName
var name: String

## Authoritative membership list; private so callers can't bypass max_containers/bus events (#152).
var _containers: Array[ItemContainer] = []
var wallet: Wallet = null
var _bus: ItemVaultBus = null

@export var max_containers: int = 10

func _init(p_id: StringName = &"", p_name: String = "", p_bus: ItemVaultBus = null) -> void:
	id = p_id
	name = p_name
	_bus = p_bus

func set_bus(p_bus: ItemVaultBus) -> void:
	_bus = p_bus

## The scoped event bus (consumer contract surface 6). Transaction operations
## emit exactly-once mutation events here; UI subscribes instead of polling.
func get_bus() -> ItemVaultBus:
	return _bus

## Bind the database this inventory resolves definitions through (consumer
## contract surface 1); `Inventory.from_dict` installs the same binding. Public
## since #261 for consumers constructing inventories in code.
func set_database(p_db: ItemDatabase) -> void:
	_set_item_database(p_db)

func add(stack: ItemStack) -> ItemStack:
	if stack == null or stack.quantity <= 0:
		return null
	# No resolvable definition: return as overflow instead of dereferencing `.item.id` (#224).

	if stack.item == null:
		return stack
	# Boundary canonicalization (#176): an incoming stack may carry a
	# non-canonical ItemDefinition for its id. Resolve through the stored
	# database and adopt the canonical def so stacking and identity match
	# count()/remove()/save and the Rust backend's string-id comparison. The
	# caller's stack is never mutated; `stack` is rebound only when the def differs.

	stack = _canonicalize_stack(stack)
	if stack == null:
		return null
	# Currency routes through the wallet (#227); a wallet failure falls through
	# to container storage so the stack isn't silently destroyed (#138).

	if _add_currency(stack):
		return null
	# No wallet or wallet failure: store as a regular item.

	return _store_in_containers(stack)

## Credit a currency stack to the wallet. Returns true when the wallet took
## ownership of the stack, false when there is no wallet route (no wallet, not
## currency, or `wallet.add` returned -1 for an empty currency id, #138) so the
## caller stores it as a regular item instead.
func _add_currency(p_stack: ItemStack) -> bool:
	if p_stack.item == null or p_stack.item.category != &"currency" or wallet == null:
		return false
	var added := wallet.add(p_stack.item.id, p_stack.quantity)
	if added < 0:
		return false
	if added > 0 and _bus:
		_bus.currency_added.emit(p_stack.item.id, p_stack.quantity)
	return true

## Store across the containers, emitting one item_added delta per container that
## actually gained units. Iterate a snapshot and defer bus emission until after
## the loop (#150), so re-entrant handlers can't mutate `_containers`
## mid-iteration; subscribers see one coherent post-add state.
func _store_in_containers(p_stack: ItemStack) -> ItemStack:
	var pending_deltas: Array[Array] = []
	var containers_snapshot: Array[ItemContainer] = _containers.duplicate()
	var leftover: ItemStack = p_stack
	for container in containers_snapshot:
		if leftover == null or leftover.quantity <= 0:
			break
		var overflow := _store_in_container(container, leftover, pending_deltas)
		if overflow == null or overflow.quantity <= 0:
			leftover = null
			break
		leftover = overflow
	_emit_added_deltas(pending_deltas)
	return leftover

## Add one stack to one container, recording the units the container gained so
## the delta can be emitted after iteration (stable order, no mid-iteration
## hazard, #150). Returns the container's overflow.
func _store_in_container(container: ItemContainer, p_stack: ItemStack, p_pending_deltas: Array[Array]) -> ItemStack:
	var before_count := container.count(p_stack.item.id)
	var overflow := container.add(p_stack)
	if container.type and _bus:
		var gained := container.count(p_stack.item.id) - before_count
		if gained > 0:
			p_pending_deltas.append([p_stack.item.id, gained, container.type.id])
	return overflow

## Emit the deltas collected by [method _store_in_containers] once iteration is
## done, so re-entrant subscribers see a coherent post-add state (#150).
func _emit_added_deltas(p_deltas: Array[Array]) -> void:
	if _bus == null or p_deltas.is_empty():
		return
	for delta in p_deltas:
		_bus.item_added.emit(delta[0], delta[1], delta[2])

func total_weight() -> float:
	var total := 0.0
	for container in _containers:
		total += container.weight()
	return total

func add_container(container: ItemContainer) -> bool:
	if container == null or _containers.size() >= max_containers:
		return false
	# Container identity is `type.id`; duplicates would collapse _container_counts
	# deltas and event routing, so reject them (#224).

	if container.type != null:
		for existing in _containers:
			if existing.type != null and existing.type.id == container.type.id:
				return false
	_containers.append(container)
	if _bus:
		_bus.container_added.emit(container)
	return true

func remove_container(container_id: StringName) -> bool:
	var idx := -1
	for i in range(_containers.size()):
		if _containers[i].type != null and _containers[i].type.id == container_id:
			idx = i
			break
	if idx < 0:
		return false
	var removed := _containers[idx]
	_containers.remove_at(idx)
	if _bus:
		_bus.container_removed.emit(removed)
	return true

func get_container(container_id: StringName) -> ItemContainer:
	for c in _containers:
		if c.type != null and c.type.id == container_id:
			return c
	return null

## Membership snapshot: a copy, so callers can't bypass add/remove_container
## invariants or bus events. Container objects remain live (#152).
func containers() -> Array[ItemContainer]:
	return _containers.duplicate()

func query_items(p_filter: ItemFilter) -> Array[ItemQueryResult]:
	var results: Array[ItemQueryResult] = []
	for container in _containers:
		for stack in container.all_items():
			if p_filter.matches(stack, container):
				results.append(ItemQueryResult.new(stack, container))
	return results

func query_containers(p_container_type_id: StringName = &"", p_has_space_for: int = -1) -> Array[ItemContainer]:
	var matching: Array[ItemContainer] = []
	for c in _containers:
		if not p_container_type_id.is_empty():
			if c.type == null or c.type.id != p_container_type_id:
				continue
		if p_has_space_for >= 0:
			if not c.has_space(p_has_space_for):
				continue
		matching.append(c)
	return matching

func get_item_count(p_item_id: StringName, p_filter: ItemFilter = null) -> int:
	if p_item_id.is_empty():
		return 0
	var total := 0
	for container in _containers:
		for stack in container.all_items():
			if stack.item == null or stack.item.id != p_item_id:
				continue
			if p_filter != null and not p_filter.matches(stack, container):
				continue
			total += stack.quantity
	return total

func has_item(p_filter: ItemFilter) -> bool:
	for container in _containers:
		for stack in container.all_items():
			if p_filter.matches(stack, container):
				return true
	return false

func total_items() -> int:
	return _containers.reduce(func(a, c): return a + c.count(), 0)

func get_statistics(p_filter: ItemFilter) -> Dictionary:
	var stack_count := 0
	var total_quantity := 0
	# Count distinct containers, not distinct type ids: keying by
	# `container.type.id` collapsed every typeless container onto the same "&""
	# key, so N such containers reported 1 (#300). A Dictionary keyed by
	# the container instance keeps the count exact for typed and typeless alike.
	var containers_with_matches: Dictionary = {}
	for container in _containers:
		var had_match := false
		for stack in container.all_items():
			if p_filter.matches(stack, container):
				stack_count += 1
				total_quantity += stack.quantity
				had_match = true
		if had_match:
			containers_with_matches[container.get_instance_id()] = true
	return {
		"stack_count": stack_count,
		"total_quantity": total_quantity,
		"container_count": containers_with_matches.size()
	}

func _find_container_for_item(p_item_id: StringName, p_quantity: int) -> ItemContainer:
	# Select only containers that can_accept THIS stack (#172). Generic
	# has_space() reports false positives for constrained slot containers, which
	# then reject the item.

	var db: ItemDatabase = get_meta("item_database") if has_meta("item_database") else null
	if db == null:
		return null
	var def := db.get_def(p_item_id)
	if def == null:
		return null
	var probe := ItemStack.new(def, p_quantity)
	for c in _containers:
		if c.can_accept(probe):
			return c
	return null

func _set_item_database(p_db: ItemDatabase) -> void:
	set_meta("item_database", p_db)

## Resolve `p_stack`'s definition to the database's canonical instance for its
## id, returning a copy only when the def differs; the original is returned
## unchanged when no database is configured or the id resolves to nothing (#176).
## Unknown ids are kept: count and save resolve by id, so dropping the stack
## here would lose data.
##
## The database is authoritative: on conflicting max_stack/weight/category/tags
## the canonical def wins and the conflict is logged once per id.
func _canonicalize_stack(p_stack: ItemStack) -> ItemStack:
	if p_stack == null or p_stack.item == null:
		return p_stack
	var db: ItemDatabase = get_meta("item_database") if has_meta("item_database") else null
	if db == null:
		return p_stack
	var canonical: ItemDefinition = db.get_def(p_stack.item.id)
	if canonical == null:
		return p_stack
	if canonical == p_stack.item:
		return p_stack
	# Copy so caller-side overrides (instance_id, max_override, weight_override,
	# resources) survive; only the def reference is swapped.

	_log_definition_conflict(p_stack.item, canonical)
	var rebound := p_stack.copy_with_quantity(p_stack.quantity)
	rebound.item = canonical
	return rebound

## Warn once per id when a same-id definition disagrees on authoritative fields
## (canonical wins and the conflict is logged, #176).
static var _conflict_warned: Dictionary = {}
func _log_definition_conflict(incoming: ItemDefinition, canonical: ItemDefinition) -> void:
	if incoming == null or canonical == null:
		return
	# Fields the canonical def is authoritative for; tags drive ItemFilter
	# matching, so divergence changes query results (#176).

	var conflict: bool = incoming.max_stack != canonical.max_stack \
		or incoming.weight != canonical.weight \
		or incoming.category != canonical.category \
		or not _tag_sets_equal(incoming.tags, canonical.tags)
	if not conflict:
		return
	var key := String(canonical.id)
	if _conflict_warned.has(key):
		return
	_conflict_warned[key] = true
	ItemVaultLogger.warn("Inventory", "ItemDefinition id '%s': incoming resource disagrees with canonical database definition (max_stack/weight/category/tags). Canonical wins; per-stack overrides preserved." % key)

## Order-independent set equality; tag divergence counts as a conflict (#176).
static func _tag_sets_equal(a: Array, b: Array) -> bool:
	if a.size() != b.size():
		return false
	for tag in a:
		if not b.has(tag):
			return false
	return true

func create_transaction() -> InventoryTransaction:
	return InventoryTransaction.new(self)

func to_dict() -> Dictionary:
	var d: Dictionary = {
		"id": String(id),
		"name": name,
		"containers": []
	}
	# Persist operational caps; omit defaults to keep saves compact and compatible (#139).

	if max_containers != 10:
		d["max_containers"] = max_containers
	# No inventory-wide weight cap: ContainerType.max_weight is the sole enforced
	# contract (#173).

	if wallet != null and not wallet.balances().is_empty():
		d["wallet"] = wallet.to_dict()
	for c in _containers:
		d["containers"].append(c.to_dict())
	return d

static func from_dict(d: Dictionary, p_db: ItemDatabase) -> Inventory:
	var inv: Inventory = Inventory.new(StringName(d.get("id", "")), d.get("name", ""))
	# Keep the database binding so a loaded inventory supports direct
	# transactions; dropping it would fail closed despite resolved stacks.

	inv._set_item_database(p_db)
	inv.wallet = Wallet.new()
	if d.has("wallet"):
		inv.wallet.from_dict(d["wallet"], true)
	# Restore operational caps (#139).
	if d.has("max_containers"):
		inv.max_containers = int(d["max_containers"])
	# Append directly to `_containers`: load reconstructs exact saved state
	# (including counts above max_containers) and must not fire container_added.

	if d.has("containers"):
		for c_data in d["containers"]:
			var type := ContainerType.new()
			type.id = StringName(c_data.get("type", "main"))
			var container := ItemContainer.from_dict(c_data, type, p_db)
			if container:
				inv._containers.append(container)
	return inv
