class_name InventoryDelta
extends RefCounted
## Typed, detached summary of the state change represented by a result.

var item_id: StringName = &""
var quantity: int = 0
var before_quantity: int = 0
var after_quantity: int = 0
var source_container_id: StringName = &""
var target_container_id: StringName = &""
var currency: StringName = &""
var wallet_delta: int = 0
var item_instance_id: StringName = &""
var stack_id: StringName = &""
var resource_id: StringName = &""
var resource_delta: int = 0
var rollback_quantity: int = 0


func duplicate() -> InventoryDelta:
	var copy := InventoryDelta.new()
	copy.item_id = item_id
	copy.quantity = quantity
	copy.before_quantity = before_quantity
	copy.after_quantity = after_quantity
	copy.source_container_id = source_container_id
	copy.target_container_id = target_container_id
	copy.currency = currency
	copy.wallet_delta = wallet_delta
	copy.item_instance_id = item_instance_id
	copy.stack_id = stack_id
	copy.resource_id = resource_id
	copy.resource_delta = resource_delta
	copy.rollback_quantity = rollback_quantity
	return copy


func to_dict() -> Dictionary:
	return {
		"item_id": String(item_id),
		"quantity": quantity,
		"before_quantity": before_quantity,
		"after_quantity": after_quantity,
		"source_container_id": String(source_container_id),
		"target_container_id": String(target_container_id),
		"currency": String(currency),
		"wallet_delta": wallet_delta,
		"item_instance_id": String(item_instance_id),
		"stack_id": String(stack_id),
		"resource_id": String(resource_id),
		"resource_delta": resource_delta,
		"rollback_quantity": rollback_quantity,
	}
