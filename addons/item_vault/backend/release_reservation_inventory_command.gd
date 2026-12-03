class_name ReleaseReservationInventoryCommand
extends InventoryCommand
## Release a previously created reservation without consuming the items.

var reservation_id: StringName = &""


func _init(p_reservation_id: StringName) -> void:
	super(InventoryCommand.Type.RELEASE_RESERVATION)
	reservation_id = p_reservation_id
