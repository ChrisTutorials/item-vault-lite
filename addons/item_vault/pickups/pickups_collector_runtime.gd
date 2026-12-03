class_name PickupsCollectorRuntime
extends RefCounted


static func find_pickup(root_node: Node, p_matches_pickup: Callable) -> Node:
	if root_node == null:
		return null
	if p_matches_pickup.call(root_node):
		return root_node
	for pickup_child in root_node.get_children():
		if p_matches_pickup.call(pickup_child):
			return pickup_child
	return null


static func try_pick_up(p_pickup: Node, p_collector: Node, p_emit_picked_up: Callable, p_sound_player: Node) -> bool:
	var data: PickupEvent = p_pickup.take(p_collector)
	if data == null:
		return false

	p_emit_picked_up.call(data)
	_play_pickup_sound(p_sound_player, data)
	return true


static func _play_pickup_sound(p_sound_player: Node, p_event: PickupEvent) -> void:
	if p_sound_player == null or p_event == null or p_event.pickup == null or p_event.pickup.sound == null:
		return
	if p_sound_player.stream != p_event.pickup.sound:
		p_sound_player.stream = p_event.pickup.sound
	p_sound_player.play()
