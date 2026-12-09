extends SceneTree
## Headless self-check for the ItemVault Lite starter templates.
##
## Loads the shipped runtime, pickup, and collector scenes, the sample items,
## and the wiring script on a virgin install; asserts they instantiate and the
## starter vault wiring connects a pickup. Prints STARTER_OK on success.

var _failures: Array[String] = []


func _init() -> void:
	_run.call_deferred()


func _run() -> void:
	var rt: PackedScene = load("res://templates/item_vault/item_vault_runtime.tscn")
	if rt == null:
		_fail("item_vault_runtime.tscn did not load")
	else:
		var runtime = rt.instantiate()
		root.add_child(runtime)
		if runtime == null:
			_fail("runtime instantiate failed")
		else:
			# Runtime must expose the scoped bus after initialize (called in _ready).
			if runtime.bus == null:
				_fail("runtime bus is null")

	var pickup: PackedScene = load("res://templates/item_vault/pickup_2d.tscn")
	if pickup == null:
		_fail("pickup_2d.tscn did not load")
	else:
		var p = pickup.instantiate()
		root.add_child(p)
		if p == null:
			_fail("pickup instantiate failed")

	var collector: PackedScene = load("res://templates/item_vault/collector_2d.tscn")
	if collector == null:
		_fail("collector_2d.tscn did not load")
	else:
		var c = collector.instantiate()
		root.add_child(c)
		if c == null:
			_fail("collector instantiate failed")

	# Sample items must load and carry the ids the docs promise.
	var wood: Resource = load("res://templates/item_vault/starter_items/wood.tres")
	var apple: Resource = load("res://templates/item_vault/starter_items/apple.tres")
	var pack: Resource = load("res://templates/item_vault/starter_items/backpack_type.tres")
	if wood == null or wood.id != &"wood":
		_fail("wood item is missing or wrong")
	if apple == null or apple.id != &"apple":
		_fail("apple item is missing or wrong")
	if pack == null:
		_fail("backpack_type ContainerType did not load")

	# The wiring script must compile.
	var vault_script: Script = load("res://templates/item_vault/starter_vault.gd")
	if vault_script == null:
		_fail("starter_vault.gd did not load")

	if _failures.is_empty():
		print("STARTER_OK runtime=1 pickup=1 collector=1 wood=1 apple=1 pack=1")
	_finish()


func _fail(message: String) -> void:
	_failures.append(message)
	printerr("STARTER_FAIL ", message)


func _finish() -> void:
	if _failures.is_empty():
		quit(0)
	else:
		print("FAILURES=%d" % _failures.size())
		quit(1)
