class_name ContainerSnapshot
extends RefCounted
## Read-only snapshot of a single container at a point in time.

## Container instance identifier (usually the container type id).
var id: StringName:
	get:
		return _id
## Container type identifier.
var container_type_id: StringName:
	get:
		return _container_type_id
## Stacks currently in the container.
var stacks: Array[ItemStack]:
	get:
		var copy: Array[ItemStack] = []
		for stack in _stacks:
			if stack != null:
				copy.append(stack.copy_with_quantity(stack.quantity))
		return copy
## Number of concrete slots captured for a slot-based container. Zero means
## this is a free-list snapshot or the source did not expose slot topology.
var slot_count: int:
	get:
		return _slot_count
## Slot index for each entry in [member stacks]. Free-list entries use -1.
## Keeping this parallel to `stacks` preserves topology without breaking the
## existing aggregate `stacks` API.
var slot_indices: Array[int]:
	get:
		return _slot_indices.duplicate()

var _id: StringName = &""
var _container_type_id: StringName = &""
var _stacks: Array[ItemStack] = []
var _slot_count: int = 0
var _slot_indices: Array[int] = []


func _set_id(p_id: StringName) -> void:
	_id = p_id


func _set_container_type_id(p_id: StringName) -> void:
	_container_type_id = p_id


func _set_slot_count(p_count: int) -> void:
	_slot_count = max(p_count, 0)


func _append_stack(p_stack: ItemStack, p_slot_index: int = -1) -> void:
	if p_stack != null:
		_stacks.append(p_stack)
		_slot_indices.append(p_slot_index)


func total_quantity() -> int:
	var total := 0
	for stack in _stacks:
		if stack != null:
			total += stack.quantity
	return total


func count(p_item_id: StringName = &"") -> int:
	var total := 0
	for stack in _stacks:
		if stack == null or stack.item == null:
			continue
		if not p_item_id.is_empty() and stack.item.id != p_item_id:
			continue
		total += stack.quantity
	return total


func has(p_item_id: StringName, p_amount: int = 1) -> bool:
	return count(p_item_id) >= p_amount


func to_dict() -> Dictionary:
	var d: Dictionary = {
		"id": String(_id),
		"type": String(_container_type_id),
		"stacks": []
	}
	for stack in _stacks:
		if stack != null:
			d["stacks"].append(stack.to_dict())
	if _slot_count > 0:
		d["slot_count"] = _slot_count
		d["slot_indices"] = _slot_indices.duplicate()
	return d


## Deep copy: new container snapshot with copied stacks. The original may
## still be referenced by live inventory; this snapshot is frozen.
func duplicate() -> ContainerSnapshot:
	var copy := ContainerSnapshot.new()
	copy._set_id(_id)
	copy._set_container_type_id(_container_type_id)
	copy._set_slot_count(_slot_count)
	for index in _stacks.size():
		var stack := _stacks[index]
		if stack != null:
			copy._append_stack(stack.copy_with_quantity(stack.quantity), _slot_indices[index])
	return copy
