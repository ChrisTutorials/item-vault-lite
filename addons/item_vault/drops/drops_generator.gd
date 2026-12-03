class_name DropsGenerator
extends RefCounted
## Uses odds to generate which items from a table should
## be created in the game world

## Where the drops are being generated from. Defines scenes to spawn and odds
var drops_table : DropTable

## Multiplier times the base odds to modify how often items drop from the table
var odds_multiplier : float

const DEFAULT_MAX_GUARANTEED_ROLL_ATTEMPTS: int = 1024

## Hard ceiling for extra non-combined rolls while satisfying `guaranteed_drops`.
## Keeps invalid or very-low-odds tables from hanging the game/editor/test run.
var max_guaranteed_roll_attempts: int = DEFAULT_MAX_GUARANTEED_ROLL_ATTEMPTS

func _init(p_drops_table : DropTable, p_odds_multiplier : float) -> void:
	drops_table = p_drops_table
	odds_multiplier = p_odds_multiplier

## Randomly generates drops from the drop table a single time
func generate_drops() -> Array[DropEntry]:
	if drops_table == null:
		ItemVaultLogger.warn("DropsGenerator", "DropsGenerator has no drop table. Returning no drops.")
		return []
	if not drops_table.has_possible_drops():
		ItemVaultLogger.warn("DropsGenerator", "Drop table %s set up with no drops that are possible. Returning no drops." % drops_table)
		return []

	# Combined odds single drop. Keep the historical weighted-one-result behavior;
	# guaranteed_drops only repeats non-combined independent rolls.
	if drops_table.combined_odds:
		return _roll_combined_drops()

	# Roll for each possible drop individually.
	var drops : Array[DropEntry] = roll_drops()

	if drops_table.guaranteed_drops <= drops.size():
		return drops
	return _fulfill_guaranteed_drops(drops)

## The combined-odds result: one weighted pick, or none when the table has no
## pickable entry.
func _roll_combined_drops() -> Array[DropEntry]:
	var combined_drop: DropEntry = _find_combined_drop()
	if combined_drop == null:
		return []
	return [combined_drop]

## Guarantee orchestration stays in the generator (it owns the configurable
## attempt ceiling and the impossible-config warning). It re-rolls by calling
## [method roll_drops], preserving the DropsGenerator.roll_drops override seam
## that tests rely on (#146). Returns the accumulated drops once the guarantee
## is met or the ceiling is hit, so an impossible/low-odds table cannot hang
## the run.
func _fulfill_guaranteed_drops(p_drops: Array[DropEntry]) -> Array[DropEntry]:
	if odds_multiplier <= 0.0:
		ItemVaultLogger.warn("DropsGenerator",
			"Drop table %s requested %d guaranteed drops but odds_multiplier is %.3f. Returning %d partial drops instead of retrying forever." % [
				drops_table,
				drops_table.guaranteed_drops,
				odds_multiplier,
				p_drops.size(),
			]
		)
		return p_drops

	var attempts: int = 0
	var attempt_limit: int = max(0, max_guaranteed_roll_attempts)
	while p_drops.size() < drops_table.guaranteed_drops and attempts < attempt_limit:
		attempts += 1
		p_drops.append_array(roll_drops())

	if p_drops.size() < drops_table.guaranteed_drops:
		ItemVaultLogger.warn("DropsGenerator",
			"Drop table %s generated %d/%d guaranteed drops after %d attempts. Returning partial drops; increase odds or lower guaranteed_drops." % [
				drops_table,
				p_drops.size(),
				drops_table.guaranteed_drops,
				attempts,
			]
		)

	return p_drops


## Rolls each possible drop independently (per-entry Bernoulli).
##
## Kept as the override hook used by tests (e.g. NeverDropGenerator) and as
## the single-drop entry point the guarantee path builds on. The actual
## selection now lives in [method DropTable.roll_independent] so the eligibility
## filter is identical across all consumers (#146).
func roll_drops() -> Array[DropEntry]:
	return drops_table.roll_independent(odds_multiplier)


## Weighted single pick across combined-odds entries. Delegates to the
## authoritative [method DropTable.roll_weighted_entry] so pickups and random
## drops share one implementation (#146).
func _find_combined_drop() -> DropEntry:
	return drops_table.roll_weighted_entry()
