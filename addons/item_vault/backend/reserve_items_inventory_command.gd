class_name ReserveItemsInventoryCommand
extends InventoryCommand
## Reserve a quantity of an item for a future transaction.

var reservation_id: StringName = &""
var item_id: StringName = &""
var quantity: int = 0
## Optional source container. Empty lets the backend choose.
var source_container_id: StringName = &""


func _init(
	p_reservation_id: StringName,
	p_item_id: StringName,
	p_quantity: int,
	p_source: StringName = &""
) -> void:
	super(InventoryCommand.Type.RESERVE_ITEMS)
	reservation_id = p_reservation_id
	item_id = p_item_id
	quantity = p_quantity
	source_container_id = p_source
