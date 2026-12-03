class_name WorldItemStackMeta
extends Object

## Single source of truth for the `item_stack` world-node handoff contract.
##
## ItemVault drop routes write a resolved [ItemStack] onto a spawned world
## node; pickups, spawners, and adapter code read it back. Centralizing the key
## and type-checked read keeps the contract in one place instead of scattering
## the `"item_stack"` string and `has_meta`/`get_meta`/`is ItemStack` dance.

const KEY := &"item_stack"


## Returns [ItemStack] stored on [param node], or `null` when absent or the
## stored value is not an [ItemStack].
static func read(node: Node) -> ItemStack:
	if node == null or not node.has_meta(KEY):
		return null

	var stack: Variant = node.get_meta(KEY)
	return stack if stack is ItemStack else null


## Stores [param stack] on [param node] under the shared metadata key.
static func write(node: Node, stack: ItemStack) -> void:
	node.set_meta(KEY, stack)


## Removes ItemVault's stack handoff metadata from [param node].
static func clear(node: Node) -> void:
	if node != null and node.has_meta(KEY):
		node.remove_meta(KEY)


## True when [param node] carries item-stack metadata, regardless of value type.
static func has(node: Node) -> bool:
	return node != null and node.has_meta(KEY)
