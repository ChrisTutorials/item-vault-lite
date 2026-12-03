## SignalSwap: shared connect/disconnect idiom for exported signal sources.
##
## Several initializers reimplement the "disconnect old -> assign -> connect
## new" setter pattern by hand (MoveOnSpawn 2D/3D, PickupAnimationPlayer).
## Centralizing it here keeps the three copies in lockstep and adds the
## freed-instance guard the original copies lacked (M10 from the audit):
## if the old source was freed between setter calls, disconnecting it would
## error, so we skip the disconnect when it is no longer a valid instance.
##
## Usage in an exported setter:
##   @export var spawner: SceneSpawner2D:
##       set(value):
##           SignalSwap.reassign(spawner, value, "spawned", _on_spawned)
##           spawner = value
class_name SignalSwap
extends RefCounted

## Reassigns a signal connection from [param p_old] to [param p_new].
## [param p_signal] is the signal name (e.g. [code]"spawned"[/code]); [param p_method]
## is the callable/method bound on [code]self[/code]. Safe to call when
## [param p_old] is null, already freed, or was never connected.
static func reassign(p_old: Object, p_new: Object, p_signal: String, p_method: Callable) -> void:
	if p_old != null and is_instance_valid(p_old):
		if p_old.is_connected(p_signal, p_method):
			p_old.disconnect(p_signal, p_method)
	if p_new != null:
		if not p_new.is_connected(p_signal, p_method):
			p_new.connect(p_signal, p_method)
