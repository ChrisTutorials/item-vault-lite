class_name InventoryPickupBridge
extends RefCounted
## Routes pickup events into a scoped inventory target without an autoload.
##
## The target must satisfy the InventoryTarget contract (see
## bridge/inventory_target.gd): expose `add(stack: ItemStack) -> ItemStack`,
## and optionally a `wallet` property for currency routing. The target setter
## validates the contract at assignment so misconfiguration fails loudly,
## not silently at pickup time (issue #149).

signal pickup_rejected(event: PickupEvent, overflow: ItemStack)

var target: Object = null :
	set(value):
		target = value
		# Validate the contract at assignment, not at pickup time. A null
		# target is a valid "no routing" config; a non-null target that lacks
		# add(stack) fails loudly here (issue #149).
		InventoryTarget.validate_or_warn(value, "InventoryPickupBridge.target")

var enabled: bool = true

## Bounded set of PickupEvent instance ids already routed this frame. Guards
## against double-routing when a game wires BOTH a direct pickup connection
## (`connect_pickup`) and the collector→bus path: the same event flows through
## both and would otherwise be added twice (issue #227).
var _processed_event_ids: Dictionary = {}
const MAX_TRACKED_EVENTS: int = 256

func connect_bus(bus: ItemVaultBus) -> void:
	if bus == null:
		return
	if not bus.item_picked.is_connected(_on_item_picked):
		bus.item_picked.connect(_on_item_picked)

func disconnect_bus(bus: ItemVaultBus) -> void:
	if bus == null:
		return
	if bus.item_picked.is_connected(_on_item_picked):
		bus.item_picked.disconnect(_on_item_picked)

func connect_pickup(pickup: Node) -> bool:
	if pickup == null or not pickup.has_signal("picked_up"):
		return false
	if not pickup.picked_up.is_connected(_on_pickup_picked_up):
		pickup.picked_up.connect(_on_pickup_picked_up)
	return true


func disconnect_pickup(pickup: Node) -> bool:
	if pickup == null:
		return false
	if pickup.has_signal("picked_up") and pickup.picked_up.is_connected(_on_pickup_picked_up):
		pickup.picked_up.disconnect(_on_pickup_picked_up)
		return true
	return false

func _on_item_picked(event: PickupEvent) -> void:
	_add_event_stack(event)

func _on_pickup_picked_up(event: PickupEvent) -> void:
	_add_event_stack(event)

func _add_event_stack(event: PickupEvent) -> void:
	if not enabled or event == null or event.stack == null or target == null:
		return
	# De-duplicate a single PickupEvent that reaches the bridge through two
	# wiring paths in the same frame (issue #227).
	var event_id := event.get_instance_id()
	if _processed_event_ids.has(event_id):
		return
	_track_event(event_id)
	if event.stack.item != null and event.stack.item.category == &"currency":
		# Route currency to a wallet if the target exposes one, via the
		# InventoryTarget contract helper (centralizes the property-read logic
		# that #138 fixed, NOT target.has("wallet")).
		var wallet: Wallet = InventoryTarget.get_wallet(target)
		if wallet != null:
			var added := wallet.add(event.stack.item.id, event.stack.quantity)
			if added >= 0:
				# Credited (or no-op). Fully accepted.
				return
			# wallet.add failed (empty currency id). Reject the pickup so it
			# isn't silently destroyed (issue #138).
			event.overflow = event.stack
			pickup_rejected.emit(event, event.stack)
			return
		# No wallet on target: fall through to target.add(), which (for
		# Inventory targets) re-runs the currency check internally.
	# Contract already validated at assignment; add(stack) is guaranteed present.
	var stack: ItemStack = event.stack.copy_with_quantity(event.stack.quantity)
	var overflow: ItemStack = target.add(stack)
	if overflow != null:
		event.overflow = overflow
		pickup_rejected.emit(event, overflow)


func _track_event(p_event_id: int) -> void:
	if _processed_event_ids.size() >= MAX_TRACKED_EVENTS:
		_processed_event_ids.clear()
	_processed_event_ids[p_event_id] = true
