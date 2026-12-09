# Item Vault Lite: get configured in five minutes

Lite gives you one item model: `ItemDefinition` resources that pickups, drops,
containers, and saves all refer to by a stable id. Open `demo/lite/main.tscn` to
see that model wired into a scene you can read and edit node by node.

## 1. Install and enable

1. Copy `addons/item_vault/` from the zip into your project.
2. Open Project → Project Settings → Plugins and tick **ItemVault**.
3. Add one **ItemVaultRuntime** node to the scene that uses the vault. It is a
   scene node, not an autoload; each scene may have its own.

No input actions or other project settings are required.

## 2. Fast path: from empty scene to collecting pickups

The starter templates ship with the package under `templates/item_vault/`.
Copy that folder into your project root, then in a new scene:

1. Instance `templates/item_vault/item_vault_runtime.tscn` and attach
   `templates/item_vault/starter_vault.gd` to the scene root.
2. Instance `templates/item_vault/collector_2d.tscn` under your player node.
3. Instance `templates/item_vault/pickup_2d.tscn` where you want an item to
   appear. It already grants `starter_items/wood.tres`; change its `contents`
   resource to grant other items.
4. On the scene root, assign `starter_items/backpack_type.tres` to
   `container_type` and the `.tres` files in `starter_items/` to
   `item_definitions`.
5. Run the scene. Touching the pickup collects it into the starter vault.

Headless check:

```
godot --headless --path <your-project> --script templates/item_vault/smoke.gd
```

It prints `STARTER_OK` when the runtime, pickup, collector, sample items, and
wiring script all load and connect.

## 3. Read the demo scene

Open `demo/lite/main.tscn`. The node tree is the demo; the scripts only make it
move. In the Scene dock you will find:

```
LiteDemo (Node2D)                     scripts/demo_main.gd
├── Background (CanvasLayer) → Backdrop (ColorRect)
├── Arena (Panel)                     framed border (Theme: Arena)
├── Floor (Panel)                     muted arena floor (Theme: ArenaFloor)
├── PathHorizontal / PathVertical (Panels, Theme: ArenaPath)
├── Map (Node2D, Y Sort)
│   ├── PickupIron / PickupGold / PickupPotion / PickupCoin / PickupWood / PickupStone
│   │   └── Base (Panel, Theme: PickupBase) + Icon (TextureRect) + CollisionShape2D
│   └── Token (Node2D) → Shadow, Body (Panels), Collector (PickupsCollector2D)
├── VaultRuntime (ItemVaultRuntime)
└── UI (CanvasLayer) → UIRoot (Control, theme: addons/item_vault/theme/item_vault_lite_theme.tres)
    ├── InventoryPanel (PanelContainer) → Margin → VBox → Title + Grid
    │   └── Slot0 … Slot7 (Panels) → Icon (TextureRect) + Count (Label)
    └── Hint (Label)
```

Worth opening in the inspector:

- **Pickup** nodes: `contents` is a `PickupContents` resource with `item` and
  `quantity`. The item is one of the `ItemDefinition` resources in `items/`;
  `Base` and `Icon` are ordinary child nodes you can restyle or move.
- **Arena / Floor / Path / Token / PickupBase**: every colour, border, corner
  radius, and the token's soft shadow is a `StyleBoxFlat` in `addons/item_vault/theme/item_vault_lite_theme.tres`.
  Select a node and switch its `theme_type_variation` to see how one theme
  serves all of them.
- **UI/UIRoot**: `theme` is `addons/item_vault/theme/item_vault_lite_theme.tres`; the slot size, label colours, and
  padding come from that theme, not from per-node overrides.
- **VaultRuntime** and the panel are ordinary nodes you can rename, move, or
  reuse in your own scene.

## 4. Read the script

`scripts/demo_main.gd` is behaviour only:

```gdscript
@export var container_type: ContainerType      # items/backpack_type.tres
@export var item_definitions: Array[ItemDefinition] = []   # items/*.tres

func _ready() -> void:
	var database := ItemDatabase.new()
	for definition in item_definitions:
		database.register(definition)

	container = ItemContainer.new(container_type)   # the 8 slots
	for entry in STARTING_STACKS:
		container.add(ItemStack.new(database.get_def(entry[0]), entry[1]))

	inventory = Inventory.new(&"player", "Player", runtime.bus)
	inventory.set_database(database)
	inventory.add_container(container)

	runtime.database = database
	runtime.set_inventory_target(inventory)
	runtime.connect_pickup($Map/Token/Collector)
	runtime.bus.item_added.connect(_on_item_added)
```

- `item_definitions` is assigned in the scene, so the definitions stay visible
  and editable in the inspector.
- `ItemContainer.new(container_type)` creates the storage the eight authored
  Slot panels display; `STARTING_STACKS` seeds it.
- `set_inventory_target(inventory)` tells the pickup bridge where `add(stack)`
  goes. `connect_pickup(...)` forwards the collector's `picked_up` signal onto
  the scoped bus. No autoload and no manual signal wiring.
- `_on_item_added` calls `panel.show_container(container)`; the panel script
  copies each stack's icon and count into the authored Slot nodes.

That is the whole integration: authored nodes, one database, one container, one
inventory target, one pickup connection.

## 5. Run it

Open `demo/lite/main.tscn` and press F6. Move with WASD or the arrow keys; the
vault opens with four stacks and fills the other four slots as you touch
pickups. Clicking a pickup also collects it. Wood is split across two pickups
but stacks into one slot: identity and stacking are the vault's job, not your
UI's.

Headless check, from the project root:

```
godot --headless --path . --script demo/lite/smoke.gd
```

It prints `DEMO_OK pickups=6 slots_filled=8` followed by the final stack counts.

## 6. When you outgrow Lite

| Lite | Full | Why upgrade |
|---|---|---|
| `Pickup2D` / `PickupsCollector2D` (2D pickups) | `Pickup3D` / `PickupsCollector3D` | 3D games need a 3D pickup route |
| Drop tables | `SceneSpawner2D` / `SceneSpawner3D` generic spawners | Spawn drop scenes at points, along shape edges, or with launch forces |
| `Inventory` with containers | Crafting (recipes, persistence) | Turn items into other items with saveable crafting |
| `Wallet` currency | `ShopPricePolicy` | Buy / sell prices and shop transactions |

The full edition installs over the top of the same `addons/item_vault/`
folder: no path or script changes, and the demo keeps running. It also adds
the full demo scenes and guides.
