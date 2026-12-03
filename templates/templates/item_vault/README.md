# ItemVault Runtime Template

Copy `item_vault_runtime.tscn` into your project and instance it from the scene
that owns your item flow. It creates a scoped `ItemVaultBus`, `ItemDatabase`,
and `InventoryPickupBridge`; ItemVault does not install a global autoload.

```gdscript
@onready var item_vault: ItemVaultRuntime = $ItemVaultRuntime

func _ready() -> void:
    var inventory := Inventory.new(&"player", "Player")
    item_vault.set_inventory_target(inventory)
    item_vault.initialize()
    item_vault.connect_pickup($PickupsCollector2D)
```

Set `database_dirs` / `auto_reload_database` in the inspector when your item
definitions are authored as `.tres` files. For the complete setup, read
`addons/item_vault/guides/getting-started.md` after installing `plugin.zip`.
