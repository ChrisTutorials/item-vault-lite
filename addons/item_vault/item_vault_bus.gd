class_name ItemVaultBus
extends RefCounted
## Scoped signal bus for ItemVault events.

## Emitted when a scene is dropped into the game world.
signal item_dropped(event: SpawnEvent)

## Emitted when a pickup is collected.
signal item_picked(event: PickupEvent)

## Emitted when a pickup cannot be accepted by the configured vault target.
signal pickup_rejected(event: PickupEvent, overflow: ItemStack)

## Emitted when an item is added to a container.
signal item_added(item_id: StringName, quantity: int, container_id: StringName)

## Emitted when currency is credited to a wallet.
signal currency_added(currency: StringName, amount: int)

## Emitted when an item is removed from a container.
signal item_removed(item_id: StringName, quantity: int, container_id: StringName)

## Emitted when a container is added to an inventory.
signal container_added(container: ItemContainer)

## Emitted when a container is removed from an inventory.
signal container_removed(container: ItemContainer)

## Emitted when an item is moved between containers.
signal item_moved(item_id: StringName, quantity: int, from_container: StringName, to_container: StringName)

## Emitted when a numeric resource changes on a retained item instance.
signal item_resource_changed(event: ItemResourceChangedEvent)

## Immutable, versioned record of an inventory operation, captured at
## emission time. Contains stable operation ID, typed outcome, and
## caller-supplied correlation context. The record is frozen after
## construction and does not depend on later mutation of inventory state.
signal inventory_operation_record(record: InventoryOperationRecord)
