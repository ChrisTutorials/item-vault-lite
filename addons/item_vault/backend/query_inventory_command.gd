class_name QueryInventoryCommand
extends InventoryCommand
## Query an inventory state without mutating it.

## Item filter for the query.
var filter: ItemFilter = null


func _init(p_filter: ItemFilter = null) -> void:
	super(InventoryCommand.Type.QUERY)
	filter = p_filter
