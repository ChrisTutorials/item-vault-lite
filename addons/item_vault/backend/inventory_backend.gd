@abstract
class_name InventoryBackend
extends RefCounted
## Abstract backend-neutral inventory contract.

## Emitted when the backend produces incremental change events.
signal changed(events: Array)

## Emitted when a command produces a versioned operation record.
signal operation_record(record: InventoryOperationRecord)


@abstract
func get_id() -> StringName


@abstract
func get_owner_id() -> StringName


@abstract
func get_snapshot() -> InventorySnapshot


@abstract
func apply_command(command: InventoryCommand) -> InventoryCommandResult


@abstract
func get_change_events() -> Array[InventoryChangeEvent]


## Drain operation records for hosts that consume the backend without signals.
@abstract
func get_operation_records() -> Array[InventoryOperationRecord]


@abstract
func to_dict() -> Dictionary


@abstract
func from_dict(data: Dictionary, database: ItemDatabase) -> bool
