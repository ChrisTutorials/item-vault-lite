class_name Pickup2D
extends Area2D

signal picked_up(data: PickupEvent)

@export var root: Node
@export var resource_count: int = 1
@export var free_on_pickup := true
@export var sound: AudioStream
@export var pickup_delay: float = 0.25
@export var loot_table: DropTable
## First-class authoring contract for a preplaced pickup. When set, this is
## the primary static payload (after runtime WorldItemStackMeta overrides).
## Assign an ItemDefinition directly from the inspector dropdown.
@export var contents: PickupContents

var _runtime: PickupRuntime

func _ready() -> void:
	_runtime = PickupRuntime.new(self, &"2d")
	_runtime.setup()


func _ensure_runtime() -> PickupRuntime:
	if _runtime == null:
		_runtime = PickupRuntime.new(self, &"2d")
	return _runtime


## Takes the pickup item and removes the scene object.
## [param taker] is widened to [Object] (not the concrete
## [PickupsCollector2D]) so any collector-compatible caller can take the
## pickup, matching [PickupRuntime.take] and [PickupEvent], which both
## treat the taker generically. See #133.
func take(taker: Object) -> PickupEvent:
	return _ensure_runtime().take(taker)


func get_pickup_stack() -> ItemStack:
	return _ensure_runtime().get_pickup_stack()


func validate() -> bool:
	return _ensure_runtime().validate()
