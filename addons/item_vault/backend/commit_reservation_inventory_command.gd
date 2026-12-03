class_name CommitReservationInventoryCommand
extends InventoryCommand
## Commit a previously created reservation, removing the reserved items from inventory.

var reservation_id: StringName = &""


func _init(p_reservation_id: StringName) -> void:
	super(InventoryCommand.Type.COMMIT_RESERVATION)
	reservation_id = p_reservation_id
