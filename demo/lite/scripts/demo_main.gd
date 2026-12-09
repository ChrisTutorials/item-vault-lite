extends Node2D
## Demo behaviour only. The scene (main.tscn) is authored: map, props, pickups,
## token, and inventory panel are nodes you can inspect and edit in the editor.
## This script wires the vault to those nodes, moves the token, and refreshes the
## panel when an item is collected.

## Four stacks the vault starts with. Change these numbers to change the demo
## starting state; the slot grid in main.tscn still has eight slots.
const STARTING_STACKS := [
	[&"wood", 3],
	[&"stone", 2],
	[&"apple", 2],
	[&"gem", 1],
]

const TOKEN_SPEED := 480.0

## Authored resources from main.tscn.
@export var container_type: ContainerType
@export var item_definitions: Array[ItemDefinition] = []
## Rectangle the token may walk inside (the authored map's grass area).
@export var walk_area: Rect2 = Rect2(76, 180, 1200, 720)

@onready var runtime: ItemVaultRuntime = $VaultRuntime
@onready var token: Node2D = $Map/Token
@onready var collector: PickupsCollector2D = $Map/Token/Collector
@onready var panel = $UI/UIRoot/InventoryPanel

var container: ItemContainer
var inventory: Inventory
var database: ItemDatabase


func _ready() -> void:
	# One database, built from the ItemDefinition resources assigned in the scene.
	database = ItemDatabase.new()
	for definition in item_definitions:
		database.register(definition)

	# One eight-slot container, seeded with the starting stacks.
	container = ItemContainer.new(container_type)
	for entry in STARTING_STACKS:
		container.add(ItemStack.new(database.get_def(entry[0]), entry[1]))

	inventory = Inventory.new(&"player", "Player", runtime.bus)
	inventory.set_database(database)
	inventory.add_container(container)

	# Route pickups into the inventory and refresh the panel when that happens.
	runtime.database = database
	runtime.set_inventory_target(inventory)
	runtime.connect_pickup(collector)
	runtime.bus.item_added.connect(_on_item_added)
	panel.show_container(container)


func _process(delta: float) -> void:
	var direction := Vector2.ZERO
	if Input.is_physical_key_pressed(KEY_A) or Input.is_physical_key_pressed(KEY_LEFT):
		direction.x -= 1.0
	if Input.is_physical_key_pressed(KEY_D) or Input.is_physical_key_pressed(KEY_RIGHT):
		direction.x += 1.0
	if Input.is_physical_key_pressed(KEY_W) or Input.is_physical_key_pressed(KEY_UP):
		direction.y -= 1.0
	if Input.is_physical_key_pressed(KEY_S) or Input.is_physical_key_pressed(KEY_DOWN):
		direction.y += 1.0
	if direction == Vector2.ZERO:
		return
	token.position += direction.normalized() * TOKEN_SPEED * delta
	token.position = token.position.clamp(walk_area.position, walk_area.end)


func _unhandled_input(event: InputEvent) -> void:
	# Clicking a pickup collects it without walking there.
	if not (event is InputEventMouseButton):
		return
	var click := event as InputEventMouseButton
	if click.button_index != MOUSE_BUTTON_LEFT or not click.pressed:
		return
	for child in $Map.get_children():
		if child is Pickup2D and child.global_position.distance_to(click.position) < 48.0:
			collector.try_pick_up(child)
			return


func _on_item_added(_item_id: StringName, _quantity: int, _container_id: StringName) -> void:
	panel.show_container(container)