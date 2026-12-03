class_name ItemResourceChangedEvent
extends RefCounted
## Immutable typed evidence for a numeric resource mutation on a retained item.

var inventory_id: StringName:
	get: return _inventory_id
var item_id: StringName:
	get: return _item_id
var instance_id: StringName:
	get: return _instance_id
var stack_id: StringName:
	get: return _stack_id
var resource_id: StringName:
	get: return _resource_id
var old_amount: int:
	get: return _old_amount
var new_amount: int:
	get: return _new_amount
var delta: int:
	get: return _delta
var correlation_id: String:
	get: return _correlation_id
var reason: String:
	get: return _reason

var _inventory_id: StringName
var _item_id: StringName
var _instance_id: StringName
var _stack_id: StringName
var _resource_id: StringName
var _old_amount: int
var _new_amount: int
var _delta: int
var _correlation_id: String
var _reason: String


func _init(
	p_inventory_id: StringName,
	p_item_id: StringName,
	p_instance_id: StringName,
	p_resource_id: StringName,
	p_old_amount: int,
	p_new_amount: int,
	p_delta: int,
	p_correlation_id: String,
	p_reason: String,
	p_stack_id: StringName = &""
) -> void:
	_inventory_id = p_inventory_id
	_item_id = p_item_id
	_instance_id = p_instance_id
	_stack_id = p_stack_id
	_resource_id = p_resource_id
	_old_amount = p_old_amount
	_new_amount = p_new_amount
	_delta = p_delta
	_correlation_id = p_correlation_id
	_reason = p_reason


func to_dict() -> Dictionary:
	return {
		"inventory_id": String(_inventory_id),
		"item_id": String(_item_id),
		"instance_id": String(_instance_id),
		"stack_id": String(_stack_id),
		"resource_id": String(_resource_id),
		"old_amount": _old_amount,
		"new_amount": _new_amount,
		"delta": _delta,
		"correlation_id": _correlation_id,
		"reason": _reason,
	}
