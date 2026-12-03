class_name AdjustItemResourceInventoryCommand
extends InventoryCommand
## Adjust a numeric resource on one retained item instance.

var instance_id: StringName = &""
var resource_id: StringName = &""
var delta: int = 0
var reason: String = ""


func _init(
	p_instance_id: StringName,
	p_resource_id: StringName,
	p_delta: int,
	p_correlation_id: String,
	p_reason: String = ""
) -> void:
	super(InventoryCommand.Type.ADJUST_ITEM_RESOURCE)
	instance_id = p_instance_id
	resource_id = p_resource_id
	delta = p_delta
	correlation_context = p_correlation_id
	reason = p_reason
