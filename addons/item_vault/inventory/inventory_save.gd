class_name InventorySave
extends RefCounted
## Versioned inventory envelope helpers.
##
## Save/load versioning policy:
## - The current schema version is [constant SCHEMA_VERSION].
## - Saves matching SCHEMA_VERSION load normally.
## - Older versions are rejected with push_error and return null unless a
##   migration function is registered for that version.
## - Newer versions are always rejected (we cannot know future schema shape).
## - Missing version is treated as an error, not conflated with version 0.

const SCHEMA_VERSION := 1

## Maps source version -> migration callable that transforms the old dict
## to the current schema. Register migrations here before calling from_dict.
## Example: _migrations[0] = func(d): d["version"] = 1; return d
static var _migrations: Dictionary = {}

static func register_migration(p_from_version: int, p_migrator: Callable) -> void:
	_migrations[p_from_version] = p_migrator

static func to_dict(inventory: Inventory) -> Dictionary:
	var d: Dictionary = {
		"version": SCHEMA_VERSION,
		"inventory": inventory.to_dict(),
	}
	return d

static func from_dict(d: Dictionary, p_db: ItemDatabase) -> Inventory:
	if not d.has("version"):
		ItemVaultLogger.error("InventorySave", "from_dict: missing 'version' field. Expected version %d." % SCHEMA_VERSION)
		return null

	var save_version: int = d.get("version", 0)

	if save_version == SCHEMA_VERSION:
		return _load_current(d, p_db)

	# Older version: attempt migration if registered.
	if save_version < SCHEMA_VERSION:
		return _migrate(d, save_version, p_db)

	# Newer version: always reject to prevent silent data loss.
	ItemVaultLogger.error("InventorySave", "from_dict: save version %d is newer than current schema version %d. Refusing to load to prevent data loss." % [save_version, SCHEMA_VERSION])
	return null

## Load a save that already declares the current schema version.
##
## A container that cannot be reconstructed (for example slot data with no
## `type_config`) is skipped by `Inventory.from_dict`, which would otherwise hand
## back a valid-looking inventory that is missing storage the player owns - and
## the next save would make the loss permanent. Count what was asked for against
## what came back and refuse the whole save when they differ.
static func _load_current(d: Dictionary, p_db: ItemDatabase) -> Inventory:
	if not d.has("inventory"):
		ItemVaultLogger.error("InventorySave", "from_dict: missing 'inventory' object.")
		return null
	var payload: Dictionary = d.get("inventory")
	var loaded := Inventory.from_dict(payload, p_db)
	if loaded == null:
		return null
	var expected_containers: int = (payload.get("containers", []) as Array).size()
	if loaded.containers().size() != expected_containers:
		ItemVaultLogger.error(
			"InventorySave",
			"from_dict: save declares %d container(s) but only %d could be restored; refusing to load a partial inventory."
			% [expected_containers, loaded.containers().size()],
		)
		return null
	return loaded

## Migrate an older save through its registered migrator, then load the result.
## Null when no migrator is registered for the version, or the migrator did not
## produce the current schema version.
static func _migrate(d: Dictionary, p_save_version: int, p_db: ItemDatabase) -> Inventory:
	if not _migrations.has(p_save_version):
		ItemVaultLogger.error("InventorySave", "from_dict: save version %d is older than current schema version %d and no migration is registered." % [p_save_version, SCHEMA_VERSION])
		return null
	var migrator: Callable = _migrations[p_save_version]
	var migrated: Dictionary = migrator.call(d)
	if migrated.get("version", 0) != SCHEMA_VERSION:
		ItemVaultLogger.error("InventorySave", "from_dict: migration from version %d did not produce version %d." % [p_save_version, SCHEMA_VERSION])
		return null
	return from_dict(migrated, p_db)
