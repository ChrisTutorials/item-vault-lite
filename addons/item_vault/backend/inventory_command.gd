class_name InventoryCommand
extends RefCounted
## Base class for typed commands sent to an [InventoryBackend].

enum Type {
	ADD_ITEM,
	REMOVE_ITEM,
	TRANSFER_ITEMS,
	RESERVE_ITEMS,
	COMMIT_RESERVATION,
	RELEASE_RESERVATION,
	ADJUST_ITEM_RESOURCE,
	QUERY,
	SNAPSHOT,
}

## Command discriminator. Subclasses set a concrete value.
var type: Type = Type.SNAPSHOT

## Opaque caller-supplied context echoed in the operation record.
## The plugin never interprets this.
var correlation_context: String = ""


func _init(p_type: Type) -> void:
	type = p_type
