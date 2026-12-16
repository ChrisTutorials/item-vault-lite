# Item Vault Lite — Godot 4 Inventory, Loot & Save System

**Free Lite edition of [Item Vault](https://christutorials.com/plugins/item-vault/?utm_source=github&utm_medium=readme) (v1.2.1) for Godot 4.5–4.8 (verified on Godot 4.8) — 2D & 3D, pure GDScript source.**

Define an item once as a Godot `Resource` (`ItemDefinition`), then use that same item across inventories, stacks, pickups, weighted drop tables, crafting, shops, and versioned JSON save files — all in 100% readable pure GDScript source with zero C# or GDExtension dependencies.

<p align="center">
  <img src="https://img.itch.zone/aW1hZ2UvMjI1NDU5MC8yOTk1MjE3NS5naWY=/original/XXBcOY.gif" alt="Item Vault for Godot 4: character picking up dropped items into an inventory panel" width="760">
</p>

<p align="center">
  <a href="https://christutorials.com/docs/item-vault/"><strong>Public Guides &amp; API Docs</strong></a> &nbsp;&middot;&nbsp;
  <a href="https://chris-tutorials.itch.io/item-vault-godot#game_drop"><strong>Play Free Browser Demo</strong></a> &nbsp;&middot;&nbsp;
  <a href="https://chris-tutorials.itch.io/item-vault-godot"><strong>Full Edition on itch.io</strong></a> &nbsp;&middot;&nbsp;
  <a href="https://www.patreon.com/christutorials"><strong>Patreon Creator Pro</strong></a>
</p>

---

## What Item Vault Does

- **One shared item model (`ItemDefinition`):** Author items once as Godot `Resource` assets (name, icon, max stack size, tags, categories, custom metadata) and reuse them across every system.
- **Inventories & stack operations (`Inventory`):** Add, remove, split, merge, transfer, sort, and filter item stacks with capacity/weight rules and rollback-safe transfers.
- **Safe pickups & world drops (`InventoryPickupBridge`):** Pick up 2D or 3D world items with automatic stacking — overflow items stay safely in the world instead of vanishing when the inventory is full.
- **Weighted loot & drop tables (`DropTable`):** Author weighted loot pools with guaranteed rolls, min/max quantities, and container population.
- **Versioned JSON saves (`InventorySave`):** Serialize and restore inventories, stacks, and per-item state cleanly across game sessions.
- **Battle-tested pure GDScript source:** 100% readable GDScript source, zero C# or GDExtension binaries, verified on Godot 4.5–4.8 (including Godot 4.8), and backed by 400+ automated tests in the main repo.

---

## Free Lite vs. Full Paid Edition

This repository is an automated one-way release mirror of the verified **Free Lite** build (**v1.2.1**) from the main plugin repository.

| Feature | Free Lite (this repo) | Full Paid Edition (itch.io) |
|---|---|---|
| Core pure GDScript runtime (`addons/item_vault/`) | Included | Included |
| `ItemDefinition`, `Inventory`, stacks, transfers, `DropTable`, `InventorySave` | Included | Included |
| Public guides & full API reference ([christutorials.com/docs/item-vault/](https://christutorials.com/docs/item-vault/)) | Included | Included |
| 9 editable UI & gameplay demo scenes (drag-and-drop grid `DemoDragSlot`, NPC shop buy/sell/buyback UI, crafting bench UI, 2D/3D chests & pickups, durability/fuel/charges) | — | **Included** |
| Production UI templates ready to copy & restyle | Minimal starter | **Full suite** |
| Royalty-free commercial game license | Included | Included |

---

## When to Use Item Vault vs. DIY Resource / Dictionary Inventories

| Scenario | DIY `Dictionary` / `Resource` Array | Item Vault (v1.2.1) |
|---|---|---|
| Tiny game jam with 3–5 fixed items, no stacking, and no save system | Usually faster to write inline | Overkill unless you plan to expand |
| Stack splitting, merging, capacity/weight limits, and rollback-safe transfers | Easy to introduce duplication or lost-item bugs | Built-in, atomic operations backed by 400+ automated tests |
| 2D & 3D world pickups with overflow handling | Requires custom pickup/remainder logic per scene | `InventoryPickupBridge` leaves overflow safely in the world |
| Weighted loot tables, shops, crafting, or per-item durability/charges | Each system needs separate glue code and data formats | Shared `ItemDefinition` resource works across every system |
| Long-lived projects needing versioned JSON saves | Manual schema migration and serialization code | Built-in `InventorySave` with versioned JSON serialization |

**Choose Item Vault** when your Godot 4.5–4.8 game needs reliable stacking, world drops, loot tables, crafting, shops, or save/load persistence without spending weeks debugging inventory edge cases. **Choose a DIY `Dictionary`** only for minimal prototypes with a handful of non-stacking items and no save files.

---

## Quick Start

1. Download the latest zip from **[Releases](https://github.com/ChrisTutorials/item-vault-lite/releases)** (or copy `addons/item_vault/` from this repo) into your Godot 4.5–4.8 project's `addons/` folder.
2. Enable **Item Vault** in **Project → Project Settings → Plugins**.
3. Follow the step-by-step setup guides and class reference at **[christutorials.com/docs/item-vault/](https://christutorials.com/docs/item-vault/)**.

---

## FAQ

**Does Item Vault work for both 2D and 3D pickups?**
Yes. `InventoryPickupBridge` supports both 2D and 3D world pickups with automatic stack merging. If an inventory is full or partially full, leftover overflow items remain safely in the world instead of disappearing.

**Does it support crafting, NPC shops, and weighted loot tables?**
Yes. All systems share the same `ItemDefinition` Godot `Resource`. Weighted loot and container rolls (`DropTable`) are included in the core runtime, and the Full Edition adds ready-to-customize crafting bench UI, NPC shop buy/sell/buyback UI, and per-item state examples (durability, fuel, charges).

**What is included in the 9 editable UI demo scenes, and how does JSON save/load work?**
The Full Edition includes 9 editable UI and gameplay demo scenes—covering drag-and-drop inventory grids (`DemoDragSlot`), NPC shops, crafting benches, 2D/3D chests and pickups, and durability/fuel/charges—that you can copy and restyle directly in Godot. `InventorySave` (included in both Lite and Full) serializes and restores inventories, stacks, and per-item state using versioned JSON files.

**Can I use Item Vault in commercial games?**
Yes. Both the Free Lite edition and the Full Paid Edition include a royalty-free commercial game license, and everything ships as 100% pure GDScript source for Godot 4.5–4.8 (verified on Godot 4.8).

---

## Complete Godot 4 Systems Suite (Free Lite Editions)

All three plugins are written in pure GDScript for Godot 4.5–4.8 and can be used standalone or together:

| Plugin | Free Lite Repo (GitHub) | Plugin Overview & Docs | Full Edition (itch.io) |
|---|---|---|---|
| **Item Vault** (Inventory, Loot & Saves) | [item-vault-lite](https://github.com/ChrisTutorials/item-vault-lite) | [christutorials.com/plugins/item-vault](https://christutorials.com/plugins/item-vault/?utm_source=github&utm_medium=readme) | [chris-tutorials.itch.io/item-vault-godot](https://chris-tutorials.itch.io/item-vault-godot) |
| **Grid Placement** (2D/3D Building & Placement) | [grid-placement-lite](https://github.com/ChrisTutorials/grid-placement-lite) | [christutorials.com/plugins/grid-placement](https://christutorials.com/plugins/grid-placement/?utm_source=github&utm_medium=readme) | [chris-tutorials.itch.io/grid-placement-godot](https://chris-tutorials.itch.io/grid-placement-godot) |
| **Calendar Time** (Time, Seasons & Scheduling) | [calendar-time-lite](https://github.com/ChrisTutorials/calendar-time-lite) | [christutorials.com/plugins/calendar-time](https://christutorials.com/plugins/calendar-time/?utm_source=github&utm_medium=readme) | [chris-tutorials.itch.io/calendar-time-godot](https://chris-tutorials.itch.io/calendar-time-godot) |

---

## Get the Full Edition or the Complete 3-Plugin Bundle

<p align="center">
  <a href="https://itch.io/s/229154/godot-4-systems-bundle-building-inventory-calendar">
    <img src="https://christutorials.com/storefront/bundle/godot-4-plugin-bundle-card.png" width="680" alt="Godot 4 Systems Bundle: Grid Placement, Calendar Time, and Item Vault">
  </a>
</p>

Check itch.io or Patreon for current pricing and seasonal sales:

- **Full Item Vault on itch.io:** [chris-tutorials.itch.io/item-vault-godot](https://chris-tutorials.itch.io/item-vault-godot)
- **Evergreen 3-Plugin Bundle on itch.io:** [Godot 4 Systems Bundle (Grid Placement + Calendar Time + Item Vault)](https://itch.io/s/229154/godot-4-systems-bundle-building-inventory-calendar)
- **Patreon Creator Pro (all 3 plugins):** [patreon.com/christutorials](https://www.patreon.com/christutorials)
- **Other Supporter Channels (paid supporter tiers include download links on Patreon & YouTube Community Posts):** [YouTube Membership](https://www.youtube.com/c/ChrisTutorialsYT/join) ([Community Posts](https://www.youtube.com/@ChrisTutorialsYT/posts)) · [Ko-fi](https://ko-fi.com/christutorials)
