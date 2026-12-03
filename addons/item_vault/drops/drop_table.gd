class_name DropTable
extends Resource

## Table of possible drops, used both for spawning scenes into the world
## (RandomDrops) and for granting items on pickup (Pickup2D/3D).

## Entries that can drop.
@export var possible_drops: Array[DropEntry]

## Repeat generation until this many drops are produced.
@export var guaranteed_drops: int = 0

## Tally all odds and roll once for one entry instead of rolling each independently.
@export var combined_odds: bool = false

## True when at least one eligible entry has a non-zero chance. Uses the same
## eligibility filter as the selection methods (#146).
func has_possible_drops() -> bool:
	return not _eligible_entries().is_empty()

## Build an ItemStack from an entry (item + quantity); null on invalid input.
static func stack_from(droppable: DropEntry) -> ItemStack:
	if droppable == null or droppable.item == null:
		return null
	if droppable.quantity <= 0:
		ItemVaultLogger.warn("DropTable", "DropTable.stack_from: entry for item '%s' has invalid quantity %d. Returning null." % [droppable.item.id, droppable.quantity])
		return null
	return ItemStack.new(droppable.item, droppable.quantity)

## Eligible entries: non-null with a non-null item and positive odds. One
## filter shared by every consumer (#146).
func _eligible_entries() -> Array[DropEntry]:
	var out: Array[DropEntry] = []
	for entry: DropEntry in possible_drops:
		if entry == null or entry.item == null or entry.odds <= 0.0:
			continue
		out.append(entry)
	return out

## Authoritative weighted single-pick (#146): one cumulative roll across all
## eligible entries selects exactly one, relative to total odds. Scaling every
## weight by the same value does not change the distribution. Returns null with
## no eligible entries.
func roll_weighted_entry() -> DropEntry:
	var eligible := _eligible_entries()
	var total_odds := 0.0
	for entry: DropEntry in eligible:
		total_odds += entry.odds
	if total_odds <= 0.0:
		return null

	var roll_value := randf() * total_odds
	var cumulative := 0.0
	for entry: DropEntry in eligible:
		cumulative += entry.odds
		if roll_value < cumulative:
			return entry
	return null

## Independent per-entry Bernoulli roll (#146): each eligible entry drops with
## probability `entry.odds * p_odds_multiplier`, using the same eligibility
## filter as `roll_weighted_entry`. Returns the entries that passed.
func roll_independent(p_odds_multiplier: float = 1.0) -> Array[DropEntry]:
	var out: Array[DropEntry] = []
	for entry: DropEntry in _eligible_entries():
		if randf() <= entry.odds * p_odds_multiplier:
			out.append(entry)
	return out
