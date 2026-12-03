class_name InventoryTarget
extends RefCounted
## Documented contract for an object that accepts ItemStack adds: the target
## type consumed by InventoryPickupBridge.
##
## A CONTRACT, not a base class. Inventory and ItemContainer satisfy it by
## duck-typing. The static helpers below validate it, so misconfiguration fails
## loudly in the bridge's target setter rather than silently at pickup time.
##
## To support a new target type, expose:
##   - `func add(stack: ItemStack) -> ItemStack`  (required)
##   - `var wallet: Wallet`                         (optional; enables currency routing)
##
## A base class was rejected: the two implementers have separate inheritance
## chains, so sharing one is an invasive change for a one-method contract.


## Validates that `p_target` satisfies the InventoryTarget contract: must expose
## a non-null `add` method. Returns true if the contract is met; false otherwise.
## Call this in any target-assignment site to fail loudly at config time.
static func is_valid_target(p_target: Object) -> bool:
	if p_target == null:
		return false
	return p_target.has_method("add")


## Returns the Wallet exposed by `p_target`, or null if it doesn't have one.
## Uses the built-in Object.get() property read, NOT target.has("wallet"),
## which on ItemContainer is an item-id lookup, not a property check (issue #138).
static func get_wallet(p_target: Object) -> Wallet:
	if p_target == null or not p_target.has_method("get"):
		return null
	return p_target.get(&"wallet")


## Asserts the contract, logging a clear error if invalid. Returns true if valid.
## Used by the bridge's target setter to fail loudly at assignment.
static func validate_or_warn(p_target: Object, p_context: String) -> bool:
	if p_target == null:
		return true  # null is a valid "no target" assignment
	if not is_valid_target(p_target):
		ItemVaultLogger.error("InventoryTarget", "InventoryTarget contract violation at %s: target of type '%s' does not expose add(stack: ItemStack). Pickup routing will be a no-op." % [p_context, p_target.get_class()])
		return false
	return true
