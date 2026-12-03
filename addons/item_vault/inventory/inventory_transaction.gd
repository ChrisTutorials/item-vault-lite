class_name InventoryTransaction
extends RefCounted
## Atomic transaction for inventory operations with rollback support

var inventory
var operations: Array = []
var _executed: Array = []
var is_executed: bool = false
var is_successful: bool = false
var error_message: String = ""


func _init(p_inventory: Inventory) -> void:
	inventory = p_inventory


func add_item(p_item_id: StringName, p_quantity: int, p_target_container_id: StringName = &"") -> InventoryTransaction:
	operations.append(_load_add_op().new(p_item_id, p_quantity, p_target_container_id))
	return self


## Atomically add one concrete stack while preserving its stack-specific state.
## Capture a defensive copy when queued so caller mutations before execute()
## cannot alter the transaction request (#262).
func add_stack(p_stack: ItemStack, p_target_container_id: StringName = &"") -> InventoryTransaction:
	var item_id: StringName = &""
	var quantity := 0
	var source_snapshot: ItemStack = null
	if p_stack != null and p_stack.item != null:
		item_id = p_stack.item.id
		quantity = p_stack.quantity
		source_snapshot = p_stack.copy_with_quantity(quantity)
	operations.append(_load_add_op().new(item_id, quantity, p_target_container_id, source_snapshot))
	return self


func remove_item(p_item_id: StringName, p_quantity: int, p_source_container_id: StringName = &"") -> InventoryTransaction:
	operations.append(_load_remove_op().new(p_item_id, p_quantity, p_source_container_id))
	return self


static func _load_add_op() -> Script:
	return preload("res://addons/item_vault/inventory/add_item_operation.gd")


static func _load_remove_op() -> Script:
	return preload("res://addons/item_vault/inventory/remove_item_operation.gd")


## Human-readable operation name for failure diagnostics. Prefers the
## GDScript global class name (AddItemOperation / RemoveItemOperation) and
## falls back to the native class for any operation without one.
static func _operation_label(p_op: Object) -> String:
	if p_op == null:
		return "<null>"
	var global_name := p_op.get_script().get_global_name() as String
	if not global_name.is_empty():
		return global_name
	return p_op.get_class()


func execute() -> bool:
	if is_executed:
		ItemVaultLogger.error("InventoryTransaction", "execute: transaction already executed")
		return false
	
	is_executed = true
	_executed.clear()
	
	for op in operations:
		if not op.execute(inventory):
			is_successful = false
			# Name the failing operation. get_class() only ever returns the
			# native base class ("RefCounted") for a GDScript object, even with
			# a class_name, so read the script's global name instead
			# (#300).
			error_message = "Operation failed: %s (item='%s', quantity=%d)" % [
				_operation_label(op),
				op.get("item_id") if op.get("item_id") != null else &"",
				int(op.get("quantity")),
			]

			var rollback_ops: Array = _executed.duplicate()
			rollback_ops.reverse()
			for executed_op in rollback_ops:
				executed_op.rollback(inventory)
			
			return false
		
		_executed.append(op)
	
	is_successful = true
	return true


func rollback() -> bool:
	if not is_executed:
		return true
	
	var success := true
	var rollback_ops: Array = _executed.duplicate()
	rollback_ops.reverse()
	for op in rollback_ops:
		if not op.rollback(inventory):
			success = false
	
	is_executed = false
	is_successful = false
	return success
