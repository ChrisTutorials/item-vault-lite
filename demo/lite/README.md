# Item Vault Lite 2D demo

A framed arena built from Godot primitives, a token you can walk with the
keyboard (or click a pickup), and one 4x2 vault panel. The vault opens with four
stacks already collected; six pickups wait on the arena floor. Collecting routes
through the plugin's real pickup path and stacks into the container: wood 5,
stone 3, apple 2, gem 1, iron 4, gold 2, potion 1, coin 5.

This demo is included in the Lite package at `demo/lite/`. It is not a separate
download and it has no `project.godot` of its own.

## Run it

1. Install `addons/item_vault/` and enable **ItemVault** in
   Project → Project Settings → Plugins.
2. Open `demo/lite/main.tscn` and press F6 (run current scene).

For a guided tour of the authored scene and the wiring script, read
[`QUICKSTART.md`](QUICKSTART.md).

Everything visible is authored in `main.tscn`: the arena and its floor, the
token and its shadow, the pickup bases and icons, and every inventory slot. All
styling lives in `addons/item_vault/theme/item_vault_lite_theme.tres`. The scripts only move the token, route
pickups, and copy stack icons/counts into the panel. No autoloads, custom
`InputMap`, or project settings are required; movement reads WASD / arrow keys
directly, and clicking a pickup collects it.

Headless self-check:

```
godot --headless --path <your-project> --script demo/lite/smoke.gd
```

It walks the token over every pickup, then asserts that the pickups reached the
container and that all eight authored slots show the seeded stacks plus the
arena pickups. It prints `DEMO_OK` on success.

## Lite features it uses

- `ItemDatabase`, `ItemDefinition`, `ItemStack` — item identity and stacking
- `ContainerType` with 8 slots, `ItemContainer` — the 4x2 panel's storage
- `Inventory` — the pickup target the bridge adds into
- `ItemVaultRuntime` and `InventoryPickupBridge` — pickup routing without autoloads
- `Pickup2D`, `PickupsCollector2D`, `PickupContents` — the 2D collection path
- `ItemVaultBus` item events — the panel updates from committed adds, not polling

## What the full edition adds

The full edition installs into the same `addons/item_vault/` folder, so this
demo keeps running unchanged. It adds the 3D pickup route (`Pickup3D`,
`PickupsCollector3D`), the generic scene spawners (`SceneSpawner2D`,
`SceneSpawner3D`, and the point/edge/launch/move variants), crafting with
recipes and persistence, and shop pricing (`ShopPricePolicy`).

## Assets

The eight item icons come from the Ninja Adventure Asset Pack, CC0 1.0; the
licence ships as `assets/LICENSE.txt` and the source entries are listed in
`assets/PROVENANCE.md`. Everything else is Godot primitives styled by the
theme. No AI-generated art is used.
