class_name WorldDropPayload
extends RefCounted
## Result of resolving a world-drop source into a spawn-ready payload.

## Scene to spawn.
var scene: PackedScene = null
## Item stack to attach to the spawned node.
var stack: ItemStack = null
## Dimension tag ("2d" or "3d").
var dimension: StringName = &""
## True when the payload is ready to spawn.
var is_valid: bool = false
## Human-readable failure reason when [member is_valid] is false.
var error_message: String = ""


static func invalid(p_message: String = "") -> WorldDropPayload:
	var payload := WorldDropPayload.new()
	payload.error_message = p_message
	return payload


static func from_values(p_scene: PackedScene, p_stack: ItemStack, p_dimension: StringName) -> WorldDropPayload:
	var payload := WorldDropPayload.new()
	payload.scene = p_scene
	payload.stack = p_stack
	payload.dimension = p_dimension
	payload.is_valid = p_scene != null
	return payload
