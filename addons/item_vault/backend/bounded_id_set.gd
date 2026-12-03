class_name BoundedIdSet
extends RefCounted
## Insertion-ordered set of string keys with a hard capacity bound.
##
## Backs the two idempotency ledgers in ItemVault (retained-resource
## correlation ids in [GdscriptInventoryBackend], craft request ids in
## [CraftingService]). Both need the same guarantee: a caller can retry a
## previously-successful operation and must still be recognized as a duplicate,
## but the bookkeeping must not grow without bound.
##
## When the bound is reached the OLDEST key is evicted (FIFO), so the most
## recent `capacity` keys are always retained. The previous behavior in both
## consumers was to clear the entire map, which silently made every tracked id
## replayable at once and discarded far more history than necessary
## (#300).

## Maximum number of keys retained. Oldest-first eviction at the bound.
var capacity: int = 1024

## Insertion order, oldest first. Parallel to nothing; used for eviction.
var _order: Array[String] = []
## key -> true, for O(1) membership.
var _members: Dictionary = {}


func _init(p_capacity: int = 1024) -> void:
	capacity = maxi(1, p_capacity)


## True when `p_key` is currently tracked.
func has(p_key: String) -> bool:
	return _members.has(p_key)


## Track `p_key`, evicting the oldest entries once capacity is exceeded.
## Re-adding an existing key does not refresh its position, so the first-seen
## order is preserved and the set stays bounded.
func add(p_key: String) -> void:
	if p_key.is_empty() or _members.has(p_key):
		return
	_members[p_key] = true
	_order.append(p_key)
	while _order.size() > capacity:
		var evicted: String = _order.pop_front()
		_members.erase(evicted)


## Forget one key, if tracked.
func remove(p_key: String) -> void:
	if not _members.has(p_key):
		return
	_members.erase(p_key)
	var index := _order.find(p_key)
	if index >= 0:
		_order.remove_at(index)


## Drop every tracked key.
func clear() -> void:
	_members.clear()
	_order.clear()


## Number of tracked keys.
func size() -> int:
	return _members.size()


## Every tracked key, oldest first.
func keys() -> Array[String]:
	return _order.duplicate()
