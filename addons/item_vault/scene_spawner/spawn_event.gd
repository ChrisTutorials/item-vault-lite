class_name SpawnEvent
extends RefCounted

## Where the spawned object is considered to have come from.
var spawner: Node

## The spawned object.
var spawned: Node

## The resolved item stack when the spawned scene came from an item.
var stack: ItemStack

## Diagnostics only: reports `"2d"` or `"3d"` for the spawn source. Behavior must not branch on this.
var dimension: StringName

func _init(p_spawner: Node, p_spawned: Node, p_stack: ItemStack = null, p_dimension: StringName = &"") -> void:
	spawner = p_spawner
	spawned = p_spawned
	stack = p_stack
	dimension = p_dimension
