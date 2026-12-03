class_name ContainerSlotConstraint
extends Resource
## Slot-level acceptance rules for slot-based containers.

@export var allowed_category: StringName = &""
@export var stackable_only: bool = false
@export var max_override: int = 0


func to_dict() -> Dictionary:
	return {
		"allowed_category": String(allowed_category),
		"stackable_only": stackable_only,
		"max_override": max_override,
	}


static func from_dict(p_data: Dictionary) -> ContainerSlotConstraint:
	var constraint := ContainerSlotConstraint.new()
	constraint.allowed_category = StringName(p_data.get("allowed_category", ""))
	constraint.stackable_only = bool(p_data.get("stackable_only", false))
	constraint.max_override = int(p_data.get("max_override", 0))
	return constraint
