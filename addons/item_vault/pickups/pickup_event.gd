class_name PickupEvent
extends RefCounted
## Occurrence data for an item being successfully picked up from the game scene.

## The object being picked up.
var pickup: Node

## The object picking up the node.
var collector: Object

## The resolved item stack picked up from the pickup scene.
var stack: ItemStack

## Diagnostics only: reports `"2d"` or `"3d"` for the pickup source. Behavior must not branch on this.
var dimension: StringName

## Overflow remaining after the inventory target attempted to accept the stack.
## Set by InventoryPickupBridge during signal handling. Null means fully accepted.
## Pickup2D/Pickup3D read this in take() to decide whether to free or remain.
var overflow: ItemStack = null

func _init(p_pickup: Node, p_collector: Object, p_stack: ItemStack = null, p_dimension: StringName = &"") -> void:
	pickup = p_pickup
	collector = p_collector
	stack = p_stack
	dimension = p_dimension

## True when the full stack was accepted (no overflow).
func fully_accepted() -> bool:
	return overflow == null or overflow.quantity <= 0

## True when nothing was accepted (entire stack rejected).
func fully_rejected() -> bool:
	return overflow != null and stack != null and overflow.quantity >= stack.quantity
