class_name RemoveItemInventoryCommand
extends InventoryCommand
## Remove a quantity of an item from an inventory.

var item_id: StringName = &""
var quantity: int = 0
## Optional source container. Empty lets the backend choose.
var source_container_id: StringName = &""


func _init(p_item_id: StringName, p_quantity: int, p_source_container_id: StringName = &"") -> void:
	super(InventoryCommand.Type.REMOVE_ITEM)
	item_id = p_item_id
	quantity = p_quantity
	source_container_id = p_source_container_id
