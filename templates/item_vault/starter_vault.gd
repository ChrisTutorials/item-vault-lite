extends Node
## Starter wiring for the ItemVault Lite template. Attach this behaviour to
## the scene that owns your item flow, or copy the _ready() body into your own
## script. The 2D demo at demo/lite/ shows the same steps with a full arena.

## Container shape, assigned in the inspector (starter_items/backpack_type.tres).
@export var container_type: ContainerType
## Item definitions, assigned in the inspector (starter_items/*.tres).
@export var item_definitions: Array[ItemDefinition] = []

@onready var runtime: ItemVaultRuntime = $ItemVaultRuntime

var container: ItemContainer
var inventory: Inventory


func _ready() -> void:
	var database := ItemDatabase.new()
	for definition in item_definitions:
		database.register(definition)

	container = ItemContainer.new(container_type)
	container.add(ItemStack.new(database.get_def(&"wood"), 3))

	inventory = Inventory.new(&"player", "Player", runtime.bus)
	inventory.set_database(database)
	inventory.add_container(container)

	runtime.database = database
	runtime.set_inventory_target(inventory)
	runtime.connect_pickup($Collector2D)
