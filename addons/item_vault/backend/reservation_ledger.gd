class_name ReservationLedger
extends RefCounted
## Owns reservation state and invariants for an [InventoryBackend].
##
## Extracted from [GdscriptInventoryBackend] so the backend delegates reserve,
## commit, release, availability, and persistence instead of walking a private
## reservations dictionary directly (#148). The ledger owns the records and
## their identifiers; the backend retains command orchestration and event
## translation.

## reservation_id -> { "item_id": StringName, "container_id": StringName, "quantity": int }
var _reservations: Dictionary = {}


## Records a reservation. Returns an error [enum InventoryResultCode.Code] and a
## human message. Fails with RESERVATION_CONFLICT if the id already exists.
func reserve(p_reservation_id: StringName, p_item_id: StringName, p_container_id: StringName, p_quantity: int) -> Dictionary:
	if _reservations.has(p_reservation_id):
		return { "code": InventoryResultCode.Code.RESERVATION_CONFLICT, "message": "reservation id exists" }
	_reservations[p_reservation_id] = {
		"item_id": p_item_id,
		"container_id": p_container_id,
		"quantity": p_quantity,
	}
	return { "code": InventoryResultCode.Code.OK, "message": "" }


## Returns the reservation record (item_id/container_id/quantity) or an empty
## Dictionary if the id is unknown.
func get_reservation(p_reservation_id: StringName) -> Dictionary:
	if not _reservations.has(p_reservation_id):
		return {}
	return _reservations[p_reservation_id].duplicate()


## Removes a reservation without returning its items. Returns the removed record
## (item_id/container_id/quantity) on success, or an empty Dictionary if the id
## was unknown.
func release(p_reservation_id: StringName) -> Dictionary:
	if not _reservations.has(p_reservation_id):
		return {}
	var record: Dictionary = _reservations[p_reservation_id]
	_reservations.erase(p_reservation_id)
	return record


## Commits a reservation: removes it and returns its record so the caller can
## consume the items. Returns an empty Dictionary if the id was unknown,
## preserving the pre-extraction "not found" contract (#139).
func commit(p_reservation_id: StringName) -> Dictionary:
	if not _reservations.has(p_reservation_id):
		return {}
	var record: Dictionary = _reservations[p_reservation_id]
	_reservations.erase(p_reservation_id)
	return record


## Sum of reserved quantities matching [p_item_id], optionally scoped to
## [p_container_id] (empty scopes across all containers). Used by the backend's
## availability query so it can subtract reserved units from the live total.
func reserved_quantity(p_item_id: StringName, p_container_id: StringName = &"") -> int:
	var total := 0
	for res: Dictionary in _reservations.values():
		if res.get("item_id", &"") != p_item_id:
			continue
		if not p_container_id.is_empty() and not StringName(res.get("container_id", &"")).is_empty() and res.get("container_id", &"") != p_container_id:
			continue
		total += int(res.get("quantity", 0))
	return total


## Sum of reserved quantities pinned specifically to [p_container_id]
## (container-scoped reservations). Global reservations (empty container_id)
## are NOT included: they reduce inventory-wide availability but do not pin
## units to a particular container. Used by the backend's unscoped removal to
## avoid consuming units another container-scoped reservation still needs
## (issue #227).
func scoped_reserved_quantity(p_item_id: StringName, p_container_id: StringName) -> int:
	var total := 0
	for res: Dictionary in _reservations.values():
		if res.get("item_id", &"") != p_item_id:
			continue
		if res.get("container_id", &"") != p_container_id:
			continue
		total += int(res.get("quantity", 0))
	return total


func has_reservation(p_reservation_id: StringName) -> bool:
	return _reservations.has(p_reservation_id)


func clear() -> void:
	_reservations.clear()


## Serialization: stable array of reservation records for [method to_dict].
func to_array() -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for key in _reservations.keys():
		var r: Dictionary = _reservations[key]
		out.append({
			"id": String(key),
			"item_id": String(r.get("item_id", "")),
			"container_id": String(r.get("container_id", "")),
			"quantity": int(r.get("quantity", 0)),
		})
	return out


## Restores reservations from a serialized array, replacing current state.
func load_array(p_array: Array) -> void:
	_reservations.clear()
	for r in p_array:
		if r is Dictionary:
			_reservations[StringName(r.get("id", ""))] = {
				"item_id": StringName(r.get("item_id", "")),
				"container_id": StringName(r.get("container_id", "")),
				"quantity": int(r.get("quantity", 0)),
			}
