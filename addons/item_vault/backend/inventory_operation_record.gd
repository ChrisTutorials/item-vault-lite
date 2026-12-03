class_name InventoryOperationRecord
extends RefCounted
## Versioned, immutable record of a completed inventory operation.
##
## Frozen at emission time. Every command that mutates or queries inventory
## produces one record on `ItemVaultBus.inventory_operation_record`.
const SCHEMA_VERSION: int = 2

## Coarse terminal classification kept alongside the precise result code.
## `outcome` remains the canonical InventoryResultCode.Code.
enum OutcomeKind {
	COMMITTED,
	PARTIAL,
	REJECTED,
	DUPLICATE,
	NO_OP,
	STALE,
	RETRY,
	RESTORED,
	ROLLED_BACK,
}

var schema_version: int:
	get:
		return _schema_version

## Stable operation ID, monotonic within the backend's lifetime.
var operation_id: int:
	get:
		return _operation_id

## Stable session namespace; operation_id is only unique within it, and the
## pair stays unique across save/load restores.
var session_id: String:
	get:
		return _session_id

## Externally comparable operation identity.
var operation_key: String:
	get:
		return "%s:%d" % [_session_id, _operation_id]

var command_type: int:
	get:
		return _command_type

var item_id: StringName:
	get:
		return _item_id

var quantity: int:
	get:
		return _quantity

var source_container_id: StringName:
	get:
		return _source_container_id

var target_container_id: StringName:
	get:
		return _target_container_id

var currency: StringName:
	get:
		return _currency

## Typed InventoryResultCode.Code.
var outcome: int:
	get:
		return _outcome

## Coarse classification for telemetry and retry handling.
var outcome_kind: OutcomeKind:
	get:
		return _outcome_kind

## Typed diagnostic reason independent of [member outcome].
var failure_reason: InventoryFailureReason.Code:
	get:
		return _failure_reason

## Detached typed state delta.
var delta: InventoryDelta:
	get:
		return _delta.duplicate() if _delta != null else null

var message: String:
	get:
		return _message

## Caller-supplied opaque correlation context, echoed from the command.
var correlation_context: String:
	get:
		return _correlation_context

## Overflow quantity when a partial operation could not fit everything; 0 = none.
var overflow_quantity: int:
	get:
		return _overflow_quantity

## Stable item-instance identity, when the operation addresses one retained stack.
var item_instance_id: StringName:
	get:
		return _item_instance_id

## Alias matching the ItemStack/event field name.
var instance_id: StringName:
	get:
		return _item_instance_id

## Concrete stack boundary identity, distinct from an item-instance identity.
var stack_id: StringName:
	get:
		return _stack_id

## Named retained resource, when the operation addresses one.
var resource_id: StringName:
	get:
		return _resource_id

## Signed retained-resource delta.
var resource_delta: int:
	get:
		return _resource_delta

var resource_old_amount: int:
	get:
		return _resource_old_amount

var resource_new_amount: int:
	get:
		return _resource_new_amount

var resource_reason: String:
	get:
		return _resource_reason

## Quantity restored after a rolled-back mutation.
var rollback_quantity: int:
	get:
		return _rollback_quantity

## Pre-operation snapshot; null when the inventory was unavailable.
var before_snapshot: InventorySnapshot:
	get:
		return _before_snapshot.duplicate() if _before_snapshot != null else null

## Post-operation snapshot; null when the inventory was unavailable.
var after_snapshot: InventorySnapshot:
	get:
		return _after_snapshot.duplicate() if _after_snapshot != null else null

## Alias for [member after_snapshot].
var snapshot: InventorySnapshot:
	get:
		return _after_snapshot.duplicate() if _after_snapshot != null else null

var _schema_version: int
var _operation_id: int
var _session_id: String
var _command_type: int
var _item_id: StringName
var _quantity: int
var _source_container_id: StringName
var _target_container_id: StringName
var _currency: StringName
var _outcome: int
var _outcome_kind: OutcomeKind
var _failure_reason: InventoryFailureReason.Code
var _delta: InventoryDelta
var _message: String
var _correlation_context: String
var _overflow_quantity: int
var _item_instance_id: StringName
var _stack_id: StringName
var _resource_id: StringName
var _resource_delta: int
var _resource_old_amount: int
var _resource_new_amount: int
var _resource_reason: String
var _rollback_quantity: int
var _before_snapshot: InventorySnapshot
var _after_snapshot: InventorySnapshot

func _init(
	p_operation_id: int,
	p_command_type: int,
	p_item_id: StringName,
	p_quantity: int,
	p_source: StringName,
	p_target: StringName,
	p_currency: StringName,
	p_outcome: int,
	p_message: String,
	p_correlation_context: String,
	p_overflow: int,
	p_snapshot: InventorySnapshot,
	p_session_id: String = "",
	p_before_snapshot: InventorySnapshot = null,
	p_after_snapshot: InventorySnapshot = null,
	p_outcome_kind: OutcomeKind = OutcomeKind.COMMITTED,
	p_item_instance_id: StringName = &"",
	p_resource_id: StringName = &"",
	p_resource_delta: int = 0,
	p_resource_old_amount: int = 0,
	p_resource_new_amount: int = 0,
	p_resource_reason: String = "",
	p_failure_reason: InventoryFailureReason.Code = InventoryFailureReason.Code.NONE,
	p_delta: InventoryDelta = null,
	p_stack_id: StringName = &"",
	p_rollback_quantity: int = 0,
) -> void:
	_schema_version = SCHEMA_VERSION
	_operation_id = p_operation_id
	_session_id = p_session_id
	_command_type = p_command_type
	_item_id = p_item_id
	_quantity = p_quantity
	_source_container_id = p_source
	_target_container_id = p_target
	_currency = p_currency
	_outcome = p_outcome
	_outcome_kind = p_outcome_kind
	_failure_reason = p_failure_reason
	_delta = p_delta.duplicate() if p_delta != null else null
	_message = p_message
	_correlation_context = p_correlation_context
	_overflow_quantity = p_overflow
	_item_instance_id = p_item_instance_id
	_stack_id = p_stack_id
	_resource_id = p_resource_id
	_resource_delta = p_resource_delta
	_resource_old_amount = p_resource_old_amount
	_resource_new_amount = p_resource_new_amount
	_resource_reason = p_resource_reason
	_rollback_quantity = p_rollback_quantity
	_before_snapshot = p_before_snapshot.duplicate() if p_before_snapshot != null else null
	var final_after := p_after_snapshot if p_after_snapshot != null else p_snapshot
	_after_snapshot = final_after.duplicate() if final_after != null else null

func to_dict() -> Dictionary:
	return {
		"schema_version": _schema_version,
		"operation_id": _operation_id,
		"session_id": _session_id,
		"operation_key": operation_key,
		"command_type": _command_type,
		"item_id": String(_item_id),
		"quantity": _quantity,
		"source_container_id": String(_source_container_id),
		"target_container_id": String(_target_container_id),
		"currency": String(_currency),
		"outcome": _outcome,
		"outcome_kind": _outcome_kind,
		"failure_reason": _failure_reason,
		"message": _message,
		"correlation_context": _correlation_context,
		"overflow_quantity": _overflow_quantity,
		"item_instance_id": String(_item_instance_id),
		"stack_id": String(_stack_id),
		"resource_id": String(_resource_id),
		"resource_delta": _resource_delta,
		"resource_old_amount": _resource_old_amount,
		"resource_new_amount": _resource_new_amount,
		"resource_reason": _resource_reason,
		"rollback_quantity": _rollback_quantity,
		"delta": _delta.to_dict() if _delta != null else {},
		"before_snapshot": _before_snapshot.to_dict() if _before_snapshot != null else {},
		"after_snapshot": _after_snapshot.to_dict() if _after_snapshot != null else {},
	}
