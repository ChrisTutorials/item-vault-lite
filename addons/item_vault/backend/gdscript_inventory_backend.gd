class_name GdscriptInventoryBackend
extends InventoryBackend
## GDScript reference implementation of [InventoryBackend].

## Wrapped inventory; this backend owns its mutations.
var inventory: Inventory = null

## Item definition lookup.
var database: ItemDatabase = null

## Reservation state and invariants, extracted from this backend (#148).
var _ledger := ReservationLedger.new()
var _pending_events: Array[InventoryChangeEvent] = []
var _pending_operation_records: Array[InventoryOperationRecord] = []
## Successful retained-resource commands keyed by correlation id, in a bounded
## FIFO set: retries stay idempotent across save/load while the map cannot grow
## without bound or bloat every save (#300).
var _resource_command_order := BoundedIdSet.new(256)
var _resource_commands: Dictionary = {}

## Monotonic operation ID counter, incremented per command.
var _next_operation_id: int = 1

## Stable namespace for operation keys, persisted so a restored stream
## continues the same identity rather than restarting at 1.
var _session_id: String = ""

## Optional public integration bus; the backend signal remains for low-level
## consumers.
var bus: ItemVaultBus = null

func _init(p_inventory: Inventory = null, p_database: ItemDatabase = null, p_bus: ItemVaultBus = null) -> void:
	inventory = p_inventory if p_inventory != null else Inventory.new()
	database = p_database
	bus = p_bus
	_session_id = _make_session_id()

func _make_session_id() -> String:
	return "%s-%s" % [str(Time.get_ticks_usec()), str(get_instance_id())]

func set_bus(p_bus: ItemVaultBus) -> void:
	bus = p_bus

func get_id() -> StringName:
	return inventory.id if inventory != null else &""

func get_owner_id() -> StringName:
	return inventory.id if inventory != null else &""

func get_snapshot() -> InventorySnapshot:
	return _build_snapshot()

func get_change_events() -> Array[InventoryChangeEvent]:
	var events := _pending_events.duplicate()
	_pending_events.clear()
	return events

func get_operation_records() -> Array[InventoryOperationRecord]:
	var records := _pending_operation_records.duplicate()
	_pending_operation_records.clear()
	return records

func apply_command(command: InventoryCommand) -> InventoryCommandResult:
	return _apply_command(command, -1, -1)

## Applies only when the caller's last observed operation is still current.
## A mismatch is recorded as STALE and does not mutate inventory state.
func apply_command_if_current(command: InventoryCommand, expected_last_operation_id: int) -> InventoryCommandResult:
	return _apply_command(command, expected_last_operation_id, -1)

## Marks a successful command as a retry in the observability stream.
func apply_retry(command: InventoryCommand) -> InventoryCommandResult:
	return _apply_command(command, -1, InventoryOperationRecord.OutcomeKind.RETRY)

func _apply_command(command: InventoryCommand, expected_last_operation_id: int, outcome_hint: int) -> InventoryCommandResult:
	var before_snapshot: InventorySnapshot = _build_snapshot() if inventory != null else null
	var result: InventoryCommandResult = null
	var event_start := _pending_events.size()
	if expected_last_operation_id >= 0 and expected_last_operation_id != _next_operation_id - 1:
		result = InventoryCommandResult.failure(InventoryResultCode.Code.STALE, "operation stream is stale")
	elif command == null:
		result = InventoryCommandResult.failure(InventoryResultCode.Code.INVALID_COMMAND, "null command")
	elif inventory == null:
		result = InventoryCommandResult.failure(InventoryResultCode.Code.UNKNOWN_ERROR, "no inventory")
	else:
		match command.type:
			InventoryCommand.Type.ADD_ITEM:
				result = _add_item(command as AddItemInventoryCommand)
			InventoryCommand.Type.REMOVE_ITEM:
				result = _remove_item(command as RemoveItemInventoryCommand)
			InventoryCommand.Type.TRANSFER_ITEMS:
				result = _transfer_items(command as TransferItemsInventoryCommand)
			InventoryCommand.Type.RESERVE_ITEMS:
				result = _reserve_items(command as ReserveItemsInventoryCommand)
			InventoryCommand.Type.COMMIT_RESERVATION:
				result = _commit_reservation(command as CommitReservationInventoryCommand)
			InventoryCommand.Type.RELEASE_RESERVATION:
				result = _release_reservation(command as ReleaseReservationInventoryCommand)
			InventoryCommand.Type.ADJUST_ITEM_RESOURCE:
				result = _adjust_item_resource(command as AdjustItemResourceInventoryCommand)
			InventoryCommand.Type.QUERY:
				result = _query(command as QueryInventoryCommand)
			InventoryCommand.Type.SNAPSHOT:
				result = _snapshot()
			_:
				result = InventoryCommandResult.failure(InventoryResultCode.Code.INVALID_COMMAND, "unknown command type")

	if result == null:
		result = InventoryCommandResult.failure(InventoryResultCode.Code.UNKNOWN_ERROR, "command produced no result")
	if result.snapshot == null and inventory != null:
		result.snapshot = _build_snapshot()
	result.delta = _build_delta(command, result, before_snapshot)
	var command_events: Array[InventoryChangeEvent] = []
	for index in range(event_start, _pending_events.size()):
		command_events.append(_pending_events[index])
	result.changes = command_events
	# Classify after result.changes is populated so NO_OP can observe whether
	# change events were produced (issue #224).
	result.outcome_kind = _classify_outcome(command, result, outcome_hint)
	_emit_record_for(command, result, before_snapshot, outcome_hint)
	changed.emit(command_events.duplicate())
	return result

func _build_snapshot() -> InventorySnapshot:
	var snapshot := InventorySnapshot.new()
	if inventory == null:
		return snapshot
	snapshot._set_id(inventory.id)
	snapshot._set_owner_id(inventory.id)
	for container in inventory.containers():
		var cs := ContainerSnapshot.new()
		var container_id: StringName = container.type.id if container.type != null else &""
		cs._set_id(container_id)
		cs._set_container_type_id(container_id)
		if container.is_slot_based():
			var slots := container.slots()
			cs._set_slot_count(slots.size())
			for slot in slots:
				if slot != null and slot.stack != null:
					cs._append_stack(slot.stack.copy_with_quantity(slot.stack.quantity), slot.index)
		else:
			for stack in container.all_items():
				cs._append_stack(stack.copy_with_quantity(stack.quantity))
		snapshot._append_container(cs)
	if inventory.wallet != null:
		for currency in inventory.wallet.currencies():
			snapshot._set_wallet_balance(currency, inventory.wallet.get_balance(currency))
	return snapshot

## Builds and emits a versioned operation record for the completed command.
func _emit_record(
	cmd: InventoryCommand,
	result: InventoryCommandResult,
	item_id: StringName,
	quantity: int,
	source: StringName,
	target: StringName,
	currency: StringName,
	before_snapshot: InventorySnapshot,
	instance_id: StringName,
	resource_id: StringName,
	resource_delta: int,
	resource_old_amount: int,
	resource_new_amount: int,
	resource_reason: String,
	outcome_hint: int = -1,
) -> void:
	var oid := _next_operation_id
	_next_operation_id += 1
	var overflow_qty := 0
	if result.overflow != null:
		overflow_qty = result.overflow.quantity
	var record := InventoryOperationRecord.new(
		oid,
		cmd.type if cmd != null else -1,
		item_id,
		quantity,
		source,
		target,
		currency,
		result.code,
		result.message,
		cmd.correlation_context if cmd != null else "",
		overflow_qty,
		result.snapshot.duplicate() if result.snapshot != null else null,
		_session_id,
		before_snapshot,
		result.snapshot,
		result.outcome_kind if result.outcome_kind >= 0 else _classify_outcome(cmd, result, outcome_hint),
		instance_id,
		resource_id,
		resource_delta,
		resource_old_amount,
		resource_new_amount,
		resource_reason,
		result.failure_reason,
		result.delta,
		result.delta.stack_id if result.delta != null else &"",
		result.rollback_quantity,
	)
	_pending_operation_records.append(record)
	operation_record.emit(record)
	if bus != null:
		bus.inventory_operation_record.emit(record)

## Maps a command to its operation-record fields and emits. Additive: does not
## alter command results or change events.
func _emit_record_for(cmd: InventoryCommand, result: InventoryCommandResult, before_snapshot: InventorySnapshot, outcome_hint: int = -1) -> void:
	var item_id: StringName = &""
	var quantity := 0
	var source: StringName = &""
	var target: StringName = &""
	var currency: StringName = &""
	var instance_id: StringName = &""
	var resource_id: StringName = &""
	var resource_delta := result.resource_delta
	var resource_old_amount := 0
	var resource_new_amount := 0
	var resource_reason := ""
	var stack_id: StringName = &""
	if cmd != null:
		match cmd.type:
			InventoryCommand.Type.ADD_ITEM:
				var add := cmd as AddItemInventoryCommand
				item_id = add.item_id
				quantity = result.affected_quantity
				target = add.target_container_id
			InventoryCommand.Type.REMOVE_ITEM:
				var rem := cmd as RemoveItemInventoryCommand
				item_id = rem.item_id
				quantity = result.affected_quantity
				source = rem.source_container_id
			InventoryCommand.Type.TRANSFER_ITEMS:
				var tr := cmd as TransferItemsInventoryCommand
				item_id = tr.item_id
				quantity = result.affected_quantity
				source = tr.source_container_id
				target = tr.target_container_id
			InventoryCommand.Type.RESERVE_ITEMS:
				var res := cmd as ReserveItemsInventoryCommand
				item_id = res.item_id
				quantity = result.affected_quantity
				source = res.source_container_id
				currency = res.reservation_id
			InventoryCommand.Type.COMMIT_RESERVATION:
				var com := cmd as CommitReservationInventoryCommand
				quantity = result.affected_quantity
				currency = com.reservation_id
			InventoryCommand.Type.RELEASE_RESERVATION:
				var rel := cmd as ReleaseReservationInventoryCommand
				currency = rel.reservation_id
			InventoryCommand.Type.ADJUST_ITEM_RESOURCE:
				var adjust := cmd as AdjustItemResourceInventoryCommand
				instance_id = adjust.instance_id
				resource_id = adjust.resource_id
				if result.resource_event != null:
					item_id = result.resource_event.item_id
					resource_delta = result.resource_event.delta
					resource_old_amount = result.resource_event.old_amount
					resource_new_amount = result.resource_event.new_amount
					resource_reason = result.resource_event.reason
					stack_id = result.resource_event.stack_id
			InventoryCommand.Type.QUERY:
				var q := cmd as QueryInventoryCommand
				if q.filter != null:
					item_id = q.filter.item_id
	_emit_record(
		cmd,
		result,
		item_id,
		quantity,
		source,
		target,
		currency,
		before_snapshot,
		instance_id,
		resource_id,
		resource_delta,
		resource_old_amount,
		resource_new_amount,
		resource_reason,
		outcome_hint,
	)

func _classify_outcome(cmd: InventoryCommand, result: InventoryCommandResult, outcome_hint: int = -1) -> InventoryOperationRecord.OutcomeKind:
	if result.code == InventoryResultCode.Code.STALE:
		return InventoryOperationRecord.OutcomeKind.STALE
	if outcome_hint == InventoryOperationRecord.OutcomeKind.RETRY and result.code == InventoryResultCode.Code.OK:
		return InventoryOperationRecord.OutcomeKind.RETRY
	if result.code == InventoryResultCode.Code.DUPLICATE:
		return InventoryOperationRecord.OutcomeKind.DUPLICATE
	if result.code != InventoryResultCode.Code.OK:
		return InventoryOperationRecord.OutcomeKind.REJECTED
	if result.rollback_quantity > 0 and result.affected_quantity == 0:
		return InventoryOperationRecord.OutcomeKind.ROLLED_BACK
	if result.is_partial():
		return InventoryOperationRecord.OutcomeKind.PARTIAL
	if result.changes.is_empty() and result.affected_quantity == 0 and result.resource_delta == 0:
		return InventoryOperationRecord.OutcomeKind.NO_OP
	return InventoryOperationRecord.OutcomeKind.COMMITTED

func _build_delta(cmd: InventoryCommand, result: InventoryCommandResult, before: InventorySnapshot) -> InventoryDelta:
	var delta := InventoryDelta.new()
	delta.rollback_quantity = result.rollback_quantity
	if cmd != null:
		match cmd.type:
			InventoryCommand.Type.ADD_ITEM:
				var add := cmd as AddItemInventoryCommand
				delta.item_id = add.item_id
				delta.quantity = result.affected_quantity
				delta.target_container_id = add.target_container_id
			InventoryCommand.Type.REMOVE_ITEM:
				var rem := cmd as RemoveItemInventoryCommand
				delta.item_id = rem.item_id
				delta.quantity = -result.affected_quantity
				delta.source_container_id = rem.source_container_id
			InventoryCommand.Type.TRANSFER_ITEMS:
				var transfer := cmd as TransferItemsInventoryCommand
				delta.item_id = transfer.item_id
				delta.quantity = result.affected_quantity
				delta.source_container_id = transfer.source_container_id
				delta.target_container_id = transfer.target_container_id
			InventoryCommand.Type.RESERVE_ITEMS:
				var reserve := cmd as ReserveItemsInventoryCommand
				delta.item_id = reserve.item_id
				delta.quantity = result.affected_quantity
				delta.source_container_id = reserve.source_container_id
			InventoryCommand.Type.COMMIT_RESERVATION:
				delta.quantity = -result.affected_quantity
			InventoryCommand.Type.ADJUST_ITEM_RESOURCE:
				var adjust := cmd as AdjustItemResourceInventoryCommand
				delta.item_instance_id = adjust.instance_id
				delta.resource_id = adjust.resource_id
				delta.resource_delta = result.resource_delta

	for event in result.changes:
		if delta.item_id.is_empty() and not event.item_id.is_empty():
			delta.item_id = event.item_id
		match event.type:
			InventoryChangeEvent.Type.WALLET_CHANGED:
				delta.currency = event.currency
				delta.wallet_delta = event.new_balance - event.old_balance
			InventoryChangeEvent.Type.ITEM_RESOURCE_CHANGED:
				delta.item_instance_id = event.instance_id
				delta.stack_id = event.stack_id
				delta.resource_id = event.resource_id
				delta.resource_delta = event.delta

	if delta.item_id.is_empty() and result.resource_event != null:
		delta.item_id = result.resource_event.item_id
		delta.item_instance_id = result.resource_event.instance_id
		delta.stack_id = result.resource_event.stack_id
	if before != null and not delta.item_id.is_empty():
		delta.before_quantity = before.total_quantity(delta.item_id)
	if result.snapshot != null and not delta.item_id.is_empty():
		delta.after_quantity = result.snapshot.total_quantity(delta.item_id)
	return delta

func _add_item(cmd: AddItemInventoryCommand) -> InventoryCommandResult:
	if cmd == null or cmd.item_id.is_empty() or cmd.quantity <= 0:
		return InventoryCommandResult.failure(InventoryResultCode.Code.INVALID_COMMAND, "invalid add command")
	var def := _get_def(cmd.item_id)
	if def == null:
		return InventoryCommandResult.failure(InventoryResultCode.Code.INVALID_ITEM, "unknown item id")
	var target: ItemContainer = null
	if not cmd.target_container_id.is_empty():
		target = inventory.get_container(cmd.target_container_id)
		if target == null:
			return InventoryCommandResult.failure(InventoryResultCode.Code.INVALID_CONTAINER, "target container not found")
	var stack := ItemStack.new(def, cmd.quantity)
	var before_wallet := -1
	if def.category == &"currency" and inventory.wallet != null:
		before_wallet = inventory.wallet.get_balance(cmd.item_id)
	var before_counts := _container_counts(cmd.item_id)
	var overflow: ItemStack = null
	if def.category == &"currency" and inventory.wallet != null:
		# Inventory.add owns wallet routing; the optional target above is
		# validated so a typo never reports success while being ignored.
		overflow = inventory.add(stack)
	else:
		overflow = target.add(stack) if target != null else inventory.add(stack)
	var after_counts := _container_counts(cmd.item_id)
	var added := 0
	for container_id in after_counts.keys():
		added += int(after_counts[container_id]) - int(before_counts.get(container_id, 0))
	var result := InventoryCommandResult.success()
	if before_wallet >= 0 and inventory.wallet != null:
		var after_wallet := inventory.wallet.get_balance(cmd.item_id)
		added = after_wallet - before_wallet
		if added > 0:
			_pending_events.append(InventoryChangeEvent.make_wallet_changed(inventory.id, cmd.item_id, before_wallet, after_wallet))
	result.affected_quantity = max(added, 0)
	result.snapshot = _build_snapshot()
	if before_wallet < 0:
		_append_item_added_deltas(cmd.item_id, before_counts, after_counts)
	if overflow != null and overflow.quantity > 0:
		result.overflow = overflow
		result.message = "partial add"
	return result

func _remove_item(cmd: RemoveItemInventoryCommand) -> InventoryCommandResult:
	if cmd == null or cmd.item_id.is_empty() or cmd.quantity <= 0:
		return InventoryCommandResult.failure(InventoryResultCode.Code.INVALID_COMMAND, "invalid remove command")
	var def := _get_def(cmd.item_id)
	if def == null:
		return InventoryCommandResult.failure(InventoryResultCode.Code.INVALID_ITEM, "unknown item id")
	# Currency lives in the wallet, never in containers; route removal there so
	# RemoveItem works for currency (symmetric with _add_item, issue #224).
	if def.category == &"currency" and inventory.wallet != null:
		return _remove_currency(cmd)
	var available := _available_quantity(cmd.item_id, cmd.source_container_id)
	if available <= 0:
		return InventoryCommandResult.failure(InventoryResultCode.Code.INSUFFICIENT_QUANTITY, "no available quantity")
	var to_remove := min(cmd.quantity, available)
	var before_counts := _container_counts(cmd.item_id)
	var removed := _remove_from_containers(cmd.item_id, to_remove, cmd.source_container_id)
	if removed <= 0:
		return InventoryCommandResult.failure(InventoryResultCode.Code.INSUFFICIENT_QUANTITY, "remove failed")
	var result := InventoryCommandResult.success()
	result.affected_quantity = removed
	result.snapshot = _build_snapshot()
	_append_item_removed_deltas(cmd.item_id, before_counts, _container_counts(cmd.item_id))
	if removed < cmd.quantity:
		result.message = "partial remove"
	return result

## Removes currency from the wallet (symmetric with _add_item). The container
## path would report INSUFFICIENT_QUANTITY even when the wallet holds funds
## (issue #224).
func _remove_currency(cmd: RemoveItemInventoryCommand) -> InventoryCommandResult:
	var before := inventory.wallet.get_balance(cmd.item_id)
	var removed := inventory.wallet.remove(cmd.item_id, cmd.quantity)
	if removed <= 0:
		return InventoryCommandResult.failure(InventoryResultCode.Code.INSUFFICIENT_QUANTITY, "no available quantity")
	var result := InventoryCommandResult.success()
	result.affected_quantity = removed
	result.snapshot = _build_snapshot()
	_pending_events.append(InventoryChangeEvent.make_wallet_changed(inventory.id, cmd.item_id, before, inventory.wallet.get_balance(cmd.item_id)))
	if removed < cmd.quantity:
		result.message = "partial remove"
	return result

func _transfer_items(cmd: TransferItemsInventoryCommand) -> InventoryCommandResult:
	return _transfer(cmd.item_id, cmd.quantity, cmd.source_container_id, cmd.target_container_id)

func _transfer(
	item_id: StringName,
	quantity: int,
	source_container_id: StringName,
	target_container_id: StringName
) -> InventoryCommandResult:
	if item_id.is_empty() or quantity <= 0:
		return InventoryCommandResult.failure(InventoryResultCode.Code.INVALID_COMMAND, "invalid transfer")
	var source := inventory.get_container(source_container_id)
	var target := inventory.get_container(target_container_id)
	if source == null or target == null:
		return InventoryCommandResult.failure(InventoryResultCode.Code.INVALID_CONTAINER, "missing container")
	var available := _available_quantity(item_id, source_container_id)
	if available <= 0:
		return InventoryCommandResult.failure(InventoryResultCode.Code.INSUFFICIENT_QUANTITY, "no available quantity")
	var to_move := min(quantity, available)
	var fragments := source.extract_fragments(item_id, to_move)
	if fragments.is_empty():
		return InventoryCommandResult.failure(InventoryResultCode.Code.INSUFFICIENT_QUANTITY, "transfer remove failed")
	var actually_moved := 0
	var overflow_fragments: Array = []
	for fragment_data in fragments:
		var fragment: ItemStack = fragment_data["stack"]
		var rejected := target.add(fragment)
		var accepted := fragment.quantity - (rejected.quantity if rejected != null else 0)
		actually_moved += accepted
		if rejected != null and rejected.quantity > 0:
			overflow_fragments.append({"stack": rejected, "slot_index": int(fragment_data.get("slot_index", -1))})
	# Reinsert the exact rejected fragments so definition, identity, overrides,
	# and quantity stay intact instead of being rebuilt from item_id.
	var unreinserted: Array[ItemStack] = []
	for rejected_data in overflow_fragments:
		var rejected: ItemStack = rejected_data["stack"]
		var original_slot := int(rejected_data.get("slot_index", -1))
		var source_overflow := source.add_at_slot(original_slot, rejected) if original_slot >= 0 else source.add(rejected)
		if source_overflow != null and source_overflow.quantity > 0:
			unreinserted.append(source_overflow)
	var result := InventoryCommandResult.success()
	result.affected_quantity = actually_moved
	result.snapshot = _build_snapshot()
	if actually_moved > 0:
		_pending_events.append(InventoryChangeEvent.make_item_moved(inventory.id, item_id, actually_moved, source_container_id, target_container_id))
	if not unreinserted.is_empty():
		result.overflow_stacks = unreinserted
		result.overflow = unreinserted[0]
		result.message = "partial transfer"
	elif not overflow_fragments.is_empty():
		result.message = "partial transfer; rejected fragments reinserted"
		if actually_moved == 0:
			result.rollback_quantity = to_move
			result.failure_reason = InventoryFailureReason.Code.ROLLBACK
	return result

func _reserve_items(cmd: ReserveItemsInventoryCommand) -> InventoryCommandResult:
	if cmd == null or cmd.reservation_id.is_empty() or cmd.item_id.is_empty() or cmd.quantity <= 0:
		return InventoryCommandResult.failure(InventoryResultCode.Code.INVALID_COMMAND, "invalid reservation")
	if _ledger.has_reservation(cmd.reservation_id):
		return InventoryCommandResult.failure(InventoryResultCode.Code.RESERVATION_CONFLICT, "reservation id exists")
	var available := _available_quantity(cmd.item_id, cmd.source_container_id)
	if available < cmd.quantity:
		return InventoryCommandResult.failure(InventoryResultCode.Code.INSUFFICIENT_QUANTITY, "not enough available quantity")
	var outcome := _ledger.reserve(cmd.reservation_id, cmd.item_id, cmd.source_container_id, cmd.quantity)
	if outcome.get("code", InventoryResultCode.Code.OK) != InventoryResultCode.Code.OK:
		return InventoryCommandResult.failure(outcome.get("code", InventoryResultCode.Code.RESERVATION_CONFLICT), outcome.get("message", "reservation failed"))
	var result := InventoryCommandResult.success()
	result.affected_quantity = cmd.quantity
	result.snapshot = _build_snapshot()
	_pending_events.append(InventoryChangeEvent.make_reservation_added(inventory.id, cmd.reservation_id, cmd.item_id, cmd.quantity, cmd.source_container_id))
	return result

func _commit_reservation(cmd: CommitReservationInventoryCommand) -> InventoryCommandResult:
	if cmd == null or cmd.reservation_id.is_empty():
		return InventoryCommandResult.failure(InventoryResultCode.Code.INVALID_COMMAND, "invalid commit")
	var res: Dictionary = _ledger.commit(cmd.reservation_id)
	if res.is_empty():
		return InventoryCommandResult.failure(InventoryResultCode.Code.RESERVATION_NOT_FOUND, "reservation not found")
	var item_id: StringName = res.get("item_id", &"")
	var container_id: StringName = res.get("container_id", &"")
	var quantity: int = res.get("quantity", 0)
	var before_counts := _container_counts(item_id)
	var removed := _remove_from_containers(item_id, quantity, container_id)
	var result := InventoryCommandResult.success()
	result.affected_quantity = removed
	result.snapshot = _build_snapshot()
	# Honesty contract (issue #139): if nothing was removed (items were spent
	# by a direct remove), report failure rather than silent success and keep
	# the reservation so it can be retried or released.
	if removed <= 0:
		_ledger.reserve(cmd.reservation_id, item_id, container_id, quantity)
		return InventoryCommandResult.failure(InventoryResultCode.Code.INSUFFICIENT_QUANTITY, "reservation commit removed nothing; items no longer available")
	# Partial commit: shrink and keep the reservation for the remainder.
	if removed < quantity:
		var remaining := quantity - removed
		_ledger.reserve(cmd.reservation_id, item_id, container_id, remaining)
		result.message = "partial commit; %d remaining under reservation" % remaining
	_pending_events.append(InventoryChangeEvent.make_item_removed(inventory.id, item_id, removed, container_id))
	if removed >= quantity:
		_pending_events.append(InventoryChangeEvent.make_reservation_removed(inventory.id, cmd.reservation_id, item_id, quantity, container_id))
	else:
		# The ledger still owns the remainder, so it did not disappear.
		pass
	return result

func _release_reservation(cmd: ReleaseReservationInventoryCommand) -> InventoryCommandResult:
	if cmd == null or cmd.reservation_id.is_empty():
		return InventoryCommandResult.failure(InventoryResultCode.Code.INVALID_COMMAND, "invalid release")
	var res: Dictionary = _ledger.release(cmd.reservation_id)
	if res.is_empty():
		return InventoryCommandResult.failure(InventoryResultCode.Code.RESERVATION_NOT_FOUND, "reservation not found")
	var item_id: StringName = res.get("item_id", &"")
	var container_id: StringName = res.get("container_id", &"")
	var quantity: int = res.get("quantity", 0)
	var result := InventoryCommandResult.success()
	result.affected_quantity = quantity
	result.snapshot = _build_snapshot()
	_pending_events.append(InventoryChangeEvent.make_reservation_removed(inventory.id, cmd.reservation_id, item_id, quantity, container_id))
	return result

func _adjust_item_resource(cmd: AdjustItemResourceInventoryCommand) -> InventoryCommandResult:
	if cmd == null or cmd.instance_id.is_empty() or cmd.resource_id.is_empty() or cmd.delta == 0 or cmd.correlation_context.is_empty():
		return InventoryCommandResult.failure(InventoryResultCode.Code.INVALID_RESOURCE_DELTA, "resource mutation requires instance, resource, correlation, and non-zero delta")
	if _resource_commands.has(cmd.correlation_context):
		var duplicate_event: ItemResourceChangedEvent = _resource_commands[cmd.correlation_context]
		var duplicate := InventoryCommandResult.success()
		duplicate.code = InventoryResultCode.Code.DUPLICATE
		duplicate.message = "duplicate resource command"
		duplicate.resource_delta = duplicate_event.delta
		duplicate.resource_event = duplicate_event
		duplicate.snapshot = _build_snapshot()
		return duplicate

	# copy_with_quantity duplicates instance_id, so a split stack yields several
	# fragments; mutate all of them consistently and atomically (issue #224).
	var matches: Array[ItemStack] = []
	for container in inventory.containers():
		for stack in container.all_items():
			if stack != null and stack.instance_id == cmd.instance_id:
				matches.append(stack)
	if matches.is_empty():
		return InventoryCommandResult.failure(InventoryResultCode.Code.ITEM_INSTANCE_NOT_FOUND, "item instance not found")
	# Validate every fragment before mutating any, so a later failure cannot
	# leave an earlier fragment mutated.
	for stack in matches:
		if not stack.has_resource(cmd.resource_id):
			return InventoryCommandResult.failure(InventoryResultCode.Code.RESOURCE_NOT_FOUND, "resource not found")
		if stack.resource_amount(cmd.resource_id) + cmd.delta < 0:
			return InventoryCommandResult.failure(InventoryResultCode.Code.INSUFFICIENT_RESOURCE, "insufficient resource")
	var first: ItemStack = matches[0]
	var old_amount := first.resource_amount(cmd.resource_id)
	# Apply the delta RELATIVE to each fragment's own amount. Writing one
	# absolute value derived from `first` to every fragment destroyed the
	# divergent state that #263 made part of stack identity: fragments holding
	# 10 and 4 charges, adjusted by +1, both became 11, inflating the 4-charge
	# fragment by 7. Every fragment already passed the per-fragment
	# insufficient-resource check above (#300).
	for stack in matches:
		stack.resources[cmd.resource_id] = stack.resource_amount(cmd.resource_id) + cmd.delta
	var new_amount := old_amount + cmd.delta
	var event := ItemResourceChangedEvent.new(
		inventory.id,
		first.item.id if first.item != null else &"",
		cmd.instance_id,
		cmd.resource_id,
		old_amount,
		new_amount,
		cmd.delta,
		cmd.correlation_context,
		cmd.reason if not cmd.reason.is_empty() else "adjust",
		first.stack_id,
	)
	_resource_command_order.add(cmd.correlation_context)
	_resource_commands[cmd.correlation_context] = event
	_evict_resource_commands()
	_pending_events.append(InventoryChangeEvent.make_item_resource_changed(event))
	if bus != null:
		bus.item_resource_changed.emit(event)
	var result := InventoryCommandResult.success()
	result.resource_delta = cmd.delta
	result.resource_event = event
	result.snapshot = _build_snapshot()
	return result

## Drop the oldest correlation ids once the bounded order reports an eviction,
## keeping memory and the serialized payload capped. The evicted ids simply
## become retryable again, which is the documented bound, not silent loss.
func _evict_resource_commands() -> void:
	for key in _resource_commands.keys():
		if not _resource_command_order.has(key):
			_resource_commands.erase(key)

func _query(cmd: QueryInventoryCommand) -> InventoryCommandResult:
	var result := InventoryCommandResult.success()
	result.snapshot = _build_snapshot()
	return result

func _snapshot() -> InventoryCommandResult:
	var result := InventoryCommandResult.success()
	result.snapshot = _build_snapshot()
	return result

func _get_def(id: StringName) -> ItemDefinition:
	if database != null:
		return database.get_def(id)
	var from_meta: ItemDatabase = inventory.get_meta("item_database", null) as ItemDatabase
	if from_meta != null:
		return from_meta.get_def(id)
	return null

func _available_quantity(item_id: StringName, container_id: StringName) -> int:
	var total := 0
	if container_id.is_empty():
		total = inventory.get_item_count(item_id, null)
	else:
		var c := inventory.get_container(container_id)
		if c != null:
			total = c.count(item_id)
	var reserved: int = _ledger.reserved_quantity(item_id, container_id)
	return max(total - reserved, 0)

func _container_counts(item_id: StringName) -> Dictionary:
	var counts: Dictionary = {}
	if inventory == null:
		return counts
	for container in inventory.containers():
		var container_id: StringName = container.type.id if container.type != null else &""
		counts[container_id] = container.count(item_id)
	return counts

func _append_item_added_deltas(item_id: StringName, before: Dictionary, after: Dictionary) -> void:
	for container_id in after.keys():
		var delta := int(after[container_id]) - int(before.get(container_id, 0))
		if delta > 0:
			_pending_events.append(InventoryChangeEvent.make_item_added(inventory.id, item_id, delta, container_id))

func _append_item_removed_deltas(item_id: StringName, before: Dictionary, after: Dictionary) -> void:
	for container_id in before.keys():
		var delta := int(before[container_id]) - int(after.get(container_id, 0))
		if delta > 0:
			_pending_events.append(InventoryChangeEvent.make_item_removed(inventory.id, item_id, delta, container_id))

func _remove_from_containers(item_id: StringName, amount: int, container_id: StringName) -> int:
	if not container_id.is_empty():
		var c := inventory.get_container(container_id)
		if c != null:
			return c.remove(item_id, amount)
		return 0
	var remaining := amount
	var removed := 0
	# Unscoped removal is reservation-aware (issue #227): consume unprotected
	# units (container count minus its scoped reservations) in storage order,
	# so a scoped reservation is never consumed while unreserved units exist.
	for c in inventory.containers():
		if remaining <= 0:
			break
		var container_id_c: StringName = c.type.id if c.type != null else &""
		var protected := _ledger.scoped_reserved_quantity(item_id, container_id_c)
		var unprotected := c.count(item_id) - protected
		if unprotected <= 0:
			continue
		var take := min(remaining, unprotected)
		var taken := c.remove(item_id, take)
		removed += taken
		remaining -= taken
	# Fallback pass: only when the request still exceeds unprotected units
	# (global-reservation accounting drift). Consume in storage order.
	for c in inventory.containers():
		if remaining <= 0:
			break
		if c.count(item_id) <= 0:
			continue
		var taken := c.remove(item_id, remaining)
		removed += taken
		remaining -= taken
	return removed

func _remove_from_container(container: ItemContainer, item_id: StringName, amount: int) -> int:
	if container == null:
		return 0
	return container.remove(item_id, amount)

func to_dict() -> Dictionary:
	var d := inventory.to_dict()
	var res: Array = _ledger.to_array()
	if not res.is_empty():
		d["reservations"] = res
	if not _resource_commands.is_empty():
		var resource_commands: Array = []
		for event: ItemResourceChangedEvent in _resource_commands.values():
			resource_commands.append(event.to_dict())
		d["resource_commands"] = resource_commands
	d["operation_session_id"] = _session_id
	d["next_operation_id"] = _next_operation_id
	return d

func from_dict(data: Dictionary, p_database: ItemDatabase) -> bool:
	if inventory == null:
		inventory = Inventory.new()
	var loaded: Inventory = Inventory.from_dict(data, p_database)
	if loaded == null:
		return false
	inventory = loaded
	database = p_database
	_ledger.clear()
	_resource_commands.clear()
	_resource_command_order.clear()
	_pending_events.clear()
	_pending_operation_records.clear()
	if data.has("reservations"):
		_ledger.load_array(data["reservations"])
	_restore_resource_commands(data.get("resource_commands", null))
	_restore_session(String(data.get("operation_session_id", "")))
	_next_operation_id = max(int(data.get("next_operation_id", 1)), 1)
	_emit_restored_record()
	return true

## Restore retained-resource commands keyed by correlation id, so a retry that
## arrives after a save/load cycle stays idempotent.
func _restore_resource_commands(p_commands: Variant) -> void:
	if not p_commands is Array:
		return
	for event_data in p_commands:
		if not event_data is Dictionary:
			continue
		var correlation_id := String(event_data.get("correlation_id", ""))
		if correlation_id.is_empty():
			continue
		_resource_command_order.add(correlation_id)
		_resource_commands[correlation_id] = _resource_command_from(event_data, correlation_id)
	# A save from an older build may hold more ids than the bound; keep the most
	# recent ones so a restored backend starts inside its own limit.
	_evict_resource_commands()

## Rebuild one retained-resource command event from its serialized form.
func _resource_command_from(event_data: Dictionary, correlation_id: String) -> ItemResourceChangedEvent:
	return ItemResourceChangedEvent.new(
		StringName(event_data.get("inventory_id", "")),
		StringName(event_data.get("item_id", "")),
		StringName(event_data.get("instance_id", "")),
		StringName(event_data.get("resource_id", "")),
		int(event_data.get("old_amount", 0)),
		int(event_data.get("new_amount", 0)),
		int(event_data.get("delta", 0)),
		correlation_id,
		String(event_data.get("reason", "")),
		StringName(event_data.get("stack_id", "")),
	)

## Restore the operation session id, minting a fresh one for saves that predate
## session tracking.
func _restore_session(p_session_id: String) -> void:
	_session_id = p_session_id
	if _session_id.is_empty():
		_session_id = _make_session_id()

func _emit_restored_record() -> void:
	var snapshot := _build_snapshot()
	var record := InventoryOperationRecord.new(
		0,
		-1,
		&"",
		0,
		&"",
		&"",
		&"",
		InventoryResultCode.Code.OK,
		"inventory restored",
		"",
		0,
		snapshot,
		_session_id,
		null,
		snapshot,
		InventoryOperationRecord.OutcomeKind.RESTORED,
		&"",
		&"",
		0,
		0,
		0,
		"",
		InventoryFailureReason.Code.NONE,
		InventoryDelta.new(),
		&"",
		0,
	)
	_pending_operation_records.append(record)
	operation_record.emit(record)
	if bus != null:
		bus.inventory_operation_record.emit(record)
