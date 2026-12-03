class_name ItemFilter
extends RefCounted
## Immutable filter for querying items across containers.
## Uses a fluent builder pattern: each method returns a new filter instance.

## Filter by specific item ID. Empty = any item.
var item_id: StringName = &""
## Filter by specific container ID. Empty = any container.
var container_id: StringName = &""
## Filter by container type ID. Empty = any container type.
var container_type_id: StringName = &""
## Minimum quantity (inclusive). -1 = no lower bound.
var min_quantity: int = -1
## Maximum quantity (inclusive). -1 = no upper bound.
var max_quantity: int = -1
## Tags that must ALL be present on the item.
var required_tags: Array = []
## Tags that must NOT be present on the item.
var excluded_tags: Array = []
## Storage filter tags for container-level routing.
var storage_filter_tags: Array = []


static func _new() -> ItemFilter:
	return preload("res://addons/item_vault/inventory/item_filter.gd").new()


static func by_item_id(p_id: StringName) -> ItemFilter:
	var f := _new()
	f.item_id = p_id
	return f


static func in_container(p_id: StringName) -> ItemFilter:
	var f := _new()
	f.container_id = p_id
	return f


static func in_container_type(p_type_id: StringName) -> ItemFilter:
	var f := _new()
	f.container_type_id = p_type_id
	return f


static func min_quantity_at_least(p_min: int) -> ItemFilter:
	var f := _new()
	f.min_quantity = p_min
	return f


static func with_tags(p_tags: Array) -> ItemFilter:
	var f := _new()
	for t in p_tags:
		f.required_tags.append(StringName(t))
	return f


static func without_tags(p_tags: Array) -> ItemFilter:
	var f := _new()
	for t in p_tags:
		f.excluded_tags.append(StringName(t))
	return f


static func for_storage(p_tags: Array) -> ItemFilter:
	var f := _new()
	for t in p_tags:
		f.storage_filter_tags.append(StringName(t))
	return f


func _init() -> void:
	pass


func duplicate() -> ItemFilter:
	var f := _new()
	f.item_id = item_id
	f.container_id = container_id
	f.container_type_id = container_type_id
	f.min_quantity = min_quantity
	f.max_quantity = max_quantity
	for t in required_tags:
		f.required_tags.append(t)
	for t in excluded_tags:
		f.excluded_tags.append(t)
	for t in storage_filter_tags:
		f.storage_filter_tags.append(t)
	return f


func with_item_id(p_id: StringName) -> ItemFilter:
	var f := duplicate()
	f.item_id = p_id
	return f


func with_container_id(p_id: StringName) -> ItemFilter:
	var f := duplicate()
	f.container_id = p_id
	return f


func with_min_quantity(p_min: int) -> ItemFilter:
	var f := duplicate()
	f.min_quantity = p_min
	return f


func with_max_quantity(p_max: int) -> ItemFilter:
	var f := duplicate()
	f.max_quantity = p_max
	return f


func with_required_tags(p_tags: Array) -> ItemFilter:
	var f := duplicate()
	for t in p_tags:
		f.required_tags.append(StringName(t))
	return f


func with_excluded_tags(p_tags: Array) -> ItemFilter:
	var f := duplicate()
	for t in p_tags:
		f.excluded_tags.append(StringName(t))
	return f


func matches(p_stack: ItemStack, p_container: ItemContainer = null) -> bool:
	if p_stack == null or p_stack.item == null:
		return false
	if not item_id.is_empty() and p_stack.item.id != item_id:
		return false
	if not _matches_container(p_container):
		return false
	if not _matches_quantity(p_stack.quantity):
		return false
	return _matches_tags(p_stack.item.tags)

## Container-scoped filters: container_id and container_type_id map to
## ContainerType.id, the stable identifier for a container's type/role within an
## inventory. A null container skips every container-level check, so an
## item-only query still matches.
func _matches_container(p_container: ItemContainer) -> bool:
	if p_container == null:
		return true
	if not container_id.is_empty() and _container_type_id(p_container) != container_id:
		return false
	if not container_type_id.is_empty() and _container_type_id(p_container) != container_type_id:
		return false
	# storage_filter_tags match against the container type's tags (issue #224:
	# ContainerType now declares the field, so this reads it directly instead
	# of the old broken `get("storage_filter_tags")` fallback that never matched).
	if storage_filter_tags.is_empty() or p_container.type == null:
		return true
	return _has_all_tags(p_container.type.storage_filter_tags, storage_filter_tags)

## Inclusive quantity bounds; -1 disables a bound.
func _matches_quantity(p_quantity: int) -> bool:
	if min_quantity >= 0 and p_quantity < min_quantity:
		return false
	if max_quantity >= 0 and p_quantity > max_quantity:
		return false
	return true

## Required tags must all be present; excluded tags must all be absent.
func _matches_tags(p_item_tags: Array) -> bool:
	if not _has_all_tags(p_item_tags, required_tags):
		return false
	for exc in excluded_tags:
		if p_item_tags.has(exc):
			return false
	return true

## True when every tag in `p_required` is present in `p_tags`.
static func _has_all_tags(p_tags: Array, p_required: Array) -> bool:
	for req in p_required:
		if not p_tags.has(req):
			return false
	return true

static func _container_type_id(p_container: ItemContainer) -> StringName:
	return p_container.type.id if p_container.type else &""