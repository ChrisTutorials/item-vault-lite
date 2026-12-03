class_name InventoryCommandResult
extends RefCounted
## Result of applying an [InventoryCommand] to an [InventoryBackend].

## Canonical result code.
var code: InventoryResultCode.Code = InventoryResultCode.Code.UNKNOWN_ERROR
## Human-readable message for failures and diagnostics.
var message: String = ""
## Snapshot of the inventory after a successful or partially successful command.
var snapshot: InventorySnapshot = null
## Incremental change events produced by the command.
var changes: Array[InventoryChangeEvent] = []
## Typed failure diagnostic independent of the canonical result code.
var failure_reason: InventoryFailureReason.Code = InventoryFailureReason.Code.NONE
## Coarse lifecycle classification mirrored by the emitted operation record.
var outcome_kind: int = -1
## Detached, typed summary of the state delta.
var delta: InventoryDelta = null
## Leftover stack when an add/transfer could not fit everything.
var overflow: ItemStack = null
## Exact rejected fragments for transfers that span multiple concrete stacks.
## `overflow` remains the first fragment for backwards compatibility.
var overflow_stacks: Array[ItemStack] = []
## Quantity actually moved/added/removed (0 when the command failed outright).
var affected_quantity: int = 0
## Signed resource delta for retained-instance resource mutations.
var resource_delta: int = 0
## Typed event for a committed or duplicate retained-resource command.
var resource_event: ItemResourceChangedEvent = null
## Quantity restored after a command rolled back a rejected mutation.
var rollback_quantity: int = 0


func is_success() -> bool:
	return code == InventoryResultCode.Code.OK or code == InventoryResultCode.Code.DUPLICATE


func is_partial() -> bool:
	return is_success() and ((overflow != null and overflow.quantity > 0) or message.begins_with("partial") or rollback_quantity > 0)


static func success() -> InventoryCommandResult:
	var r := InventoryCommandResult.new()
	r.code = InventoryResultCode.Code.OK
	r.failure_reason = InventoryFailureReason.Code.NONE
	return r


static func failure(p_code: InventoryResultCode.Code, p_message: String = "") -> InventoryCommandResult:
	var r := InventoryCommandResult.new()
	r.code = p_code
	r.message = p_message
	r.failure_reason = InventoryFailureReason.from_result_code(p_code)
	return r
