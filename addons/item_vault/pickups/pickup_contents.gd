@tool
class_name PickupContents
extends Resource
## First-class authoring contract for a preplaced pickup's item payload.
##
## A designer places a Pickup2D/3D in a level and assigns this resource to
## configure what the pickup grants on collection. This is the static
## authoring counterpart to runtime payload injection via WorldItemStackMeta:
## a spawner that writes metadata at runtime takes precedence (see
## PickupRuntime.get_pickup_stack precedence order).
##
## Configuration vs live state: PickupContents holds immutable authoring data
## (an ItemDefinition reference + a quantity). It does NOT hold a live
## ItemStack. create_stack() constructs a fresh ItemStack on each take() so a
## shared .tres resource cannot leak runtime mutations (quantity changes,
## overflow writebacks) between pickup instances that reference it.

## The item this pickup grants. Required.
@export var item: ItemDefinition :
	set(value):
		item = value
		if Engine.is_editor_hint():
			_validate_item()

## How many of the item to grant on pickup.
@export_range(1, 999) var quantity: int = 1


## Returns a freshly-constructed ItemStack for one collection. Safe to share
## this PickupContents resource across many pickup nodes: each call produces
## an independent ItemStack, so runtime mutations on one (e.g. overflow
## writebacks) never affect another.
func create_stack() -> ItemStack:
	if not is_configured():
		return null
	return ItemStack.new(item, quantity)


## True when this contents resource has enough data to produce a stack.
## Used by PickupRuntime.get_pickup_stack to skip this source cleanly.
func is_configured() -> bool:
	return item != null and quantity > 0


func _validate_item() -> void:
	if item != null and item.id.is_empty():
		ItemVaultLogger.warn("PickupContents", "PickupContents: item '%s' has an empty id; the pickup will grant a stack with no resolvable definition." % item.display_name)
