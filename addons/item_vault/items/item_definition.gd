@tool
class_name ItemDefinition
extends Resource
## Defines a type of item in the game: the shared vocabulary that both
## drops and vault depend on. Serialize as a .tres file and reference by
## the stable `id` field (never by resource path).

## Stable key used for persistence (e.g. &"iron_ore"). Never a file path.
@export var id: StringName = &"" :
	set(value):
		id = value
		if id.is_empty() and Engine.is_editor_hint():
			ItemVaultLogger.warn("ItemDefinition", "ItemDefinition has an empty id at %s" % resource_path)

## Player-facing name shown in UI.
@export var display_name: String = ""

## Icon displayed in inventory UI and tooltips.
@export var icon: Texture2D

## The scene instanced when this item appears in the game world as a pickup/drop.
@export var world_scene: PackedScene

## Maximum quantity per stack (must be > 0).
@export var max_stack: int = 99

## Base weight per unit (must be >= 0).
@export var weight: float = 0.0

## Category used for filtering, slot constraints, etc.
@export var category: StringName = &"misc"

## Arbitrary tags for filtering or game logic.
@export var tags: Array[StringName] = []

## Returns true when the definition is valid and ready for use.
func is_valid() -> bool:
	return not id.is_empty() and max_stack > 0 and weight >= 0.0
