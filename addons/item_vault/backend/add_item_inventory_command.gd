class_name AddItemInventoryCommand
extends InventoryCommand
## Add a quantity of an item to an inventory.

var item_id: StringName = &""
var quantity: int = 0
## Optional target container. Empty lets the backend choose.
var target_container_id: StringName = &""


func _init(p_item_id: StringName, p_quantity: int, p_target_container_id: StringName = &"") -> void:
	super(InventoryCommand.Type.ADD_ITEM)
	item_id = p_item_id
	quantity = p_quantity
	target_container_id = p_target_container_id
