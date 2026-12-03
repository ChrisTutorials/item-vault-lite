class_name PickupRuntime
extends RefCounted

## Shared pickup lifecycle for Pickup2D and Pickup3D: delay, stack resolution,
## metadata handling, drop-table roll, validation, and accepted/rejected/overflow
## handling, keeping the editor-facing nodes thin dimension adapters.

## Pickup node this runtime drives; exposes the same fields as Pickup2D/3D
## (root, resource_count, free_on_pickup, sound, pickup_delay, loot_table, picked_up).
var pickup: Node

## Dimension token used for diagnostics only ("2d" or "3d").
var dimension: StringName = &""

# Frame-scoped re-entry guard: set synchronously at take() entry, cleared via
# call_deferred so it stays true for the rest of the frame. The only reliable
# concurrency control, since deferred `monitorable` flips land at end of frame;
# covers area_entered+body_entered, overlapping collectors, and recursive handlers.

var _collecting: bool = false

func _init(p_pickup: Node, p_dimension: StringName) -> void:
	pickup = p_pickup
	dimension = p_dimension

## Setup called from the pickup's _ready.
func setup() -> void:
	if pickup.root == null:
		pickup.root = pickup
	validate()
	if pickup.get_tree() == null:
		pickup.monitorable = true
		return

	if pickup.pickup_delay > 0.0:
		pickup.monitorable = false
		await pickup.get_tree().create_timer(pickup.pickup_delay).timeout
		# The pickup (or its subtree) may have been freed mid-await; guard before writing.

		if is_instance_valid(pickup):
			pickup.monitorable = true
	else:
		pickup.monitorable = true

## Take the pickup item and remove the scene object. Idempotent within a frame
## via `_collecting`; after a rejected/partial collection the pickup stays
## interactive so the player can retry.
func take(taker: Object) -> PickupEvent:
	if _collecting:
		# Re-entered this frame before the deferred monitorable flip; return null.

		return null
	_collecting = true
	# Clear at end of frame, when monitorable has landed (false if done, true if retryable).

	Callable(self, "_clear_collecting").call_deferred()
	var event := _take_inner(taker)
	return event

func _clear_collecting() -> void:
	_collecting = false

func _take_inner(taker: Object) -> PickupEvent:
	var stack := get_pickup_stack()
	var event := PickupEvent.new(pickup, taker, stack, dimension)
	pickup.picked_up.emit(event)

	# A signal handler may have freed the pickup synchronously; freed Objects are
	# non-null, so use is_instance_valid after the emit.

	if not is_instance_valid(pickup):
		return event

	# After signal handlers (including InventoryPickupBridge), decide free vs disarm.

	WorldItemStackMeta.clear(pickup)
	var root_valid := is_instance_valid(pickup.root) if pickup.root != null else false
	if pickup.root != null and pickup.root != pickup and root_valid:
		WorldItemStackMeta.clear(pickup.root)

	if event.fully_accepted():
		if pickup.root != null and pickup.free_on_pickup and root_valid:
			pickup.root.queue_free()
		else:
			# Fully accepted but not freed (free_on_pickup off, or root is the
			# pickup): disable monitoring; this pickup is done.

			pickup.set_deferred("monitorable", false)
	elif event.fully_rejected():
		# Rejected (e.g. inventory full): write the stack back to world metadata
		# and keep the pickup interactive for retry after freeing space.

		if stack != null:
			var meta_target: Node = pickup if (pickup.root == null or not root_valid or pickup.root == pickup) else pickup.root
			WorldItemStackMeta.write(meta_target, stack)
		pickup.set_deferred("monitorable", true)
	else:
		# Partial acceptance: write the overflow back and keep the pickup interactive.

		if event.overflow != null:
			var meta_target: Node = pickup if (pickup.root == null or not root_valid or pickup.root == pickup) else pickup.root
			WorldItemStackMeta.write(meta_target, event.overflow)
		pickup.set_deferred("monitorable", true)

	return event

## Resolve the pickup's ItemStack. Precedence: WorldItemStackMeta on self then
## root (runtime injection), authored PickupContents, then a loot_table roll.
## Runtime overrides static, so spawner-placed and preplaced pickups share one path.
func get_pickup_stack() -> ItemStack:

	var meta_stack := WorldItemStackMeta.read(pickup)
	if meta_stack == null and pickup.root != null and pickup.root != pickup:
		meta_stack = WorldItemStackMeta.read(pickup.root)
	if meta_stack != null:
		return meta_stack

	if pickup.contents != null and pickup.contents.is_configured():
		return pickup.contents.create_stack()

	if pickup.loot_table != null and pickup.loot_table.has_possible_drops():
		var entry := _roll_loot_entry()
		if entry != null:
			return ItemStack.new(entry.item, entry.quantity * pickup.resource_count)

	return null

func _roll_loot_entry() -> DropEntry:
	# Delegate to the authoritative DropTable weighted single-pick (#146), with
	# the same eligibility filter as RandomDrops.

	return pickup.loot_table.roll_weighted_entry()

func validate() -> bool:
	var no_problems := true
	var has_meta: bool = WorldItemStackMeta.has(pickup) or (pickup.root != null and pickup.root != pickup and WorldItemStackMeta.has(pickup.root))
	var has_contents: bool = pickup.contents != null and pickup.contents.is_configured()
	# Use the table's own eligibility filter, not `possible_drops.is_empty()`:
	# a table whose only entries have odds <= 0.0 (or a null item) can never roll,
	# so it is not a usable source and must warn here rather than yield a silent
	# no-item pickup (#300). Matches get_pickup_stack()'s branch predicate.
	var has_loot: bool = pickup.loot_table != null and pickup.loot_table.has_possible_drops()
	if not has_meta and not has_contents and not has_loot:
		ItemVaultLogger.warn("PickupRuntime", "Pickup node '%s' has no item_stack, contents, or loot_table. No item data available." % pickup.name)
		no_problems = false
	return no_problems
