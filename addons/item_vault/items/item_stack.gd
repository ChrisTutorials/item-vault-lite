class_name ItemStack
extends RefCounted
## A mutable stack of a single item type. Holds a reference to its
## `ItemDefinition` plus a quantity, with optional per-instance overrides.

## The item type this stack represents.
var item: ItemDefinition

## Current quantity in this stack.
var quantity: int = 1

## --- Optional instance overrides (0 / empty = use definition default) ---

## Unique identity for this particular stack instance (e.g. for save/load tracing).
var instance_id: StringName = &""

## Stable identity for the concrete stack boundary. This is intentionally
## separate from [member instance_id]: one retained item instance can move
## through a stack, while stack_id identifies the storage boundary itself.
var stack_id: StringName = &""

## Override for max_stack on this specific stack. 0 = use item.max_stack.
var max_override: int = 0

## Override for weight on this specific stack. 0 = use item.weight.
var weight_override: float = 0.0

## Retained numeric resources attached to this item instance (charges,
## durability, fuel, water, energy, or another game-defined quantity).
var resources: Dictionary = {}


func _init(p_item: ItemDefinition = null, p_quantity: int = 1) -> void:
	item = p_item
	quantity = p_quantity


## The effective max-stack size (override wins when > 0).
func effective_max() -> int:
	if max_override > 0:
		return max_override
	if item:
		return item.max_stack
	return 1


## The effective weight per unit (override wins when > 0).
func effective_weight() -> float:
	if weight_override > 0.0:
		return weight_override
	if item:
		return item.weight
	return 0.0


## True when quantity has reached the effective max.
func is_full() -> bool:
	return quantity >= effective_max()


## How many more units can fit in this stack.
func space() -> int:
	return effective_max() - quantity


## Returns a new stack with the same item reference and per-instance overrides,
## but with a caller-provided quantity.
func copy_with_quantity(p_quantity: int) -> ItemStack:
	var stack := ItemStack.new(item, p_quantity)
	stack.instance_id = instance_id
	stack.stack_id = stack_id
	stack.max_override = max_override
	stack.weight_override = weight_override
	stack.resources = resources.duplicate()
	return stack


func has_resource(p_resource_id: StringName) -> bool:
	return resources.has(p_resource_id)


func resource_amount(p_resource_id: StringName) -> int:
	return int(resources.get(p_resource_id, 0))


func set_resource(p_resource_id: StringName, p_amount: int) -> bool:
	if p_resource_id.is_empty() or p_amount < 0:
		return false
	resources[p_resource_id] = p_amount
	return true


## Serialize to a Dictionary matching docs/save-schema.md stack shape.
## Optional keys are omitted when absent.
func to_dict() -> Dictionary:
	var d: Dictionary = {
		"id": item.id if item else &"",
		"qty": quantity,
	}
	if not instance_id.is_empty():
		d["iid"] = instance_id
	if not stack_id.is_empty():
		d["sid"] = stack_id
	if max_override > 0:
		d["max"] = max_override
	if weight_override > 0.0:
		d["wt"] = weight_override
	if not resources.is_empty():
		d["resources"] = _serialized_resources()
	return d

## Resource values are stored as plain ints keyed by string, matching the
## documented stack shape.
func _serialized_resources() -> Dictionary:
	var resource_dict: Dictionary = {}
	for resource_id in resources.keys():
		resource_dict[String(resource_id)] = int(resources[resource_id])
	return resource_dict


## Deserialize from a Dictionary. Returns null if the id does not resolve
## through the database (caller logs and drops per the missing-id policy).
static func from_dict(d: Dictionary, db: ItemDatabase) -> ItemStack:
	var id_val: StringName = StringName(d.get("id", ""))
	if id_val.is_empty():
		ItemVaultLogger.warn("ItemStack", "ItemStack.from_dict: empty id, dropping stack.")
		return null

	var def: ItemDefinition = db.get_def(id_val)
	if def == null:
		# Already logged by ItemDatabase.get_def
		return null

	var quantity_value := _read_quantity(d, id_val)
	if quantity_value <= 0:
		return null
	var stack := ItemStack.new(def, quantity_value)
	_apply_optional_fields(stack, d)
	return stack

## Read the stack's quantity, warning when the key is absent. Returns 0 for a
## non-positive quantity, which the caller drops per the malformed-save policy.
static func _read_quantity(d: Dictionary, p_id: StringName) -> int:
	if not d.has("qty"):
		ItemVaultLogger.warn("ItemStack", "ItemStack.from_dict: missing 'qty' for id '%s', defaulting to 1." % p_id)
	var quantity_value := int(d.get("qty", 1))
	if quantity_value > 0:
		return quantity_value
	ItemVaultLogger.warn(
		"ItemStack",
		"ItemStack.from_dict: invalid 'qty' %d for id '%s', dropping stack." % [quantity_value, p_id]
	)
	return 0

## Apply the optional per-instance overrides; absent keys are ignored.
static func _apply_optional_fields(stack: ItemStack, d: Dictionary) -> void:
	var iid := d.get("iid", null)
	if iid != null:
		stack.instance_id = iid

	var sid := d.get("sid", null)
	if sid != null:
		stack.stack_id = sid

	var mx := d.get("max", null)
	if mx != null:
		stack.max_override = int(mx)

	var wt := d.get("wt", null)
	if wt != null:
		stack.weight_override = float(wt)

	var resource_data := d.get("resources", null)
	if resource_data is Dictionary:
		for resource_id in resource_data.keys():
			var resource_name := StringName(resource_id)
			var amount := int(resource_data[resource_id])
			if not resource_name.is_empty() and amount >= 0:
				stack.resources[resource_name] = amount
