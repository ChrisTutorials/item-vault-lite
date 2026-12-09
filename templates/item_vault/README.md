# ItemVault Lite starter templates

No-premium starting points for a fresh project. Copy this folder's contents into
your project root and instance the scenes; nothing here uses premium modules.

## Contents

- `item_vault_runtime.tscn` — one `ItemVaultRuntime` node (scoped bus, database,
  and pickup bridge). Instance it in the scene that owns your item flow.
- `pickup_2d.tscn` — one `Pickup2D` whose `PickupContents` already grants
  `starter_items/wood.tres`. Change the `contents` resource to grant other items.
- `collector_2d.tscn` — one `PickupsCollector2D` trigger. Place it under your
  player or token so touching a pickup collects it.
- `starter_items/` — sample `ItemDefinition` resources (`wood`, `apple`) and one
  8-slot `ContainerType` (`backpack_type`). Edit or replace freely.
- `starter_icons/` — the icons referenced by the sample items. Do not delete
  these without updating the `.tres` files, or the items lose their icons.
- `starter_vault.gd` — the wiring script. Attach it to the scene that owns the
  item flow and assign `container_type` and `item_definitions` in the inspector,
  or copy its `_ready()` body into your own script.

## Minimal scene

```
Main (Node2D, script: starter_vault.gd)
├── ItemVaultRuntime (instance of item_vault_runtime.tscn)
├── Player (CharacterBody2D)
│   └── Collector2D (instance of collector_2d.tscn)
└── Pickups (Node2D)
    └── Pickup2D (instance of pickup_2d.tscn)
```

Assign `container_type` to `starter_items/backpack_type.tres` and
`item_definitions` to the `.tres` files in `starter_items/`, then run the scene.

ItemVault does not install a global autoload: `set_inventory_target` tells the
pickup bridge where collected stacks go, and `connect_pickup` forwards the
collector's `picked_up` signal onto the scoped bus.

The full guided walkthrough is `addons/item_vault/guides/getting-started.md` in
the full edition. The runnable reference implementation is `demo/lite/` in the
Lite package (see `demo/lite/QUICKSTART.md`).
