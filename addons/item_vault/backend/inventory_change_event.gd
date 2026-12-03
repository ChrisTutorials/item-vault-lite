class_name InventoryChangeEvent
extends RefCounted
## Incremental, serializable inventory change event.

enum Type {
	ITEM_ADDED,
	ITEM_REMOVED,
	ITEM_MOVED,
	CONTAINER_ADDED,
	CONTAINER_REMOVED,
	WALLET_CHANGED,
	RESERVATION_ADDED,
	RESERVATION_REMOVED,
	ITEM_RESOURCE_CHANGED,
	SNAPSHOT_SYNC,
}

## Event type.
var type: Type
## Inventory identifier the event belongs to.
var inventory_id: StringName = &""
## Item identifier, when applicable.
var item_id: StringName = &""
## Quantity affected, when applicable.
var quantity: int = 0
## Container identifier, when applicable.
var container_id: StringName = &""
## Source container identifier for moves.
var from_container_id: StringName = &""
## Destination container identifier for moves.
var to_container_id: StringName = &""
## Currency identifier for wallet changes.
var currency: StringName = &""
## Previous wallet balance.
var old_balance: int = 0
## New wallet balance.
var new_balance: int = 0
## Reservation identifier for reservation events.
var reservation_id: StringName = &""
## Optional extension data for backend-specific fields.
var data: Dictionary = {}
## Retained item-instance identity for ITEM_RESOURCE_CHANGED.
var instance_id: StringName = &""
## Concrete stack identity for ITEM_RESOURCE_CHANGED.
var stack_id: StringName = &""
## Resource identity for ITEM_RESOURCE_CHANGED.
var resource_id: StringName = &""
## Resource amount before the mutation.
var old_amount: int = 0
## Resource amount after the mutation.
var new_amount: int = 0
## Signed resource change.
var delta: int = 0
## Caller correlation identity.
var correlation_id: String = ""
## Structured reason for the committed resource change.
var reason: String = ""


static func make_item_added(
	p_inventory_id: StringName,
	p_item_id: StringName,
	p_quantity: int,
	p_container_id: StringName
) -> InventoryChangeEvent:
	var e := InventoryChangeEvent.new()
	e.type = Type.ITEM_ADDED
	e.inventory_id = p_inventory_id
	e.item_id = p_item_id
	e.quantity = p_quantity
	e.container_id = p_container_id
	return e


static func make_item_removed(
	p_inventory_id: StringName,
	p_item_id: StringName,
	p_quantity: int,
	p_container_id: StringName
) -> InventoryChangeEvent:
	var e := InventoryChangeEvent.new()
	e.type = Type.ITEM_REMOVED
	e.inventory_id = p_inventory_id
	e.item_id = p_item_id
	e.quantity = p_quantity
	e.container_id = p_container_id
	return e


static func make_item_moved(
	p_inventory_id: StringName,
	p_item_id: StringName,
	p_quantity: int,
	p_from: StringName,
	p_to: StringName
) -> InventoryChangeEvent:
	var e := InventoryChangeEvent.new()
	e.type = Type.ITEM_MOVED
	e.inventory_id = p_inventory_id
	e.item_id = p_item_id
	e.quantity = p_quantity
	e.from_container_id = p_from
	e.to_container_id = p_to
	return e


static func make_wallet_changed(
	p_inventory_id: StringName,
	p_currency: StringName,
	p_old: int,
	p_new: int
) -> InventoryChangeEvent:
	var e := InventoryChangeEvent.new()
	e.type = Type.WALLET_CHANGED
	e.inventory_id = p_inventory_id
	e.currency = p_currency
	e.old_balance = p_old
	e.new_balance = p_new
	return e


static func make_reservation_added(
	p_inventory_id: StringName,
	p_reservation_id: StringName,
	p_item_id: StringName,
	p_quantity: int,
	p_container_id: StringName
) -> InventoryChangeEvent:
	var e := InventoryChangeEvent.new()
	e.type = Type.RESERVATION_ADDED
	e.inventory_id = p_inventory_id
	e.reservation_id = p_reservation_id
	e.item_id = p_item_id
	e.quantity = p_quantity
	e.container_id = p_container_id
	return e


static func make_reservation_removed(
	p_inventory_id: StringName,
	p_reservation_id: StringName,
	p_item_id: StringName,
	p_quantity: int,
	p_container_id: StringName
) -> InventoryChangeEvent:
	var e := InventoryChangeEvent.new()
	e.type = Type.RESERVATION_REMOVED
	e.inventory_id = p_inventory_id
	e.reservation_id = p_reservation_id
	e.item_id = p_item_id
	e.quantity = p_quantity
	e.container_id = p_container_id
	return e


static func make_item_resource_changed(p_event: ItemResourceChangedEvent) -> InventoryChangeEvent:
	var e := InventoryChangeEvent.new()
	e.type = Type.ITEM_RESOURCE_CHANGED
	e.inventory_id = p_event.inventory_id
	e.item_id = p_event.item_id
	e.instance_id = p_event.instance_id
	e.stack_id = p_event.stack_id
	e.resource_id = p_event.resource_id
	e.old_amount = p_event.old_amount
	e.new_amount = p_event.new_amount
	e.delta = p_event.delta
	e.correlation_id = p_event.correlation_id
	e.reason = p_event.reason
	return e
