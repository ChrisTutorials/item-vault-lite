extends SceneTree
## Headless self-check for the Item Vault Lite demo.
##
## Walks the token over every pickup, then asserts that the pickups reached the
## authored container and that the authored 4x2 slot grid shows the same counts.
## Prints DEMO_OK on success; exits non-zero on the first failed expectation.
##
##     godot --headless --path <project> --script demo/lite/smoke.gd

var _failures: Array[String] = []


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	var base: String = (get_script() as Script).resource_path.get_base_dir()
	var packed := load(base + "/main.tscn") as PackedScene
	if packed == null:
		_fail("main.tscn did not load")
		_finish()
		return
	root.size = Vector2i(1920, 1080)
	var demo = packed.instantiate()
	root.add_child(demo)
	# Pickups arm after Pickup2D.pickup_delay (0.25 s).
	await create_timer(0.5).timeout

	var pickups: Array = []
	for child in demo.get_node("Map").get_children():
		if child is Pickup2D:
			pickups.append(child)
	if pickups.size() != 6:
		_fail("expected 6 authored pickups, found %d" % pickups.size())

	# Expected totals: the seeded stacks plus every authored pickup payload.
	var expected := {}
	for entry: Array in demo.STARTING_STACKS:
		expected[entry[0]] = int(expected.get(entry[0], 0)) + int(entry[1])
	for pickup in pickups:
		var item_id: StringName = pickup.contents.item.id
		expected[item_id] = int(expected.get(item_id, 0)) + pickup.contents.quantity

	var token: Node2D = demo.get_node("Map/Token")
	for pickup in pickups:
		if not is_instance_valid(pickup):
			_fail("pickup vanished before collection")
			continue
		token.global_position = pickup.global_position
		for _frame in 30:
			await physics_frame
			if not is_instance_valid(pickup):
				break
		if is_instance_valid(pickup):
			_fail("token did not collect %s" % pickup.name)

	for item_id: StringName in expected.keys():
		var got: int = demo.container.count(item_id)
		if got != int(expected[item_id]):
			_fail("count mismatch for %s: expected %d, got %d" % [item_id, expected[item_id], got])

	# The authored panel must show what the container holds.
	var grid: Node = demo.get_node("UI/UIRoot/InventoryPanel/Margin/VBox/Grid")
	var filled := 0
	for index in 8:
		var stack: ItemStack = demo.container.slot_at(index).stack
		var count_label: Label = grid.get_node("Slot%d/Count" % index)
		if stack == null:
			if count_label.text != "":
				_fail("empty slot %d still shows a count" % index)
			continue
		filled += 1
		if count_label.text != str(stack.quantity):
			_fail("slot %d shows %s, container has %d" % [index, count_label.text, stack.quantity])
	if filled != expected.size():
		_fail("expected %d filled slots, got %d" % [expected.size(), filled])

	if _failures.is_empty():
		var summary := ""
		for item_id: StringName in expected.keys():
			summary += "%s=%d " % [item_id, demo.container.count(item_id)]
		print("DEMO_OK pickups=%d slots_filled=%d %s"
			% [pickups.size(), filled, summary.strip_edges()])
	_finish()


func _fail(message: String) -> void:
	_failures.append(message)
	printerr("DEMO_FAIL ", message)


func _finish() -> void:
	if _failures.is_empty():
		quit(0)
	else:
		print("FAILURES=%d" % _failures.size())
		quit(1)