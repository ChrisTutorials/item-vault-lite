class_name ContainerType
extends Resource
## Defines how an ItemContainer stores stacks.

@export var id: StringName = &""
@export var display_name: String = ""
@export var icon: Texture2D
@export var slot_based: bool = false
@export var slot_count: int = 0
@export var max_stacks: int = 20
@export var max_weight: float = 0.0
@export var slot_templates: Array[ContainerSlotConstraint] = []
## Container-level tags used by ItemFilter.for_storage() to route queries to
## containers tagged for a specific storage role. Mirrors the Rust backend's
## `container_type.storage_filter_tags` field (issue #224).
@export var storage_filter_tags: Array[StringName] = []

func is_valid() -> bool:
	if id.is_empty():
		return false
	if slot_based:
		return slot_count > 0
	return max_stacks > 0 and max_weight >= 0.0

func constraint_for(index: int) -> ContainerSlotConstraint:
	if index < 0 or index >= slot_templates.size():
		return null
	return slot_templates[index]
