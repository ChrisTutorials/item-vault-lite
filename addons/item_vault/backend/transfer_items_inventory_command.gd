class_name TransferItemsInventoryCommand
extends InventoryCommand
## Move a quantity of an item from one container to another within the same inventory.

var item_id: StringName = &""
var quantity: int = 0
var source_container_id: StringName = &""
var target_container_id: StringName = &""


func _init(
	p_item_id: StringName,
	p_quantity: int,
	p_source: StringName,
	p_target: StringName
) -> void:
	super(InventoryCommand.Type.TRANSFER_ITEMS)
	item_id = p_item_id
	quantity = p_quantity
	source_container_id = p_source
	target_container_id = p_target
