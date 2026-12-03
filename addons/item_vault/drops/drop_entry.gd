@tool
class_name DropEntry
extends Resource
## Represents a single possible drop / loot entry.
## References an ItemDefinition directly; the world scene comes from the item
## itself (or a fallback scene_override for decorative drops). The same entry
## type backs both world-drop tables (RandomDrops) and pickup loot tables
## (Pickup2D/3D), so the project has a single "drop table" abstraction.

## The item this entry represents. Its world_scene is used for spawning.
@export var item: ItemDefinition :
	set(value):
		item = value
		if Engine.is_editor_hint():
			_validate_item()

## How many of the item to produce per successful roll.
@export_range(1, 999) var quantity: int = 1

## Chance of this entry firing per roll, stored as a 0.0–1.0 probability.
## Authored as a percentage via the editor slider, but kept as a float so odds
## multipliers (e.g. DropsGenerator.odds_multiplier) can apply sub-percent
## precision that an integer 1–100 range cannot represent.
@export_range(0.0, 1.0) var odds: float = 1.0

## Optional override scene for decorative / non-item drops.
## When set, takes precedence over item.world_scene.
@export var scene_override: PackedScene


## Returns the scene to spawn: scene_override if set, else item.world_scene.
func resolve_scene() -> PackedScene:
	if scene_override != null:
		return scene_override
	if item != null:
		return item.world_scene
	return null


func _validate_item() -> void:
	if item != null and item.world_scene == null and scene_override == null:
		ItemVaultLogger.warn("DropEntry", "DropEntry: item '%s' has no world_scene and no scene_override set." % item.id)
