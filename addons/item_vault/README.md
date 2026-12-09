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

## The 2D demo

The package includes a runnable 2D demo at `demo/lite/`: a small CC0 village map,
six pickups, a token you move with WASD or the arrow keys (clicking a pickup also
collects it), and a 4x2 vault panel that opens with four stacks and fills with
icons and stack counts.
Collecting routes through `Pickup2D` → `PickupsCollector2D` →
`ItemVaultRuntime` → `InventoryPickupBridge` into one 8-slot `ItemContainer`.

Install and enable the plugin, then open `demo/lite/main.tscn` and press F6. It
needs no autoloads, custom input actions, or project settings. A headless
self-check ships with it:

```
godot --headless --path <your-project> --script demo/lite/smoke.gd
```

`demo/lite/QUICKSTART.md` builds the same flow from an empty scene: the nodes to
add, the two resources to create, and the wiring script.

## Starter UI theme

Lite includes a self-contained UI theme at
`addons/item_vault/theme/item_vault_lite_theme.tres` (no fonts or external
assets). It styles the demo's arena, token, pickup bases, inventory panel,
slots, labels, and hint. Assign it to a `Control` to reuse it in your own UI, or
copy its `StyleBoxFlat` variations as a starting point; the demo scene points at
this same file.

## Quick start

Copy `templates/item_vault/` into your project root, then: instance
`item_vault_runtime.tscn`, attach `starter_vault.gd` to the scene root,
instance `collector_2d.tscn` under your player, instance `pickup_2d.tscn`,
and assign `starter_items/backpack_type.tres` to `container_type` plus the
`.tres` files in `starter_items/` to `item_definitions`. Run the scene and
touching the pickup collects it. The full walkthrough is
`demo/lite/QUICKSTART.md` (§2), and `templates/item_vault/smoke.gd` prints
`STARTER_OK` when the starter assembly loads and connects:

```
godot --headless --path <your-project> --script templates/item_vault/smoke.gd
```

## What the full edition adds

| Lite | Full | Why upgrade |
|---|---|---|
| `Pickup2D` / `PickupsCollector2D` (2D pickups) | `Pickup3D` / `PickupsCollector3D` | 3D games need a 3D pickup route |
| Drop tables | `SceneSpawner2D` / `SceneSpawner3D` generic spawners | Spawn drop scenes at points, along shape edges, or with launch forces |
| `Inventory` with containers | Crafting (recipes, persistence) | Turn items into other items with saveable crafting |
| `Wallet` currency | `ShopPricePolicy` | Buy / sell prices and shop transactions |

Install the full edition over the top of the same `addons/item_vault/`
folder — no path or script changes, and the demo keeps running.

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