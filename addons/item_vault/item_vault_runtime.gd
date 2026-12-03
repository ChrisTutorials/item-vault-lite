class_name ItemVaultRuntime
extends Node
## Optional scene-owned composition root for ItemVault runtime services.
##
## Wires the pickup-to-inventory path: collectors' `picked_up` signals are
## forwarded onto the scoped `bus` as `item_picked` events, which the bridge
## routes into the configured inventory target.

## Scoped event bus. Created automatically when omitted.
var bus: ItemVaultBus

## Scoped item lookup. Created automatically when omitted.
var database: ItemDatabase

## Optional bridge from pickup events to an ItemVault inventory target.
var bridge: InventoryPickupBridge

## Inventory-like target for the bridge. Must provide add(stack) -> ItemStack.
var inventory_target: Object

## Folders scanned by ItemDatabase when auto_reload_database is enabled.
@export var database_dirs: Array[String] = []

## Reload the database in _ready after applying database_dirs.
@export var auto_reload_database: bool = false

## Enables or disables the bridge.
@export var bridge_enabled: bool = true

## When true, descendant PickupsCollector2D/3D nodes are auto-connected on
## _ready so pickups reach the inventory target without manual connect_pickup
## calls. Off to preserve explicit-wiring scenes.
@export var auto_connect_collectors: bool = false

var _connected_pickups: Array[Node] = []

func _ready() -> void:
	initialize()
	if auto_connect_collectors:
		_auto_connect_descendant_collectors()

## Ensures all scoped services exist and are wired.
func initialize() -> void:
	if bus == null:
		bus = ItemVaultBus.new()
	if database == null:
		database = ItemDatabase.new()
	if bridge == null:
		bridge = InventoryPickupBridge.new()

	if database_dirs.size() > 0:
		database.definition_dirs = database_dirs
	if auto_reload_database:
		database.reload()

	bridge.target = inventory_target
	bridge.enabled = bridge_enabled
	bridge.connect_bus(bus)

## Replace the bridge target and keep future pickup routing pointed at it.
func set_inventory_target(target: Object) -> void:
	inventory_target = target
	if bridge != null:
		bridge.target = target

## Connects a pickup's `picked_up` signal to the scoped bus, the canonical
## pickup-to-inventory seam; the bridge listens on the bus.
func connect_pickup(pickup: Node) -> bool:
	if pickup == null or pickup in _connected_pickups:
		return false
	if not pickup.has_signal("picked_up"):
		return false
	initialize()
	pickup.picked_up.connect(_on_pickup_picked_up)
	_connected_pickups.append(pickup)
	return true

## Disconnect a pickup node previously connected through this runtime.
func disconnect_pickup(pickup: Node) -> bool:
	if pickup == null or pickup not in _connected_pickups:
		return false
	# A freed Object is non-null, so guard before any method call
	# (freed-instance pattern, issue #140/#138).
	if is_instance_valid(pickup) and pickup.has_signal("picked_up") and pickup.picked_up.is_connected(_on_pickup_picked_up):
		pickup.picked_up.disconnect(_on_pickup_picked_up)
	_connected_pickups.erase(pickup)
	return true

## Forwards `picked_up` onto the scoped bus as `item_picked`.
func _on_pickup_picked_up(event: PickupEvent) -> void:
	if bus != null:
		bus.item_picked.emit(event)

## Walks descendants for PickupsCollector2D/3D and auto-connects them.
## Collectors added after _ready must call connect_pickup manually.
func _auto_connect_descendant_collectors() -> void:
	# find_children takes a single class name; query each collector type.
	for collector_type in ["PickupsCollector2D", "PickupsCollector3D"]:
		for child in find_children("*", collector_type, true, false):
			connect_pickup(child)

func _exit_tree() -> void:
	for pickup in _connected_pickups:
		# Freed collectors are non-null; is_instance_valid guards teardown.
		if is_instance_valid(pickup) and pickup.has_signal("picked_up") and pickup.picked_up.is_connected(_on_pickup_picked_up):
			pickup.picked_up.disconnect(_on_pickup_picked_up)
	_connected_pickups.clear()
	if bridge != null and bus != null:
		bridge.disconnect_bus(bus)
