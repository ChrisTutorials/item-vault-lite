class_name ItemQueryResult
extends RefCounted
## Result from an inventory query: an item stack with context.

var stack: ItemStack
var container: ItemContainer


func _init(p_stack: ItemStack, p_container: ItemContainer) -> void:
	stack = p_stack
	container = p_container


func total_quantity() -> int:
	return stack.quantity if stack else 0