class_name WorldDropPayloadResolver
extends RefCounted
## Centralizes conversion of drop-like sources into a single [WorldDropPayload].

## Resolve a scene from any supported source. `source` is intentionally
## [Variant]: it accepts [ItemDefinition], [ItemStack], [DropEntry], or any
## duck-typed object exposing a scene accessor.
static func resolve_scene(source: Variant) -> PackedScene:
	if source == null:
		return null
	if source is ItemDefinition:
		return source.world_scene
	if source is ItemStack:
		return _stack_scene(source)
	if source is DropEntry:
		return source.resolve_scene()
	return _duck_typed_scene(source)

## Resolve an [ItemStack] from any supported source. `source` is intentionally
## [Variant]: it accepts [ItemDefinition], [ItemStack], [DropEntry], or any
## duck-typed object exposing a stack accessor.
static func resolve_stack(source: Variant) -> ItemStack:
	if source == null:
		return null
	if source is ItemStack:
		return source
	if source is ItemDefinition:
		return ItemStack.new(source, 1)
	if source is DropEntry:
		return DropTable.stack_from(source)
	return _duck_typed_stack(source)

## Resolve the dimension tag from the spawner node.
static func resolve_dimension(scene_spawner: Node) -> StringName:
	if scene_spawner is Node3D:
		return &"3d"
	if scene_spawner is Node2D:
		return &"2d"
	return &""

## Resolve a complete payload from a source and a spawner.
static func resolve(source: Variant, scene_spawner: Node) -> WorldDropPayload:
	var scene := resolve_scene(source)
	if scene == null:
		return WorldDropPayload.invalid("WorldDropPayloadResolver: no scene resolved for source.")
	var stack := resolve_stack(source)
	var dimension := resolve_dimension(scene_spawner)
	return WorldDropPayload.from_values(scene, stack, dimension)

## Scene carried by an [ItemStack]'s item definition, if any.
static func _stack_scene(p_stack: ItemStack) -> PackedScene:
	if p_stack.item != null:
		return p_stack.item.world_scene
	return null

## Scene accessor for sources the module does not own (duck-typed fallback).
static func _duck_typed_scene(p_source: Variant) -> PackedScene:
	if p_source.has_method("get_world_scene"):
		return p_source.get_world_scene()
	if "world_scene" in p_source:
		return p_source.world_scene
	return null

## Stack accessor for sources the module does not own (duck-typed fallback).
static func _duck_typed_stack(p_source: Variant) -> ItemStack:
	if p_source.has_method("to_item_stack"):
		return p_source.to_item_stack()
	if "item_stack" in p_source:
		return p_source.item_stack
	if "item" in p_source and p_source.item is ItemDefinition:
		return ItemStack.new(p_source.item, int(p_source.get("quantity", 1)))
	return null
