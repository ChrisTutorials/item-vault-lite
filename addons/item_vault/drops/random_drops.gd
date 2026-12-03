class_name RandomDrops
extends ItemVaultNode
## Holds a drops table to spawn scenes into the game by calling spawn_drops.
## Spawner may be 2D or 3D; spawned pickups carry item-stack metadata.

signal item_dropped(event: SpawnEvent)

## Defines what items can drop and the base odds for each.
@export var drops_table: DropTable

## Handles placing objects into the game world.
@export var scene_spawner: Node


func _ready() -> void:
	_validate()


## Generates drops from the table and spawns them into the scene.
## Each spawned pickup node has its ItemStack attached via metadata
## so downstream systems (Phase 3) can read it on pickup.
func spawn_drops(p_drop_rolls: int, p_odds_multiplier: float = 1.0) -> Array[Node]:
	var drops_to_spawn: Array[DropEntry] = []
	var generator := DropsGenerator.new(drops_table, p_odds_multiplier)

	for roll in p_drop_rolls:
		var generated := generator.generate_drops()
		drops_to_spawn.append_array(generated)

	var spawned_nodes: Array[Node] = []

	for drop in drops_to_spawn:
		var node := _spawn_drop(drop)
		if node != null:
			spawned_nodes.append(node)

	return spawned_nodes

## Spawns one drop and announces it. Returns the spawned node, or null when the
## drop was skipped.
func _spawn_drop(drop: DropEntry) -> Node:
	var payload := WorldDropPayloadResolver.resolve(drop, scene_spawner)
	if not payload.is_valid:
		ItemVaultLogger.warn("RandomDrops", payload.error_message)
		return null

	if scene_spawner == null or not scene_spawner.has_method("spawn"):
		ItemVaultLogger.warn("RandomDrops", "RandomDrops: scene_spawner does not provide spawn(scene), skipping.")
		return null
	var node: Node = scene_spawner.call("spawn", payload.scene) as Node
	if node == null:
		return null
	if payload.stack != null:
		WorldItemStackMeta.write(node, payload.stack)
	var event := SpawnEvent.new(self, node, payload.stack, payload.dimension)
	item_dropped.emit(event)
	return node


func _validate() -> void:
	if drops_table == null:
		ItemVaultLogger.warn("RandomDrops", "No drops_table defined at %s" % get_path())
	if scene_spawner == null:
		ItemVaultLogger.warn("RandomDrops", "No scene spawner defined at %s" % get_path())
