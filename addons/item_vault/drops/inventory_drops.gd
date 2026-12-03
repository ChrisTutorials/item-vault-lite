class_name InventoryDrop
extends Node
## Drops items from an inventory into the game world.
## Reads world scenes directly from ItemDefinition; no reflection bridge.
signal item_dropped(event: SpawnEvent)

## When true, drop places every item in the inventory into the world.
@export var drop_all: bool = true

## How many items to drop when drop_all is false.
@export_range(1, 100, 1, "or_greater") var drop_count: int = 1

## Inventory node (must implement method_get_contents / method_remove).
@export var inventory: Node

## SceneSpawner2D/SceneSpawner3D (or compatible) that places scenes in the world.
@export var scene_spawner: Node

## Methods to call on the inventory for access/removal.
@export var access: InventoryAccessSettings

var rng := RandomNumberGenerator.new()

## Drops items from the inventory into the world.
## Returns the array of spawned scene roots.
func drop() -> Array[Node]:
	if inventory == null or access == null or scene_spawner == null:
		ItemVaultLogger.warn("InventoryDrop", "InventoryDrop: missing inventory, access, or scene_spawner.")
		return []

	var results: Array = inventory.call(access.method_get_contents)
	var items: Array = results.duplicate()

	if not drop_all:
		items = select_random_items(items, drop_count)

	var instances: Array[Node] = []

	for item in items:
		var spawned := _drop_item(item)
		if spawned != null:
			instances.append(spawned)

	return instances

## Drops one source item: resolve, remove, spawn, and restore on failure.
## Returns the spawned scene root, or null when the item was not dropped.
func _drop_item(item: Variant) -> Node:
	var payload := WorldDropPayloadResolver.resolve(item, scene_spawner)
	if not payload.is_valid:
		ItemVaultLogger.warn("InventoryDrop", payload.error_message)
		return null
	# Remove the source item before creating the world object so a
	# synchronous item_dropped listener can never see the world copy while
	# inventory still holds the item (issue #227).
	if not remove_item_from_inventory(item):
		# Removal failed: keep the item in inventory, do not spawn an orphan.
		return null
	var spawned: Node = scene_spawner.spawn(payload.scene)
	if spawned == null:
		# Spawn failed after removal: restore the source so inventory remains
		# the single authoritative copy. A failed restore is logged.
		_restore_after_failed_spawn(item)
		return null
	if payload.stack != null:
		WorldItemStackMeta.write(spawned, payload.stack)
	item_dropped.emit(SpawnEvent.new(self, spawned, payload.stack, payload.dimension))
	return spawned

## Restores a removed item after a failed spawn so inventory stays the single
## authoritative copy. A rejected restore is logged so the item is not
## silently lost.
func _restore_after_failed_spawn(item: Variant) -> void:
	if not restore_item_to_inventory(item):
		ItemVaultLogger.warn("InventoryDrop", "InventoryDrop: spawn failed and restore was rejected; the item may be missing from inventory.")

## Returns a random selection from the array.
func select_random_items(p_possible: Array, p_desired: int) -> Array:
	var remaining := p_possible.duplicate()
	var selected: Array = []

	while selected.size() < p_desired and remaining.size() > 0:
		var idx: int = rng.randi_range(0, remaining.size() - 1)
		selected.append(remaining[idx])
		remaining.remove_at(idx)

	return selected

## Removes items via the configured method, returning the number actually
## removed. An explicit falsy/non-positive return counts as failure, so a drop
## is never committed against inventory that still holds the item (issue #227).
func remove_items_from_inventory(p_items: Array) -> int:
	var removed: int = 0
	for item in p_items:
		if remove_item_from_inventory(item):
			removed += 1
	return removed

## Remove a single item via the configured method. Returns true on success.
## `item` is intentionally [Variant]: the contents array is untyped, so an item
## may be an [ItemStack], an [ItemDefinition], or any duck-typed source.
func remove_item_from_inventory(item: Variant) -> bool:
	if inventory == null or access == null or access.method_remove.is_empty():
		return false
	var result: Variant = inventory.call(access.method_remove, item)
	return _removal_succeeded(result)

## Restores a removed item after a failed spawn so inventory stays the single
## authoritative copy. Returns true only when the configured add method accepted
## it (no overflow, no explicit failure); rejections are logged so a custom
## [InventoryAccessSettings] method that silently refuses is noticed
## (issue #227 follow-up).
func restore_item_to_inventory(item: Variant) -> bool:
	if inventory == null or access == null or access.method_add.is_empty():
		return false
	var result: Variant = inventory.call(access.method_add, item)
	var accepted := _add_succeeded(result)
	if not accepted:
		ItemVaultLogger.warn("InventoryDrop", "InventoryDrop: restore rejected by the configured add method; the item may be missing from inventory.")
	return accepted

## A removal may return void/absent (success; the method owns the removal), a
## boolean, or a count. Anything explicitly falsy/non-positive signals failure.
static func _removal_succeeded(result: Variant) -> bool:
	if result == null:
		return true
	if result is bool:
		return result
	if result is int:
		return result > 0
	return true

## An add may return void/absent (success; the method owns the add), a boolean,
## a count, or an [ItemStack] overflow (e.g. [method Inventory.add]). A falsy
## boolean, negative count, or non-null overflow signals a rejected/partial add,
## so a failed restore is never reported as success.
static func _add_succeeded(result: Variant) -> bool:
	if result == null:
		return true
	if result is bool:
		return result
	if result is int:
		return result >= 0
	if result is ItemStack:
		return result.quantity <= 0
	return true
