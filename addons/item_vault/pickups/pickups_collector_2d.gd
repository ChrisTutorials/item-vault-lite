class_name PickupsCollector2D
extends Area2D
## Detects Pickup2D nodes entering this trigger and emits `picked_up` for each.
## Wire the signal to an ItemVaultRuntime (or directly to an inventory target)
## to route collected items into inventory.

## Emitted when a pickup is successfully collected, carrying details of the event.
signal picked_up(pickup: PickupEvent)

## The node performing the pickup action for this 2D collector.
@export var actor: Node

## Audio player for playing pickup sound effects.
@export var sound_player: AudioStreamPlayer2D


func _ready() -> void:
	area_entered.connect(_on_area_entered)
	body_entered.connect(_on_body_entered)

## Handles pickup detection when an area enters the trigger.
func _on_area_entered(area: Area2D) -> void:
	var pickup := find_pickup(area)
	if pickup:
		try_pick_up(pickup)

## Handles pickup detection when a body enters the trigger.
func _on_body_entered(body: Node2D) -> void:
	var pickup := find_pickup(body)
	if pickup:
		try_pick_up(pickup)

## Searches for a Pickup2D component within a given root node or its children.
func find_pickup(root_node: Node) -> Pickup2D:
	return PickupsCollectorRuntime.find_pickup(root_node, _is_pickup_node) as Pickup2D

## Attempts to collect a pickup and emit `picked_up`.
func try_pick_up(pickup: Pickup2D) -> bool:
	return PickupsCollectorRuntime.try_pick_up(pickup, self, picked_up.emit, sound_player)


func _is_pickup_node(node: Node) -> bool:
	return node is Pickup2D
