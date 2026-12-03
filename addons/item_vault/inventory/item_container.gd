class_name ItemContainer
extends RefCounted
## Serializable container for free-list or slot-based item storage.
##
## Storage behavior lives in a [ContainerStorage] strategy (FreeListStorage or
## SlotStorage) selected by the [ContainerType]; public operations delegate to
## it so there is no slot/free fork in the public method bodies (#147).

var type: ContainerType = null
var _storage: ContainerStorage = null


func _init(p_type: ContainerType = null) -> void:
	if p_type != null:
		configure(p_type)


func configure(p_type: ContainerType) -> void:
	type = p_type
	_storage = _strategy_for(type)
	_storage.configure(type)


func _strategy_for(p_type: ContainerType) -> ContainerStorage:
	if p_type != null and p_type.slot_based:
		return SlotStorage.new()
	return FreeListStorage.new()


func clear() -> void:
	if _storage != null:
		_storage.clear()


func is_slot_based() -> bool:
	return type != null and type.slot_based


func add(p_stack: ItemStack) -> ItemStack:
	if p_stack == null or p_stack.quantity <= 0:
		return null
	return _storage.add(p_stack)


func remove(id: StringName, amount: int = 1) -> int:
	if id.is_empty() or amount <= 0:
		return 0
	return _storage.remove(id, amount)


func extract_stacks(id: StringName, amount: int) -> Array[ItemStack]:
	if _storage == null or id.is_empty() or amount <= 0:
		return []
	return _storage.extract_stacks(id, amount)


func extract_fragments(id: StringName, amount: int) -> Array:
	if _storage == null or id.is_empty() or amount <= 0:
		return []
	return _storage.extract_fragments(id, amount)


func count(id: StringName = &"") -> int:
	if _storage == null:
		return 0
	return _storage.count(id)


func has(id: StringName, amount: int = 1) -> bool:
	return count(id) >= amount


func has_space(p_quantity: int = 1) -> bool:
	if _storage == null:
		return false
	return _storage.has_space(p_quantity)


func can_accept(p_stack: ItemStack) -> bool:
	if _storage == null:
		return false
	return _storage.can_accept(p_stack)



func weight() -> float:
	if _storage == null:
		return 0.0
	return _storage.weight()


func stack_at(index: int) -> ItemStack:
	if _storage == null:
		return null
	return _storage.stack_at(index)


func slot_at(index: int) -> ContainerSlot:
	if _storage == null:
		return null
	return _storage.slot_at(index)


func add_at_slot(index: int, p_stack: ItemStack) -> ItemStack:
	if _storage == null:
		return p_stack
	return _storage.add_at_slot(index, p_stack)


func stacks() -> Array[ItemStack]:
	if _storage == null:
		return []
	return _storage.stacks()


func slots() -> Array[ContainerSlot]:
	if _storage == null:
		return []
	return _storage.slots()


func all_items() -> Array[ItemStack]:
	if _storage == null:
		return []
	return _storage.all_items()


func to_dict() -> Dictionary:
	var d: Dictionary = {}
	if type != null:
		var templates: Array = []
		for constraint in type.slot_templates:
			templates.append(constraint.to_dict() if constraint != null else {})
		var storage_tags: Array = []
		for tag in type.storage_filter_tags:
			storage_tags.append(String(tag))
		d["type"] = type.id
		d["type_config"] = {
			"slot_based": type.slot_based,
			"slot_count": type.slot_count,
			"max_stacks": type.max_stacks,
			"max_weight": type.max_weight,
			"slot_templates": templates,
			"storage_filter_tags": storage_tags,
		}
	if _storage == null:
		d["mode"] = "free"
		d["stacks"] = []
		return d
	d["mode"] = "slot" if is_slot_based() else "free"
	d.merge(_storage.to_dict())
	return d


static func from_dict(d: Dictionary, p_type: ContainerType, db: ItemDatabase) -> ItemContainer:
	# Apply persisted type config so the loaded container keeps its operational
	# mode (slot_based, slot_count, caps). p_type may carry only `id` from the
	# caller; type_config (if present) restores the rest (issue #139).
	var type := p_type
	if d.has("type_config"):
		var tc: Dictionary = d["type_config"]
		type.slot_based = bool(tc.get("slot_based", type.slot_based))
		type.slot_count = int(tc.get("slot_count", type.slot_count))
		type.max_stacks = int(tc.get("max_stacks", type.max_stacks))
		type.max_weight = float(tc.get("max_weight", type.max_weight))
		_apply_slot_templates(type, tc)
		_apply_storage_filter_tags(type, tc)
	var mode := d.get("mode", "free")
	# Slot data without type_config is a pre-1.1 shape the loader no longer
	# repairs: fail closed instead of silently loading an empty container.
	# Current saves always carry type_config (see to_dict).
	if mode == "slot" and not d.has("type_config"):
		ItemVaultLogger.error("ItemContainer", "from_dict: slot container '%s' has no type_config; pre-1.1 slot saves are not supported." % type.id)
		return null
	var container := ItemContainer.new(type)
	if type.slot_based:
		var slot_storage := SlotStorage.new()
		slot_storage.configure(type)
		slot_storage.load_from(d, db)
		container._storage = slot_storage
	else:
		var free_storage := FreeListStorage.new()
		free_storage.configure(type)
		free_storage.load_from(d, db)
		container._storage = free_storage
	return container


## Restore this container's exact storage state in place from a [method to_dict]
## snapshot, preserving the container *reference* so inventories that hold this
## container keep a valid handle (issue #171).
##
## Transaction rollback must restore the pre-transaction state exactly:
## `instance_id`, per-instance overrides, stack boundaries, and slot placement:
## not merely the same aggregate quantity. Rebuilding from the serialized
## snapshot is the only way to guarantee identity/topology are intact, because
## `remove(item_id, count)` walks storage order and can take from the wrong
## stack. Reuses the storage strategy already selected for this container's
## type, but honors the snapshot's `mode` so a mismatched save still restores.
func restore_state(snapshot: Dictionary, db: ItemDatabase) -> void:
	if snapshot.is_empty():
		return
	# Restore type config so mode, slot count, and caps match the snapshot
	# exactly (mirrors from_dict; the type reference is reused in place).
	if snapshot.has("type_config") and type != null:
		var tc: Dictionary = snapshot["type_config"]
		type.slot_based = bool(tc.get("slot_based", type.slot_based))
		type.slot_count = int(tc.get("slot_count", type.slot_count))
		type.max_stacks = int(tc.get("max_stacks", type.max_stacks))
		type.max_weight = float(tc.get("max_weight", type.max_weight))
		_apply_slot_templates(type, tc)
		_apply_storage_filter_tags(type, tc)
	var mode := String(snapshot.get("mode", "free"))
	var rebuilt: ContainerStorage
	if (type != null and type.slot_based) or mode == "slot":
		rebuilt = SlotStorage.new()
	else:
		rebuilt = FreeListStorage.new()
	rebuilt.configure(type)
	rebuilt.load_from(snapshot, db)
	_storage = rebuilt


static func _apply_slot_templates(p_type: ContainerType, p_type_config: Dictionary) -> void:
	if not p_type_config.has("slot_templates"):
		return
	p_type.slot_templates.clear()
	for template_data in p_type_config["slot_templates"]:
		if template_data is Dictionary:
			p_type.slot_templates.append(ContainerSlotConstraint.from_dict(template_data))


static func _apply_storage_filter_tags(p_type: ContainerType, p_type_config: Dictionary) -> void:
	if not p_type_config.has("storage_filter_tags"):
		return
	p_type.storage_filter_tags.clear()
	for tag in p_type_config["storage_filter_tags"]:
		var tag_name := StringName(String(tag))
		if not tag_name.is_empty():
			p_type.storage_filter_tags.append(tag_name)
