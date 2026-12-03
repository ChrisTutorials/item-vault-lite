class_name ItemDatabase
extends RefCounted

## Owns registered ItemDefinition resources and resolves stable ids.

## Folders (relative to res://) to scan for ItemDefinition .tres/.res files.
## Configure from ItemVaultRuntime or a game-owned composition root.
var definition_dirs: Array[String] = []

## JSON catalog files with shape: { "version": 1, "items": [...] }.
## Games with large catalogs can opt into data files without replacing .tres scans.
var definition_json_files: Array[String] = []

## id -> ItemDefinition lookup table.
var _by_id: Dictionary = {}


func reload() -> void:
	_by_id.clear()
	for dir_path in definition_dirs:
		_scan_dir(dir_path)
	for json_path in definition_json_files:
		load_json_file(json_path)


## True when a definition is registered. Does not warn on unknown ids.
func has(id: StringName) -> bool:
	return _by_id.has(id)


## Look up a definition by its stable id. Returns null with a warning when missing.
func get_def(id: StringName) -> ItemDefinition:
	if has(id):
		return _by_id[id]
	ItemVaultLogger.warn("ItemDatabase", "ItemDatabase.get_def: no definition found for id '%s'" % id)
	return null


## Return all registered definitions, unsorted.
func all() -> Array[ItemDefinition]:
	var result: Array[ItemDefinition] = []
	for def in _by_id.values():
		result.append(def)
	return result


## Register a single definition. Useful for tests and procedural items.
func register(def: ItemDefinition) -> void:
	if def == null or not def.is_valid():
		ItemVaultLogger.warn("ItemDatabase", "ItemDatabase.register: null or invalid definition skipped.")
		return
	if _by_id.has(def.id):
		ItemVaultLogger.warn("ItemDatabase", "ItemDatabase.register: duplicate id '%s' replaced." % def.id)
	_by_id[def.id] = def


## Load and register item definitions from a JSON catalog file.
## Returns the number of valid definitions registered.
func load_json_file(path: String) -> int:
	var items := _read_catalog_items(path)
	var registered := 0
	for index in items.size():
		if _register_json_item(items[index], path, index):
			registered += 1
	return registered

## Parse a JSON catalog file, returning its "items" array, empty when the file
## is missing or malformed, so the caller registers nothing. Each failure is
## logged here.
func _read_catalog_items(path: String) -> Array:
	if not FileAccess.file_exists(path):
		ItemVaultLogger.warn("ItemDatabase", "ItemDatabase.load_json_file: file not found '%s'." % path)
		return []

	var parsed := JSON.parse_string(FileAccess.get_file_as_string(path))
	if not parsed is Dictionary:
		ItemVaultLogger.warn("ItemDatabase", "ItemDatabase.load_json_file: root must be a dictionary '%s'." % path)
		return []

	var items: Variant = parsed.get("items", [])
	if not items is Array:
		ItemVaultLogger.warn("ItemDatabase", "ItemDatabase.load_json_file: 'items' must be an array '%s'." % path)
		return []
	return items

## Register one catalog row. Returns false (already logged) when the row is not
## a dictionary or its definition is invalid.
func _register_json_item(p_row: Variant, path: String, index: int) -> bool:
	if not p_row is Dictionary:
		ItemVaultLogger.warn("ItemDatabase", "ItemDatabase.load_json_file: item %d is not a dictionary." % index)
		return false

	var def := _definition_from_json(p_row, path, index)
	if def == null:
		return false

	register(def)
	return true


func _definition_from_json(row: Dictionary, path: String, index: int) -> ItemDefinition:
	var raw_id := String(row.get("id", "")).strip_edges()
	if raw_id.is_empty():
		ItemVaultLogger.warn("ItemDatabase", "ItemDatabase.load_json_file: item %d in '%s' missing id." % [index, path])
		return null

	var def := ItemDefinition.new()
	def.id = StringName(raw_id)
	def.display_name = String(row.get("display_name", raw_id))
	def.category = StringName(String(row.get("category", "misc")))
	def.max_stack = int(row.get("max_stack", def.max_stack))
	def.weight = float(row.get("weight", def.weight))

	var tags := row.get("tags", [])
	if tags is Array:
		for tag in tags:
			var tag_name := String(tag).strip_edges()
			if not tag_name.is_empty():
				def.tags.append(StringName(tag_name))

	_assign_optional_resource(def, row, "icon", Texture2D, path, index)
	_assign_optional_resource(def, row, "world_scene", PackedScene, path, index)

	if not def.is_valid():
		ItemVaultLogger.warn("ItemDatabase", "ItemDatabase.load_json_file: item %d id '%s' is invalid." % [index, raw_id])
		return null
	return def


func _assign_optional_resource(
	def: ItemDefinition,
	row: Dictionary,
	key: String,
	expected_type: Variant,
	path: String,
	index: int
) -> void:
	var resource_path := String(row.get(key, "")).strip_edges()
	if resource_path.is_empty():
		return

	var resource := load(resource_path)
	if resource == null:
		ItemVaultLogger.warn("ItemDatabase", "ItemDatabase.load_json_file: item %d '%s' failed to load '%s'." % [index, key, resource_path])
		return

	if not is_instance_of(resource, expected_type):
		ItemVaultLogger.warn("ItemDatabase", "ItemDatabase.load_json_file: item %d '%s' has wrong resource type in '%s'." % [index, key, path])
		return

	if key == "icon":
		def.icon = resource
	elif key == "world_scene":
		def.world_scene = resource


## Recursively scan files for ItemDefinitions.
func _scan_dir(dir_path: String) -> void:
	var dir := DirAccess.open(dir_path)
	if dir == null:
		# Directory may not exist yet before definitions are authored.
		return

	dir.list_dir_begin()
	var file_name := dir.get_next()
	while file_name != "":
		var full_path := dir_path.path_join(file_name)
		if dir.current_is_dir():
			_scan_dir(full_path)
		elif file_name.ends_with(".tres") or file_name.ends_with(".res"):
			var res := load(full_path)
			if res is ItemDefinition:
				register(res)
		file_name = dir.get_next()
	dir.list_dir_end()
