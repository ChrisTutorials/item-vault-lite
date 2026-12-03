class_name PickupAnimationPlayer
extends AnimationPlayer
## Plays an animation after the picked_up signal is emitted.
## Typically the animation handles removal of the object from the scene
## on complete

## The pickup to connect to and respond when the picked_up signal
## emits by playing the anim_pickup
@export var pickup : Pickup2D :
	set(value):
		SignalSwap.reassign(pickup, value, "picked_up", _on_picked_up)
		pickup = value

## The animation to play once the pickup occurs
@export var anim_pickup : StringName

func _ready():
	if anim_pickup.is_empty():
		ItemVaultLogger.warn("PickupAnimationPlayer", "No anim_pickup set on %s" % get_path())
	
	if pickup == null:
		ItemVaultLogger.warn("PickupAnimationPlayer", "No pickup assigned to %s" % get_path())

func _on_picked_up(event : PickupEvent) -> void:
	play(anim_pickup)
