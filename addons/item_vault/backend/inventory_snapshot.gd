class_name InventorySnapshot
extends RefCounted
## Read-only snapshot of an entire inventory at a point in time.

## Inventory identifier.
var id: StringName:
	get:
		return _id
## Owner identifier (game entity that owns this inventory).
var owner_id: StringName:
	get:
		return _owner_id
## Container snapshots.
var containers: Array[ContainerSnapshot]:
	get:
		var copy: Array[ContainerSnapshot] = []
		for container in _containers:
			if container != null:
				copy.append(container.duplicate())
		return copy
## Currency id → balance.
var wallet: Dictionary:
	get:
		return _wallet.duplicate()
## Optional result code / metadata for query responses.
var result_code: InventoryResultCode.Code:
	get:
		return _result_code

var _id: StringName = &""
var _owner_id: StringName = &""
var _containers: Array[ContainerSnapshot] = []
var _wallet: Dictionary = {}
var _result_code: InventoryResultCode.Code = InventoryResultCode.Code.OK


func _set_id(p_id: StringName) -> void:
	_id = p_id


func _set_owner_id(p_id: StringName) -> void:
	_owner_id = p_id


func _append_container(p_container: ContainerSnapshot) -> void:
	if p_container != null:
		_containers.append(p_container)


func _set_wallet_balance(p_currency: StringName, p_balance: int) -> void:
	_wallet[p_currency] = p_balance


func _set_result_code(p_code: InventoryResultCode.Code) -> void:
	_result_code = p_code


func get_container(p_id: StringName) -> ContainerSnapshot:
	for c in _containers:
		if c.id == p_id:
			return c.duplicate()
	return null


func total_quantity(p_item_id: StringName = &"") -> int:
	var total := 0
	for c in _containers:
		total += c.count(p_item_id)
	return total


func has(p_item_id: StringName, p_amount: int = 1) -> bool:
	return total_quantity(p_item_id) >= p_amount


func wallet_balance(p_currency: StringName) -> int:
	return int(wallet.get(p_currency, 0))


func to_dict() -> Dictionary:
	var d: Dictionary = {
		"id": String(_id),
		"owner_id": String(_owner_id),
		"containers": []
	}
	for c in _containers:
		d["containers"].append(c.to_dict())
	if not _wallet.is_empty():
		var wallet_dict: Dictionary = {}
		for key in _wallet.keys():
			wallet_dict[String(key)] = int(_wallet[key])
		d["wallet"] = wallet_dict
	return d


## Deep copy: new snapshot with copied containers and wallet.
## The original still reflects live inventory; this snapshot is frozen.
func duplicate() -> InventorySnapshot:
	var copy := InventorySnapshot.new()
	copy._set_id(_id)
	copy._set_owner_id(_owner_id)
	for c in _containers:
		copy._append_container(c.duplicate())
	for key in _wallet.keys():
		copy._set_wallet_balance(key, int(_wallet[key]))
	copy._set_result_code(_result_code)
	return copy
