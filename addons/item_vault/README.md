# Item Vault Lite for Godot 4

**Free inventory core**: item definitions, containers with stacking and weight
limits, drop tables, 2D pickups, a currency wallet, and versioned JSON saves.

Item Vault Lite is the free edition of Item Vault. It is the same maintained
addon with the paid modules removed, so a project that outgrows Lite can install
the full edition in the same `addons/item_vault/` folder without changing a path
or a script.

Documentation: https://christutorials.com/docs/item-vault/
Full edition: https://christutorials.com/plugins/item-vault/

## What is included

- `ItemDefinition`, `ItemStack`, and `ItemDatabase` — one stable item identity
- `Inventory` with containers, stacking, overflow, and weight caps
- Drop tables that reference item definitions
- The 2D pickup route: `Pickup2D`, `PickupsCollector2D`, and signal routing
  through `ItemVaultRuntime`
- `Wallet` currency
- JSON save and load with a versioned schema

## What the full edition adds

- Crafting with recipes, multi-stage crafting, and crafting persistence
- The generic scene spawner: `SceneSpawner2D`, `SceneSpawner3D`, and the
  point, shape-edge, launch-force, and move-on-spawn variants
- The 3D pickup route: `Pickup3D` and `PickupsCollector3D`
- Shop pricing (`ShopPricePolicy`)

## Spawning in Lite

Drop tables and `RandomDrops` take any `Node` that exposes `spawn(scene)` as
their `scene_spawner`. Lite does not ship a spawner, so you supply one — a
`Node2D` with a `spawn(scene: PackedScene) -> Node` method is enough — or place
pickups in the scene yourself with a `PickupContents` resource.

## Install

1. Copy `addons/item_vault/` into your project.
2. Enable **ItemVault** in Project → Project Settings → Plugins.
3. Add an `ItemVaultRuntime` node to the scenes that need it, and give it an
   `ItemDatabase`.

No autoloads are installed.

## Minimum Godot version

Godot 4.5 or newer.

## License

Chris' Tutorials Plugin Asset License v2, shipped as `LICENSE.md` next to this
file. It permits commercial and non-commercial use in games, modification for
your own project, and shipping the plugin as part of an exported game. It does
not permit redistributing the source as a standalone package.